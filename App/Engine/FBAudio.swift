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

    func playSFX(_ id: String) {
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            player.play()
            sfxPlayers[id] = player
        } catch {
            FBLog.caught(error, context: "FBAudio.playSFX(\(id))")
        }
    }

    func playLoopedSFX(_ id: String, rate: Float = 1.0) {
        if let existing = sfxPlayers[id], existing.isPlaying {
            existing.enableRate = true
            existing.rate = max(0.5, min(2.0, rate))
            return
        }
        guard let url = FBAssets.shared.soundURL(id) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.enableRate = true
            player.rate = max(0.5, min(2.0, rate))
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
}
