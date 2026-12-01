import Foundation
import UIKit

/// Runtime description of the curated asset bundle produced by
/// `Scripts/ingest-umt.ps1`. Authoring paths are informational; every runtime
/// path is relative to `Assets/` inside the app bundle.
struct FBManifest: Codable {
    let schemaVersion: Int
    let displayName: String
    let sourceBuild: String
    let rooms: [String: String]
    let spriteSets: [String: FBManifestSpriteSet]
    let sounds: [String: String]
}

struct FBManifestSpriteSet: Codable {
    let folder: String
    let prefix: String
    let count: Int
}

final class FBAssets {
    static let shared = FBAssets()

    let manifest: FBManifest?
    private let root: URL?
    private var images: [String: UIImage] = [:]
    private var loggedOverrides: Set<String> = []

    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "manifest", withExtension: "json", subdirectory: "Assets")
                ?? bundle.url(forResource: "Assets/manifest", withExtension: "json") else {
            FBLog.error("Assets/manifest.json missing from bundle")
            self.manifest = nil
            self.root = nil
            return
        }
        do {
            let data = try Data(contentsOf: url)
            self.manifest = try JSONDecoder().decode(FBManifest.self, from: data)
            self.root = url.deletingLastPathComponent()
            FBLog.info("Loaded manifest: \(self.manifest?.displayName ?? "unknown")")
        } catch {
            FBLog.caught(error, context: "Manifest decode failed")
            self.manifest = nil
            self.root = nil
        }
    }

    func roomImage(_ id: String) -> UIImage? {
        if let override = FBModManager.shared.overrideURL(room: id),
           let image = UIImage(contentsOfFile: override.path) {
            logOverrideOnce("room:\(id)")
            return image
        }
        guard let path = manifest?.rooms[id], let root else { return nil }
        return UIImage(contentsOfFile: root.appendingPathComponent(path).path)
    }

    /// Loads one frame from a named sprite set. Missing frames fall back to a
    /// generated placeholder so the app stays runnable before a full UMT dump.
    func frame(set: String, index: Int) -> UIImage {
        let key = "\(set):\(index)"
        if let cached = images[key] { return cached }

        var result: UIImage?
        if let override = FBModManager.shared.overrideURL(sprite: set, index: index) {
            result = UIImage(contentsOfFile: override.path)
            if result != nil { logOverrideOnce(key) }
        }

        if result == nil,
           let spec = manifest?.spriteSets[set],
           let root,
           index >= 0, index < spec.count {
            let path = root
                .appendingPathComponent(spec.folder, isDirectory: true)
                .appendingPathComponent("\(spec.prefix)\(index).png")
            result = UIImage(contentsOfFile: path.path)
        }

        if result == nil {
            FBLog.warn("Missing frame \(set)[\(index)] — using placeholder", source: "assets")
        }
        let image = result ?? FBAssets.placeholder(label: "\(set)_\(index)")
        images[key] = image
        return image
    }

    /// Drops cached frames and override notices after mod state changes.
    func clearCache() {
        images.removeAll()
        loggedOverrides.removeAll()
    }

    func soundURL(_ id: String) -> URL? {
        if let override = FBModManager.shared.overrideURL(sound: id) {
            logOverrideOnce("sound:\(id)")
            return override
        }
        guard let path = manifest?.sounds[id], let root else { return nil }
        return root.appendingPathComponent(path)
    }

    private func logOverrideOnce(_ key: String) {
        guard loggedOverrides.insert(key).inserted else { return }
        FBLog.info("Using mod override for \(key)", source: "mods")
    }

    private static func placeholder(label: String) -> UIImage {
        let size = CGSize(width: 16, height: 16)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor.systemPink.withAlphaComponent(0.35).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setStroke()
            context.stroke(CGRect(origin: .zero, size: size))
            NSString(string: "?").draw(
                at: CGPoint(x: 3, y: 1),
                withAttributes: [.font: UIFont.boldSystemFont(ofSize: 11), .foregroundColor: UIColor.white]
            )
        }
    }
}
