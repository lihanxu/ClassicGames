import Foundation

/// 纯函数式物理世界：确定、无随机，可逐步重放。
public struct BreakoutWorld: Equatable, Codable, Sendable {
    public var field: BreakoutField
    public var paddle: BreakoutPaddle
    public var balls: [BreakoutBall]
    public var bricks: [BreakoutBrick]
    public var levelIndex: Int
    /// 当时未经徐行倍率的公式球速。
    public var speed: Double
    public var brokenThisLife: Int
    public var token: BreakoutToken?
    public var stickyCharges: Int
    public var pierceRemaining: Int
    public var slowRemaining: Double
    public var hasFloor: Bool
    public var nextSpawnIndex: Int
    /// 本帧待播音效；不入存档，不参与相等比较。
    public var sfx = BreakoutSFXBuffer()

    enum CodingKeys: String, CodingKey {
        case field, paddle, balls, ball, bricks, levelIndex, speed, brokenThisLife
        case token, stickyCharges, pierceRemaining, slowRemaining, hasFloor, nextSpawnIndex
    }

    /// 兼容旧代码与单测：场上生成序第一颗球。
    public var ball: BreakoutBall {
        get { balls.first ?? BreakoutBall(x: 0, y: 0, radius: field.ballRadius) }
        set {
            if balls.isEmpty {
                balls = [newValue]
            } else {
                balls[0] = newValue
            }
        }
    }

    /// 场上没有飞行中的球。粘着 / 待发仍算「有球」。
    public var awaitingServe: Bool {
        !balls.contains { $0.motion == .flying }
    }

    public var hasStuckBall: Bool {
        balls.contains { $0.motion == .stuck }
    }

    public var needsResumeCountdown: Bool {
        balls.contains { $0.motion == .flying } || token != nil
    }

    public var isPaddleExpanded: Bool {
        paddle.width >= BreakoutCatalog.expandedPaddleWidth - 0.5
    }

    public var effectiveSpeed: Double {
        speed * (slowRemaining > 0 ? BreakoutCatalog.slowFactor : 1)
    }

    public static func fresh(levelIndex: Int, field: BreakoutField = BreakoutField(), paddleX: Double? = nil) -> BreakoutWorld {
        let paddle = BreakoutPaddle(
            x: field.clampPaddleX(paddleX ?? field.width / 2),
            y: field.paddleCenterY,
            width: field.paddleWidth,
            height: field.paddleHeight
        )
        var world = BreakoutWorld(
            field: field,
            paddle: paddle,
            balls: [],
            bricks: BreakoutLevels.layout(levelIndex: levelIndex, field: field),
            levelIndex: levelIndex,
            speed: field.levelSpeed(levelIndex: levelIndex),
            brokenThisLife: 0,
            token: nil,
            stickyCharges: 0,
            pierceRemaining: 0,
            slowRemaining: 0,
            hasFloor: false,
            nextSpawnIndex: 1
        )
        world.resetLifeOrLevelBall()
        return world
    }

    public init(
        field: BreakoutField,
        paddle: BreakoutPaddle,
        balls: [BreakoutBall],
        bricks: [BreakoutBrick],
        levelIndex: Int,
        speed: Double,
        brokenThisLife: Int,
        token: BreakoutToken? = nil,
        stickyCharges: Int = 0,
        pierceRemaining: Int = 0,
        slowRemaining: Double = 0,
        hasFloor: Bool = false,
        nextSpawnIndex: Int = 1,
        sfx: BreakoutSFXBuffer = BreakoutSFXBuffer()
    ) {
        self.field = field
        self.paddle = paddle
        self.balls = balls
        self.bricks = bricks
        self.levelIndex = levelIndex
        self.speed = speed
        self.brokenThisLife = brokenThisLife
        self.token = token
        self.stickyCharges = stickyCharges
        self.pierceRemaining = pierceRemaining
        self.slowRemaining = slowRemaining
        self.hasFloor = hasFloor
        self.nextSpawnIndex = nextSpawnIndex
        self.sfx = sfx
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        field = try c.decode(BreakoutField.self, forKey: .field)
        paddle = try c.decode(BreakoutPaddle.self, forKey: .paddle)
        bricks = try c.decode([BreakoutBrick].self, forKey: .bricks)
        levelIndex = try c.decode(Int.self, forKey: .levelIndex)
        speed = try c.decode(Double.self, forKey: .speed)
        brokenThisLife = try c.decode(Int.self, forKey: .brokenThisLife)
        token = try c.decodeIfPresent(BreakoutToken.self, forKey: .token)
        stickyCharges = try c.decodeIfPresent(Int.self, forKey: .stickyCharges) ?? 0
        pierceRemaining = try c.decodeIfPresent(Int.self, forKey: .pierceRemaining) ?? 0
        slowRemaining = try c.decodeIfPresent(Double.self, forKey: .slowRemaining) ?? 0
        hasFloor = try c.decodeIfPresent(Bool.self, forKey: .hasFloor) ?? false
        if let saved = try c.decodeIfPresent([BreakoutBall].self, forKey: .balls), !saved.isEmpty {
            balls = saved.sorted { $0.spawnIndex < $1.spawnIndex }
        } else if let old = try c.decodeIfPresent(BreakoutBall.self, forKey: .ball) {
            balls = [old]
        } else {
            balls = []
        }
        nextSpawnIndex = try c.decodeIfPresent(Int.self, forKey: .nextSpawnIndex) ?? ((balls.map(\.spawnIndex).max() ?? -1) + 1)
        sfx = BreakoutSFXBuffer()
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(field, forKey: .field)
        try c.encode(paddle, forKey: .paddle)
        try c.encode(balls, forKey: .balls)
        try c.encode(bricks, forKey: .bricks)
        try c.encode(levelIndex, forKey: .levelIndex)
        try c.encode(speed, forKey: .speed)
        try c.encode(brokenThisLife, forKey: .brokenThisLife)
        try c.encodeIfPresent(token, forKey: .token)
        try c.encode(stickyCharges, forKey: .stickyCharges)
        try c.encode(pierceRemaining, forKey: .pierceRemaining)
        try c.encode(slowRemaining, forKey: .slowRemaining)
        try c.encode(hasFloor, forKey: .hasFloor)
        try c.encode(nextSpawnIndex, forKey: .nextSpawnIndex)
    }

    public mutating func seatBallOnPaddle() {
        let seated = BreakoutBall(
            x: paddle.x,
            y: paddle.maxY + field.ballRadius,
            vx: 0,
            vy: 0,
            radius: field.ballRadius,
            spawnIndex: 0,
            motion: .serving
        )
        balls = [seated]
        nextSpawnIndex = 1
    }

    public mutating func movePaddle(toX x: Double) {
        paddle.x = field.clampPaddleX(x, width: paddle.width)
        paddle.y = field.paddleCenterY
        paddle.height = field.paddleHeight
        for i in balls.indices {
            switch balls[i].motion {
            case .serving:
                balls[i].x = paddle.x
                balls[i].y = paddle.maxY + balls[i].radius
                balls[i].stuckOffsetX = 0
            case .stuck:
                let clamped = min(max(paddle.x + balls[i].stuckOffsetX, paddle.minX), paddle.maxX)
                balls[i].stuckOffsetX = clamped - paddle.x
                balls[i].x = clamped
                balls[i].y = paddle.maxY + balls[i].radius
            case .flying:
                break
            }
        }
    }

    /// 点按：先发待发球（15°），否则按生成序发第一颗粘着球。
    public mutating func serve() {
        if let index = balls.firstIndex(where: { $0.motion == .serving }) {
            let theta = BreakoutCatalog.serveAngleDegrees * .pi / 180
            let mag = effectiveSpeed
            balls[index].vx = sin(theta) * mag
            balls[index].vy = cos(theta) * mag
            balls[index].motion = .flying
            emitSFX(.serve)
            return
        }
        if let index = balls.firstIndex(where: { $0.motion == .stuck }) {
            launchStuckBall(at: index)
            emitSFX(.serve)
        }
    }

    public mutating func emitSFX(_ kind: BreakoutSFXKind) {
        sfx.cues.append(kind)
    }

    public mutating func takeSFXCues() -> [BreakoutSFXKind] {
        let cues = sfx.cues
        sfx.cues = []
        return cues
    }

    public var remainingBreakable: Int {
        bricks.filter { $0.kind.isBreakable && !$0.isDestroyed }.count
    }

    public var isLevelClear: Bool { remainingBreakable == 0 }

    public mutating func hitBrick(id: Int) -> BreakoutHitResult {
        guard let index = bricks.firstIndex(where: { $0.id == id && !$0.isDestroyed }) else {
            return .none
        }
        return applyHit(at: index)
    }

    /// 推进 dt 秒。处理序：徐行计时 → 按生成序飞球 → 生成/替换信物 → 信物下落 → 全场无球才扣命。
    public mutating func step(dt: Double) -> BreakoutStepEvent {
        guard dt > 0 else { return .none }
        var scoredPoints = 0
        var destroyedAny = false
        var tokenEvent: BreakoutStepEvent = .none
        var pendingTokens: [BreakoutToken] = []

        tickSlow(dt: dt)

        let spawnOrder = balls.map(\.spawnIndex).sorted()
        let radius = field.ballRadius
        let maxStep = radius / max(speed, 1)
        for spawn in spawnOrder {
            guard let index = balls.firstIndex(where: { $0.spawnIndex == spawn && $0.motion == .flying }) else { continue }
            var remaining = dt
            var lost = false
            while remaining > 1e-12, !lost, balls.indices.contains(index), balls[index].motion == .flying {
                let slice = min(remaining, max(maxStep, 1.0 / 480))
                remaining -= slice
                let result = stepBall(at: index, dt: slice)
                switch result.event {
                case .none:
                    break
                case .scored(let points, let destroyed):
                    scoredPoints += points
                    if destroyed { destroyedAny = true }
                case .lifeLost:
                    // 单球离场，等本帧结束后再判断是否扣命。
                    lost = true
                case .levelCleared(let points):
                    scoredPoints += points
                    token = nil
                    freezeAllBalls()
                    emitSFX(.levelClear)
                    return .levelCleared(points: scoredPoints)
                case .tokenCaught, .tokenMissed:
                    break
                }
                pendingTokens.append(contentsOf: result.tokens)
            }
        }

        if isLevelClear {
            token = nil
            freezeAllBalls()
            emitSFX(.levelClear)
            return .levelCleared(points: scoredPoints)
        }

        if !pendingTokens.isEmpty {
            token = pendingTokens.last
        }

        if token != nil {
            tokenEvent = stepToken(dt: dt)
        }

        if !hasAnyBall {
            clearEffectsForNewLife()
            emitSFX(.lifeLost)
            return .lifeLost
        }

        switch tokenEvent {
        case .tokenCaught, .tokenMissed:
            return tokenEvent
        default:
            if scoredPoints > 0 {
                return .scored(points: scoredPoints, destroyed: destroyedAny)
            }
            return .none
        }
    }

    private var hasAnyBall: Bool { !balls.isEmpty }

    private mutating func freezeAllBalls() {
        for i in balls.indices {
            balls[i].vx = 0
            balls[i].vy = 0
            if balls[i].motion == .flying {
                balls[i].motion = .serving
            }
        }
    }

    private mutating func tickSlow(dt: Double) {
        guard slowRemaining > 0 else { return }
        slowRemaining -= dt
        if slowRemaining <= 0 {
            slowRemaining = 0
            rescaleFlyingBalls(to: speed)
        }
    }

    private mutating func rescaleFlyingBalls(to mag: Double) {
        for i in balls.indices where balls[i].motion == .flying {
            let current = hypot(balls[i].vx, balls[i].vy)
            guard current > 0, mag > 0 else { continue }
            let scale = mag / current
            balls[i].vx *= scale
            balls[i].vy *= scale
        }
    }

    private struct BallStepResult {
        var event: BreakoutStepEvent
        var tokens: [BreakoutToken]
    }

    private mutating func stepBall(at index: Int, dt: Double) -> BallStepResult {
        balls[index].x += balls[index].vx * dt
        balls[index].y += balls[index].vy * dt

        resolveWalls(at: index)

        var tokens: [BreakoutToken] = []
        var scored: BreakoutStepEvent = .none

        // 可击碎砖（含穿透）→ 不可击碎砖。同一时刻可能重叠多块，按数组序稳定处理。
        if let hitIndex = firstOverlappingBrick(for: index) {
            let brick = bricks[hitIndex]
            let isBreakable = brick.kind.isBreakable
            let alreadyPiercing = balls[index].piercingIDs.contains(brick.id)
            if isBreakable, pierceRemaining > 0 || alreadyPiercing {
                if !alreadyPiercing {
                    pierceRemaining = max(0, pierceRemaining - 1)
                    balls[index].piercingIDs.append(brick.id)
                    let hit = applyHit(at: hitIndex)
                    if case .scored(let points, let destroyed) = hit {
                        scored = .scored(points: points, destroyed: destroyed)
                        if destroyed, let token = tokenForDestroyedBrick(hitIndex, kind: brick.kind, power: brick.power, midX: brick.midX, midY: brick.midY) {
                            tokens.append(token)
                        }
                    }
                    if isLevelClear {
                        return BallStepResult(event: .levelCleared(points: scoreFrom(scored)), tokens: tokens)
                    }
                }
            } else {
                resolveBrickCollision(ballIndex: index, brickIndex: hitIndex)
                let hit = applyHit(at: hitIndex)
                if case .scored(let points, let destroyed) = hit {
                    scored = .scored(points: points, destroyed: destroyed)
                    if destroyed, let token = tokenForDestroyedBrick(hitIndex, kind: brick.kind, power: brick.power, midX: brick.midX, midY: brick.midY) {
                        tokens.append(token)
                    }
                }
                if isLevelClear {
                    return BallStepResult(event: .levelCleared(points: scoreFrom(scored)), tokens: tokens)
                }
            }
        }
        // 离开已穿透的砖后清除标记。
        if balls.indices.contains(index) {
            let ids = balls[index].piercingIDs
            balls[index].piercingIDs = ids.filter { id in
                guard let b = bricks.first(where: { $0.id == id }), !b.isDestroyed else { return false }
                return overlaps(balls[index], b)
            }
        }

        if overlapsPaddle(at: index) {
            if stickyCharges > 0, balls[index].motion == .flying {
                stickBall(at: index)
                emitSFX(.paddleHit)
            } else {
                resolvePaddleBounce(at: index)
                emitSFX(.paddleHit)
            }
        }

        if balls.indices.contains(index), balls[index].motion == .flying,
           field.ballHitsLoseEdge(y: balls[index].y, radius: balls[index].radius) {
            if hasFloor {
                bounceOffFloor(at: index)
                hasFloor = false
                emitSFX(.paddleHit)
            } else {
                balls.remove(at: index)
                return BallStepResult(event: .lifeLost, tokens: tokens)
            }
        }

        return BallStepResult(event: scored, tokens: tokens)
    }

    private func scoreFrom(_ event: BreakoutStepEvent) -> Int {
        if case .scored(let points, _) = event { return points }
        if case .levelCleared(let points) = event { return points }
        return 0
    }

    private func tokenForDestroyedBrick(_ index: Int, kind: BreakoutBrickKind, power: BreakoutPowerKind?, midX: Double, midY: Double) -> BreakoutToken? {
        // applyHit 已把砖标为击碎；用传入的击碎前类型。
        guard kind == .power, let power else { return nil }
        return BreakoutToken(kind: power, x: midX, y: midY)
    }

    private mutating func stepToken(dt: Double) -> BreakoutStepEvent {
        guard var current = token else { return .none }
        current.y -= field.tokenFallSpeed * dt
        if tokenCaught(current) {
            token = nil
            applyCaughtPower(current.kind)
            emitSFX(.tokenCatch)
            return .tokenCaught(current.kind)
        }
        if current.y < field.innerMinY {
            token = nil
            return .tokenMissed
        }
        token = current
        return .none
    }

    private func tokenCaught(_ token: BreakoutToken) -> Bool {
        let inX = token.x >= paddle.minX && token.x <= paddle.maxX
        let inY = token.y >= paddle.minY && token.y <= paddle.maxY
        return inX && inY
    }

    public mutating func applyCaughtPower(_ kind: BreakoutPowerKind) {
        switch kind {
        case .split:
            splitBalls()
        case .expand:
            expandPaddle()
        case .sticky:
            stickyCharges = BreakoutCatalog.stickyCharges
        case .pierce:
            pierceRemaining = BreakoutCatalog.pierceHits
        case .slow:
            slowRemaining = BreakoutCatalog.slowDuration
            rescaleFlyingBalls(to: effectiveSpeed)
        case .floor:
            if !hasFloor {
                hasFloor = true
            }
        }
    }

    private mutating func expandPaddle() {
        guard !isPaddleExpanded else { return }
        paddle.width = BreakoutCatalog.expandedPaddleWidth
        paddle.x = field.clampPaddleX(paddle.x, width: paddle.width)
        for i in balls.indices where balls[i].motion == .stuck || balls[i].motion == .serving {
            let clamped = min(max(paddle.x + balls[i].stuckOffsetX, paddle.minX), paddle.maxX)
            balls[i].stuckOffsetX = clamped - paddle.x
            balls[i].x = balls[i].motion == .serving ? paddle.x : clamped
            balls[i].y = paddle.maxY + balls[i].radius
        }
    }

    private mutating func splitBalls() {
        let living = balls
        guard living.count < BreakoutCatalog.maxBalls else { return }
        let needed = BreakoutCatalog.maxBalls - living.count
        if living.count == 1, let source = living.first, source.motion == .flying {
            let base = source
            let minus = spawnedBall(from: base, rotateDegrees: -BreakoutCatalog.splitAngleDegrees)
            let plus = spawnedBall(from: base, rotateDegrees: BreakoutCatalog.splitAngleDegrees)
            balls.append(minus)
            if needed > 1 {
                balls.append(plus)
            }
            return
        }
        // 补 1 球到上限：优先生成序第一颗飞行球，否则第一颗粘着球。
        let sourceIndex: Int?
        if let i = balls.indices.sorted(by: { balls[$0].spawnIndex < balls[$1].spawnIndex }).first(where: { balls[$0].motion == .flying }) {
            sourceIndex = i
        } else {
            sourceIndex = balls.indices.sorted(by: { balls[$0].spawnIndex < balls[$1].spawnIndex }).first(where: { balls[$0].motion == .stuck || balls[$0].motion == .serving })
        }
        guard let sourceIndex else { return }
        let source = balls[sourceIndex]
        if source.motion == .flying {
            balls.append(spawnedBall(from: source, rotateDegrees: BreakoutCatalog.splitAngleDegrees))
        } else {
            var probe = source
            let bounce = paddleLaunchVelocity(hitX: probe.x, incomingVX: probe.vx, speed: effectiveSpeed)
            probe.vx = bounce.vx
            probe.vy = bounce.vy
            var spawned = spawnedBall(from: probe, rotateDegrees: BreakoutCatalog.splitAngleDegrees)
            applyAntiStuck(&spawned)
            // 粘着待发源球再套 10° 下限已包含在出射公式里；然后防卡死。
            spawned.motion = .flying
            balls.append(spawned)
        }
    }

    private mutating func spawnedBall(from source: BreakoutBall, rotateDegrees: Double) -> BreakoutBall {
        var next = source
        next.spawnIndex = nextSpawnIndex
        nextSpawnIndex += 1
        let heading = atan2(source.vx, source.vy)
        let mag = max(hypot(source.vx, source.vy), effectiveSpeed)
        let angle = heading + rotateDegrees * .pi / 180
        next.vx = sin(angle) * mag
        next.vy = cos(angle) * mag
        next.motion = .flying
        next.piercingIDs = []
        next.stuckOffsetX = 0
        applyAntiStuck(&next)
        return next
    }

    private mutating func resolveWalls(at index: Int) {
        var bounced = false
        if balls[index].x - balls[index].radius < field.innerMinX {
            balls[index].x = field.innerMinX + balls[index].radius
            balls[index].vx = abs(balls[index].vx)
            bounced = true
        } else if balls[index].x + balls[index].radius > field.innerMaxX {
            balls[index].x = field.innerMaxX - balls[index].radius
            balls[index].vx = -abs(balls[index].vx)
            bounced = true
        }
        if balls[index].y + balls[index].radius > field.innerMaxY {
            balls[index].y = field.innerMaxY - balls[index].radius
            balls[index].vy = -abs(balls[index].vy)
            bounced = true
        }
        if bounced {
            applyAntiStuck(&balls[index])
        }
    }

    private mutating func bounceOffFloor(at index: Int) {
        let trayTop = field.innerMinY + field.trayHeight
        balls[index].y = trayTop + balls[index].radius + 0.01
        balls[index].vy = abs(balls[index].vy)
        applyAntiStuck(&balls[index])
        if balls[index].vy < 0 {
            balls[index].vy = abs(balls[index].vy)
        }
    }

    private func firstOverlappingBrick(for ballIndex: Int) -> Int? {
        let ball = balls[ballIndex]
        // 先可击碎，再不可击碎，同组按数组序。
        if let i = bricks.indices.first(where: { !bricks[$0].isDestroyed && bricks[$0].kind.isBreakable && overlaps(ball, bricks[$0]) }) {
            return i
        }
        return bricks.indices.first(where: { !bricks[$0].isDestroyed && bricks[$0].kind == .unbreakable && overlaps(ball, bricks[$0]) })
    }

    private func overlaps(_ ball: BreakoutBall, _ brick: BreakoutBrick) -> Bool {
        let closestX = min(max(ball.x, brick.minX), brick.maxX)
        let closestY = min(max(ball.y, brick.minY), brick.maxY)
        let dx = ball.x - closestX
        let dy = ball.y - closestY
        return dx * dx + dy * dy <= ball.radius * ball.radius
    }

    private mutating func resolveBrickCollision(ballIndex: Int, brickIndex: Int) {
        let brick = bricks[brickIndex]
        var ball = balls[ballIndex]
        let closestX = min(max(ball.x, brick.minX), brick.maxX)
        let closestY = min(max(ball.y, brick.minY), brick.maxY)
        var nx = ball.x - closestX
        var ny = ball.y - closestY
        var length = hypot(nx, ny)
        if length < 1e-9 {
            let fromLeft = abs(ball.x - brick.minX)
            let fromRight = abs(brick.maxX - ball.x)
            let fromBottom = abs(ball.y - brick.minY)
            let fromTop = abs(brick.maxY - ball.y)
            let minEdge = min(fromLeft, fromRight, fromBottom, fromTop)
            if minEdge == fromLeft { nx = -1; ny = 0 }
            else if minEdge == fromRight { nx = 1; ny = 0 }
            else if minEdge == fromBottom { nx = 0; ny = -1 }
            else { nx = 0; ny = 1 }
            length = 1
        }
        nx /= length
        ny /= length
        let overlap = ball.radius - length
        if overlap > 0 {
            ball.x += nx * (overlap + 0.01)
            ball.y += ny * (overlap + 0.01)
        }
        let vn = ball.vx * nx + ball.vy * ny
        if vn < 0 {
            ball.vx -= 2 * vn * nx
            ball.vy -= 2 * vn * ny
        }
        applyAntiStuck(&ball)
        balls[ballIndex] = ball
    }

    private func overlapsPaddle(at index: Int) -> Bool {
        let ball = balls[index]
        guard ball.motion == .flying else { return false }
        guard ball.vy <= 0 || ball.y <= paddle.maxY + ball.radius else { return false }
        let closestX = min(max(ball.x, paddle.minX), paddle.maxX)
        let closestY = min(max(ball.y, paddle.minY), paddle.maxY)
        let dx = ball.x - closestX
        let dy = ball.y - closestY
        return dx * dx + dy * dy <= ball.radius * ball.radius
    }

    private mutating func stickBall(at index: Int) {
        let speedNow = hypot(balls[index].vx, balls[index].vy)
        balls[index].stuckSpeed = speedNow > 0 ? speedNow : effectiveSpeed
        balls[index].stuckOffsetX = balls[index].x - paddle.x
        let clamped = min(max(balls[index].x, paddle.minX), paddle.maxX)
        balls[index].stuckOffsetX = clamped - paddle.x
        balls[index].x = clamped
        balls[index].y = paddle.maxY + balls[index].radius
        balls[index].vx = 0
        balls[index].vy = 0
        balls[index].motion = .stuck
        stickyCharges = max(0, stickyCharges - 1)
    }

    private mutating func launchStuckBall(at index: Int) {
        let mag: Double = {
            if balls[index].stuckSpeed > 0 { return balls[index].stuckSpeed }
            return effectiveSpeed
        }()
        let vel = paddleLaunchVelocity(hitX: balls[index].x, incomingVX: 0, speed: mag)
        balls[index].vx = vel.vx
        balls[index].vy = vel.vy
        balls[index].y = paddle.maxY + balls[index].radius + 0.01
        balls[index].motion = .flying
        applyAntiStuck(&balls[index])
    }

    private func paddleLaunchVelocity(hitX: Double, incomingVX: Double, speed mag: Double) -> (vx: Double, vy: Double) {
        let half = paddle.width / 2
        let t = min(max((hitX - paddle.x) / half, -1), 1)
        var theta = t * BreakoutCatalog.paddleAngleMaxDegrees
        if abs(theta) < BreakoutCatalog.paddleMinAngleDegrees {
            let sign: Double
            if t != 0 {
                sign = t > 0 ? 1 : -1
            } else {
                sign = incomingVX > 0 ? -1 : 1
            }
            theta = sign * BreakoutCatalog.paddleMinAngleDegrees
        }
        let radians = theta * .pi / 180
        return (sin(radians) * mag, cos(radians) * mag)
    }

    private mutating func resolvePaddleBounce(at index: Int) {
        let mag = max(hypot(balls[index].vx, balls[index].vy), effectiveSpeed)
        let vel = paddleLaunchVelocity(hitX: balls[index].x, incomingVX: balls[index].vx, speed: mag)
        balls[index].vx = vel.vx
        balls[index].vy = vel.vy
        balls[index].y = paddle.maxY + balls[index].radius + 0.01
    }

    public mutating func debugBounceOffPaddle() {
        if balls.isEmpty { return }
        resolvePaddleBounce(at: 0)
    }

    public mutating func applyAntiStuck() {
        if balls.isEmpty { return }
        applyAntiStuck(&balls[0])
    }

    public func applyAntiStuck(_ ball: inout BreakoutBall) {
        let mag = hypot(ball.vx, ball.vy)
        guard mag > 0 else { return }
        let minAngle = BreakoutCatalog.antiStuckDegrees * .pi / 180
        let fromHorizontal = atan2(abs(ball.vy), abs(ball.vx))
        guard fromHorizontal < minAngle else { return }
        let signX: Double = ball.vx >= 0 ? 1 : -1
        let signY: Double = ball.vy == 0 ? -1 : (ball.vy > 0 ? 1 : -1)
        ball.vx = cos(minAngle) * mag * signX
        ball.vy = sin(minAngle) * mag * signY
    }

    private mutating func applyHit(at index: Int) -> BreakoutHitResult {
        let kind = bricks[index].kind
        switch kind {
        case .unbreakable:
            emitSFX(.brickUnbreakable)
            return .unbreakable
        case .oneHit, .power:
            bricks[index].hitsRemaining = 0
            registerDestroyedBrick()
            emitSFX(.brickBreak)
            return .scored(points: BreakoutCatalog.oneHitScore, destroyed: true)
        case .twoHit:
            if bricks[index].hitsRemaining >= 2 {
                bricks[index].hitsRemaining = 1
                emitSFX(.brickTwoHit)
                return .scored(points: BreakoutCatalog.twoHitFirstScore, destroyed: false)
            } else if bricks[index].hitsRemaining == 1 {
                bricks[index].hitsRemaining = 0
                registerDestroyedBrick()
                emitSFX(.brickBreak)
                return .scored(
                    points: BreakoutCatalog.twoHitBreakScore + BreakoutCatalog.twoHitBreakBonus,
                    destroyed: true
                )
            }
            return .none
        }
    }

    private mutating func registerDestroyedBrick() {
        brokenThisLife += 1
        if brokenThisLife % 5 == 0 {
            let capped = field.lifeSpeedCap(levelIndex: levelIndex)
            speed = min(speed * 1.05, capped)
            rescaleFlyingBalls(to: effectiveSpeed)
        }
    }

    /// 丢掉一命或进新关：清效果，单球待发，速度回到 V_level。
    public mutating func resetLifeOrLevelBall() {
        speed = field.levelSpeed(levelIndex: levelIndex)
        brokenThisLife = 0
        clearEffectsForNewLife()
        paddle.width = field.paddleWidth
        paddle.x = field.clampPaddleX(paddle.x, width: paddle.width)
        seatBallOnPaddle()
    }

    public mutating func clearEffectsForNewLife() {
        token = nil
        stickyCharges = 0
        pierceRemaining = 0
        slowRemaining = 0
        hasFloor = false
        paddle.width = field.paddleWidth
        paddle.x = field.clampPaddleX(paddle.x, width: paddle.width)
    }

    // MARK: - Test hooks

    public mutating func debugDropToken(kind: BreakoutPowerKind, x: Double, y: Double) {
        token = BreakoutToken(kind: kind, x: x, y: y)
    }
}
