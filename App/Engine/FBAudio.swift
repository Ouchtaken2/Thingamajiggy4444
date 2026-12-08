import AVFoundation
import Foundation

/// Minimal manifest-driven audio. Curated sounds are converted by ingest-umt.ps1
/// (OGG -> CAF/M4A) and registered in Assets/manifest.json.
final class FBAudio {
    static let shared = FBAudio()
    private var sfxPlayers: [String: AVAudioPlayer] = [:]
    private var musicPlayer: AVAudioPlayer?
    private var currentMusic: String?

    private init() {}

    func playSFX(_ id: String, rate: Float = 1.0, volume: Float = 1.0) {
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.enableRate = true
            player.rate = max(0.1, min(2.0, rate))
            player.volume = max(0.0, min(1.0, volume))
            player.prepareToPlay()
            player.play()
            sfxPlayers[id] = player
        } catch {
            FBLog.caught(error, context: "FBAudio.playSFX(\(id))")
        }
    }

    func playLoopedSFX(_ id: String, rate: Float = 1.0, volume: Float = 1.0) {
        if let existing = sfxPlayers[id], existing.isPlaying {
            existing.enableRate = true
            existing.rate = max(0.1, min(2.0, rate))
            existing.volume = max(0.0, min(1.0, volume))
            return
        }
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.enableRate = true
            player.rate = max(0.1, min(2.0, rate))
            player.volume = max(0.0, min(1.0, volume))
            player.prepareToPlay()
            player.play()
            sfxPlayers[id] = player
        } catch {
            FBLog.caught(error, context: "FBAudio.playLoopedSFX(\(id))")
        }
    }

    func setSFXRate(_ id: String, rate: Float) {
        guard let player = sfxPlayers[id] else { return }
        player.enableRate = true
        player.rate = max(0.5, min(2.0, rate))
    }

    func stopSFX(_ id: String) {
        sfxPlayers[id]?.stop()
        sfxPlayers.removeValue(forKey: id)
    }

    func isSFXPlaying(_ id: String) -> Bool {
        sfxPlayers[id]?.isPlaying ?? false
    }

    func playMusic(_ id: String, loop: Bool = true) {
        if currentMusic == id, musicPlayer?.isPlaying == true { return }
        stopMusic()
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = loop ? -1 : 0
            player.prepareToPlay()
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
