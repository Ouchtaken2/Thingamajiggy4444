import Foundation

/// Persistent diagnostic log used by every engine layer.
///
/// Entries are written to `Documents/frickbears3-native.log`. The app already
/// enables file sharing, so the same file is visible in the Files app, and
/// `FBErrorLogViewController` shows recent entries inside the game.
enum FBLog {

    private static let lock = NSLock()
    private static let formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private static var previousExceptionHandler: NSUncaughtExceptionHandler?

    static var logFileURL: URL {
        let documents = try? FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let base = documents ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("frickbears3-native.log", isDirectory: false)
    }

    // MARK: Public logging API

    static func info(
        _ message: String,
        source: String = "engine",
        file: String = #fileID,
        function: String = #function,
        line: Int = #line
    ) {
        write("INFO", message, source: source, file: file, function: function, line: line)
    }

    static func warn(
        _ message: String,
        source: String = "engine",
        file: String = #fileID,
        function: String = #function,
        line: Int = #line
    ) {
        write("WARN", message, source: source, file: file, function: function, line: line)
    }

    /// Errors are flushed synchronously so they survive an immediate crash.
    static func error(
        _ message: String,
        source: String = "engine",
        file: String = #fileID,
        function: String = #function,
        line: Int = #line
    ) {
        write("ERROR", message, source: source, file: file, function: function, line: line)
    }

    /// Convenience for logging a caught Swift/Foundation error with context.
    static func caught(
        _ failure: Error,
        context: String? = nil,
        source: String = "engine",
        file: String = #fileID,
        function: String = #function,
        line: Int = #line
    ) {
        let detail = context.map { "\($0): \(failure.localizedDescription)" }
            ?? failure.localizedDescription
        error(detail, source: source, file: file, function: function, line: line)
    }

    /// Called by the uncaught exception handler installed at app launch.
    static func exception(_ exception: NSException) {
        let reason = exception.reason ?? "no reason"
        error("Uncaught \(exception.name.rawValue): \(reason)", source: "crash")
    }

    /// Install once in `application(_:didFinishLaunchingWithOptions:)`.
    static func installCrashHandlers() {
        guard previousExceptionHandler == nil else { return }
        previousExceptionHandler = NSGetUncaughtExceptionHandler()
        NSSetUncaughtExceptionHandler { exception in
            FBLog.exception(exception)
            FBLog.previousExceptionHandler?(exception)
        }
    }

    // MARK: Reading / clearing

    /// Newest entries first would be nicer for a crash view, but chronological
    /// order matches the GML-era logs and is easier to follow while debugging.
    static func recentEntries(limit: Int = 400) -> String {
        lock.lock()
        defer { lock.unlock() }

        guard let data = try? Data(contentsOf: logFileURL) else { return "" }
        let text = String(decoding: data, as: UTF8.self)
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
        return Array(lines.suffix(max(0, limit))).joined(separator: "\n")
    }

    static func clear() {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.removeItem(at: logFileURL)
    }

    // MARK: Internals

    private static func write(
        _ level: String,
        _ message: String,
        source: String,
        file: String,
        function: String,
        line: Int
    ) {
        let stamp = formatter.string(from: Date())
        let entry = "\(stamp) [\(level)] [\(source)] \(message) (\(file):\(line), \(function))\n"
        print(entry, terminator: "")
        append(entry)
    }

    private static func append(_ entry: String) {
        lock.lock()
        defer { lock.unlock() }

        let url = logFileURL
        if !FileManager.default.fileExists(atPath: url.path) {
            try? Data().write(to: url, options: .atomic)
        }
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        defer { try? handle.close() }
        try? handle.seekToEnd()
        try? handle.write(contentsOf: Data(entry.utf8))
    }
}
