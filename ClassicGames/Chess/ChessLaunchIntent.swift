import Foundation

extension GameID {
    static let chess = GameID(rawValue: "chess")
}

@MainActor
enum ChessLaunchIntent {
    static var openNewGameOnAppear = false
}

struct ChessHomeSummary: Equatable {
    let mode: ChessMode
    let difficulty: ChessAIDifficulty
    let fullmoveNumber: Int
    let isInProgress: Bool

    static func load(store: ChessPersistenceStore = UserDefaultsChessStore()) -> ChessHomeSummary? {
        guard let saved = store.loadGame(), saved.isInProgress else { return nil }
        let board = saved.history.last?.boardAfter ?? saved.initialBoard
        return ChessHomeSummary(
            mode: saved.mode,
            difficulty: saved.difficulty,
            fullmoveNumber: board.fullmoveNumber,
            isInProgress: true
        )
    }

    var badgeText: String {
        switch mode {
        case .vsAI:
            return "进行中 · \(difficulty.displayName) AI · 第 \(fullmoveNumber) 回合"
        case .localTwoPlayer:
            return "进行中 · 双人同屏 · 第 \(fullmoveNumber) 回合"
        }
    }
}
