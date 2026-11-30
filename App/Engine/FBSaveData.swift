import Foundation

/// `global.Night` is numeric for story nights but a string ("Custom", "Endless")
/// for the other modes. GameMaker writes either into the same JSON field, so the
/// native model has to accept both representations.
enum FBNight: Codable, Equatable {
    case number(Int)
    case mode(String)

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let number = try? value.decode(Int.self) {
            self = .number(number)
        } else if let text = try? value.decode(String.self) {
            self = .mode(text)
        } else {
            self = .number(1)
        }
    }

    func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .number(let number): try value.encode(number)
        case .mode(let text): try value.encode(text)
        }
    }

    var sortValue: Int {
        switch self {
        case .number(let number): return number
        case .mode: return 0
        }
    }
}

/// Shape of `savedata_v2-0-0.wario` (create_save / save_endless_data in
/// SaveData.gml). Field names map to the GameMaker `_underscored` keys.
struct FBRunSave: Codable {
    var night: FBNight = .number(1)
    var startRoom: Int = 0
    var difficulty: Int = 1
    var guardID: Int = 0
    var salvages: [Int] = []
    var masks: [Bool] = []
    var scraps: [Bool] = []
    var minigames: [Bool] = []
    var paycheck: Double = 0
    var paycheckTotal: Double = 0
    var canContinue: Bool = false
    var upgrades: [Int] = []
    var deaths: [Int] = []
    var route: Int = 0
    var runTime: Double = 0
    var shuffleMode: Bool = false
    var shuffleData: [String: [Int]] = [:]
    var seed: Int = 0

    enum CodingKeys: String, CodingKey {
        case night = "_Night"
        case startRoom = "_StartRoom"
        case difficulty = "_Difficulty"
        case guardID = "_Guard"
        case salvages = "_Salvages"
        case masks = "_Masks"
        case scraps = "_Scraps"
        case minigames = "_Minigames"
        case paycheck = "_Paycheck"
        case paycheckTotal = "_PaycheckTotal"
        case canContinue = "_CanContinue"
        case upgrades = "_Upgrades"
        case deaths = "_Deaths"
        case route = "_Route"
        case runTime = "_RunTime"
        case shuffleMode = "_ShuffleMode"
        case shuffleData = "_ShuffleData"
        case seed = "_Seed"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        night = (try? c.decode(FBNight.self, forKey: .night)) ?? .number(1)
        startRoom = (try? c.decode(Int.self, forKey: .startRoom)) ?? 0
        difficulty = (try? c.decode(Int.self, forKey: .difficulty)) ?? 1
        guardID = (try? c.decode(Int.self, forKey: .guardID)) ?? 0
        salvages = (try? c.decode([Int].self, forKey: .salvages)) ?? []
        masks = (try? c.decode([Bool].self, forKey: .masks)) ?? []
        scraps = (try? c.decode([Bool].self, forKey: .scraps)) ?? []
        minigames = (try? c.decode([Bool].self, forKey: .minigames)) ?? []
        paycheck = (try? c.decode(Double.self, forKey: .paycheck)) ?? 0
        paycheckTotal = (try? c.decode(Double.self, forKey: .paycheckTotal)) ?? 0
        canContinue = (try? c.decode(Bool.self, forKey: .canContinue)) ?? false
        upgrades = (try? c.decode([Int].self, forKey: .upgrades)) ?? []
        deaths = (try? c.decode([Int].self, forKey: .deaths)) ?? []
        route = (try? c.decode(Int.self, forKey: .route)) ?? 0
        runTime = (try? c.decode(Double.self, forKey: .runTime)) ?? 0
        shuffleMode = (try? c.decode(Bool.self, forKey: .shuffleMode)) ?? false
        shuffleData = (try? c.decode([String: [Int]].self, forKey: .shuffleData)) ?? [:]
        seed = (try? c.decode(Int.self, forKey: .seed)) ?? 0
    }
}

/// Nested struct written under `_ExtrasNotifs` by save_permanent_data.
struct FBExtrasNotifs: Codable {
    var animatronics: [Bool] = []
    var conceptArt: [Bool] = []
    var trophies: [Bool] = []

    enum CodingKeys: String, CodingKey {
        case animatronics = "AnimatronicsNotifs"
        case conceptArt = "ConceptArtNotifs"
        case trophies = "TrophyNotifs"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        animatronics = (try? c.decode([Bool].self, forKey: .animatronics)) ?? []
        conceptArt = (try? c.decode([Bool].self, forKey: .conceptArt)) ?? []
        trophies = (try? c.decode([Bool].self, forKey: .trophies)) ?? []
    }
}

/// Shape of `records_v2-0-0.wario` (save_permanent_data in SaveData.gml).
/// `global.Settings` lives at index 0 of `settings` here; the remap keys that
/// Native input consumes are the same array GameMaker reads via input_check().
struct FBRecordsSave: Codable {
    var unlockedAnimatronics: [Bool] = []
    var unlockedTrophies: [Bool] = []
    var unlockedMinigames: [Bool] = []
    var deathRecord: [Int] = []
    var clearedChallenges: [Bool] = []
    var playtime: Double = 0
    var unlockFlags: [Int] = []
    var clearedEndings: [[Int]] = []
    var salvageRecord: [Int] = []
    var upgradeRecord: [Int] = []
    var tokensPerMinigame: [Int] = []
    var runSpeedBest: Double = 999999
    var runEarningsBest: Double = 0
    var hiScoresOverall: [Int] = []
    var gameFirstOpened: String = ""
    var tipNum: Int = 0
    var bossHiScores: [[Int]] = []
    var extrasNotifs = FBExtrasNotifs()
    var skins: [Int] = []
    var skinOffice: Int = -1
    var randomizeSkins: Bool = false
    var randomizeOffice: Bool = false
    var shuffleSettings: [Bool] = []
    var endlessStickers: [Int] = []
    var endlessGuardStickers: [Int] = []
    var unlockedGuards: [Bool] = []
    var endlessRoundsBeaten: Int = 0
    var shuffleCallsHeard: [Int] = []
    var runsAttempted: [[Int]] = []
    var runsWon: [[Int]] = []
    /// global.Settings: [0] keys, [1] window, [2] audio, [3] toggles.
    var settings: [[Int]] = []
    var funValue: [Int] = []
    var freshSave: Bool = true

    enum CodingKeys: String, CodingKey {
        case unlockedAnimatronics = "_UnlockedAnimatronics"
        case unlockedTrophies = "_UnlockedTrophies"
        case unlockedMinigames = "_UnlockedMinigames"
        case deathRecord = "_DeathRecord"
        case clearedChallenges = "_ClearedChallenges"
        case playtime = "_Playtime"
        case unlockFlags = "_UnlockFlags"
        case clearedEndings = "_ClearedEndings"
        case salvageRecord = "_SalvageRecord"
        case upgradeRecord = "_UpgradeRecord"
        case tokensPerMinigame = "_TokensPerMinigame"
        case runSpeedBest = "_RunSpeedBest"
        case runEarningsBest = "_RunEarningsBest"
        case hiScoresOverall = "_HiScoresOverall"
        case gameFirstOpened = "_GameFirstOpened"
        case tipNum = "_TipNum"
        case bossHiScores = "_BossHiScores"
        case extrasNotifs = "_ExtrasNotifs"
        case skins = "_Skins"
        case skinOffice = "_SkinOffice"
        case randomizeSkins = "_RandomizeSkins"
        case randomizeOffice = "_RandomizeOffice"
        case shuffleSettings = "_ShuffleSettings"
        case endlessStickers = "_EndlessStickers"
        case endlessGuardStickers = "_EndlessGuardStickers"
        case unlockedGuards = "_UnlockedGuards"
        case endlessRoundsBeaten = "_EndlessRoundsBeaten"
        case shuffleCallsHeard = "_ShuffleCallsHeard"
        case runsAttempted = "_RunsAttempted"
        case runsWon = "_RunsWon"
        case settings = "_Settings"
        case funValue = "_FunValue"
        case freshSave = "_FreshSave"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        unlockedAnimatronics = (try? c.decode([Bool].self, forKey: .unlockedAnimatronics)) ?? []
        unlockedTrophies = (try? c.decode([Bool].self, forKey: .unlockedTrophies)) ?? []
        unlockedMinigames = (try? c.decode([Bool].self, forKey: .unlockedMinigames)) ?? []
        deathRecord = (try? c.decode([Int].self, forKey: .deathRecord)) ?? []
        clearedChallenges = (try? c.decode([Bool].self, forKey: .clearedChallenges)) ?? []
        playtime = (try? c.decode(Double.self, forKey: .playtime)) ?? 0
        unlockFlags = (try? c.decode([Int].self, forKey: .unlockFlags)) ?? []
        clearedEndings = (try? c.decode([[Int]].self, forKey: .clearedEndings)) ?? []
        salvageRecord = (try? c.decode([Int].self, forKey: .salvageRecord)) ?? []
        upgradeRecord = (try? c.decode([Int].self, forKey: .upgradeRecord)) ?? []
        tokensPerMinigame = (try? c.decode([Int].self, forKey: .tokensPerMinigame)) ?? []
        runSpeedBest = (try? c.decode(Double.self, forKey: .runSpeedBest)) ?? 999999
        runEarningsBest = (try? c.decode(Double.self, forKey: .runEarningsBest)) ?? 0
        hiScoresOverall = (try? c.decode([Int].self, forKey: .hiScoresOverall)) ?? []
        gameFirstOpened = (try? c.decode(String.self, forKey: .gameFirstOpened)) ?? ""
        tipNum = (try? c.decode(Int.self, forKey: .tipNum)) ?? 0
        bossHiScores = (try? c.decode([[Int]].self, forKey: .bossHiScores)) ?? []
        extrasNotifs = (try? c.decode(FBExtrasNotifs.self, forKey: .extrasNotifs)) ?? FBExtrasNotifs()
        skins = (try? c.decode([Int].self, forKey: .skins)) ?? []
        skinOffice = (try? c.decode(Int.self, forKey: .skinOffice)) ?? -1
        randomizeSkins = (try? c.decode(Bool.self, forKey: .randomizeSkins)) ?? false
        randomizeOffice = (try? c.decode(Bool.self, forKey: .randomizeOffice)) ?? false
        shuffleSettings = (try? c.decode([Bool].self, forKey: .shuffleSettings)) ?? []
        endlessStickers = (try? c.decode([Int].self, forKey: .endlessStickers)) ?? []
        endlessGuardStickers = (try? c.decode([Int].self, forKey: .endlessGuardStickers)) ?? []
        unlockedGuards = (try? c.decode([Bool].self, forKey: .unlockedGuards)) ?? []
        endlessRoundsBeaten = (try? c.decode(Int.self, forKey: .endlessRoundsBeaten)) ?? 0
        shuffleCallsHeard = (try? c.decode([Int].self, forKey: .shuffleCallsHeard)) ?? []
        runsAttempted = (try? c.decode([[Int]].self, forKey: .runsAttempted)) ?? []
        runsWon = (try? c.decode([[Int]].self, forKey: .runsWon)) ?? []
        settings = (try? c.decode([[Int]].self, forKey: .settings)) ?? []
        funValue = (try? c.decode([Int].self, forKey: .funValue)) ?? []
        freshSave = (try? c.decode(Bool.self, forKey: .freshSave)) ?? true
    }
}

/// Reads/writes the GameMaker save files from the app's Documents directory.
/// Keep the exact file names so a save can be moved from a PC build.
enum FBSaveStore {
    static let version = "_v2-0-0"

    static func fileURL(name: String) -> URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent(name)
    }

    static func loadRun() -> FBRunSave? {
        guard let url = fileURL(name: "savedata\(version).wario"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(FBRunSave.self, from: data)
    }

    static func loadRecords() -> FBRecordsSave? {
        guard let url = fileURL(name: "records\(version).wario"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(FBRecordsSave.self, from: data)
    }

    @discardableResult
    static func save(run: FBRunSave) -> Bool {
        guard let url = fileURL(name: "savedata\(version).wario"),
              let data = try? JSONEncoder().encode(run) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }

    @discardableResult
    static func save(records: FBRecordsSave) -> Bool {
        guard let url = fileURL(name: "records\(version).wario"),
              let data = try? JSONEncoder().encode(records) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }
}
