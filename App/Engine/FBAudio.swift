import AVFoundation
import Foundation

/// Minimal manifest-driven audio. Curated sounds are converted by ingest-umt.ps1
/// (OGG -> CAF/M4A) and registered in Assets/manifest.json.
final class FBAudio {
    static let shared = FBAudio()
    private var sfxPlayers: [UUID: AVAudioPlayer] = [:]
    private var sfxSoundIDs: [UUID: String] = [:]
    private var sfxBaseVolumes: [UUID: Float] = [:]
    private var soundEffectsGain: Float = 1.0
    private var voicelinesIngameGain: Float = 1.0
    private var voicelinesDeathcoinGain: Float = 1.0
    private var savedSoundEffectsGainForMusicMan: Float?
    private var savedVoicelinesIngameGainForMusicMan: Float?
    private var savedVoicelinesDeathcoinGainForMusicMan: Float?
    private var reverbEngines: [AVAudioEngine] = []
    private var musicPlayer: AVAudioPlayer?
    private var currentMusic: String?
    private var musicGain: Float = 1.0
    private var savedMusicGainForDJMM: Float?

    private init() {}

    @discardableResult
    func playSFX(_ id: String, rate: Float = 1.0, volume: Float = 1.0, pan: Float = 0.0) -> UUID? {
        guard let url = FBAssets.shared.soundURL(id) else { return nil }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.enableRate = true
            player.rate = max(0.1, min(2.0, rate))
            let baseVolume = max(0.0, min(1.0, volume))
            player.pan = max(-1.0, min(1.0, pan))
            let instanceID = UUID()
            sfxPlayers[instanceID] = player
            sfxSoundIDs[instanceID] = id
            sfxBaseVolumes[instanceID] = baseVolume
            applySFXGains()
            player.prepareToPlay()
            player.play()
            return instanceID
        } catch {
            FBLog.caught(error, context: "FBAudio.playSFX(\(id))")
            return nil
        }
    }

    /// `reverb_sound` simplified match:
    /// `reverbGain`=arg4, `reverbSize`=arg5, `reverbMix`=arg6; `pan` is native stereo.
    func playSFXReverb(
        _ id: String,
        rate: Float = 1.0,
        volume: Float = 1.0,
        pan: Float = 0.0,
        reverbSize: Float = 1.0,
        reverbMix: Float = 0.2,
        reverbGain: Float = 1.0
    ) {
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            let varispeed = AVAudioUnitVarispeed()
            let reverb = AVAudioUnitReverb()
            let gain = AVAudioUnitEQ(numberOfBands: 0)
            let file = try AVAudioFile(forReading: url)
            varispeed.rate = max(0.1, min(2.0, rate))
            player.pan = max(-1.0, min(1.0, pan))
            player.volume = max(0.0, min(1.0, volume))
            reverb.wetDryMix = max(0.0, min(100.0, reverbMix * 100.0))
            reverb.loadFactoryPreset(Self.reverbPreset(forSize: reverbSize))
            let safeGain = max(0.0001, reverbGain)
            gain.globalGain = Float(20.0 * log10(Double(safeGain)))
            engine.attach(player)
            engine.attach(varispeed)
            engine.attach(reverb)
            engine.attach(gain)
            engine.connect(player, to: varispeed, format: nil)
            engine.connect(varispeed, to: reverb, format: nil)
            engine.connect(reverb, to: gain, format: nil)
            engine.connect(gain, to: engine.mainMixerNode, format: nil)
            try engine.start()
            player.scheduleFile(file, at: nil)
            player.play()
            reverbEngines.append(engine)
            if reverbEngines.count > 16 { reverbEngines.removeFirst().stop() }
        } catch {
            FBLog.caught(error, context: "FBAudio.playSFXReverb(\(id))")
        }
    }

    private static func reverbPreset(forSize size: Float) -> AVAudioUnitReverbPreset {
        if size < 0.25 { return .smallRoom }
        if size < 0.5 { return .mediumRoom }
        if size < 0.75 { return .largeRoom }
        if size < 1.0 { return .mediumHall }
        if size < 1.5 { return .largeHall }
        return .cathedral
    }

    func playLoopedSFX(_ id: String, rate: Float = 1.0, volume: Float = 1.0) {
        if let existingInstanceID = sfxPlayers.keys.first(where: { sfxSoundIDs[$0] == id && sfxPlayers[$0]?.isPlaying == true }) {
            let existing = sfxPlayers[existingInstanceID]
            existing?.enableRate = true
            existing?.rate = max(0.1, min(2.0, rate))
            existing?.volume = max(0.0, min(1.0, volume))
            return
        }
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.enableRate = true
            player.rate = max(0.1, min(2.0, rate))
            let baseVolume = max(0.0, min(1.0, volume))
            let instanceID = UUID()
            sfxPlayers[instanceID] = player
            sfxSoundIDs[instanceID] = id
            sfxBaseVolumes[instanceID] = baseVolume
            applySFXGains()
            player.prepareToPlay()
            player.play()
        } catch {
            FBLog.caught(error, context: "FBAudio.playLoopedSFX(\(id))")
        }
    }

    func sfxInstanceGain(_ instanceID: UUID) -> Float {
        sfxBaseVolumes[instanceID] ?? 0
    }

    func setSFXInstanceGain(_ instanceID: UUID, gain: Float) {
        guard sfxPlayers[instanceID] != nil else { return }
        sfxBaseVolumes[instanceID] = max(0.0, min(1.0, gain))
        applySFXGains()
    }

    func sfxInstanceRate(_ instanceID: UUID) -> Float {
        sfxPlayers[instanceID]?.rate ?? 0
    }

    func setSFXInstanceRate(_ instanceID: UUID, rate: Float) {
        sfxPlayers[instanceID]?.enableRate = true
        sfxPlayers[instanceID]?.rate = max(0.1, min(2.0, rate))
    }

    func setSFXRate(_ id: String, rate: Float) {
        for (instanceID, soundID) in sfxSoundIDs where soundID == id {
            sfxPlayers[instanceID]?.enableRate = true
            sfxPlayers[instanceID]?.rate = max(0.5, min(2.0, rate))
        }
    }

    func stopSFX(_ id: String) {
        let matchingIDs = sfxSoundIDs.keys.filter { sfxSoundIDs[$0] == id }
        for instanceID in matchingIDs {
            sfxPlayers[instanceID]?.stop()
            sfxPlayers.removeValue(forKey: instanceID)
            sfxSoundIDs.removeValue(forKey: instanceID)
            sfxBaseVolumes.removeValue(forKey: instanceID)
        }
    }

    func pauseSFXInstance(_ instanceID: UUID) {
        sfxPlayers[instanceID]?.pause()
    }

    func resumeSFXInstance(_ instanceID: UUID) {
        sfxPlayers[instanceID]?.play()
    }

    func stopSFXInstance(_ instanceID: UUID) {
        sfxPlayers[instanceID]?.stop()
        sfxPlayers.removeValue(forKey: instanceID)
        sfxSoundIDs.removeValue(forKey: instanceID)
        sfxBaseVolumes.removeValue(forKey: instanceID)
    }

    func isSFXPlaying(_ id: String) -> Bool {
        for (instanceID, soundID) in sfxSoundIDs where soundID == id {
            if sfxPlayers[instanceID]?.isPlaying == true { return true }
        }
        return false
    }

    func isSFXPlayingInstance(_ instanceID: UUID) -> Bool {
        sfxPlayers[instanceID]?.isPlaying ?? false
    }

    func soundTrackPosition(_ instanceID: UUID) -> Double {
        sfxPlayers[instanceID]?.currentTime ?? 0
    }

    func soundLength(_ instanceID: UUID) -> Double {
        sfxPlayers[instanceID]?.duration ?? 0
    }

    func setSoundTrackPosition(_ instanceID: UUID, seconds: Double) {
        guard let player = sfxPlayers[instanceID] else { return }
        let duration = player.duration.isFinite ? player.duration : seconds
        player.currentTime = max(0, min(seconds, max(0, duration)))
    }

    func currentMusicGain() -> Float {
        musicGain
    }

    func setMusicGain(_ value: Float) {
        let clamped = max(0.0, min(1.0, value))
        musicGain = clamped
        musicPlayer?.volume = clamped
    }

    /// `oDJMusicMan_Alarm_0` `SavedMusicLevel`; `audio_sound_gain(global.Music,0,1000)`.
    func saveAndDuckMusicForDJMM() {
        if savedMusicGainForDJMM == nil { savedMusicGainForDJMM = musicGain }
        setMusicGain(0)
    }

    /// `RhythmBar` `SOUND_Win`, `Remove`, `CleanUp`; `oDJMusicMan_CleanUp` `SavedMusicLevel`.
    func restoreDJMusicManMusicGain() {
        let savedLevel = savedMusicGainForDJMM ?? 1.0
        setMusicGain(savedLevel)
        savedMusicGainForDJMM = nil
    }


    // MARK: `oMusicMan` `AI==21`, `audio_group_set_gain`, `set_audio_volumes`

    func setMusicManAudioMuted(_ muted: Bool) {
        if muted {
            if savedSoundEffectsGainForMusicMan == nil { savedSoundEffectsGainForMusicMan = soundEffectsGain }
            if savedVoicelinesIngameGainForMusicMan == nil { savedVoicelinesIngameGainForMusicMan = voicelinesIngameGain }
            if savedVoicelinesDeathcoinGainForMusicMan == nil { savedVoicelinesDeathcoinGainForMusicMan = voicelinesDeathcoinGain }
            soundEffectsGain = 0
            voicelinesIngameGain = 0
            voicelinesDeathcoinGain = 0
        } else {
            soundEffectsGain = savedSoundEffectsGainForMusicMan ?? 1
            voicelinesIngameGain = savedVoicelinesIngameGainForMusicMan ?? 1
            voicelinesDeathcoinGain = savedVoicelinesDeathcoinGainForMusicMan ?? 1
            savedSoundEffectsGainForMusicMan = nil
            savedVoicelinesIngameGainForMusicMan = nil
            savedVoicelinesDeathcoinGainForMusicMan = nil
        }
        applySFXGains()
    }

    private func sfxOutputGain(forSoundID id: String) -> Float {
        if id.hasPrefix("voc_") {
            let lower = id.lowercased()
            if lower.contains("deathcoin") { return voicelinesDeathcoinGain }
            return voicelinesIngameGain
        }
        return soundEffectsGain
    }

    private func applySFXGains() {
        for (instanceID, player) in sfxPlayers {
            guard let id = sfxSoundIDs[instanceID], let baseVolume = sfxBaseVolumes[instanceID] else { continue }
            player.volume = max(0.0, min(1.0, baseVolume * sfxOutputGain(forSoundID: id)))
        }
    }

    func playMusic(_ id: String, loop: Bool = true) {
        if currentMusic == id, musicPlayer?.isPlaying == true { return }
        stopMusic()
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = loop ? -1 : 0
            player.prepareToPlay()
            player.volume = musicGain
            player.play()
            musicPlayer = player
            currentMusic = id
        } catch {
            FBLog.caught(error, context: "FBAudio.playMusic(\(id))")
        }
    }

    func stopMusic() {
        musicPlayer?.stop()
        musicPlayer = nil
        currentMusic = nil
    }

    func stopAll() {
        stopMusic()
        for player in sfxPlayers.values {
            player.stop()
        }
        sfxPlayers.removeAll()
        sfxSoundIDs.removeAll()
        sfxBaseVolumes.removeAll()
        for engine in reverbEngines {
            engine.stop()
        }
        reverbEngines.removeAll()
    }

    /// 2.2.3 gml_GlobalScript_ExtrasDescriptions.gml get_animatronic_scream mapping.
    /// Returns a manifest sound ID, or nil if no curated jumpscare sound is registered.
    static func jumpscareSoundID(for animatronicID: Int, variant: Int = 0) -> String? {
        let sound: String
        switch animatronicID {
        case 126: sound = "sfxFredbearGrowl2"
        case 6, 7, 8, 9, 14, 21, 118, 74, 59, 69, 66: sound = "sfxJumpscareHigh"
        case 10, 13, 38, 4, 119, 64, 68, 60, 20, 63, 76, 82: sound = "sfxJumpscareLow"
        case 22, 121, 24, 36, 75, 87: sound = "sfxJumpscareLowest"
        case 41, 50, 154, 5, 58, 71: sound = "sfxJumpscareRetro"
        case 33, 122, 123, 124, 125, 47, 48: sound = "sfxJumpscareDemonic"
        case 120, 34, 53, 54, 49, 18, 84: sound = "sfxJumpscareSalvage"
        case 127: sound = "sfxJumpscarePhony"
        case 62: sound = "sfxJumpscareOrville"
        case 89: sound = "sfxJumpscareEXE"
        case 73: sound = variant == 0 ? "sfxJumpscareOrville" : "sfxJumpscareSalvage"
        case 27: sound = variant == 0 ? "sfxJumpscareNormal" : "sfxJumpscareHigh"
        // 2.2.3 oPhantoms_Create_0: SOUND_Jumpscare = sfxJumpscarePhantom.
        case 19: sound = "sfxJumpscarePhantom"
        default: sound = "sfxJumpscareNormal"
        }
        return FBAssets.shared.soundURL(sound) != nil ? sound : nil
    }
}
