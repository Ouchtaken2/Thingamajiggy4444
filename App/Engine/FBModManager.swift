import Foundation
import UIKit

// Native mod layer. Folder names, config.sfb3 and data.txt follow the layout
// documented by Simple FB3 Manager (https://gamebanana.com/tools/22267), but
// this is a fresh Swift port of the file semantics, not a copy of the C# tool.
//
// Supported:
//   - bundled Assets/Mods and user Documents/FB3Mods
//   - skins/<NN_Name>/ with data.txt, sprites/ and optional dialogue.txt
//   - offices/<Name>/ with data.txt and icon.png
//   - addons/<Guard>/ with properties.txt, portrait.png and voicelines/
//   - explicit fb3-native.json mappings to logical native sprite keys
//
// Unsupported by design: data.win, .xdelta and Audiogroup*.dat replacements.
// Those patch the GameMaker runtime; the native port has no data.win to patch.

enum FBModKind: String, Codable {
    case skin
    case office
    case customGuard
    case customAnimatronic
    case unsupported

    var label: String {
        switch self {
        case .skin: return "Animatronic skin"
        case .office: return "Office"
        case .customGuard: return "Custom guard"
        case .customAnimatronic: return "Custom animatronic"
        case .unsupported: return "Unsupported"
        }
    }
}

struct FBSkinMetadata: Equatable {
    let name: String?
    let mechanic: String?
    let description: String?
    let tips: [String]
    let debut: String?
    let vaCredit: String?
    let devNotes: String?

    var displayName: String {
        if let name = name, !name.isEmpty { return name }
        return "Unnamed skin"
    }

    init(object: [String: Any]?) {
        guard let object = object else {
            name = nil; mechanic = nil; description = nil; tips = []
            debut = nil; vaCredit = nil; devNotes = nil
            return
        }
        name = Self.string("Name", in: object)
        mechanic = Self.string("Mechanic", in: object)
        description = Self.string("Description", in: object)
        tips = Self.strings("Tips", in: object)
        debut = Self.string("Debut", in: object)
        vaCredit = Self.string("VACredit", in: object)
        devNotes = Self.string("DevNotes", in: object)
    }

    private static func string(_ key: String, in object: [String: Any]) -> String? {
        object[key] as? String
    }

    private static func strings(_ key: String, in object: [String: Any]) -> [String] {
        object[key] as? [String] ?? []
    }
}

struct FBModDescriptor: Identifiable, Equatable {
    let id: String
    let name: String
    let kind: FBModKind
    let source: String
    let folderURL: URL
    let relativePath: String
    let configuredFolder: String?
    let thumbnailURL: URL?
    let skin: FBSkinMetadata?
    let targetAnimatronicID: Int?
    let overrideKeys: [String]
    let missingFiles: [String]
    let warnings: [String]
    let enabledByDefault: Bool
}

private struct FBModState: Codable {
    var enabled: Set<String> = []
    var priority: [String] = []
}

final class FBModManager {

    static let shared = FBModManager()

    private(set) var mods: [FBModDescriptor] = []

    private var state: FBModState
    private var overrideURLs: [String: URL] = [:]
    private var activeSkins: [Int: FBSkinMetadata] = [:]
    private var activeOffice: FBModDescriptor?
    private let lock = NSLock()

    // MARK: Paths

    static var documentsModsURL: URL {
        documentsURL.appendingPathComponent("FB3Mods", isDirectory: true)
    }

    static var bundledModsURL: URL? {
        if let url = Bundle.main.url(forResource: "Mods", withExtension: nil, subdirectory: "Assets") {
            return url
        }
        guard let resourceURL = Bundle.main.resourceURL else { return nil }
        let fallback = resourceURL.appendingPathComponent("Assets/Mods", isDirectory: true)
        return isDirectory(fallback) ? fallback : nil
    }

    private static var documentsURL: URL {
        (try? FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? FileManager.default.temporaryDirectory
    }

    private var stateURL: URL {
        Self.documentsURL.appendingPathComponent("fb3-mods.json", isDirectory: false)
    }

    // MARK: Init

    init() {
        state = Self.readState()
        reload()
    }

    // MARK: Scanning

    func reload() {
        lock.lock()
        defer { lock.unlock() }

        var found: [FBModDescriptor] = []
        try? FileManager.default.createDirectory(
            at: Self.documentsModsURL,
            withIntermediateDirectories: true
        )
        var roots: [(source: String, url: URL)] = []
        if let bundled = Self.bundledModsURL {
            roots.append(("bundle", bundled))
        }
        roots.append(("documents", Self.documentsModsURL))

        for root in roots {
            guard Self.isDirectory(root.url) else { continue }
            for entry in Self.sortedContents(root.url) where Self.isDirectory(entry) {
                let folderName = entry.lastPathComponent
                if Self.isKindFolder(folderName) {
                    for child in Self.sortedContents(entry) where Self.isDirectory(child) {
                        if let mod = descriptor(for: child, in: root.url, source: root.source, kindFolder: folderName) {
                            found.append(mod)
                        }
                    }
                } else if let mod = descriptor(for: entry, in: root.url, source: root.source, kindFolder: nil) {
                    found.append(mod)
                }
            }
        }

        found.sort { lhs, rhs in
            let leftPriority = state.priority.firstIndex(of: lhs.id) ?? Int.max
            let rightPriority = state.priority.firstIndex(of: rhs.id) ?? Int.max
            if leftPriority != rightPriority { return leftPriority < rightPriority }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }

        for mod in found where !state.priority.contains(mod.id) {
            state.priority.append(mod.id)
        }
        for mod in found where mod.enabledByDefault && !state.enabled.contains(mod.id) {
            state.enabled.insert(mod.id)
        }
        let validIDs = Set(found.map(\.id))
        state.enabled = Set(state.enabled.filter { validIDs.contains($0) })
        state.priority = state.priority.filter { validIDs.contains($0) }

        mods = found
        saveStateLocked()
        rebuildActiveLocked()
        FBLog.info("Mod scan complete: \(found.count) mod(s), \(overrideURLs.count) override(s)", source: "mods")
    }

    private func descriptor(for folder: URL, in root: URL, source: String, kindFolder: String?) -> FBModDescriptor? {
        let configObject = Self.object(at: folder.appendingPathComponent("config.sfb3", isDirectory: false))
        let nativeObject = Self.object(at: folder.appendingPathComponent("fb3-native.json", isDirectory: false))
        let configuredFolder = Self.string("folder", in: configObject)
        let kind = Self.inferKind(
            folder: folder,
            kindFolder: kindFolder,
            configuredFolder: configuredFolder
        )

        let oneBasedID = Self.numericPrefix(folder.lastPathComponent)
        let nativeTarget = nativeObject?["targetId"] as? Int
        let targetID = nativeTarget.map { $0 > 0 ? $0 - 1 : $0 }
            ?? oneBasedID.map { $0 - 1 }

        let skinObject = kind == .skin
            ? Self.object(at: folder.appendingPathComponent("data.txt", isDirectory: false))
            : nil
        let skin = skinObject.map(FBSkinMetadata.init(object:))

        let explicitOverrides = Self.explicitOverrides(nativeObject)
        let overrides = explicitOverrides.isEmpty
            ? Self.heuristicOverrides(folder: folder, kind: kind, targetID: targetID)
            : explicitOverrides
        let overrideKeys = overrides.keys.sorted()

        let required = Self.strings("requiredFiles", in: configObject)
        let missing = required.filter { !Self.fileExists(folder.appendingPathComponent($0)) }
        let warnings = Self.warnings(for: folder, kind: kind)
        let name = Self.string("name", in: configObject)
            ?? skin?.displayName
            ?? Self.nameFromData(folder: folder, kind: kind)
            ?? folder.lastPathComponent
        let thumbnail = Self.thumbnailURL(
            folder: folder,
            kind: kind,
            configured: Self.string("thumbnail", in: configObject)
        )
        let enabledByDefault = (nativeObject?["enabledByDefault"] as? Bool)
            ?? (configObject?["enabledByDefault"] as? Bool)
            ?? false

        let relative = Self.relativePath(of: folder, under: root)
        return FBModDescriptor(
            id: "\(source):\(relative)",
            name: name,
            kind: kind,
            source: source,
            folderURL: folder,
            relativePath: relative,
            configuredFolder: configuredFolder,
            thumbnailURL: thumbnail,
            skin: skin,
            targetAnimatronicID: targetID,
            overrideKeys: overrideKeys,
            missingFiles: missing,
            warnings: warnings,
            enabledByDefault: enabledByDefault
        )
    }

    // MARK: State

    func isEnabled(_ id: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return state.enabled.contains(id)
    }

    func setEnabled(_ id: String, _ enabled: Bool) {
        lock.lock()
        guard let mod = mods.first(where: { $0.id == id }), mod.kind != .unsupported else {
            lock.unlock()
            return
        }
        if enabled {
            state.enabled.insert(id)
        } else {
            state.enabled.remove(id)
        }
        saveStateLocked()
        rebuildActiveLocked()
        lock.unlock()
        FBAssets.shared.clearCache()
    }

    /// Moves a mod in the priority list. Earlier mods win conflicting keys.
    func move(id: String, to index: Int) {
        lock.lock()
        guard let mod = mods.first(where: { $0.id == id }) else {
            lock.unlock()
            return
        }
        state.priority.removeAll { $0 == id }
        let clamped = max(0, min(index, state.priority.count))
        state.priority.insert(id, at: clamped)
        mods.sort { lhs, rhs in
            let left = state.priority.firstIndex(of: lhs.id) ?? Int.max
            let right = state.priority.firstIndex(of: rhs.id) ?? Int.max
            return left < right
        }
        saveStateLocked()
        rebuildActiveLocked()
        lock.unlock()
        FBAssets.shared.clearCache()
    }

    private func rebuildActiveLocked() {
        var overrides: [String: URL] = [:]
        var skins: [Int: FBSkinMetadata] = [:]
        var office: FBModDescriptor?

        for mod in mods where state.enabled.contains(mod.id) {
            for key in mod.overrideKeys {
                guard let relative = overrideRelativePath(for: key, in: mod) else { continue }
                let url = mod.folderURL.appendingPathComponent(relative)
                if overrides[key] == nil, Self.fileExists(url) {
                    overrides[key] = url
                }
            }
            if mod.kind == .skin, let target = mod.targetAnimatronicID, let skin = mod.skin {
                if skins[target] == nil { skins[target] = skin }
            }
            if mod.kind == .office, office == nil {
                office = mod
            }
        }

        overrideURLs = overrides
        activeSkins = skins
        activeOffice = office
    }

    private func overrideRelativePath(for key: String, in mod: FBModDescriptor) -> String? {
        // Descriptors store only keys; paths are recovered from the same source
        // used to build the override map. Re-reading keeps the model Equatable.
        let nativeObject = Self.object(at: mod.folderURL.appendingPathComponent("fb3-native.json", isDirectory: false))
        if let explicit = Self.explicitOverrides(nativeObject)[key] {
            return explicit
        }
        return Self.heuristicOverrides(
            folder: mod.folderURL,
            kind: mod.kind,
            targetID: mod.targetAnimatronicID
        )[key]
    }

    // MARK: Asset queries

    func overrideURL(sprite set: String, index: Int) -> URL? {
        overrideURL(for: "sprite:\(set):\(index)")
    }

    func overrideURL(room id: String) -> URL? {
        overrideURL(for: "room:\(id)")
    }

    func overrideURL(sound id: String) -> URL? {
        overrideURL(for: "sound:\(id)")
    }

    private func overrideURL(for key: String) -> URL? {
        lock.lock()
        defer { lock.unlock() }
        return overrideURLs[key]
    }

    func skin(for animatronicID: Int) -> FBSkinMetadata? {
        lock.lock()
        defer { lock.unlock() }
        return activeSkins[animatronicID]
    }

    func animatronicName(_ id: Int) -> String {
        if let skin = skin(for: id) { return skin.displayName }
        return FBAnimatronicData.all.first(where: { $0.id == id })?.name ?? "Animatronic \(id + 1)"
    }

    func animatronicMechanic(_ id: Int) -> String? {
        skin(for: id)?.mechanic ?? FBAnimatronicData.all.first(where: { $0.id == id })?.desc
    }

    var activeOfficeMod: FBModDescriptor? {
        lock.lock()
        defer { lock.unlock() }
        return activeOffice
    }

    // MARK: Persistence

    private static func readState() -> FBModState {
        let url = documentsURL.appendingPathComponent("fb3-mods.json", isDirectory: false)
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(FBModState.self, from: data) else {
            return FBModState()
        }
        return decoded
    }

    private func saveStateLocked() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: stateURL, options: .atomic)
    }

    // MARK: Config parsing

    private static func object(at url: URL) -> [String: Any]? {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        guard let cleaned = stripJSONComments(text).data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: cleaned, options: [.fragmentsAllowed]),
              let object = value as? [String: Any] else { return nil }
        return object
    }

    /// config.sfb3 uses JavaScript-style comments in the wild. Strip them
    /// without touching comment markers inside quoted strings.
    static func stripJSONComments(_ text: String) -> String {
        var output = ""
        var inString = false
        var escaped = false
        var index = text.startIndex

        while index < text.endIndex {
            let character = text[index]
            if inString {
                output.append(character)
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    inString = false
                }
                index = text.index(after: index)
                continue
            }
            if character == "\"" {
                inString = true
                output.append(character)
                index = text.index(after: index)
                continue
            }
            if character == "/" {
                let next = text.index(after: index)
                if next < text.endIndex {
                    let following = text[next]
                    if following == "*" {
                        var cursor = text.index(after: next)
                        while cursor < text.endIndex {
                            let current = text[cursor]
                            let after = text.index(after: cursor)
                            if current == "*", after < text.endIndex, text[after] == "/" {
                                index = text.index(after: after)
                                break
                            }
                            cursor = text.index(after: cursor)
                        }
                        if cursor >= text.endIndex { index = cursor }
                        continue
                    }
                    if following == "/" {
                        var cursor = next
                        while cursor < text.endIndex, text[cursor] != "\n" {
                            cursor = text.index(after: cursor)
                        }
                        index = cursor
                        continue
                    }
                }
            }
            output.append(character)
            index = text.index(after: index)
        }
        return output
    }

    private static func string(_ key: String, in object: [String: Any]?) -> String? {
        guard let object = object else { return nil }
        return object[key] as? String
    }

    private static func strings(_ key: String, in object: [String: Any]?) -> [String] {
        guard let object = object, let value = object[key] else { return [] }
        if let list = value as? [String] { return list }
        if let single = value as? String { return [single] }
        return []
    }

    // MARK: Kind detection

    private static func isKindFolder(_ name: String) -> Bool {
        switch name.lowercased() {
        case "skins", "skin", "offices", "office", "addons", "guards", "guard",
             "security guards", "security_guards", "animatronics", "characters":
            return true
        default:
            return false
        }
    }

    private static func inferKind(folder: URL, kindFolder: String?, configuredFolder: String?) -> FBModKind {
        let raw = (configuredFolder ?? kindFolder ?? "").lowercased()
        switch raw {
        case "skins", "skin": return .skin
        case "offices", "office": return .office
        case "addons", "guards", "guard", "security guards", "security_guards": return .customGuard
        case "animatronics", "characters": return .customAnimatronic
        default: break
        }

        if fileExists(folder.appendingPathComponent("properties.txt"))
            || fileExists(folder.appendingPathComponent("extras_info.txt"))
            || fileExists(folder.appendingPathComponent("portrait.png")) {
            return .customGuard
        }
        if numericPrefix(folder.lastPathComponent) != nil,
           isDirectory(folder.appendingPathComponent("sprites", isDirectory: true)) {
            return .skin
        }
        if fileExists(folder.appendingPathComponent("data.txt")) {
            return fileExists(folder.appendingPathComponent("icon.png")) ? .office : .skin
        }
        return .unsupported
    }

    private static func nameFromData(folder: URL, kind: FBModKind) -> String? {
        let file = kind == .customGuard ? "properties.txt" : "data.txt"
        return string("Name", in: object(at: folder.appendingPathComponent(file, isDirectory: false)))
    }

    private static func numericPrefix(_ name: String) -> Int? {
        var digits = ""
        for character in name {
            guard character.isNumber else { break }
            digits.append(character)
        }
        return Int(digits)
    }

    private static func thumbnailURL(folder: URL, kind: FBModKind, configured: String?) -> URL? {
        var candidates: [String] = []
        if let configured = configured, !configured.isEmpty { candidates.append(configured) }
        switch kind {
        case .skin:
            candidates += ["sprites/icon.png", "sprites/portrait.png", "icon.png"]
        case .office:
            candidates += ["icon.png", "sprites/icon.png"]
        case .customGuard:
            candidates += ["portrait.png", "icon.png"]
        case .customAnimatronic, .unsupported:
            candidates += ["icon.png", "sprites/icon.png", "portrait.png"]
        }
        for candidate in candidates {
            let url = folder.appendingPathComponent(candidate)
            if fileExists(url) { return url }
        }
        return nil
    }

    private static func warnings(for folder: URL, kind: FBModKind) -> [String] {
        var result: [String] = []
        let files = allFiles(in: folder)
        if files.contains(where: { $0.pathExtension.lowercased() == "ogg" }) {
            result.append("OGG audio is not decodable on iOS; convert it to CAF/M4A to use it.")
        }
        if files.contains(where: {
            $0.lastPathComponent.lowercased() == "data.win"
                || $0.pathExtension.lowercased() == "xdelta"
                || $0.lastPathComponent.lowercased().hasPrefix("audiogroup")
        }) {
            result.append("GameMaker data.win/xdelta patches are ignored by the native port.")
        }
        if kind == .unsupported {
            result.append("No native-compatible mod metadata was found.")
        }
        return result
    }

    // MARK: Override maps

    private static let nativeSetsByAnimatronicID: [Int: [String]] = [
        0: ["jumpFreddy", "camFreddy", "radarFreddy"],
        1: ["jumpBonnie", "camBonnie", "radarBonnie"],
        2: ["jumpChica", "camChica", "radarChica"],
        3: ["jumpFoxy", "camFoxy", "radarFoxy"],
        5: ["jumpEndo", "endoWindow"],
        7: ["jumpToyBonnie"],
        9: ["jumpMangle", "camMangle", "radarMangle", "stickyNote"],
        12: ["jumpWitheredChica"],
        13: ["jumpWitheredFoxy", "foxyHead", "foxyBody", "foxyArm"],
        14: ["jumpBB"],
        16: ["jumpMarionette", "camMarionette", "radarMarionette", "marionetteWarning"],
        19: ["jumpPhantoms", "camPhantoms", "radarPhantoms"],
        20: ["jumpSpringtrap", "camSpringtrap", "radarSpringtrap"],
        31: ["musicManHead", "musicMan"],
        33: ["jumpLefty"],
        47: ["jumpJackOBonnie", "jackHead", "jackArm"],
        60: ["jumpPigpatch"],
        61: ["jumpNeddBear"]
    ]

    private static func explicitOverrides(_ object: [String: Any]?) -> [String: String] {
        guard let replace = object?["replace"] as? [String: Any] else { return [:] }
        var result: [String: String] = [:]
        for (rawKey, rawValue) in replace {
            let paths = strings(from: rawValue)
            for (index, path) in paths.enumerated() {
                let key = overrideKey(rawKey, pathIndex: index)
                if result[key] == nil { result[key] = path }
            }
        }
        return result
    }

    private static func overrideKey(_ raw: String, pathIndex: Int) -> String {
        let pieces = raw.split(separator: ":", omittingEmptySubsequences: false)
        guard let first = pieces.first else { return "" }
        switch first {
        case "sprite":
            let set = pieces.count > 1 ? String(pieces[1]) : ""
            let explicit = pieces.count > 2 ? Int(String(pieces[2])) : nil
            return "sprite:\(set):\(explicit ?? pathIndex)"
        case "room", "sound":
            let id = pieces.count > 1 ? pieces.dropFirst().joined(separator: ":") : ""
            return "\(first):\(id)"
        default:
            let explicit = pieces.count > 1 ? Int(String(pieces[1])) : nil
            return "sprite:\(first):\(explicit ?? pathIndex)"
        }
    }

    private static func strings(from value: Any) -> [String] {
        if let single = value as? String { return [single] }
        if let list = value as? [String] { return list }
        return []
    }

    private static func heuristicOverrides(folder: URL, kind: FBModKind, targetID: Int?) -> [String: String] {
        var result: [String: String] = [:]

        if kind == .skin, let targetID = targetID, let sets = nativeSetsByAnimatronicID[targetID] {
            let spriteFolder = folder.appendingPathComponent("sprites", isDirectory: true)
            let jumpSet = sets.first { $0.hasPrefix("jump") }
            let camSet = sets.first { $0.hasPrefix("cam") && !$0.hasPrefix("camera") }
            for file in sortedContents(spriteFolder) where file.pathExtension.lowercased() == "png" {
                let name = file.lastPathComponent.lowercased()
                let relative = Self.relativePath(of: file, under: folder)
                if name == "jumpscare_body.png" || name == "jumpscare_head.png" || name == "deathscreen.png" {
                    if let jumpSet = jumpSet { result["sprite:\(jumpSet):0"] = relative }
                } else if name.hasPrefix("sprite_") {
                    if let camSet = camSet { result["sprite:\(camSet):0"] = relative }
                }
            }
        }

        if kind == .office {
            let aliases: [String: String] = [
                "sofficedark_0.png": "officeDark:0",
                "sofficeui_0.png": "officeUI:0",
                "background.png": "officeDark:0",
                "wallback.png": "wallBack:0",
                "wallfront.png": "wallFront:0",
                "wallleft.png": "wallLeft:0"
            ]
            for file in sortedContents(folder) where file.pathExtension.lowercased() == "png" {
                if let set = aliases[file.lastPathComponent.lowercased()] {
                    result["sprite:\(set)"] = relativePath(of: file, under: folder)
                }
            }
        }

        return result
    }

    // MARK: Filesystem helpers

    private static func sortedContents(_ url: URL) -> [URL] {
        let contents = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        return (contents ?? []).sorted {
            $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        var directory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &directory)
        return exists && directory.boolValue
    }

    private static func fileExists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    private static func allFiles(in url: URL) -> [URL] {
        var result: [URL] = []
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return result }
        while let object = enumerator.nextObject() {
            if let file = object as? URL, !isDirectory(file) {
                result.append(file)
            }
        }
        return result
    }

    private static func relativePath(of url: URL, under root: URL) -> String {
        let prefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        if url.path.hasPrefix(prefix) {
            return String(url.path.dropFirst(prefix.count))
        }
        return url.lastPathComponent
    }
}
