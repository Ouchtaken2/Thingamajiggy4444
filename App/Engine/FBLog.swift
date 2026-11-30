import Foundation

/// Lightweight diagnostic log. Kept intentionally simple so it can be used
/// from every engine layer without injecting a logger dependency.
enum FBLog {
    private static let queue = DispatchQueue(label: "com.fanport.frickbears3native.log")

    static func info(_ message: String, _ source: String = "engine") {
        write(message, level: "INFO", source: source)
    }

    static func warn(_ message: String, _ source: String = "engine") {
        write(message, level: "WARN", source: source)
    }

    static func error(_ message: String, _ source: String = "engine") {
        write(message, level: "ERROR", source: source)
    }

    private static func write(_ message: String, level: String, source: String) {
        let line = "[\(level)] [\(source)] \(message)"
        print(line)
        queue.async {
            guard let url = try? FileManager.default.url(
                for: .documentDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            ).appendingPathComponent("frickbears3-native.log") else { return }
            let stamp = ISO8601DateFormatter().string(from: Date())
            let entry = "\(stamp) \(line)\n"
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                handle.write(Data(entry.utf8))
            } else {
                try? entry.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }
}
