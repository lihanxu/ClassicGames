import Foundation

public struct ChessMoveRecord: Codable, Hashable, Sendable {
    public let move: ChessMove
    public let capturedPiece: ChessPiece?
    public let boardAfter: ChessBoard

    public init(move: ChessMove, capturedPiece: ChessPiece?, boardAfter: ChessBoard) {
        self.move = move
        self.capturedPiece = capturedPiece
        self.boardAfter = boardAfter
    }
}

public struct ChessSavedGame: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let mode: ChessMode
    public let difficulty: ChessAIDifficulty
    public let playerColor: ChessColor
    public let flipBoardInTwoPlayer: Bool
    public let initialBoard: ChessBoard
    public let history: [ChessMoveRecord]
    public let status: ChessGameStatus
    public let updatedAt: Date

    public init(
        schemaVersion: Int = ChessSavedGame.currentSchemaVersion,
        mode: ChessMode,
        difficulty: ChessAIDifficulty,
        playerColor: ChessColor,
        flipBoardInTwoPlayer: Bool,
        initialBoard: ChessBoard,
        history: [ChessMoveRecord],
        status: ChessGameStatus,
        updatedAt: Date = Date()
    ) {
        self.schemaVersion = schemaVersion
        self.mode = mode
        self.difficulty = difficulty
        self.playerColor = playerColor
        self.flipBoardInTwoPlayer = flipBoardInTwoPlayer
        self.initialBoard = initialBoard
        self.history = history
        self.status = status
        self.updatedAt = updatedAt
    }

    public var isInProgress: Bool {
        !history.isEmpty && !status.isTerminal
    }
}

public struct ChessDifficultyRecord: Codable, Equatable, Sendable {
    public var wins: Int = 0
    public var draws: Int = 0
    public var losses: Int = 0
    public var currentStreak: Int = 0
    public var bestStreak: Int = 0

    public init(wins: Int = 0, draws: Int = 0, losses: Int = 0, currentStreak: Int = 0, bestStreak: Int = 0) {
        self.wins = wins
        self.draws = draws
        self.losses = losses
        self.currentStreak = currentStreak
        self.bestStreak = bestStreak
    }

    public var totalGames: Int { wins + draws + losses }

    public mutating func recordWin() {
        wins += 1
        currentStreak += 1
        if currentStreak > bestStreak { bestStreak = currentStreak }
    }

    public mutating func recordDraw() {
        draws += 1
        currentStreak = 0
    }

    public mutating func recordLoss() {
        losses += 1
        currentStreak = 0
    }
}

public struct ChessStats: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int = ChessStats.currentSchemaVersion
    public var beginner: ChessDifficultyRecord = ChessDifficultyRecord()
    public var intermediate: ChessDifficultyRecord = ChessDifficultyRecord()
    public var master: ChessDifficultyRecord = ChessDifficultyRecord()
    public var twoPlayerGames: Int = 0

    public init() {}

    public func record(for difficulty: ChessAIDifficulty) -> ChessDifficultyRecord {
        switch difficulty {
        case .beginner: return beginner
        case .intermediate: return intermediate
        case .master: return master
        }
    }

    public mutating func recordAIOutcome(difficulty: ChessAIDifficulty, playerWon: Bool?, isDraw: Bool) {
        switch difficulty {
        case .beginner:
            if isDraw { beginner.recordDraw() }
            else if playerWon == true { beginner.recordWin() }
            else { beginner.recordLoss() }
        case .intermediate:
            if isDraw { intermediate.recordDraw() }
            else if playerWon == true { intermediate.recordWin() }
            else { intermediate.recordLoss() }
        case .master:
            if isDraw { master.recordDraw() }
            else if playerWon == true { master.recordWin() }
            else { master.recordLoss() }
        }
    }

    public mutating func recordTwoPlayerFinished() {
        twoPlayerGames += 1
    }
}

public protocol ChessPersistenceStore: AnyObject {
    func loadGame() -> ChessSavedGame?
    func saveGame(_ game: ChessSavedGame)
    func clearGame()
    func loadStats() -> ChessStats
    func saveStats(_ stats: ChessStats)
}

public final class UserDefaultsChessStore: ChessPersistenceStore {
    public let saveKey: String
    public let statsKey: String
    private let defaults: UserDefaults

    public init(
        defaults: UserDefaults = .standard,
        namespace: String = "classicgames.chess"
    ) {
        self.defaults = defaults
        self.saveKey = "\(namespace).save.v1"
        self.statsKey = "\(namespace).stats.v1"
    }

    public func loadGame() -> ChessSavedGame? {
        guard let data = defaults.data(forKey: saveKey) else { return nil }
        guard let decoded = try? JSONDecoder().decode(ChessSavedGame.self, from: data),
              decoded.schemaVersion == ChessSavedGame.currentSchemaVersion,
              decoded.initialBoard.squares.count == 64 else {
            // Corrupted or incompatible save: safely discard while preserving verified stats.
            defaults.removeObject(forKey: saveKey)
            return nil
        }
        return decoded
    }

    public func saveGame(_ game: ChessSavedGame) {
        if let data = try? JSONEncoder().encode(game) {
            defaults.set(data, forKey: saveKey)
        }
    }

    public func clearGame() {
        defaults.removeObject(forKey: saveKey)
    }

    public func loadStats() -> ChessStats {
        guard let data = defaults.data(forKey: statsKey),
              let decoded = try? JSONDecoder().decode(ChessStats.self, from: data),
              decoded.schemaVersion == ChessStats.currentSchemaVersion else {
            return ChessStats()
        }
        return decoded
    }

    public func saveStats(_ stats: ChessStats) {
        if let data = try? JSONEncoder().encode(stats) {
            defaults.set(data, forKey: statsKey)
        }
    }
}
