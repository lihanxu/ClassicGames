import Foundation

/// 打砖块规则会话：状态机、计分、生命、解锁与存档。不依赖 UI。
public final class BreakoutSession {
    public private(set) var world: BreakoutWorld
    public private(set) var phase: BreakoutPhase
    public private(set) var lives: Int
    public private(set) var tripScore: Int
    public private(set) var levelScore: Int
    public private(set) var tripScoreAtLevelEntry: Int
    public private(set) var startLevel: Int
    public private(set) var bricksAtLevelEntry: [BreakoutBrick]
    public private(set) var records: BreakoutRecords
    public private(set) var lastLoadResult: BreakoutLoadResult
    public private(set) var brokeTripRecord: Bool = false
    public private(set) var brokeLevelRecord: Bool = false
    public private(set) var tiedTripRecord: Bool = false
    public private(set) var tiedLevelRecord: Bool = false

    public let persistence: BreakoutPersistence
    public let field: BreakoutField

    public init(
        store: BreakoutPersistenceStore = MemoryBreakoutStore(),
        field: BreakoutField = BreakoutField(),
        autoResume: Bool = false
    ) {
        self.persistence = BreakoutPersistence(store: store)
        self.field = field
        self.records = persistence.loadRecords()
        self.world = BreakoutWorld.fresh(levelIndex: 1, field: field)
        self.phase = .readyToServe
        self.lives = BreakoutCatalog.livesPerRun
        self.tripScore = 0
        self.levelScore = 0
        self.tripScoreAtLevelEntry = 0
        self.startLevel = 1
        self.bricksAtLevelEntry = world.bricks
        self.lastLoadResult = .none
        if autoResume {
            _ = resumeSavedRunIfAny()
        }
    }

    public var inputLocked: Bool { phase.isInputLocked }
    public var clearAction: BreakoutClearAction {
        BreakoutLevels.isLastDeliveredLevel(world.levelIndex) ? .allComplete : .nextLevel
    }
    public var legacyBest: Int? { persistence.legacyBest() }
    public var hasInProgressRun: Bool {
        switch phase {
        case .runFailed, .allComplete:
            return false
        default:
            return persistence.snapshot() != nil || !phase.isTerminal
        }
    }

    /// 从已解锁关卡开一条新的 3 命行程。若已有进行中档，调用方须先确认。
    @discardableResult
    public func startRun(from levelIndex: Int, replacingInProgress: Bool = false) -> Bool {
        guard records.isUnlocked(levelIndex) else { return false }
        if persistence.snapshot() != nil && !replacingInProgress {
            return false
        }
        beginLevel(levelIndex, startLevel: levelIndex, lives: BreakoutCatalog.livesPerRun, tripScore: 0)
        persist()
        return true
    }

    @discardableResult
    public func resumeSavedRunIfAny() -> BreakoutLoadResult {
        let result = persistence.loadRun()
        lastLoadResult = result
        switch result {
        case .none:
            return .none
        case .corrupted:
            persistence.discardCorruptedRun()
            return .corrupted
        case .restored:
            guard let snap = persistence.snapshot() else {
                persistence.discardCorruptedRun()
                lastLoadResult = .corrupted
                return .corrupted
            }
            apply(snap)
            return .restored
        }
    }

    public func movePaddle(toX x: Double) {
        guard !inputLocked else { return }
        world.movePaddle(toX: x)
    }

    public func serve() {
        switch phase {
        case .readyToServe, .inFlight:
            break
        default:
            return
        }
        let canServe = world.balls.contains { $0.motion == .serving || $0.motion == .stuck }
        guard canServe else { return }
        world.serve()
        if !world.awaitingServe || world.token != nil {
            phase = .inFlight
        }
        persist()
    }

    public func takeSFXCues() -> [BreakoutSFXKind] {
        world.takeSFXCues()
    }

    @discardableResult
    public func step(dt: Double) -> BreakoutStepEvent {
        if ProcessInfo.processInfo.environment["CLASSICGAMES_BREAKOUT_FREEZE"] == "1" {
            return .none
        }
        if case .resuming(let left) = phase {
            let next = left - dt
            if next > 0 {
                phase = .resuming(secondsLeft: next)
                return .none
            }
            phase = world.needsResumeCountdown || !world.awaitingServe ? .inFlight : .readyToServe
            let leftover = -next
            if leftover <= 0 { return .none }
            return stepInFlight(dt: leftover)
        }
        guard phase == .inFlight || phase == .readyToServe else { return .none }
        return stepInFlight(dt: dt)
    }

    /// 命中指定砖，供计分对账单测。飞行中与待发都允许（测试钩子，不是 UI）。
    @discardableResult
    public func debugHitBrick(id: Int) -> BreakoutHitResult {
        let result = world.hitBrick(id: id)
        if case .scored(let points, _) = result {
            addScore(points)
            if world.isLevelClear {
                finishLevel()
            } else {
                persist()
            }
        }
        return result
    }

    /// 按当前布局依次击碎全部可击碎砖，用于关卡满分对账。
    public func debugClearAllBreakable() {
        let ids = world.bricks.filter { $0.kind.isBreakable && !$0.isDestroyed }.map(\.id)
        for id in ids {
            while true {
                let r = debugHitBrick(id: id)
                if r == .none { break }
                if case .scored(_, true) = r { break }
                if phase.isTerminal { return }
            }
        }
    }

    public func pause() {
        guard !phase.isTerminal else { return }
        switch phase {
        case .paused, .resuming:
            return
        case .inFlight, .readyToServe:
            phase = .paused(wasInFlight: world.needsResumeCountdown)
        default:
            return
        }
        persist()
    }

    /// 点「继续」：飞行中先走 3 秒倒计时；待发态直接回到待发，无需倒计时。
    public func resumeFromPause() {
        guard case .paused(let wasInFlight) = phase else { return }
        if wasInFlight {
            phase = .resuming(secondsLeft: BreakoutCatalog.resumeCountdownSeconds)
        } else {
            phase = world.awaitingServe && world.token == nil ? .readyToServe : .inFlight
        }
        persist()
    }

    /// 重开本关：砖块与本关增量回到进关时，行程分回退；已失去的生命不补回；球回待命。
    public func restartLevel() {
        guard !phase.isTerminal || phase == .levelCleared else { return }
        world.bricks = bricksAtLevelEntry
        world.resetLifeOrLevelBall()
        tripScore = tripScoreAtLevelEntry
        levelScore = 0
        brokeTripRecord = false
        brokeLevelRecord = false
        tiedTripRecord = false
        tiedLevelRecord = false
        phase = .readyToServe
        persist()
    }

    /// 失败结算「再试一次」：从当前关开局开始一条新的 3 命尝试。
    public func retryAfterFailure() {
        guard phase == .runFailed else { return }
        let level = world.levelIndex
        beginLevel(level, startLevel: level, lives: BreakoutCatalog.livesPerRun, tripScore: 0)
        persist()
    }

    /// 过关后进入下一关。末关不得调用。
    @discardableResult
    public func advanceToNextLevel() -> Bool {
        guard phase == .levelCleared else { return false }
        guard clearAction == .nextLevel else { return false }
        let next = world.levelIndex + 1
        beginLevel(next, startLevel: startLevel, lives: lives, tripScore: tripScore)
        persist()
        return true
    }

    public func persist() {
        let snap = BreakoutRunSnapshot(
            world: world,
            phase: persistablePhase,
            lives: lives,
            tripScore: tripScore,
            levelScore: levelScore,
            tripScoreAtLevelEntry: tripScoreAtLevelEntry,
            startLevel: startLevel,
            bricksAtLevelEntry: bricksAtLevelEntry
        )
        try? persistence.saveRun(snap)
        try? persistence.saveRecords(records)
    }

    public func leaveRunSaved() {
        // 离开对局页时先暂停再落盘，避免后台继续步进。
        pause()
        persist()
    }

    public func clearRun() {
        persistence.clearRun()
    }

    // MARK: - Private

    private var persistablePhase: BreakoutPhase {
        // 倒计时未完成时落盘为暂停（飞行中），避免杀进程后跳过倒计时直接撞砖。
        switch phase {
        case .resuming:
            return .paused(wasInFlight: true)
        default:
            return phase
        }
    }

    private func apply(_ snap: BreakoutRunSnapshot) {
        world = snap.world
        phase = snap.phase
        lives = snap.lives
        tripScore = snap.tripScore
        levelScore = snap.levelScore
        tripScoreAtLevelEntry = snap.tripScoreAtLevelEntry
        startLevel = snap.startLevel
        bricksAtLevelEntry = snap.bricksAtLevelEntry
    }

    private func beginLevel(_ levelIndex: Int, startLevel: Int, lives: Int, tripScore: Int) {
        world = BreakoutWorld.fresh(levelIndex: levelIndex, field: field)
        self.lives = lives
        self.tripScore = tripScore
        self.levelScore = 0
        self.tripScoreAtLevelEntry = tripScore
        self.startLevel = startLevel
        self.bricksAtLevelEntry = world.bricks
        self.phase = .readyToServe
        self.brokeTripRecord = false
        self.brokeLevelRecord = false
        self.tiedTripRecord = false
        self.tiedLevelRecord = false
    }

    private func stepInFlight(dt: Double) -> BreakoutStepEvent {
        let event = world.step(dt: dt)
        switch event {
        case .none:
            syncPlayPhase()
            return .none
        case .scored(let points, _):
            addScore(points)
            syncPlayPhase()
            persist()
            return event
        case .tokenCaught, .tokenMissed:
            syncPlayPhase()
            persist()
            return event
        case .lifeLost:
            handleLifeLost()
            return .lifeLost
        case .levelCleared(let points):
            addScore(points)
            finishLevel()
            return .levelCleared(points: points)
        }
    }

    private func syncPlayPhase() {
        guard phase == .inFlight || phase == .readyToServe else { return }
        if world.needsResumeCountdown || !world.awaitingServe {
            phase = .inFlight
        } else {
            phase = .readyToServe
        }
    }

    private func addScore(_ points: Int) {
        guard points > 0 else { return }
        tripScore += points
        levelScore += points
    }

    private func handleLifeLost() {
        lives -= 1
        if lives <= 0 {
            lives = 0
            phase = .runFailed
            world.sfx.cues.removeAll { $0 == .lifeLost }
            world.emitSFX(.fail)
            commitRecords(endOfTrip: true)
            persistence.clearRun()
            try? persistence.saveRecords(records)
        } else {
            world.resetLifeOrLevelBall()
            phase = .readyToServe
            persist()
        }
    }

    private func finishLevel() {
        let last = BreakoutLevels.isLastDeliveredLevel(world.levelIndex)
        // 通关第 N 关解锁第 N+1 关，即使第 N+1 关尚未交付，以便扩包后不必重打。
        records.unlockedThrough = max(records.unlockedThrough, world.levelIndex + 1)
        commitRecords(endOfTrip: last)
        if last {
            phase = .allComplete
            persistence.clearRun()
            try? persistence.saveRecords(records)
        } else {
            phase = .levelCleared
            persist()
        }
    }

    private func commitRecords(endOfTrip: Bool) {
        brokeLevelRecord = false
        tiedLevelRecord = false
        brokeTripRecord = false
        tiedTripRecord = false
        let previousLevel = records.levelBests[world.levelIndex]
        if let previousLevel {
            if levelScore > previousLevel {
                records.levelBests[world.levelIndex] = levelScore
                brokeLevelRecord = true
            } else if levelScore == previousLevel && levelScore > 0 {
                tiedLevelRecord = true
            }
        } else {
            records.levelBests[world.levelIndex] = levelScore
            if levelScore > 0 { brokeLevelRecord = true }
        }
        if endOfTrip {
            if let best = records.tripBest {
                if tripScore > best {
                    records.tripBest = tripScore
                    brokeTripRecord = true
                } else if tripScore == best && tripScore > 0 {
                    tiedTripRecord = true
                }
            } else {
                records.tripBest = tripScore
                if tripScore > 0 { brokeTripRecord = true }
            }
        }
        // 新版纪录绝不写入 Demo 旧键，旧值也不并入 tripBest。
    }


    // MARK: - Test hooks（仅逻辑单测使用，不在正式 UI 暴露）

    public func recordsUnlockedForTests(through level: Int) {
        records = BreakoutRecords(
            levelBests: records.levelBests,
            tripBest: records.tripBest,
            unlockedThrough: level,
            hasSeenFirstHint: records.hasSeenFirstHint
        )
    }

    public func debugPlaceBall(x: Double, y: Double, vx: Double, vy: Double) {
        if world.balls.isEmpty {
            world.balls = [BreakoutBall(x: x, y: y, vx: vx, vy: vy, radius: field.ballRadius, spawnIndex: 0, motion: .flying)]
        } else {
            world.balls[0].x = x
            world.balls[0].y = y
            world.balls[0].vx = vx
            world.balls[0].vy = vy
            world.balls[0].motion = .flying
        }
        if phase == .readyToServe {
            phase = .inFlight
        }
    }

    public func markHintSeenForUI() {
        records.hasSeenFirstHint = true
        try? persistence.saveRecords(records)
    }

    public func debugSetLives(_ lives: Int) {
        self.lives = max(0, lives)
    }

    public func debugMutateWorld(_ body: (inout BreakoutWorld) -> Void) {
        body(&world)
    }

    public func debugSetScores(level: Int, trip: Int, tripAtEntry: Int? = nil) {
        levelScore = max(0, level)
        tripScore = max(0, trip)
        if let tripAtEntry {
            tripScoreAtLevelEntry = max(0, tripAtEntry)
        }
    }

    public func debugSetRecords(_ newRecords: BreakoutRecords) {
        records = newRecords
        try? persistence.saveRecords(records)
    }

    public func debugPersistRun() {
        persist()
    }

    public func debugSetRecordFlags(level: Bool = false, trip: Bool = false) {
        brokeLevelRecord = level
        brokeTripRecord = trip
    }

    public func debugApplySnapshot(_ snap: BreakoutRunSnapshot) {
        apply(snap)
    }
}
