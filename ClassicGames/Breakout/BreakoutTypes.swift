import Foundation

/// 打砖块规则常量与场地几何。坐标原点在场地左下角，+X 向右，+Y 向上。
public struct BreakoutField: Equatable, Codable, Sendable {
    public var width: Double
    public var height: Double
    public var wall: Double
    /// 设计基线锁定的逻辑尺寸（pt）。
    public var sideMargin: Double
    public var brickGap: Double
    public var brickWidth: Double
    public var brickHeight: Double
    public var topBrickMargin: Double
    public var paddleWidth: Double
    public var paddleHeight: Double
    /// 底框内唇到挡板底边的距离。
    public var paddleBottomInset: Double
    public var ballRadius: Double

    public init(
        width: Double = 328,
        height: Double = 524,
        wall: Double? = nil
    ) {
        self.width = width
        self.height = height
        self.wall = wall ?? 4
        self.sideMargin = 5.5
        self.brickGap = 3
        self.brickWidth = 36
        self.brickHeight = 16
        self.topBrickMargin = 14
        self.paddleWidth = 72
        self.paddleHeight = 14
        self.paddleBottomInset = 28
        self.ballRadius = 8
    }

    public var innerMinX: Double { wall }
    public var innerMaxX: Double { width - wall }
    public var innerMinY: Double { wall }
    public var innerMaxY: Double { height - wall }
    public var innerWidth: Double { innerMaxX - innerMinX }
    public var innerHeight: Double { innerMaxY - innerMinY }
    /// 底托高度，贴在底框内侧，一次性护栏。
    public var trayHeight: Double { 5 }
    public var brickColumns: Int { 8 }
    public var paddleCenterY: Double { innerMinY + paddleBottomInset + paddleHeight / 2 }

    /// 球碰到或越过底框内唇即失球，不反弹。
    public func ballHitsLoseEdge(y: Double, radius: Double) -> Bool {
        y - radius <= innerMinY
    }

    /// 基础速度 V0 = 0.42 × H / 秒。
    public var baseSpeed: Double { 0.42 * height }

    /// 本关起始速度，第 9 关起封顶 1.48 × V0。
    public func levelSpeed(levelIndex: Int) -> Double {
        let raw = baseSpeed * (1 + 0.06 * Double(max(levelIndex, 1) - 1))
        return min(raw, 1.48 * baseSpeed)
    }

    /// 一条生命内加速上限：min(1.20 × V_level, 1.60 × V0)。
    public func lifeSpeedCap(levelIndex: Int) -> Double {
        min(1.20 * levelSpeed(levelIndex: levelIndex), 1.60 * baseSpeed)
    }

    public func clampPaddleX(_ x: Double, width: Double? = nil) -> Double {
        let half = (width ?? paddleWidth) / 2
        return min(max(x, innerMinX + half), innerMaxX - half)
    }

    /// 信物下落速度，与球速 / 徐行无关。
    public var tokenFallSpeed: Double { 0.32 * height }
}

/// 六种预定能力。布局记号：S 分裂、E 延展、C 粘着、P 穿透、W 徐行、F 底托。
public enum BreakoutPowerKind: String, Codable, Sendable, Equatable, CaseIterable {
    case split
    case expand
    case sticky
    case pierce
    case slow
    case floor

    public var mark: String {
        switch self {
        case .split: return "S"
        case .expand: return "E"
        case .sticky: return "C"
        case .pierce: return "P"
        case .slow: return "W"
        case .floor: return "F"
        }
    }

    public var title: String {
        switch self {
        case .split: return "分裂"
        case .expand: return "延展"
        case .sticky: return "粘着"
        case .pierce: return "穿透"
        case .slow: return "徐行"
        case .floor: return "底托"
        }
    }

    public static func fromMark(_ mark: String) -> BreakoutPowerKind? {
        allCases.first { $0.mark == mark }
    }
}

public enum BreakoutBrickKind: String, Codable, Sendable, Equatable {
    case oneHit
    case twoHit
    case unbreakable
    case power

    public var isBreakable: Bool { self != .unbreakable }

    public var initialHits: Int {
        switch self {
        case .oneHit, .power: return 1
        case .twoHit: return 2
        case .unbreakable: return 0
        }
    }
}

public enum BreakoutBallMotion: String, Codable, Sendable, Equatable {
    case serving
    case flying
    case stuck
}

public struct BreakoutToken: Equatable, Codable, Sendable {
    public var kind: BreakoutPowerKind
    public var x: Double
    public var y: Double
}

public enum BreakoutCeramic: String, Codable, Sendable, Equatable {
    case terracotta, mustard, rose, sage, sand
}

public struct BreakoutBrick: Equatable, Codable, Identifiable, Sendable {
    public var id: Int
    public var kind: BreakoutBrickKind
    /// 剩余可击次数；不可击碎砖为 0，且永不改变。
    public var hitsRemaining: Int
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    /// 仅影响 1 击砖的行列色，不改变类型。
    public var ceramic: BreakoutCeramic
    /// 功能砖预定的能力；其他砖为 nil。
    public var power: BreakoutPowerKind?

    public var isDestroyed: Bool { kind.isBreakable && hitsRemaining <= 0 }
    public var isDamaged: Bool { kind == .twoHit && hitsRemaining == 1 }

    public var minX: Double { x }
    public var maxX: Double { x + width }
    public var minY: Double { y }
    public var maxY: Double { y + height }
    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }

    public init(
        id: Int,
        kind: BreakoutBrickKind,
        hitsRemaining: Int,
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        ceramic: BreakoutCeramic,
        power: BreakoutPowerKind? = nil
    ) {
        self.id = id
        self.kind = kind
        self.hitsRemaining = hitsRemaining
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.ceramic = ceramic
        self.power = power
    }
}

public struct BreakoutBall: Equatable, Codable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var radius: Double
    public var spawnIndex: Int
    public var motion: BreakoutBallMotion
    /// 粘着时相对挡板中心的绝对水平偏移，不随延展按比例拉伸。
    public var stuckOffsetX: Double
    /// 粘着前的速率；再发时优先用它。
    public var stuckSpeed: Double
    /// 穿透时已进入、尚未离开的砖，避免同一块被连续扣击。
    public var piercingIDs: [Int]

    public init(
        x: Double,
        y: Double,
        vx: Double = 0,
        vy: Double = 0,
        radius: Double,
        spawnIndex: Int = 0,
        motion: BreakoutBallMotion = .serving,
        stuckOffsetX: Double = 0,
        stuckSpeed: Double = 0,
        piercingIDs: [Int] = []
    ) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.radius = radius
        self.spawnIndex = spawnIndex
        self.motion = motion
        self.stuckOffsetX = stuckOffsetX
        self.stuckSpeed = stuckSpeed
        self.piercingIDs = piercingIDs
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        x = try c.decode(Double.self, forKey: .x)
        y = try c.decode(Double.self, forKey: .y)
        vx = try c.decode(Double.self, forKey: .vx)
        vy = try c.decode(Double.self, forKey: .vy)
        radius = try c.decode(Double.self, forKey: .radius)
        spawnIndex = try c.decodeIfPresent(Int.self, forKey: .spawnIndex) ?? 0
        let fallbackMotion: BreakoutBallMotion = (vx == 0 && vy == 0) ? .serving : .flying
        motion = try c.decodeIfPresent(BreakoutBallMotion.self, forKey: .motion) ?? fallbackMotion
        stuckOffsetX = try c.decodeIfPresent(Double.self, forKey: .stuckOffsetX) ?? 0
        stuckSpeed = try c.decodeIfPresent(Double.self, forKey: .stuckSpeed) ?? 0
        piercingIDs = try c.decodeIfPresent([Int].self, forKey: .piercingIDs) ?? []
    }
}

public struct BreakoutPaddle: Equatable, Codable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public var minX: Double { x - width / 2 }
    public var maxX: Double { x + width / 2 }
    public var minY: Double { y - height / 2 }
    public var maxY: Double { y + height / 2 }
}

/// 局内阶段。倒计时、暂停与结算时输入应锁定。
public enum BreakoutPhase: Equatable, Codable, Sendable {
    case readyToServe
    case inFlight
    case paused(wasInFlight: Bool)
    case resuming(secondsLeft: Double)
    case levelCleared
    case runFailed
    case allComplete
}

extension BreakoutPhase {
    public var isInputLocked: Bool {
        switch self {
        case .readyToServe, .inFlight:
            return false
        case .paused, .resuming, .levelCleared, .runFailed, .allComplete:
            return true
        }
    }

    public var isTerminal: Bool {
        switch self {
        case .levelCleared, .runFailed, .allComplete:
            return true
        default:
            return false
        }
    }
}

public enum BreakoutHitResult: Equatable, Sendable {
    case none
    case scored(points: Int, destroyed: Bool)
    case unbreakable
}

public enum BreakoutStepEvent: Equatable, Sendable {
    case none
    case scored(points: Int, destroyed: Bool)
    case lifeLost
    case levelCleared(points: Int)
    case tokenCaught(BreakoutPowerKind)
    case tokenMissed
}

public enum BreakoutClearAction: Equatable, Sendable {
    /// 当前交付包还有下一关。
    case nextLevel
    /// 已是当前交付包末关，走「全部完成」，不得再给下一关。
    case allComplete
}

public enum BreakoutLoadResult: Equatable, Sendable {
    case none
    case restored
    /// 进行中档损坏，已丢弃该档，纪录保留。
    case corrupted
}

/// 首轮竖切只交付 2 关；扩包时只改这个常量，不改规则。
public enum BreakoutCatalog {
    public static let deliveredLevelCount = 2
    public static let plannedLevelCount = 12
    public static let livesPerRun = 3
    public static let serveAngleDegrees = 15.0
    public static let paddleAngleMaxDegrees = 70.0
    public static let paddleMinAngleDegrees = 10.0
    public static let antiStuckDegrees = 12.0
    public static let resumeCountdownSeconds = 3.0
    public static let oneHitScore = 50
    public static let twoHitFirstScore = 20
    public static let twoHitBreakScore = 50
    public static let twoHitBreakBonus = 30
    public static var twoHitTotalScore: Int { twoHitFirstScore + twoHitBreakScore + twoHitBreakBonus }

    public static let maxBalls = 3
    public static let splitAngleDegrees = 12.0
    public static let expandedPaddleWidth = 108.0
    public static let stickyCharges = 3
    public static let pierceHits = 8
    public static let slowDuration = 6.0
    public static let slowFactor = 0.70
}

/// 科幻 v0.2 音效事件。同一帧可连续多条，按碰撞与结算顺序排列。
public enum BreakoutSFXKind: String, Equatable, Sendable {
    case serve
    case paddleHit
    case brickBreak
    case brickTwoHit
    case brickUnbreakable
    case tokenCatch
    case lifeLost
    case levelClear
    case fail

    public var assetName: String {
        switch self {
        case .serve: return "sfx_serve"
        case .paddleHit: return "sfx_paddle_hit"
        case .brickBreak: return "sfx_brick_break"
        case .brickTwoHit: return "sfx_brick_2hit"
        case .brickUnbreakable: return "sfx_brick_unbreakable"
        case .tokenCatch: return "sfx_token_catch"
        case .lifeLost: return "sfx_life_lost"
        case .levelClear: return "sfx_level_clear"
        case .fail: return "sfx_fail"
        }
    }
}

/// 音效队列不参与世界相等比较，也不写入存档。
public struct BreakoutSFXBuffer: Equatable, Sendable {
    public var cues: [BreakoutSFXKind] = []
    public init(cues: [BreakoutSFXKind] = []) {
        self.cues = cues
    }
    public static func == (lhs: Self, rhs: Self) -> Bool { true }
}
