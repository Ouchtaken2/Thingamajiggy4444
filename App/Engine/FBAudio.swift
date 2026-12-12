import AVFoundation
import Foundation


/// Per-instance `reverb_sound`, `audio_sound_gain`, `audio_pause_sound`, `audio_resume_sound`.
final class FBReverbInstance {
    let instanceID: UUID
    let soundID: String
    let engine: AVAudioEngine
    let player: AVAudioPlayerNode
    let gainNode: AVAudioUnitEQ
    let instanceGainNode: AVAudioUnitEQ
    var paused = false
    var instanceGain = 1.0
    var gainStart = 1.0
    var gainTarget = 1.0
    var gainElapsed = 0.0
    var gainDuration = 0.0

    init(instanceID: UUID, soundID: String, engine: AVAudioEngine, player: AVAudioPlayerNode,
         gainNode: AVAudioUnitEQ, instanceGainNode: AVAudioUnitEQ) {
        self.instanceID = instanceID
        self.soundID = soundID
        self.engine = engine
        self.player = player
        self.gainNode = gainNode
        self.instanceGainNode = instanceGainNode
    }
}

/// `audio_group_set_gain`, `set_audio_volumes`, `SoundEffects`, `Music`, `Voicelines_*`, `JumpScreams`.
enum FBAudioGroup {
    case soundEffects
    case music
    case jumpScreams
    case voicelinesIngame
    case voicelinesDeath
    case voicelinesDeathcoin
    case voicelinesSelection
}

final class FBAudioGroupFade {
    let group: FBAudioGroup
    var startGain = 1.0
    var targetGain = 1.0
    var elapsed = 0.0
    var duration = 0.0

    init(group: FBAudioGroup) { self.group = group }
}

/// Minimal manifest-driven audio. Curated sounds are converted by ingest-umt.ps1
/// (OGG -> CAF/M4A) and registered in Assets/manifest.json.
final class FBAudio {
    static let shared = FBAudio()
    private var sfxPlayers: [UUID: AVAudioPlayer] = [:]
    private var sfxSoundIDs: [UUID: String] = [:]
    private var sfxBaseVolumes: [UUID: Float] = [:]
    private var soundEffectsGain: Float = 1.0
    private var jumpScreamsGain: Float = 1.0
    private var voicelinesIngameGain: Float = 1.0
    private var voicelinesDeathGain: Float = 1.0
    private var voicelinesDeathcoinGain: Float = 1.0
    private var voicelinesSelectionGain: Float = 1.0
    private var audioGroupFades: [FBAudioGroupFade] = []
    private var savedSoundEffectsGainForMusicMan: Float?
    private var savedVoicelinesIngameGainForMusicMan: Float?
    private var savedVoicelinesDeathcoinGainForMusicMan: Float?
    private var reverbEngines: [FBReverbInstance] = []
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
    @discardableResult
    func playSFXReverb(
        _ id: String,
        rate: Float = 1.0,
        volume: Float = 1.0,
        pan: Float = 0.0,
        reverbSize: Float = 1.0,
        reverbMix: Float = 0.2,
        reverbGain: Float = 1.0
    ) -> UUID? {
        guard let url = FBAssets.shared.soundURL(id) else { return nil }
        do {
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            let varispeed = AVAudioUnitVarispeed()
            let reverb = AVAudioUnitReverb()
            let gain = AVAudioUnitEQ(numberOfBands: 0)
            let instanceGain = AVAudioUnitEQ(numberOfBands: 0)
            let file = try AVAudioFile(forReading: url)
            varispeed.rate = max(0.1, min(2.0, rate))
            player.pan = max(-1.0, min(1.0, pan))
            player.volume = max(0.0, min(1.0, volume))
            reverb.wetDryMix = max(0.0, min(100.0, reverbMix * 100.0))
            reverb.loadFactoryPreset(Self.reverbPreset(forSize: reverbSize))
            let safeGain = max(0.0001, reverbGain)
            gain.globalGain = Float(20.0 * log10(Double(safeGain)))
            instanceGain.globalGain = 0
            engine.attach(player)
            engine.attach(varispeed)
            engine.attach(reverb)
            engine.attach(gain)
            engine.attach(instanceGain)
            engine.connect(player, to: varispeed, format: nil)
            engine.connect(varispeed, to: reverb, format: nil)
            engine.connect(reverb, to: gain, format: nil)
            engine.connect(gain, to: instanceGain, format: nil)
            engine.connect(instanceGain, to: engine.mainMixerNode, format: nil)
            try engine.start()
            player.scheduleFile(file, at: nil)
            player.play()
            let instanceID = UUID()
            reverbEngines.append(FBReverbInstance(
                instanceID: instanceID,
                soundID: id,
                engine: engine,
                player: player,
                gainNode: gain,
                instanceGainNode: instanceGain
            ))
            if reverbEngines.count > 16 { reverbEngines.removeFirst().engine.stop() }
            return instanceID
        } catch {
            FBLog.caught(error, context: "FBAudio.playSFXReverb(\(id))")
            return nil
        }
    }

    func pauseSFXReverbInstance(_ instanceID: UUID) {
        guard let instance = reverbEngines.first(where: { $0.instanceID == instanceID }) else { return }
        instance.player.pause()
        instance.paused = true
    }

    func resumeSFXReverbInstance(_ instanceID: UUID) {
        guard let instance = reverbEngines.first(where: { $0.instanceID == instanceID }) else { return }
        instance.player.play()
        instance.paused = false
    }

    func isSFXReverbPlayingInstance(_ instanceID: UUID) -> Bool {
        guard let instance = reverbEngines.first(where: { $0.instanceID == instanceID }) else { return false }
        return instance.engine.isRunning && instance.player.isPlaying && !instance.paused
    }

    func isSFXReverbPlaying(_ soundID: String) -> Bool {
        reverbEngines.contains { instance in
            instance.soundID == soundID && instance.engine.isRunning && instance.player.isPlaying && !instance.paused
        }
    }

    func sfxReverbInstanceGain(_ instanceID: UUID) -> Float {
        guard let instance = reverbEngines.first(where: { $0.instanceID == instanceID }) else { return 0 }
        return Float(instance.instanceGain)
    }

    func setSFXReverbInstanceGain(_ instanceID: UUID, gain: Float, durationMilliseconds: Float = 0) {
        guard let instance = reverbEngines.first(where: { $0.instanceID == instanceID }) else { return }
        let target = max(0.0, Double(gain))
        let duration = max(0.0, Double(durationMilliseconds)) / 1000.0
        instance.gainStart = instance.instanceGain
        instance.gainTarget = target
        instance.gainElapsed = 0
        instance.gainDuration = duration
        if duration == 0 {
            instance.instanceGain = target
            applyReverbInstanceGain(instance)
        }
    }

    func updateReverbInstanceGains(dt: TimeInterval) {
        for instance in reverbEngines where instance.gainDuration > 0 {
            instance.gainElapsed += dt
            let progress = min(1.0, instance.gainElapsed / instance.gainDuration)
            instance.instanceGain = instance.gainStart + ((instance.gainTarget - instance.gainStart) * progress)
            applyReverbInstanceGain(instance)
            if progress >= 1 {
                instance.gainStart = instance.gainTarget
                instance.gainElapsed = 0
                instance.gainDuration = 0
            }
        }
    }

    private func applyReverbInstanceGain(_ instance: FBReverbInstance) {
        if instance.instanceGain <= 0.0001 {
            instance.instanceGainNode.globalGain = -80
        } else {
            instance.instanceGainNode.globalGain = Float(20.0 * log10(instance.instanceGain))
        }
    }

    func stopSFXReverbInstance(_ instanceID: UUID) {
        guard let index = reverbEngines.firstIndex(where: { $0.instanceID == instanceID }) else { return }
        reverbEngines[index].engine.stop()
        reverbEngines.remove(at: index)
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

    func musicTrackPosition() -> Double {
        // `audio_sound_get_track_position(global.Music)`.
        musicPlayer?.currentTime ?? 0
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

    func audioGroupGain(_ group: FBAudioGroup) -> Float {
        switch group {
        case .soundEffects: return soundEffectsGain
        case .music: return musicGain
        case .jumpScreams: return jumpScreamsGain
        case .voicelinesIngame: return voicelinesIngameGain
        case .voicelinesDeath: return voicelinesDeathGain
        case .voicelinesDeathcoin: return voicelinesDeathcoinGain
        case .voicelinesSelection: return voicelinesSelectionGain
        }
    }

    private func applyAudioGroupGain(_ group: FBAudioGroup, value: Float) {
        let clamped = max(0.0, min(1.0, value))
        switch group {
        case .soundEffects: soundEffectsGain = clamped
        case .music:
            musicGain = clamped
            musicPlayer?.volume = clamped
        case .jumpScreams: jumpScreamsGain = clamped
        case .voicelinesIngame: voicelinesIngameGain = clamped
        case .voicelinesDeath: voicelinesDeathGain = clamped
        case .voicelinesDeathcoin: voicelinesDeathcoinGain = clamped
        case .voicelinesSelection: voicelinesSelectionGain = clamped
        }
        applySFXGains()
    }

    /// `audio_group_set_gain`, `FBAudioGroup`, `durationMilliseconds`; GML `time`.
    func setAudioGroupGain(_ group: FBAudioGroup, gain: Float, durationMilliseconds: Float = 0) {
        let target = max(0.0, min(1.0, gain))
        let duration = max(0.0, Double(durationMilliseconds)) / 1000.0
        if let index = audioGroupFades.firstIndex(where: { $0.group == group }) {
            audioGroupFades.remove(at: index)
        }
        if duration == 0 {
            applyAudioGroupGain(group, value: target)
            return
        }
        let fade = FBAudioGroupFade(group: group)
        fade.startGain = Double(audioGroupGain(group))
        fade.targetGain = Double(target)
        fade.elapsed = 0
        fade.duration = duration
        audioGroupFades.append(fade)
    }

    func updateAudioGroupGains(dt: TimeInterval) {
        var index = 0
        while index < audioGroupFades.count {
            let fade = audioGroupFades[index]
            fade.elapsed += dt
            let progress = min(1.0, fade.elapsed / fade.duration)
            let value = fade.startGain + ((fade.targetGain - fade.startGain) * progress)
            applyAudioGroupGain(fade.group, value: Float(value))
            if progress >= 1 {
                audioGroupFades.remove(at: index)
            } else {
                index += 1
            }
        }
    }

    /// `set_audio_volumes`, `FBGameState.records`, `FBRecordsSave`, `global.Settings`.
    func setAudioVolumes() {
        audioGroupFades.removeAll()
        let records = FBGameState.shared.records
        let audioSettings = records.settings.count > 2 ? records.settings[2] : []
        func value(at index: Int, defaultValue: Int) -> Int {
            audioSettings.indices.contains(index) ? audioSettings[index] : defaultValue
        }
        let masterVolume = Float(value(at: 0, defaultValue: 10))
        let soundEffectsScale = masterVolume * Float(value(at: 1, defaultValue: 10)) / 100.0
        let musicScale = masterVolume * Float(value(at: 2, defaultValue: 10)) / 100.0
        let voicelinesScale = masterVolume * Float(value(at: 3, defaultValue: 10)) / 100.0
        let vocalDisableMode = value(at: 5, defaultValue: 0)

        soundEffectsGain = max(0.0, min(1.0, soundEffectsScale))
        musicGain = max(0.0, min(1.0, musicScale))
        musicPlayer?.volume = musicGain
        jumpScreamsGain = soundEffectsGain
        voicelinesIngameGain = max(0.0, min(1.0, voicelinesScale))
        voicelinesDeathGain = voicelinesIngameGain
        voicelinesDeathcoinGain = voicelinesIngameGain
        voicelinesSelectionGain = voicelinesIngameGain
        // `JumpScreams`, `SoundEffects`, `Vocal`, `Voicelines_*`.
        if vocalDisableMode == 1 || vocalDisableMode == 2 || vocalDisableMode == 4 { voicelinesDeathGain = 0 }
        if vocalDisableMode == 3 || vocalDisableMode == 4 { voicelinesIngameGain = 0 }
        if vocalDisableMode == 2 || vocalDisableMode == 3 || vocalDisableMode == 4 { voicelinesDeathcoinGain = 0 }
        if vocalDisableMode == 2 || vocalDisableMode == 3 || vocalDisableMode == 4 { voicelinesSelectionGain = 0 }
        applySFXGains()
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
            setAudioGroupGain(.soundEffects, gain: 0, durationMilliseconds: 0)
            setAudioGroupGain(.voicelinesIngame, gain: 0, durationMilliseconds: 0)
            setAudioGroupGain(.voicelinesDeathcoin, gain: 0, durationMilliseconds: 0)
        } else {
            setAudioGroupGain(.soundEffects, gain: savedSoundEffectsGainForMusicMan ?? 1, durationMilliseconds: 0)
            setAudioGroupGain(.voicelinesIngame, gain: savedVoicelinesIngameGainForMusicMan ?? 1, durationMilliseconds: 0)
            setAudioGroupGain(.voicelinesDeathcoin, gain: savedVoicelinesDeathcoinGainForMusicMan ?? 1, durationMilliseconds: 0)
            savedSoundEffectsGainForMusicMan = nil
            savedVoicelinesIngameGainForMusicMan = nil
            savedVoicelinesDeathcoinGainForMusicMan = nil
        }
    }

    private func sfxOutputGain(forSoundID id: String) -> Float {
        let lower = id.lowercased()
        if id.hasPrefix("voc_") {
            if lower.contains("deathcoin") { return voicelinesDeathcoinGain }
            if lower.contains("selection") { return voicelinesSelectionGain }
            if lower.contains("death") { return voicelinesDeathGain }
            return voicelinesIngameGain
        }
        if lower.hasPrefix("sfxjumpscare") || lower == "sfx fredbear" || lower == "sfx_fredbear"
            || lower == "sfxfredbeargrowl2" || lower.contains("jumpscare") { return jumpScreamsGain }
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
        for instance in reverbEngines {
            instance.engine.stop()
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
