import Foundation

/// 独立版本化存档键。与推箱子、国际象棋及其他游戏零耦合。
public enum BreakoutStorageKey {
    public static let schemaVersion = 2
    public static let compatibleSchemaVersions: Set<Int> = [1, 2]
    public static let run = "classicgames.breakout.v1.run"
    public static let records = "classicgames.breakout.v1.records"
    /// Demo 外壳旧档：只读隔离为「历史纪录（旧版）」，不得迁入或覆盖新版最高分。
    public static let legacyBest = "classicgames.best.breakout"
}

public struct BreakoutRecords: Equatable, Codable, Sendable {
    public var schemaVersion: Int
    /// 分关最高分（该关增量的历史最好成绩）。
    public var levelBests: [Int: Int]
    /// 行程最高分。
    public var tripBest: Int?
    /// 已解锁到的最高关序号（含）。第 1 关默认解锁；通关第 N 关解锁第 N+1 关。
    public var unlockedThrough: Int
    /// 是否已经看过或跳过首次提示。
    public var hasSeenFirstHint: Bool

    public init(
        schemaVersion: Int = BreakoutStorageKey.schemaVersion,
        levelBests: [Int: Int] = [:],
        tripBest: Int? = nil,
        unlockedThrough: Int = 1,
        hasSeenFirstHint: Bool = false
    ) {
        self.schemaVersion = schemaVersion
        self.levelBests = levelBests
        self.tripBest = tripBest
        self.unlockedThrough = max(1, unlockedThrough)
        self.hasSeenFirstHint = hasSeenFirstHint
    }

    public func isUnlocked(_ levelIndex: Int) -> Bool {
        levelIndex >= 1
            && levelIndex <= unlockedThrough
            && levelIndex <= BreakoutCatalog.deliveredLevelCount
    }

    public func levelBest(_ levelIndex: Int) -> Int? {
        levelBests[levelIndex]
    }
}

/// 进行中行程快照。
public struct BreakoutRunSnapshot: Equatable, Codable, Sendable {
    public var schemaVersion: Int
    public var world: BreakoutWorld
    public var phase: BreakoutPhase
    public var lives: Int
    public var tripScore: Int
    public var levelScore: Int
    /// 进入当前关时的行程累计分，供重开本关回退。
    public var tripScoreAtLevelEntry: Int
    /// 本条行程出发关卡。
    public var startLevel: Int
    public var bricksAtLevelEntry: [BreakoutBrick]

    public init(
        schemaVersion: Int = BreakoutStorageKey.schemaVersion,
        world: BreakoutWorld,
        phase: BreakoutPhase,
        lives: Int,
        tripScore: Int,
        levelScore: Int,
        tripScoreAtLevelEntry: Int,
        startLevel: Int,
        bricksAtLevelEntry: [BreakoutBrick]
    ) {
        self.schemaVersion = schemaVersion
        self.world = world
        self.phase = phase
        self.lives = lives
        self.tripScore = tripScore
        self.levelScore = levelScore
        self.tripScoreAtLevelEntry = tripScoreAtLevelEntry
        self.startLevel = startLevel
        self.bricksAtLevelEntry = bricksAtLevelEntry
    }
}

public struct BreakoutHomeSummary: Equatable, Sendable {
    public var inProgress: Bool
    public var levelIndex: Int?
    public var tripScore: Int?
    public var tripBest: Int?
    /// Demo 旧档最高分，只作次级「历史纪录（旧版）」展示，不参与新版比较。
    public var legacyBest: Int?
}

public protocol BreakoutPersistenceStore: AnyObject {
    func data(forKey key: String) -> Data?
    func setData(_ data: Data?, forKey key: String)
    func integerObject(forKey key: String) -> Int?
}

public final class MemoryBreakoutStore: BreakoutPersistenceStore {
    private var blobs: [String: Data] = [:]
    private var ints: [String: Int] = [:]

    public init(legacyBest: Int? = nil) {
        if let legacyBest {
            ints[BreakoutStorageKey.legacyBest] = legacyBest
        }
    }

    public func data(forKey key: String) -> Data? { blobs[key] }
    public func setData(_ data: Data?, forKey key: String) {
        if let data { blobs[key] = data } else { blobs.removeValue(forKey: key) }
    }
    public func integerObject(forKey key: String) -> Int? { ints[key] }
    public func setLegacyBest(_ value: Int?) { ints[BreakoutStorageKey.legacyBest] = value }
}

/// 可命名空间隔离的 UserDefaults 存档，测试用独立 suite，避免碰到真实用户档。
public final class UserDefaultsBreakoutStore: BreakoutPersistenceStore {
    private let defaults: UserDefaults
    private let namespace: String

    public init(defaults: UserDefaults = .standard, namespace: String = "") {
        self.defaults = defaults
        self.namespace = namespace
    }

    public convenience init(isolatedSuite: String) {
        self.init(defaults: UserDefaults(suiteName: isolatedSuite) ?? .standard, namespace: "")
    }

    private func qualified(_ key: String) -> String {
        namespace.isEmpty ? key : namespace + "." + key
    }

    public func data(forKey key: String) -> Data? {
        defaults.data(forKey: qualified(key))
    }

    public func setData(_ data: Data?, forKey key: String) {
        if let data {
            defaults.set(data, forKey: qualified(key))
        } else {
            defaults.removeObject(forKey: qualified(key))
        }
    }

    public func integerObject(forKey key: String) -> Int? {
        let k = qualified(key)
        guard defaults.object(forKey: k) != nil else { return nil }
        return defaults.integer(forKey: k)
    }
}

public struct BreakoutPersistence {
    public let store: BreakoutPersistenceStore
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(store: BreakoutPersistenceStore) {
        self.store = store
    }

    public func loadRecords() -> BreakoutRecords {
        guard let data = store.data(forKey: BreakoutStorageKey.records) else {
            return BreakoutRecords()
        }
        if let records = try? decoder.decode(BreakoutRecords.self, from: data),
           BreakoutStorageKey.compatibleSchemaVersions.contains(records.schemaVersion) {
            return migrateRecords(records)
        }
        // 纪录损坏时不闪退、不覆盖，返回空纪录让上层保留「无法恢复」语义之外的安全默认。
        return BreakoutRecords()
    }

    /// 已通关第 2 关的玩家直接解锁第 3 关；竖切通关时一般已经写成 3。
    private func migrateRecords(_ records: BreakoutRecords) -> BreakoutRecords {
        var next = records
        if next.levelBests[2] != nil {
            next.unlockedThrough = max(next.unlockedThrough, 3)
        }
        return next
    }

    public func saveRecords(_ records: BreakoutRecords) throws {
        var copy = records
        copy.schemaVersion = BreakoutStorageKey.schemaVersion
        let data = try encoder.encode(copy)
        store.setData(data, forKey: BreakoutStorageKey.records)
    }

    public func loadRun() -> BreakoutLoadResult {
        guard store.data(forKey: BreakoutStorageKey.run) != nil else { return .none }
        if snapshot() != nil { return .restored }
        return .corrupted
    }

    public func snapshot() -> BreakoutRunSnapshot? {
        guard let data = store.data(forKey: BreakoutStorageKey.run) else { return nil }
        guard let snap = try? decoder.decode(BreakoutRunSnapshot.self, from: data),
              BreakoutStorageKey.compatibleSchemaVersions.contains(snap.schemaVersion),
              snap.lives >= 0,
              snap.world.levelIndex >= 1 else {
            return nil
        }
        return snap
    }

    public func saveRun(_ snapshot: BreakoutRunSnapshot) throws {
        var copy = snapshot
        copy.schemaVersion = BreakoutStorageKey.schemaVersion
        let data = try encoder.encode(copy)
        store.setData(data, forKey: BreakoutStorageKey.run)
    }

    public func clearRun() {
        store.setData(nil, forKey: BreakoutStorageKey.run)
    }

    /// 丢弃损坏的进行中档，不碰已验证纪录，也不写 Demo 旧键。
    public func discardCorruptedRun() {
        store.setData(nil, forKey: BreakoutStorageKey.run)
    }

    public func legacyBest() -> Int? {
        store.integerObject(forKey: BreakoutStorageKey.legacyBest)
    }

    public func homeSummary() -> BreakoutHomeSummary {
        let records = loadRecords()
        if let snap = snapshot() {
            return BreakoutHomeSummary(
                inProgress: true,
                levelIndex: snap.world.levelIndex,
                tripScore: snap.tripScore,
                tripBest: records.tripBest,
                legacyBest: legacyBest()
            )
        }
        return BreakoutHomeSummary(
            inProgress: false,
            levelIndex: nil,
            tripScore: nil,
            tripBest: records.tripBest,
            legacyBest: legacyBest()
        )
    }
}
