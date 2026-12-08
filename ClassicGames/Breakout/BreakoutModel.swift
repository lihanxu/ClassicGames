import AVFoundation
import Foundation
import Observation
import SwiftUI

/// 首页进入打砖块时的意图。只用启动参数或这份一次性标记，正式界面不留测试入口。
enum BreakoutLaunchIntent {
    enum Route: Equatable {
        case play
        case levelSelect
    }

    static var route: Route = .play
    static var startFresh: Bool = false

    @discardableResult
    static func consumeRoute() -> Route {
        let value = route
        route = .play
        return value
    }

    static func consumeStartFresh() -> Bool {
        let value = startFresh
        startFresh = false
        return value
    }
}

/// 界面层对规则会话的包装，负责计时、首次提示和导航意图。
@MainActor
@Observable
final class BreakoutPlayModel {
    private let playSession: BreakoutSession
    var session: BreakoutSession {
        _ = frameNonce
        return playSession
    }
    var showsLevelSelect: Bool
    var showsHint: Bool = false
    var showsRestartConfirm: Bool = false
    var showsAbandonConfirm: Bool = false
    var showsCorrupted: Bool = false
    private let audio = BreakoutAudio()
    private var lastTick: Date?
    /// 会话是引用类型，内部突变不会自动通知界面；操作和逐帧后拨一下才会刷新。
    private var frameNonce: UInt64 = 0

    let store: BreakoutPersistenceStore

    init(store: BreakoutPersistenceStore? = nil) {
        let env = ProcessInfo.processInfo.environment
        let ns = env["CLASSICGAMES_BREAKOUT_NS"] ?? ""
        let resolved: BreakoutPersistenceStore
        if let store {
            resolved = store
        } else if ns.isEmpty {
            resolved = UserDefaultsBreakoutStore()
        } else {
            resolved = UserDefaultsBreakoutStore(namespace: ns)
        }
        self.store = resolved
        let session = BreakoutSession(store: resolved, autoResume: true)
        self.playSession = session
        let route = BreakoutLaunchIntent.consumeRoute()
        let startFresh = BreakoutLaunchIntent.consumeStartFresh()
        if env["CLASSICGAMES_BREAKOUT_FRESH"] == "1" {
            session.clearRun()
        }
        let corrupted = session.lastLoadResult == .corrupted
        var levelSelect = false
        if startFresh, session.persistence.snapshot() != nil {
            // 首页已经确认过放弃未完成档。
            _ = session.startRun(from: 1, replacingInProgress: true)
            levelSelect = route == .levelSelect
        } else if route == .levelSelect {
            levelSelect = true
        } else if session.lastLoadResult == .none || session.lastLoadResult == .corrupted {
            if !corrupted && session.persistence.snapshot() == nil {
                _ = session.startRun(from: 1, replacingInProgress: true)
            }
            levelSelect = route == .levelSelect
        }
        self.showsCorrupted = corrupted
        self.showsLevelSelect = levelSelect
        self.pendingLevel = nil
        if env["CLASSICGAMES_BREAKOUT_SKIP_HINT"] == "1" {
            session.markHintSeenForUI()
            self.showsHint = false
        } else {
            self.showsHint = !session.records.hasSeenFirstHint && !levelSelect && !corrupted
        }
        applyLaunchHooks(env)
        BreakoutAcceptanceSeed.applyToSessionIfNeeded(session)
        if !(env["CLASSICGAMES_BREAKOUT_NS"] ?? "").isEmpty {
            switch env["CLASSICGAMES_BREAKOUT_SCENARIO"] {
            case "corrupted":
                showsCorrupted = true
                showsHint = false
                showsLevelSelect = false
            case "hint":
                showsHint = true
                showsCorrupted = false
                showsLevelSelect = false
            case "midgame_restart":
                showsRestartConfirm = true
            default:
                break
            }
        }
    }

    var phase: BreakoutPhase { session.phase }
    var world: BreakoutWorld { session.world }
    var inputLocked: Bool { session.inputLocked || showsHint || showsRestartConfirm || showsAbandonConfirm || showsCorrupted || showsLevelSelect }

    private func noteSessionChanged() {
        frameNonce &+= 1
    }

    func tick(now: Date = Date()) {
        if ProcessInfo.processInfo.environment["CLASSICGAMES_BREAKOUT_FREEZE"] == "1" {
            return
        }
        let dt: Double
        if let lastTick {
            dt = min(now.timeIntervalSince(lastTick), 1.0 / 20)
        } else {
            dt = 1.0 / 60
        }
        lastTick = now
        guard !showsLevelSelect, !showsHint, !showsRestartConfirm, !showsAbandonConfirm, !showsCorrupted else { return }
        switch session.phase {
        case .inFlight, .resuming, .readyToServe:
            _ = session.step(dt: dt)
            audio.play(session.takeSFXCues())
            noteSessionChanged()
        default:
            break
        }
    }

    func pause() {
        session.pause()
        noteSessionChanged()
    }

    func pauseForBackground() {
        pause()
    }

    func movePaddle(toX x: Double) {
        session.movePaddle(toX: x)
        noteSessionChanged()
    }

    func serve() {
        session.serve()
        audio.play(session.takeSFXCues())
        noteSessionChanged()
    }

    func enterAudio() {
        audio.enter()
    }

    func leaveAudio() {
        audio.leave()
    }

    func resumeFromPause() {
        session.resumeFromPause()
        noteSessionChanged()
    }

    func requestRestart() {
        let atStart = session.levelScore == 0 && session.lives == 3 && session.world.awaitingServe
        if atStart {
            session.restartLevel()
            noteSessionChanged()
        } else {
            showsRestartConfirm = true
        }
    }

    func confirmRestart() {
        session.restartLevel()
        showsRestartConfirm = false
        noteSessionChanged()
    }

    func markHintSeen() {
        var records = session.records
        if !records.hasSeenFirstHint {
            // 直接经持久化写入，避免改 session 的 private(set)
            records.hasSeenFirstHint = true
            try? session.persistence.saveRecords(records)
        }
        showsHint = false
        // 重新载入纪录，使后续界面读到已看过。
        reloadRecordsOnly()
        noteSessionChanged()
    }

    func openLevel(_ index: Int, replacing: Bool = false) {
        guard session.records.isUnlocked(index) else { return }
        if session.persistence.snapshot() != nil && session.world.levelIndex != index && !replacing {
            showsAbandonConfirm = true
            pendingLevel = index
            return
        }
        _ = session.startRun(from: index, replacingInProgress: replacing || session.world.levelIndex == index && session.phase.isTerminal)
        showsLevelSelect = false
        showsAbandonConfirm = false
        pendingLevel = nil
        noteSessionChanged()
    }

    func continueInProgress() {
        showsLevelSelect = false
        if session.lastLoadResult != .restored {
            _ = session.resumeSavedRunIfAny()
        }
        if case .paused = session.phase {
            session.resumeFromPause()
        }
        noteSessionChanged()
    }

    func retryAfterFailure() {
        session.retryAfterFailure()
        noteSessionChanged()
    }

    func advanceToNextLevel() {
        _ = session.advanceToNextLevel()
        noteSessionChanged()
    }

    func showLevelSelect() {
        session.leaveRunSaved()
        showsLevelSelect = true
        showsRestartConfirm = false
        noteSessionChanged()
    }

    func leaveToHome(router: AppRouter) {
        session.leaveRunSaved()
        router.pop()
    }

    func startNewAfterCorruption() {
        showsCorrupted = false
        showsLevelSelect = true
    }

    private var pendingLevel: Int? = nil

    func confirmAbandon() {
        let level = pendingLevel ?? 1
        _ = session.startRun(from: level, replacingInProgress: true)
        showsAbandonConfirm = false
        showsLevelSelect = false
        pendingLevel = nil
        noteSessionChanged()
    }

    private func reloadRecordsOnly() {
        // records 是 private(set)。保存后再从同一 store 新建 session 会打乱对局；
        // 这里只把提示标记写进当前会话的 records 镜像。
        session.markHintSeenForUI()
    }

    private func applyLaunchHooks(_ env: [String: String]) {
        if let raw = env["CLASSICGAMES_BREAKOUT_LEVEL"], let level = Int(raw) {
            session.recordsUnlockedForTests(through: max(level, session.records.unlockedThrough))
            try? session.persistence.saveRecords(session.records)
            _ = session.startRun(from: level, replacingInProgress: true)
        }
        if let raw = env["CLASSICGAMES_BREAKOUT_LIVES"], let lives = Int(raw) {
            session.debugSetLives(lives)
        }
    }
}

extension GameID {
    /// 打砖块的登记标识。
    static let breakout = GameID(rawValue: "breakout")
}

/// 仅在隔离命名空间下种验收档。没有命名空间时直接返回，避免碰到真实用户存档。
enum BreakoutAcceptanceSeed {
    static func applyIfNeeded() {
        let env = ProcessInfo.processInfo.environment
        guard let ns = env["CLASSICGAMES_BREAKOUT_NS"], !ns.isEmpty else { return }
        guard let scenario = env["CLASSICGAMES_BREAKOUT_SCENARIO"], !scenario.isEmpty else { return }
        if env["CLASSICGAMES_BREAKOUT_OPEN"] == "levels" {
            BreakoutLaunchIntent.route = .levelSelect
        } else if env["CLASSICGAMES_BREAKOUT_OPEN"] == "play" {
            BreakoutLaunchIntent.route = .play
        }
        let store = UserDefaultsBreakoutStore(namespace: ns)
        let persistence = BreakoutPersistence(store: store)
        persistence.clearRun()
        switch scenario {
        case "idle":
            try? persistence.saveRecords(BreakoutRecords(hasSeenFirstHint: true))
        case "highscore":
            try? persistence.saveRecords(highScoreRecords())
        case "corrupted":
            try? persistence.saveRecords(BreakoutRecords(tripBest: 2000, unlockedThrough: 2, hasSeenFirstHint: true))
            store.setData(Data("corrupted-breakout-run".utf8), forKey: BreakoutStorageKey.run)
        default:
            if let prepared = prepare(scenario) {
                try? persistence.saveRecords(prepared.records)
                try? persistence.saveRun(prepared.snapshot)
            }
        }
    }

    static func applyToSessionIfNeeded(_ session: BreakoutSession) {
        let env = ProcessInfo.processInfo.environment
        guard let ns = env["CLASSICGAMES_BREAKOUT_NS"], !ns.isEmpty else { return }
        guard let scenario = env["CLASSICGAMES_BREAKOUT_SCENARIO"], !scenario.isEmpty else { return }
        if let prepared = prepare(scenario) {
            session.debugApplySnapshot(prepared.snapshot)
        }
        switch scenario {
        case "l1_clear":
            session.debugSetRecordFlags(level: true, trip: false)
        case "all_complete":
            session.debugSetRecordFlags(level: true, trip: true)
        default:
            break
        }
    }

    private static func highScoreRecords() -> BreakoutRecords {
        let bests = Dictionary(uniqueKeysWithValues: (1...12).map { ($0, BreakoutLevels.perfectScore(levelIndex: $0)) })
        return BreakoutRecords(
            levelBests: bests,
            tripBest: 32100,
            unlockedThrough: 12,
            hasSeenFirstHint: true
        )
    }

    private static func midgameRecords() -> BreakoutRecords {
        BreakoutRecords(
            levelBests: [1: 2000],
            tripBest: nil,
            unlockedThrough: 2,
            hasSeenFirstHint: true
        )
    }

    private static func prepare(_ scenario: String) -> (records: BreakoutRecords, snapshot: BreakoutRunSnapshot)? {
        switch scenario {
        case "midgame", "midgame_tray":
            return (midgameRecords(), midgameSnapshot(tray: scenario == "midgame_tray"))
        case "midgame_paused":
            var snap = midgameSnapshot(tray: false)
            snap.phase = .paused(wasInFlight: true)
            return (midgameRecords(), snap)
        case "midgame_countdown":
            var snap = midgameSnapshot(tray: false)
            snap.phase = .resuming(secondsLeft: 3)
            return (midgameRecords(), snap)
        case "midgame_restart":
            var snap = midgameSnapshot(tray: false)
            snap.phase = .paused(wasInFlight: true)
            return (midgameRecords(), snap)
        case "fail":
            var snap = midgameSnapshot(tray: false)
            snap.phase = .runFailed
            snap.lives = 0
            return (midgameRecords(), snap)
        case "l1_ready":
            return (BreakoutRecords(unlockedThrough: 1, hasSeenFirstHint: true), freshSnapshot(level: 1, lives: 3, levelScore: 0, tripScore: 0))
        case "l1_clear":
            var snap = freshSnapshot(level: 1, lives: 3, levelScore: 2000, tripScore: 2000)
            snap.world.bricks = snap.world.bricks.map { brick in
                var next = brick
                if next.kind.isBreakable { next.hitsRemaining = 0 }
                return next
            }
            snap.phase = .levelCleared
            let records = BreakoutRecords(levelBests: [1: 2000], tripBest: nil, unlockedThrough: 2, hasSeenFirstHint: true)
            return (records, snap)
        case "all_complete":
            var snap = freshSnapshot(level: 12, lives: 2, levelScore: 3400, tripScore: 32100, tripAtEntry: 28700, startLevel: 1)
            snap.world.bricks = snap.world.bricks.map { brick in
                var next = brick
                if next.kind.isBreakable { next.hitsRemaining = 0 }
                return next
            }
            snap.phase = .allComplete
            return (highScoreRecords(), snap)
        case "hint":
            return (BreakoutRecords(hasSeenFirstHint: false), freshSnapshot(level: 1, lives: 3, levelScore: 0, tripScore: 0))
        case "l2_ready":
            return (BreakoutRecords(unlockedThrough: 2, hasSeenFirstHint: true), freshSnapshot(level: 2, lives: 3, levelScore: 0, tripScore: 0, startLevel: 2))
        default:
            return nil
        }
    }

    private static func freshSnapshot(
        level: Int,
        lives: Int,
        levelScore: Int,
        tripScore: Int,
        tripAtEntry: Int? = nil,
        startLevel: Int? = nil
    ) -> BreakoutRunSnapshot {
        let world = BreakoutWorld.fresh(levelIndex: level)
        return BreakoutRunSnapshot(
            world: world,
            phase: .readyToServe,
            lives: lives,
            tripScore: tripScore,
            levelScore: levelScore,
            tripScoreAtLevelEntry: tripAtEntry ?? (levelScore == 0 ? tripScore : tripScore - levelScore),
            startLevel: startLevel ?? level,
            bricksAtLevelEntry: world.bricks
        )
    }

    /// 与科幻 v0.2 稿面 06 / 18 对齐的第 2 关中局：1070 分、2 命、延展、三球、穿透 5、徐行 3 秒；C 砖仍在。
    private static func midgameSnapshot(tray: Bool) -> BreakoutRunSnapshot {
        let field = BreakoutField()
        var world = BreakoutWorld.fresh(levelIndex: 2, field: field)
        let entryBricks = world.bricks
        let cleared: Set<Int> = [1, 8, 10, 14, 16, 18, 23, 24, 25, 27, 29, 30, 31, 32, 33, 34, 35, 36, 37]
        let damaged: Set<Int> = [2]
        world.bricks = world.bricks.map { brick in
            var next = brick
            if damaged.contains(brick.id) {
                next.hitsRemaining = 1
            } else if cleared.contains(brick.id), brick.kind.isBreakable {
                next.hitsRemaining = 0
            }
            return next
        }
        world.paddle.x = field.clampPaddleX(field.innerMaxX, width: BreakoutCatalog.expandedPaddleWidth)
        world.paddle.width = BreakoutCatalog.expandedPaddleWidth
        world.balls = [
            BreakoutBall(x: 110, y: 214, vx: 40, vy: 80, radius: field.ballRadius, spawnIndex: 0, motion: .flying),
            BreakoutBall(x: 188, y: 264, vx: -30, vy: 90, radius: field.ballRadius, spawnIndex: 1, motion: .flying),
            BreakoutBall(x: 266, y: 180, vx: 20, vy: 70, radius: field.ballRadius, spawnIndex: 2, motion: .flying)
        ]
        world.nextSpawnIndex = 3
        world.pierceRemaining = 5
        world.slowRemaining = 3
        world.stickyCharges = 0
        world.hasFloor = tray
        world.brokenThisLife = 19
        world.token = tray ? nil : BreakoutToken(kind: .floor, x: 300.5, y: 226)
        return BreakoutRunSnapshot(
            world: world,
            phase: .inFlight,
            lives: 2,
            tripScore: 1070,
            levelScore: 1070,
            tripScoreAtLevelEntry: 0,
            startLevel: 2,
            bricksAtLevelEntry: entryBricks
        )
    }
}

/// 打砖块局内短音效。跟随现有静音：媒体音量为 0，或侧面响铃开关（ambient 会话交给系统）。
/// 无独立配乐。关掉后不再发声，视觉反馈仍在。
@MainActor
final class BreakoutAudio {
    private var inGame = false
    private var players: [AVAudioPlayer] = []
    private var cache: [BreakoutSFXKind: Data] = [:]

    func enter() {
        inGame = true
        preload()
    }

    func leave() {
        inGame = false
        players.removeAll()
    }

    func play(_ cues: [BreakoutSFXKind]) {
        guard inGame, !cues.isEmpty, !Self.hearingIsSilent else { return }
        do {
            try activateSession()
        } catch {
            return
        }
        players.removeAll { !$0.isPlaying }
        for cue in cues {
            playOne(cue)
        }
    }

    private func playOne(_ cue: BreakoutSFXKind) {
        guard let data = data(for: cue) else { return }
        guard let player = try? AVAudioPlayer(data: data) else { return }
        player.prepareToPlay()
        guard player.play() else { return }
        players.append(player)
    }

    private func data(for cue: BreakoutSFXKind) -> Data? {
        if let cached = cache[cue] { return cached }
        guard let asset = NSDataAsset(name: cue.assetName) else { return nil }
        cache[cue] = asset.data
        return asset.data
    }

    private func preload() {
        for cue in [BreakoutSFXKind.serve, .paddleHit, .brickBreak, .brickTwoHit, .brickUnbreakable, .tokenCatch, .lifeLost, .levelClear, .fail] {
            _ = data(for: cue)
        }
    }

    /// 与推箱子同一套检查：`-sokoban-hearing silent|audible`，否则看媒体音量。
    private static var hearingIsSilent: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-sokoban-hearing"), arguments.indices.contains(index + 1) {
            let value = arguments[index + 1]
            if value == "silent" { return true }
            if value == "audible" { return false }
        }
        return AVAudioSession.sharedInstance().outputVolume <= 0.001
    }

    private func activateSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.ambient, mode: .default)
        try session.setActive(true)
    }
}
