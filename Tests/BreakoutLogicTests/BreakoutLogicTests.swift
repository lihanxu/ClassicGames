import XCTest
@testable import BreakoutLogic

final class BreakoutLevelTests: XCTestCase {
    func testLevel1IsEightByFiveAllOneHitAndPerfectScore2000() {
        let bricks = BreakoutLevels.layout(levelIndex: 1, field: BreakoutField())
        let counts = BreakoutLevels.inspect(bricks)
        XCTAssertEqual(bricks.count, 40)
        XCTAssertEqual(counts.oneHit, 40)
        XCTAssertEqual(counts.twoHit, 0)
        XCTAssertEqual(counts.unbreakable, 0)
        XCTAssertEqual(BreakoutLevels.perfectScore(levelIndex: 1), 2000)
        XCTAssertEqual(40 * BreakoutCatalog.oneHitScore, 2000)
    }

    func testLevel2CompositionAndPerfectScore2200() {
        let bricks = BreakoutLevels.layout(levelIndex: 2, field: BreakoutField())
        let counts = BreakoutLevels.inspect(bricks)
        XCTAssertEqual(counts.oneHit, 18)
        XCTAssertEqual(counts.power, 6)
        XCTAssertEqual(counts.twoHit, 10)
        XCTAssertEqual(counts.unbreakable, 3)
        XCTAssertEqual(bricks.count, 37)
        XCTAssertEqual(BreakoutLevels.perfectScore(levelIndex: 2), 2200)
        XCTAssertEqual(
            (18 + 6) * BreakoutCatalog.oneHitScore + 10 * BreakoutCatalog.twoHitTotalScore,
            2200
        )
        XCTAssertEqual(Set(bricks.compactMap(\.power)), Set(BreakoutPowerKind.allCases))
        let unbreakable = bricks.filter { $0.kind == .unbreakable }
        XCTAssertEqual(unbreakable.count, 3)
        // 浅檐由顶行两块 U 与错列行的 U 柱构成，左右存在需要折线清理的可击碎砖。
        let eaveMinX = unbreakable.map(\.minX).min()!
        let eaveMaxX = unbreakable.map(\.maxX).max()!
        let neighbors = bricks.filter {
            $0.kind.isBreakable && $0.midX >= eaveMinX - ($0.width + 3) && $0.midX <= eaveMaxX + ($0.width + 3)
        }
        XCTAssertGreaterThanOrEqual(neighbors.count, 2)
    }

    func testTwelveLevelsAreDeliveredAndLastIsLevel12() {
        XCTAssertEqual(BreakoutCatalog.deliveredLevelCount, 12)
        XCTAssertEqual(BreakoutCatalog.plannedLevelCount, 12)
        XCTAssertFalse(BreakoutLevels.layout(levelIndex: 3, field: BreakoutField()).isEmpty)
        XCTAssertTrue(BreakoutLevels.layout(levelIndex: 13, field: BreakoutField()).isEmpty)
        XCTAssertTrue(BreakoutLevels.isLastDeliveredLevel(12))
        XCTAssertFalse(BreakoutLevels.isLastDeliveredLevel(2))
        XCTAssertFalse(BreakoutLevels.isLastDeliveredLevel(11))
        XCTAssertEqual(BreakoutLevels.tripPerfectScore, 32100)
        let field = BreakoutField()
        XCTAssertEqual(field.levelSpeed(levelIndex: 9), field.baseSpeed * 1.48, accuracy: 1e-9)
        XCTAssertEqual(field.levelSpeed(levelIndex: 12), field.levelSpeed(levelIndex: 9), accuracy: 1e-9)
    }
}

final class BreakoutScoringTests: XCTestCase {
    func testThreeBrickKindsAndPartialScoring() {
        let session = BreakoutSession()
        session.recordsUnlockedForTests(through: 2)
        XCTAssertTrue(session.startRun(from: 2, replacingInProgress: true))
        let one = session.world.bricks.first { $0.kind == .oneHit }!
        let two = session.world.bricks.first { $0.kind == .twoHit }!
        let stone = session.world.bricks.first { $0.kind == .unbreakable }!

        XCTAssertEqual(session.debugHitBrick(id: one.id), .scored(points: 50, destroyed: true))
        XCTAssertEqual(session.tripScore, 50)

        XCTAssertEqual(session.debugHitBrick(id: two.id), .scored(points: 20, destroyed: false))
        XCTAssertTrue(session.world.bricks.first { $0.id == two.id }!.isDamaged)
        XCTAssertEqual(session.debugHitBrick(id: two.id), .scored(points: 80, destroyed: true))
        XCTAssertEqual(session.tripScore, 150)

        XCTAssertEqual(session.debugHitBrick(id: stone.id), .unbreakable)
        XCTAssertEqual(session.tripScore, 150)
        XCTAssertEqual(session.world.bricks.first { $0.id == stone.id }!.hitsRemaining, 0)
        XCTAssertFalse(session.world.bricks.first { $0.id == stone.id }!.isDestroyed)
    }

    func testClearingIgnoresUnbreakableBricksAndLevel1Scores2000() {
        let session = BreakoutSession()
        XCTAssertTrue(session.startRun(from: 1, replacingInProgress: true))
        session.debugClearAllBreakable()
        XCTAssertEqual(session.levelScore, 2000)
        XCTAssertEqual(session.tripScore, 2000)
        XCTAssertEqual(session.phase, .levelCleared)
        XCTAssertEqual(session.clearAction, .nextLevel)
    }

    func testLevel2PerfectClearIs2200AndUnlocksLevel3() {
        let session = BreakoutSession()
        session.recordsUnlockedForTests(through: 2)
        XCTAssertTrue(session.startRun(from: 2, replacingInProgress: true))
        session.debugClearAllBreakable()
        XCTAssertEqual(session.levelScore, 2200)
        XCTAssertEqual(session.tripScore, 2200)
        XCTAssertEqual(session.phase, .levelCleared)
        XCTAssertEqual(session.clearAction, .nextLevel)
        XCTAssertTrue(session.records.isUnlocked(3), "已通关第 2 关的应直接解锁第 3 关")
        XCTAssertTrue(session.advanceToNextLevel())
        XCTAssertEqual(session.world.levelIndex, 3)
        XCTAssertEqual(session.tripScore, 2200)
        XCTAssertNil(session.records.tripBest, "行程最高分只在行程结束或通包时入账")
        XCTAssertEqual(session.records.levelBest(2), 2200)
    }
}

final class BreakoutLivesTests: XCTestCase {
    func testDroppingTheBallCostsALifeAndResetsToServe() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        session.serve()
        XCTAssertEqual(session.phase, .inFlight)
        // 把球放到已越过底边的位置再步进，触发掉球。
        session.debugPlaceBall(x: session.field.width / 2, y: -1, vx: 0, vy: -session.world.speed)
        let event = session.step(dt: 1.0 / 60)
        XCTAssertEqual(event, .lifeLost)
        XCTAssertEqual(session.lives, 2)
        XCTAssertEqual(session.phase, .readyToServe)
        XCTAssertTrue(session.world.awaitingServe)
        XCTAssertEqual(session.world.speed, session.field.levelSpeed(levelIndex: 1))
        XCTAssertEqual(session.world.brokenThisLife, 0)
    }

    func testThreeLivesLostEndsTheRun() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        for expected in [2, 1, 0] {
            session.serve()
            session.debugPlaceBall(x: session.field.width / 2, y: -1, vx: 0, vy: -session.world.speed)
            _ = session.step(dt: 1.0 / 60)
            XCTAssertEqual(session.lives, expected)
        }
        XCTAssertEqual(session.phase, .runFailed)
        session.retryAfterFailure()
        XCTAssertEqual(session.lives, 3)
        XCTAssertEqual(session.levelScore, 0)
        XCTAssertEqual(session.tripScore, 0)
        XCTAssertEqual(session.phase, .readyToServe)
    }

    func testRestartLevelDoesNotRestoreLivesAndRollsBackScore() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        let first = session.world.bricks[0]
        _ = session.debugHitBrick(id: first.id)
        session.serve()
        session.debugPlaceBall(x: session.field.width / 2, y: -1, vx: 0, vy: -session.world.speed)
        _ = session.step(dt: 1.0 / 60)
        XCTAssertEqual(session.lives, 2)
        XCTAssertEqual(session.levelScore, 50)
        session.restartLevel()
        XCTAssertEqual(session.lives, 2)
        XCTAssertEqual(session.levelScore, 0)
        XCTAssertEqual(session.tripScore, 0)
        XCTAssertEqual(session.world.remainingBreakable, 40)
        XCTAssertEqual(session.phase, .readyToServe)
    }
}

final class BreakoutServeAndPaddleTests: XCTestCase {
    func testServeAngleIsFifteenDegreesToTheRight() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.serve()
        let degrees = atan2(world.ball.vx, world.ball.vy) * 180 / .pi
        XCTAssertEqual(degrees, 15, accuracy: 0.0001)
        XCTAssertEqual(world.speed, world.field.levelSpeed(levelIndex: 1), accuracy: 0.0001)
        XCTAssertEqual(hypot(world.ball.vx, world.ball.vy), world.speed, accuracy: 0.0001)
    }

    func testPaddleBounceUsesZonesAndEnforcesTenDegreeMinimum() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.balls[0].motion = .flying
        world.speed = world.field.levelSpeed(levelIndex: 1)

        func bounce(t: Double, incomingVX: Double) -> Double {
            let half = world.paddle.width / 2
            world.ball.x = world.paddle.x + t * half
            world.ball.y = world.paddle.maxY + world.ball.radius * 0.5
            world.ball.vx = incomingVX
            world.ball.vy = -world.speed
            world.debugBounceOffPaddle()
            return atan2(world.ball.vx, world.ball.vy) * 180 / .pi
        }

        XCTAssertEqual(bounce(t: -1, incomingVX: 0), -70, accuracy: 0.5)
        XCTAssertEqual(bounce(t: 1, incomingVX: 0), 70, accuracy: 0.5)
        // 正中：入射来自左侧（vx > 0）应抬到 -10°。
        XCTAssertEqual(bounce(t: 0, incomingVX: 40), -10, accuracy: 0.5)
        XCTAssertEqual(bounce(t: 0, incomingVX: -40), 10, accuracy: 0.5)
        // |t × 70°| 小于 10° 时抬到 10°。
        XCTAssertEqual(bounce(t: 0.05, incomingVX: 0), 10, accuracy: 0.5)
        XCTAssertEqual(bounce(t: -0.05, incomingVX: 0), -10, accuracy: 0.5)
    }

    func testAntiStuckLiftsShallowAnglesAndDeflectsHorizontalDownward() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.balls[0].motion = .flying
        let mag = world.speed
        world.ball.vx = mag
        world.ball.vy = 0
        world.applyAntiStuck()
        let down = atan2(world.ball.vy, abs(world.ball.vx)) * 180 / .pi
        XCTAssertEqual(down, -12, accuracy: 0.0001)
        XCTAssertGreaterThan(world.ball.vx, 0)

        world.ball.vx = mag
        world.ball.vy = sin(2 * .pi / 180) * mag * 0.2
        world.ball.vx = cos(2 * .pi / 180) * mag
        world.ball.vy = sin(2 * .pi / 180) * mag
        world.applyAntiStuck()
        let up = atan2(world.ball.vy, abs(world.ball.vx)) * 180 / .pi
        XCTAssertEqual(up, 12, accuracy: 0.0001)
    }
}

final class BreakoutSpeedTests: XCTestCase {
    func testLevelSpeedFormulaAndCapFromLevel9() {
        let field = BreakoutField(width: 600, height: 1000)
        XCTAssertEqual(field.baseSpeed, 420, accuracy: 0.0001)
        XCTAssertEqual(field.levelSpeed(levelIndex: 1), 420, accuracy: 0.0001)
        XCTAssertEqual(field.levelSpeed(levelIndex: 2), 420 * 1.06, accuracy: 0.0001)
        XCTAssertEqual(field.levelSpeed(levelIndex: 9), 420 * 1.48, accuracy: 0.0001)
        XCTAssertEqual(field.levelSpeed(levelIndex: 12), 420 * 1.48, accuracy: 0.0001)
        XCTAssertEqual(field.lifeSpeedCap(levelIndex: 1), min(420 * 1.20, 420 * 1.60), accuracy: 0.0001)
    }

    func testSpeedIncreasesEveryFiveBrokenBricksAndResetsOnLifeLoss() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        session.serve()
        let vLevel = session.field.levelSpeed(levelIndex: 1)
        XCTAssertEqual(session.world.speed, vLevel, accuracy: 0.0001)

        let ids = session.world.bricks.prefix(5).map(\.id)
        for id in ids {
            _ = session.debugHitBrick(id: id)
        }
        XCTAssertEqual(session.world.brokenThisLife, 5)
        XCTAssertEqual(session.world.speed, vLevel * 1.05, accuracy: 0.0001)

        session.debugPlaceBall(x: session.field.width / 2, y: -1, vx: 0, vy: -session.world.speed)
        _ = session.step(dt: 1.0 / 60)
        XCTAssertEqual(session.world.speed, vLevel, accuracy: 0.0001)
        XCTAssertEqual(session.world.brokenThisLife, 0)
    }

    func testLifeSpeedCapIsRespected() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.balls[0].motion = .flying
        world.speed = world.field.lifeSpeedCap(levelIndex: 1)
        world.brokenThisLife = 4
        let one = world.bricks.first { $0.kind == .oneHit }!
        _ = world.hitBrick(id: one.id)
        XCTAssertEqual(world.speed, world.field.lifeSpeedCap(levelIndex: 1), accuracy: 0.0001)
    }
}

final class BreakoutPauseTests: XCTestCase {
    func testPauseSnapshotFreezesFlightAndResumeUsesCountdown() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        session.movePaddle(toX: session.field.width / 2)
        session.serve()
        _ = session.step(dt: 0.05)
        let frozen = session.world
        session.pause()
        XCTAssertEqual(session.phase, .paused(wasInFlight: true))
        XCTAssertTrue(session.inputLocked)
        // 暂停期间步进不得移动球或改分。
        _ = session.step(dt: 1)
        XCTAssertEqual(session.world, frozen)
        XCTAssertEqual(session.tripScore, 0)

        session.resumeFromPause()
        guard case .resuming(let left) = session.phase else {
            return XCTFail("expected 3s countdown")
        }
        XCTAssertEqual(left, 3, accuracy: 0.0001)
        _ = session.step(dt: 1)
        _ = session.step(dt: 1)
        XCTAssertEqual(session.world.ball.x, frozen.ball.x, accuracy: 0.0001)
        XCTAssertEqual(session.world.ball.y, frozen.ball.y, accuracy: 0.0001)
        _ = session.step(dt: 1)
        XCTAssertEqual(session.phase, .inFlight)
        XCTAssertEqual(session.world.ball.vx, frozen.ball.vx, accuracy: 0.0001)
        XCTAssertEqual(session.world.ball.vy, frozen.ball.vy, accuracy: 0.0001)
    }

    func testPauseWhileWaitingToServeResumesWithoutCountdown() {
        let session = BreakoutSession()
        session.startRun(from: 1, replacingInProgress: true)
        session.pause()
        XCTAssertEqual(session.phase, .paused(wasInFlight: false))
        session.resumeFromPause()
        XCTAssertEqual(session.phase, .readyToServe)
    }
}

final class BreakoutPersistenceTests: XCTestCase {
    func testRunRoundTripPreservesDamagedBricksAndBall() {
        let store = MemoryBreakoutStore()
        let session = BreakoutSession(store: store)
        session.recordsUnlockedForTests(through: 2)
        session.startRun(from: 2, replacingInProgress: true)
        let two = session.world.bricks.first { $0.kind == .twoHit }!
        _ = session.debugHitBrick(id: two.id)
        session.serve()
        _ = session.step(dt: 0.02)
        session.persist()
        let expectedScore = session.tripScore
        let expectedHits = session.world.bricks.first { $0.id == two.id }!.hitsRemaining
        let expectedBall = session.world.ball

        let restored = BreakoutSession(store: store, autoResume: true)
        XCTAssertEqual(restored.lastLoadResult, .restored)
        XCTAssertEqual(restored.tripScore, expectedScore)
        XCTAssertEqual(restored.world.bricks.first { $0.id == two.id }!.hitsRemaining, expectedHits)
        XCTAssertEqual(restored.world.ball.x, expectedBall.x, accuracy: 0.0001)
        XCTAssertEqual(restored.world.ball.y, expectedBall.y, accuracy: 0.0001)
        XCTAssertEqual(restored.lives, 3)
        XCTAssertEqual(restored.startLevel, 2)
    }

    func testCorruptedRunIsDiscardedAndRecordsKept() {
        let store = MemoryBreakoutStore()
        let session = BreakoutSession(store: store)
        session.startRun(from: 1, replacingInProgress: true)
        session.debugClearAllBreakable()
        XCTAssertEqual(session.records.levelBest(1), 2000)
        store.setData(Data("not-json".utf8), forKey: BreakoutStorageKey.run)

        let restored = BreakoutSession(store: store, autoResume: true)
        XCTAssertEqual(restored.lastLoadResult, .corrupted)
        XCTAssertNil(store.data(forKey: BreakoutStorageKey.run))
        XCTAssertEqual(restored.records.levelBest(1), 2000)
    }

    func testLegacyDemoBestIsIsolatedFromNewHighScores() {
        let store = MemoryBreakoutStore(legacyBest: 9999)
        let session = BreakoutSession(store: store)
        XCTAssertEqual(session.legacyBest, 9999)
        session.startRun(from: 1, replacingInProgress: true)
        session.debugClearAllBreakable()
        XCTAssertEqual(session.records.tripBest, nil, "行程最高分只在行程结束或通包时入账")
        session.advanceToNextLevel()
        session.debugClearAllBreakable()
        XCTAssertEqual(session.records.tripBest, nil, "通关第 2 关不再结束行程")
        for level in 3...12 {
            XCTAssertTrue(session.advanceToNextLevel())
            XCTAssertEqual(session.world.levelIndex, level)
            session.debugClearAllBreakable()
        }
        XCTAssertEqual(session.phase, .allComplete)
        XCTAssertEqual(session.tripScore, 32100)
        XCTAssertEqual(session.records.tripBest, 32100)
        XCTAssertEqual(session.legacyBest, 9999)
        XCTAssertNotEqual(session.records.tripBest, session.legacyBest)
        // 旧键不得被新版写入或覆盖。
        XCTAssertEqual(store.integerObject(forKey: BreakoutStorageKey.legacyBest), 9999)
        let summary = session.persistence.homeSummary()
        XCTAssertEqual(summary.legacyBest, 9999)
        XCTAssertEqual(summary.tripBest, 32100)
    }

    func testUnlockChainAndHomeSummary() {
        let store = MemoryBreakoutStore()
        let session = BreakoutSession(store: store)
        XCTAssertTrue(session.records.isUnlocked(1))
        XCTAssertFalse(session.records.isUnlocked(2))
        XCTAssertFalse(session.startRun(from: 2, replacingInProgress: true))

        session.startRun(from: 1, replacingInProgress: true)
        session.debugClearAllBreakable()
        XCTAssertTrue(session.records.isUnlocked(2))
        XCTAssertEqual(session.phase, .levelCleared)
        XCTAssertTrue(session.advanceToNextLevel())
        XCTAssertEqual(session.world.levelIndex, 2)
        // 进第 2 关后行程分保留第 1 关的 2000。
        XCTAssertEqual(session.tripScore, 2000)
        XCTAssertEqual(session.world.speed, session.field.levelSpeed(levelIndex: 2), accuracy: 0.0001)
        session.debugClearAllBreakable()
        XCTAssertTrue(session.records.isUnlocked(3))
        XCTAssertEqual(session.phase, .levelCleared)
        XCTAssertTrue(session.advanceToNextLevel())
        XCTAssertEqual(session.world.levelIndex, 3)
    }
}

final class BreakoutPowerTests: XCTestCase {
    func testLevel2LayoutMarksAndPerfectScoreStill2200() {
        let bricks = BreakoutLevels.layout(levelIndex: 2, field: BreakoutField())
        func mark(at row: Int, col: Int) -> String? {
            let field = BreakoutField()
            let stride = field.brickWidth + field.brickGap
            let offset = row % 2 == 1
            let originX = field.innerMinX + field.sideMargin + (offset ? stride / 2 : 0)
            let x = originX + Double(col) * stride
            let top = field.innerMaxY - field.topBrickMargin
            let y = top - field.brickHeight - Double(row) * (field.brickHeight + field.brickGap)
            guard let brick = bricks.first(where: { abs($0.x - x) < 0.01 && abs($0.y - y) < 0.01 }) else {
                return "_"
            }
            if brick.kind == .unbreakable { return "U" }
            if brick.kind == .twoHit { return "2" }
            if brick.kind == .power { return brick.power?.mark }
            return "1"
        }
        XCTAssertEqual(mark(at: 0, col: 0), "S")
        XCTAssertEqual(mark(at: 0, col: 7), "P")
        XCTAssertEqual(mark(at: 2, col: 2), "W")
        XCTAssertEqual(mark(at: 2, col: 5), "C")
        XCTAssertEqual(mark(at: 4, col: 0), "E")
        XCTAssertEqual(mark(at: 4, col: 7), "F")
        XCTAssertEqual(mark(at: 4, col: 3), "_")
    }

    func testPowerBrickScoresFiftyAndSpawnsTokenAtCenter() {
        var world = BreakoutWorld.fresh(levelIndex: 2)
        let brick = world.bricks.first { $0.power == .expand }!
        let result = world.hitBrick(id: brick.id)
        XCTAssertEqual(result, .scored(points: 50, destroyed: true))
        // 直接击碎不走飞球循环，信物由 step 中击碎产生；这里用钩子模拟生成并验证接住不得分。
        world.debugDropToken(kind: .expand, x: brick.midX, y: brick.midY)
        XCTAssertEqual(world.token?.kind, .expand)
        XCTAssertEqual(world.token?.x ?? 0, brick.midX, accuracy: 0.0001)
        XCTAssertEqual(world.token?.y ?? 0, brick.midY, accuracy: 0.0001)
    }

    func testTokenFallsAtConstantSpeedAndMissDoesNothing() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.movePaddle(toX: world.field.width / 2)
        world.debugDropToken(kind: .expand, x: 20, y: 200)
        let expected = 200 - world.field.tokenFallSpeed * 0.5
        let event = world.step(dt: 0.5)
        XCTAssertEqual(event, .none)
        XCTAssertEqual(world.token?.y ?? 0, expected, accuracy: 0.0001)
        XCTAssertFalse(world.isPaddleExpanded)
        _ = world.step(dt: 2)
        XCTAssertNil(world.token)
        XCTAssertFalse(world.isPaddleExpanded)
        XCTAssertEqual(world.paddle.width, 72, accuracy: 0.0001)
    }

    func testCatchingTokenAppliesExpandAndASecondExpandIsNoOp() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.movePaddle(toX: world.field.width / 2)
        world.debugDropToken(kind: .expand, x: world.paddle.x, y: world.paddle.y)
        let event = world.step(dt: 1.0 / 120)
        XCTAssertEqual(event, .tokenCaught(.expand))
        XCTAssertEqual(world.paddle.width, BreakoutCatalog.expandedPaddleWidth, accuracy: 0.0001)
        let x = world.paddle.x
        world.applyCaughtPower(.expand)
        XCTAssertEqual(world.paddle.width, BreakoutCatalog.expandedPaddleWidth, accuracy: 0.0001)
        XCTAssertEqual(world.paddle.x, x, accuracy: 0.0001)
    }

    func testNewTokenReplacesExistingOne() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.debugDropToken(kind: .expand, x: 100, y: 200)
        world.debugDropToken(kind: .floor, x: 140, y: 240)
        XCTAssertEqual(world.token?.kind, .floor)
        XCTAssertEqual(world.token?.x, 140)
    }

    func testSplitOneBallBecomesThreeAtPlusMinusTwelveDegrees() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.serve()
        let source = world.balls[0]
        world.applyCaughtPower(.split)
        XCTAssertEqual(world.balls.count, 3)
        let original = world.balls.first { $0.spawnIndex == source.spawnIndex }!
        XCTAssertEqual(original.vx, source.vx, accuracy: 1e-9)
        XCTAssertEqual(original.vy, source.vy, accuracy: 1e-9)
        let heading = atan2(source.vx, source.vy)
        let others = world.balls.filter { $0.spawnIndex != source.spawnIndex }.sorted { $0.spawnIndex < $1.spawnIndex }
        XCTAssertEqual(others.count, 2)
        let h0 = atan2(others[0].vx, others[0].vy)
        let h1 = atan2(others[1].vx, others[1].vy)
        XCTAssertEqual(h0, heading - 12 * .pi / 180, accuracy: 1e-6)
        XCTAssertEqual(h1, heading + 12 * .pi / 180, accuracy: 1e-6)
        let mag = hypot(source.vx, source.vy)
        XCTAssertEqual(hypot(others[0].vx, others[0].vy), mag, accuracy: 1e-6)
        XCTAssertEqual(hypot(others[1].vx, others[1].vy), mag, accuracy: 1e-6)
    }

    func testSplitWithTwoBallsAddsOneAndThreeIsNoOp() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.serve()
        world.applyCaughtPower(.split)
        world.balls.removeLast()
        XCTAssertEqual(world.balls.count, 2)
        world.applyCaughtPower(.split)
        XCTAssertEqual(world.balls.count, 3)
        let before = world.balls
        world.applyCaughtPower(.split)
        XCTAssertEqual(world.balls, before)
    }

    func testLifeIsLostOnlyAfterEveryBallLeaves() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.serve()
        world.applyCaughtPower(.split)
        XCTAssertEqual(world.balls.count, 3)
        // 只掉一颗：其余仍在，不扣命。
        world.balls[0].y = -1
        world.balls[0].vy = -20
        let first = world.step(dt: 0.02)
        XCTAssertNotEqual(first, .lifeLost)
        XCTAssertEqual(world.balls.count, 2)
        world.balls = []
        let lost = world.step(dt: 0.02)
        XCTAssertEqual(lost, .lifeLost)
    }

    func testStickyChargesResetToThreeAndLaunchOneAtATime() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.applyCaughtPower(.sticky)
        XCTAssertEqual(world.stickyCharges, 3)
        world.applyCaughtPower(.sticky)
        XCTAssertEqual(world.stickyCharges, 3)
        world.serve()
        // 把球放到挡板上方并向下飞，触发粘着。
        world.balls[0].x = world.paddle.x
        world.balls[0].y = world.paddle.maxY + world.balls[0].radius * 0.5
        world.balls[0].vx = 0
        world.balls[0].vy = -world.speed
        _ = world.step(dt: 1.0 / 240)
        XCTAssertEqual(world.balls[0].motion, .stuck)
        XCTAssertEqual(world.stickyCharges, 2)
        world.serve()
        XCTAssertEqual(world.balls[0].motion, .flying)
        XCTAssertGreaterThan(world.balls[0].vy, 0)
    }

    func testPiercePassesThroughBreakableBricksAndBouncesOnUnbreakable() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.applyCaughtPower(.pierce)
        XCTAssertEqual(world.pierceRemaining, 8)
        let field = world.field
        let one = BreakoutBrick(
            id: 9001,
            kind: .oneHit,
            hitsRemaining: 1,
            x: field.width / 2 - 18,
            y: 200,
            width: 36,
            height: 16,
            ceramic: .terracotta
        )
        let steel = BreakoutBrick(
            id: 9002,
            kind: .unbreakable,
            hitsRemaining: 0,
            x: field.width / 2 - 18,
            y: 280,
            width: 36,
            height: 16,
            ceramic: .terracotta
        )
        let decoy = BreakoutBrick(
            id: 9003,
            kind: .oneHit,
            hitsRemaining: 1,
            x: 20,
            y: 40,
            width: 36,
            height: 16,
            ceramic: .terracotta
        )
        world.bricks = [one, steel, decoy]
        world.balls = [BreakoutBall(
            x: one.midX,
            y: one.minY - 8.2,
            vx: 0,
            vy: world.speed,
            radius: field.ballRadius,
            spawnIndex: 0,
            motion: .flying
        )]
        let incoming = world.balls[0].vy
        var remaining = 0.08
        while remaining > 0 && !(world.bricks.first { $0.id == one.id }?.isDestroyed ?? false) {
            let slice = min(remaining, 1.0 / 480)
            remaining -= slice
            _ = world.step(dt: slice)
        }
        XCTAssertTrue(world.bricks.first { $0.id == one.id }?.isDestroyed ?? false)
        XCTAssertEqual(world.pierceRemaining, 7)
        XCTAssertGreaterThan(world.balls[0].vy, 0)
        XCTAssertEqual(world.balls[0].vy, incoming, accuracy: 0.2)

        world.balls[0].x = steel.midX
        world.balls[0].y = steel.minY - 8.2
        world.balls[0].vx = 0
        world.balls[0].vy = world.speed
        world.balls[0].motion = .flying
        world.balls[0].piercingIDs = []
        var left = 0.08
        while left > 0 && world.balls[0].vy > 0 {
            let slice = min(left, 1.0 / 480)
            left -= slice
            _ = world.step(dt: slice)
        }
        XCTAssertEqual(world.pierceRemaining, 7)
        XCTAssertLessThan(world.balls[0].vy, 0)
        XCTAssertFalse(world.bricks.first { $0.id == steel.id }!.isDestroyed)
    }

    func testSlowScalesFormulaSpeedAndPauseDoesNotTick() {
        let session = BreakoutSession()
        _ = session.startRun(from: 1, replacingInProgress: true)
        session.serve()
        let formula = session.world.speed
        session.debugMutateWorld { $0.applyCaughtPower(.slow) }
        XCTAssertEqual(session.world.slowRemaining, 6, accuracy: 1e-9)
        XCTAssertEqual(hypot(session.world.ball.vx, session.world.ball.vy), formula * 0.70, accuracy: 1e-6)
        _ = session.step(dt: 1)
        XCTAssertEqual(session.world.slowRemaining, 5, accuracy: 1e-6)
        session.pause()
        _ = session.step(dt: 2)
        XCTAssertEqual(session.world.slowRemaining, 5, accuracy: 1e-6)
        session.resumeFromPause()
        // 倒计时 3 秒也不扣徐行。
        _ = session.step(dt: 3)
        XCTAssertEqual(session.world.slowRemaining, 5, accuracy: 0.05)
        session.debugMutateWorld { $0.applyCaughtPower(.slow) }
        XCTAssertEqual(session.world.slowRemaining, 6, accuracy: 1e-9)
        session.debugMutateWorld { $0.slowRemaining = 0.01 }
        _ = session.step(dt: 0.02)
        XCTAssertEqual(session.world.slowRemaining, 0, accuracy: 1e-9)
        XCTAssertEqual(hypot(session.world.ball.vx, session.world.ball.vy), session.world.speed, accuracy: 1e-5)
    }

    func testFloorSavesTheFirstBallThenDisappears() {
        var world = BreakoutWorld.fresh(levelIndex: 1)
        world.serve()
        world.applyCaughtPower(.floor)
        world.applyCaughtPower(.floor)
        XCTAssertTrue(world.hasFloor)
        world.balls[0].x = world.field.width / 2
        world.balls[0].y = -0.01
        world.balls[0].vx = 0
        world.balls[0].vy = -world.speed
        let event = world.step(dt: 0.01)
        XCTAssertNotEqual(event, .lifeLost)
        XCTAssertFalse(world.hasFloor)
        XCTAssertEqual(world.balls.count, 1)
        XCTAssertGreaterThan(world.balls[0].vy, 0)
    }

    func testEffectsClearOnLifeLossAndDoNotCarryAcrossLevels() {
        let session = BreakoutSession()
        session.recordsUnlockedForTests(through: 2)
        _ = session.startRun(from: 2, replacingInProgress: true)
        session.debugMutateWorld { $0.applyCaughtPower(.expand) }
        session.debugMutateWorld { $0.applyCaughtPower(.sticky) }
        session.debugMutateWorld { $0.applyCaughtPower(.pierce) }
        session.debugMutateWorld { $0.applyCaughtPower(.slow) }
        session.debugMutateWorld { $0.applyCaughtPower(.floor) }
        session.debugMutateWorld { $0.applyCaughtPower(.split) }
        session.serve()
        XCTAssertTrue(session.world.isPaddleExpanded)
        session.debugMutateWorld { $0.balls = [] }
        _ = session.step(dt: 0.02)
        XCTAssertEqual(session.phase, .readyToServe)
        XCTAssertFalse(session.world.isPaddleExpanded)
        XCTAssertEqual(session.world.stickyCharges, 0)
        XCTAssertEqual(session.world.pierceRemaining, 0)
        XCTAssertEqual(session.world.slowRemaining, 0)
        XCTAssertFalse(session.world.hasFloor)
        XCTAssertEqual(session.world.balls.count, 1)
        XCTAssertEqual(session.world.balls[0].motion, .serving)

        session.debugMutateWorld { $0.applyCaughtPower(.expand) }
        session.debugClearAllBreakable()
        XCTAssertEqual(session.phase, .levelCleared)
        XCTAssertTrue(session.advanceToNextLevel())
        XCTAssertEqual(session.world.levelIndex, 3)
        XCTAssertFalse(session.world.isPaddleExpanded, "功能效果不得带入下一关")
    }

    func testRunSnapshotRestoresBallsTokenAndEffects() {
        let store = MemoryBreakoutStore()
        let session = BreakoutSession(store: store)
        _ = session.startRun(from: 1, replacingInProgress: true)
        session.serve()
        session.debugMutateWorld { $0.applyCaughtPower(.expand) }
        session.debugMutateWorld { $0.applyCaughtPower(.pierce) }
        session.debugMutateWorld { $0.applyCaughtPower(.slow) }
        session.debugMutateWorld { $0.debugDropToken(kind: .sticky, x: 120, y: 200) }
        session.persist()
        let restored = BreakoutSession(store: store, autoResume: true)
        XCTAssertEqual(restored.lastLoadResult, .restored)
        XCTAssertEqual(restored.world.balls.count, session.world.balls.count)
        XCTAssertTrue(restored.world.isPaddleExpanded)
        XCTAssertEqual(restored.world.pierceRemaining, 8)
        XCTAssertGreaterThan(restored.world.slowRemaining, 0)
        XCTAssertEqual(restored.world.token?.kind, .sticky)
        XCTAssertEqual(restored.world.token?.y ?? 0, 200, accuracy: 0.0001)
    }
}


final class BreakoutLevelPackTests: XCTestCase {
    /// 锁定的 v0.2 网格，供还原后的布局对照。
    private static let lockedMarks: [Int: [[String]]] = [
        3: [
            ["_", "_", "1", "2", "2", "1", "_", "_"],
            ["1", "1", "2", "2", "1", "1", "1"],
            ["1", "1", "2", "E", "2", "1", "1", "1"],
            ["1", "1", "1", "1", "1", "1", "1"],
            ["1", "1", "1", "1", "S", "1", "1", "1"]
        ],
        4: [
            ["2", "1", "1", "1", "1", "1", "1", "2"],
            ["1", "1", "1", "_", "1", "1", "1"],
            ["1", "1", "2", "C", "P", "2", "1", "1"],
            ["1", "1", "1", "_", "1", "1", "1"],
            ["2", "1", "1", "1", "W", "1", "1", "2"]
        ],
        5: [
            ["1", "2", "1", "U", "1", "2", "1", "1"],
            ["2", "1", "1", "1", "1", "2", "1"],
            ["E", "1", "2", "1", "1", "2", "1", "F"],
            ["1", "1", "U", "1", "U", "1", "1"],
            ["1", "2", "1", "S", "1", "2", "1", "1"]
        ],
        6: [
            ["2", "2", "1", "U", "U", "1", "2", "2"],
            ["1", "2", "_", "_", "_", "2", "1"],
            ["P", "2", "1", "1", "1", "1", "2", "C"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["1", "1", "2", "S", "2", "1", "1", "F"],
            ["1", "1", "E", "1", "W", "1", "1"]
        ],
        7: [
            ["2", "U", "2", "1", "1", "2", "U", "2"],
            ["2", "1", "1", "1", "1", "2", "1"],
            ["1", "2", "U", "1", "1", "U", "2", "1"],
            ["E", "1", "2", "2", "1", "C", "1"],
            ["S", "1", "2", "1", "1", "2", "1", "P"],
            ["1", "2", "1", "F", "1", "2", "W"]
        ],
        8: [
            ["2", "2", "U", "2", "2", "U", "2", "1"],
            ["1", "2", "1", "_", "2", "1", "2"],
            ["U", "1", "2", "1", "1", "2", "1", "U"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["P", "2", "1", "2", "2", "1", "2", "C"],
            ["S", "1", "1", "E", "1", "1", "F"],
            ["1", "1", "2", "W", "2", "1", "1", "1"]
        ],
        9: [
            ["2", "2", "2", "U", "U", "2", "2", "2"],
            ["2", "1", "_", "_", "_", "1", "2"],
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["1", "2", "U", "1", "U", "2", "1"],
            ["2", "1", "1", "P", "1", "1", "1", "2"],
            ["S", "2", "2", "2", "2", "C", "1"],
            ["E", "1", "1", "W", "1", "1", "1", "F"]
        ],
        10: [
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["2", "U", "2", "1", "2", "U", "2"],
            ["1", "2", "1", "U", "U", "1", "2", "1"],
            ["2", "_", "_", "1", "_", "_", "2"],
            ["2", "1", "2", "P", "2", "1", "2", "C"],
            ["2", "2", "1", "2", "1", "2", "2"],
            ["S", "E", "1", "W", "1", "1", "F", "1"]
        ],
        11: [
            ["1", "2", "2", "2", "2", "2", "2", "1"],
            ["U", "2", "2", "2", "2", "2", "U"],
            ["1", "U", "_", "_", "_", "_", "U", "1"],
            ["2", "2", "U", "2", "U", "2", "2"],
            ["P", "2", "1", "1", "1", "1", "2", "C"],
            ["2", "2", "2", "2", "2", "2", "2"],
            ["S", "1", "E", "W", "1", "F", "1", "1"]
        ],
        12: [
            ["2", "2", "U", "2", "2", "U", "2", "2"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["_", "_", "1", "1", "1", "_", "_"],
            ["2", "2", "P", "2", "2", "C", "2", "2"],
            ["S", "2", "2", "2", "2", "2", "E"],
            ["2", "1", "W", "1", "1", "F", "1", "2"]
        ]
    ]

    func testLevels3to12MatchLockedMarksAndPerfectScores() {
        let expectedScores: [Int: Int] = [
            3: 2000, 4: 2100, 5: 2150, 6: 2500, 7: 2750,
            8: 3200, 9: 3200, 10: 3200, 11: 3400, 12: 3400
        ]
        for level in 3...12 {
            let marks = BreakoutLevels.marks(levelIndex: level)
            XCTAssertEqual(marks, Self.lockedMarks[level], "第 \(level) 关网格应与 v0.2 锁定稿一致")
            let bricks = BreakoutLevels.layout(levelIndex: level, field: BreakoutField())
            let counts = BreakoutLevels.inspect(bricks)
            let computed = counts.oneHit * BreakoutCatalog.oneHitScore
                + counts.power * BreakoutCatalog.oneHitScore
                + counts.twoHit * BreakoutCatalog.twoHitTotalScore
            XCTAssertEqual(computed, expectedScores[level])
            XCTAssertEqual(BreakoutLevels.perfectScore(levelIndex: level), expectedScores[level])
            let powers = Set(bricks.compactMap(\.power))
            XCTAssertEqual(powers.count, bricks.filter { $0.kind == .power }.count, "每关功能砖各至多一块")
            XCTAssertTrue(powers.isSubset(of: Set(BreakoutPowerKind.allCases)))
        }
        XCTAssertEqual((1...12).reduce(0) { $0 + BreakoutLevels.perfectScore(levelIndex: $1) }, 32100)
    }

    func testEachDeliveredLevelIsSolvableAndScoresPerfect() {
        for level in 1...12 {
            let session = BreakoutSession()
            session.recordsUnlockedForTests(through: level)
            XCTAssertTrue(session.startRun(from: level, replacingInProgress: true))
            session.debugClearAllBreakable()
            XCTAssertEqual(session.levelScore, BreakoutLevels.perfectScore(levelIndex: level), "第 \(level) 关可解且满分")
            XCTAssertFalse(session.world.bricks.contains { $0.kind.isBreakable && !$0.isDestroyed })
            if level == 12 {
                XCTAssertEqual(session.phase, .allComplete)
                XCTAssertEqual(session.clearAction, .allComplete)
                XCTAssertFalse(session.advanceToNextLevel())
            } else {
                XCTAssertEqual(session.phase, .levelCleared)
                XCTAssertEqual(session.clearAction, .nextLevel)
            }
        }
    }

    func testPerfectTripFromLevel1EndsOnlyAtLevel12() {
        let session = BreakoutSession()
        XCTAssertTrue(session.startRun(from: 1, replacingInProgress: true))
        var expectedTrip = 0
        for level in 1...12 {
            if level > 1 {
                XCTAssertTrue(session.advanceToNextLevel())
                XCTAssertEqual(session.world.levelIndex, level)
            }
            session.debugClearAllBreakable()
            expectedTrip += BreakoutLevels.perfectScore(levelIndex: level)
            XCTAssertEqual(session.levelScore, BreakoutLevels.perfectScore(levelIndex: level))
            XCTAssertEqual(session.tripScore, expectedTrip)
            if level < 12 {
                XCTAssertEqual(session.phase, .levelCleared)
                XCTAssertNil(session.records.tripBest)
            }
        }
        XCTAssertEqual(session.phase, .allComplete)
        XCTAssertEqual(session.tripScore, 32100)
        XCTAssertEqual(session.records.tripBest, 32100)
        XCTAssertTrue(session.records.isUnlocked(12))
        XCTAssertFalse(session.records.isUnlocked(13))
    }

    func testClearedLevel2RecordsUnlockLevel3OnLoad() {
        let store = MemoryBreakoutStore()
        let stale = BreakoutRecords(levelBests: [2: 2200], tripBest: 2200, unlockedThrough: 2)
        store.setData(try! JSONEncoder().encode(stale), forKey: BreakoutStorageKey.records)
        let session = BreakoutSession(store: store)
        XCTAssertEqual(session.records.unlockedThrough, 3)
        XCTAssertTrue(session.records.isUnlocked(3))
        XCTAssertTrue(session.startRun(from: 3, replacingInProgress: true))
        XCTAssertEqual(session.world.levelIndex, 3)
    }

    func testClearingOnlyLevel1DoesNotUnlockLevel3() {
        let session = BreakoutSession()
        XCTAssertTrue(session.startRun(from: 1, replacingInProgress: true))
        session.debugClearAllBreakable()
        XCTAssertTrue(session.records.isUnlocked(2))
        XCTAssertFalse(session.records.isUnlocked(3))
        XCTAssertFalse(session.startRun(from: 3, replacingInProgress: true))
    }

    func testStartingANewRunDoesNotRelockLaterLevels() {
        let session = BreakoutSession()
        XCTAssertTrue(session.startRun(from: 1, replacingInProgress: true))
        session.debugClearAllBreakable()
        XCTAssertTrue(session.advanceToNextLevel())
        session.debugClearAllBreakable()
        XCTAssertTrue(session.records.isUnlocked(3))
        XCTAssertEqual(session.records.levelBest(1), 2000)
        XCTAssertEqual(session.records.levelBest(2), 2200)

        XCTAssertTrue(session.startRun(from: 1, replacingInProgress: true))
        XCTAssertEqual(session.world.levelIndex, 1)
        XCTAssertTrue(session.records.isUnlocked(2), "另开一局不得把已解锁关重新锁上")
        XCTAssertTrue(session.records.isUnlocked(3), "另开一局不得把已解锁关重新锁上")
        XCTAssertEqual(session.records.levelBest(1), 2000)
        XCTAssertEqual(session.records.levelBest(2), 2200)
    }
}
