import Foundation

public enum ChessColor: String, Codable, Hashable, CaseIterable, Sendable {
    case white
    case black

    public var opposite: ChessColor {
        self == .white ? .black : .white
    }

    public var displayName: String {
        self == .white ? "白方" : "黑方"
    }
}

public enum ChessPieceKind: String, Codable, Hashable, CaseIterable, Sendable {
    case king
    case queen
    case rook
    case bishop
    case knight
    case pawn

    public var materialValue: Int {
        switch self {
        case .king: return 0
        case .queen: return 9
        case .rook: return 5
        case .bishop: return 3
        case .knight: return 3
        case .pawn: return 1
        }
    }

    public var centipawnValue: Int {
        switch self {
        case .king: return 20_000
        case .queen: return 900
        case .rook: return 500
        case .bishop: return 330
        case .knight: return 320
        case .pawn: return 100
        }
    }

    public var displayName: String {
        switch self {
        case .king: return "王"
        case .queen: return "后"
        case .rook: return "车"
        case .bishop: return "象"
        case .knight: return "马"
        case .pawn: return "兵"
        }
    }

    public static let promotionChoices: [ChessPieceKind] = [.queen, .rook, .bishop, .knight]
}

public struct ChessPiece: Codable, Hashable, Sendable {
    public let color: ChessColor
    public let kind: ChessPieceKind

    public init(color: ChessColor, kind: ChessPieceKind) {
        self.color = color
        self.kind = kind
    }

    public var fenCharacter: Character {
        let base: Character
        switch kind {
        case .king: base = "k"
        case .queen: base = "q"
        case .rook: base = "r"
        case .bishop: base = "b"
        case .knight: base = "n"
        case .pawn: base = "p"
        }
        return color == .white ? Character(base.uppercased()) : base
    }

    public init?(fenCharacter: Character) {
        let color: ChessColor = fenCharacter.isUppercase ? .white : .black
        let kind: ChessPieceKind
        switch fenCharacter.lowercased() {
        case "k": kind = .king
        case "q": kind = .queen
        case "r": kind = .rook
        case "b": kind = .bishop
        case "n": kind = .knight
        case "p": kind = .pawn
        default: return nil
        }
        self.init(color: color, kind: kind)
    }
}

/// 0..63 square index: index = rank * 8 + file, where rank 0 = rank 1 (white's back rank), file 0 = 'a'.
public struct ChessSquare: Codable, Hashable, Comparable, Sendable, CustomStringConvertible {
    public let index: Int

    public init?(file: Int, rank: Int) {
        guard (0..<8).contains(file), (0..<8).contains(rank) else { return nil }
        self.index = rank * 8 + file
    }

    public init(uncheckedFile file: Int, rank: Int) {
        self.index = rank * 8 + file
    }

    public init?(index: Int) {
        guard (0..<64).contains(index) else { return nil }
        self.index = index
    }

    public init?(algebraic: String) {
        let chars = Array(algebraic.lowercased())
        guard chars.count == 2,
              let fileScalar = chars[0].unicodeScalars.first,
              let rankScalar = chars[1].unicodeScalars.first else { return nil }
        let file = Int(fileScalar.value) - Int(UnicodeScalar("a").value)
        let rank = Int(rankScalar.value) - Int(UnicodeScalar("1").value)
        self.init(file: file, rank: rank)
    }

    public var file: Int { index & 7 }
    public var rank: Int { index >> 3 }

    /// Light square when (file + rank) is odd (e.g., a1 is dark: 0+0=0, h1 is light: 7+0=7).
    public var isLightSquare: Bool { ((file + rank) & 1) == 1 }

    public var algebraic: String {
        let f = Character(UnicodeScalar(Int(UnicodeScalar("a").value) + file)!)
        let r = Character(UnicodeScalar(Int(UnicodeScalar("1").value) + rank)!)
        return "\(f)\(r)"
    }

    public var description: String { algebraic }

    public static func < (lhs: ChessSquare, rhs: ChessSquare) -> Bool {
        lhs.index < rhs.index
    }
}

public struct ChessCastlingRights: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let whiteKingSide  = ChessCastlingRights(rawValue: 1 << 0)
    public static let whiteQueenSide = ChessCastlingRights(rawValue: 1 << 1)
    public static let blackKingSide  = ChessCastlingRights(rawValue: 1 << 2)
    public static let blackQueenSide = ChessCastlingRights(rawValue: 1 << 3)
    public static let all: ChessCastlingRights = [.whiteKingSide, .whiteQueenSide, .blackKingSide, .blackQueenSide]

    public var fenString: String {
        var result = ""
        if contains(.whiteKingSide) { result.append("K") }
        if contains(.whiteQueenSide) { result.append("Q") }
        if contains(.blackKingSide) { result.append("k") }
        if contains(.blackQueenSide) { result.append("q") }
        return result.isEmpty ? "-" : result
    }

    public init?(fenString: String) {
        if fenString == "-" {
            self = []
            return
        }
        var rights: ChessCastlingRights = []
        for c in fenString {
            switch c {
            case "K": rights.insert(.whiteKingSide)
            case "Q": rights.insert(.whiteQueenSide)
            case "k": rights.insert(.blackKingSide)
            case "q": rights.insert(.blackQueenSide)
            default: return nil
            }
        }
        self = rights
    }
}

public struct ChessMove: Codable, Hashable, Sendable, CustomStringConvertible {
    public let from: ChessSquare
    public let to: ChessSquare
    public let promotion: ChessPieceKind?
    public let isEnPassant: Bool
    public let isCastleKingSide: Bool
    public let isCastleQueenSide: Bool

    public init(
        from: ChessSquare,
        to: ChessSquare,
        promotion: ChessPieceKind? = nil,
        isEnPassant: Bool = false,
        isCastleKingSide: Bool = false,
        isCastleQueenSide: Bool = false
    ) {
        self.from = from
        self.to = to
        self.promotion = promotion
        self.isEnPassant = isEnPassant
        self.isCastleKingSide = isCastleKingSide
        self.isCastleQueenSide = isCastleQueenSide
    }

    public var isCastle: Bool { isCastleKingSide || isCastleQueenSide }

    public var uci: String {
        var s = "\(from.algebraic)\(to.algebraic)"
        if let promotion {
            switch promotion {
            case .queen: s.append("q")
            case .rook: s.append("r")
            case .bishop: s.append("b")
            case .knight: s.append("n")
            default: break
            }
        }
        return s
    }

    public var description: String { uci }
}

public enum ChessMode: String, Codable, Hashable, CaseIterable, Sendable {
    case vsAI
    case localTwoPlayer

    public var displayName: String {
        switch self {
        case .vsAI: return "人机对战"
        case .localTwoPlayer: return "双人同屏"
        }
    }
}

public enum ChessAIDifficulty: String, Codable, Hashable, CaseIterable, Sendable {
    case beginner
    case intermediate
    case master

    public var displayName: String {
        switch self {
        case .beginner: return "入门"
        case .intermediate: return "进阶"
        case .master: return "大师"
        }
    }
}

public enum ChessGameStatus: Codable, Hashable, Sendable {
    case ongoing
    case check(ChessColor)
    case checkmate(winner: ChessColor)
    case stalemate
    case drawInsufficientMaterial
    case drawThreefoldRepetition
    case drawFiftyMoveRule
    case resigned(winner: ChessColor)
    case drawAgreed

    public var isTerminal: Bool {
        switch self {
        case .ongoing, .check: return false
        default: return true
        }
    }

    public var winner: ChessColor? {
        switch self {
        case .checkmate(let w), .resigned(let w): return w
        default: return nil
        }
    }

    public var isDraw: Bool {
        switch self {
        case .stalemate, .drawInsufficientMaterial, .drawThreefoldRepetition, .drawFiftyMoveRule, .drawAgreed:
            return true
        default:
            return false
        }
    }
}

public struct ChessCapturedSummary: Equatable, Sendable {
    /// Pieces captured by White (i.e. black pieces taken off the board), sorted high-to-low value.
    public let capturedByWhite: [ChessPiece]
    /// Pieces captured by Black (i.e. white pieces taken off the board), sorted high-to-low value.
    public let capturedByBlack: [ChessPiece]
    /// Positive means White is ahead in material; negative means Black is ahead.
    public let whiteMaterialAdvantage: Int

    public func advantage(for color: ChessColor) -> Int {
        color == .white ? max(0, whiteMaterialAdvantage) : max(0, -whiteMaterialAdvantage)
    }
}
