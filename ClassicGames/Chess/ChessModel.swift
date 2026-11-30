import Foundation
import Observation

public struct ChessPendingPromotion: Equatable, Sendable {
    public let from: ChessSquare
    public let to: ChessSquare
    public let color: ChessColor
    public let choices: [ChessMove]
}

@MainActor
@Observable
public final class ChessModel {
    public private(set) var mode: ChessMode = .vsAI
    public private(set) var difficulty: ChessAIDifficulty = .intermediate
    public private(set) var playerColor: ChessColor = .white
    public var flipBoardInTwoPlayer: Bool = false

    public private(set) var initialBoard: ChessBoard = ChessBoard()
    public private(set) var board: ChessBoard = ChessBoard()
    public private(set) var history: [ChessMoveRecord] = []
    public private(set) var status: ChessGameStatus = .ongoing
    public private(set) var stats: ChessStats = ChessStats()

    public private(set) var selectedSquare: ChessSquare?
    public private(set) var legalMovesForSelection: [ChessMove] = []
    public private(set) var pendingPromotion: ChessPendingPromotion?
    public private(set) var hintMove: ChessMove?
    public private(set) var isAIThinking: Bool = false
    public private(set) var isHintThinking: Bool = false

    private let store: ChessPersistenceStore
    private let ai = ChessAI()
    private var aiToken: ChessCancellationToken?
    private var hintToken: ChessCancellationToken?
    private var hasRecordedTerminalOutcome = false

    public init(store: ChessPersistenceStore = UserDefaultsChessStore(), autoResume: Bool = true) {
        self.store = store
        self.stats = store.loadStats()
        if autoResume, let saved = store.loadGame() {
            restore(from: saved)
        } else {
            recomputeStatus()
        }
    }

    // MARK: - Derived Properties

    public var lastMove: ChessMove? { history.last?.move }

    public var checkedKingSquare: ChessSquare? {
        if case .check(let c) = status { return board.kingSquare(for: c) }
        if case .checkmate(let winner) = status { return board.kingSquare(for: winner.opposite) }
        return nil
    }

    /// Bottom-side perspective of the board.
    public var bottomColor: ChessColor {
        switch mode {
        case .vsAI:
            return playerColor
        case .localTwoPlayer:
            return flipBoardInTwoPlayer ? board.sideToMove : .white
        }
    }

    public var isPlayersTurn: Bool {
        if status.isTerminal { return false }
        switch mode {
        case .vsAI: return board.sideToMove == playerColor && !isAIThinking
        case .localTwoPlayer: return true
        }
    }

    public var canUndo: Bool {
        if history.isEmpty { return false }
        if mode == .vsAI && playerColor == .black && history.count == 1 && !isAIThinking {
            // Only AI's opening move exists; undoing would leave AI to move again immediately.
            return false
        }
        return true
    }

    public var capturedSummary: ChessCapturedSummary {
        var byWhite: [ChessPiece] = []
        var byBlack: [ChessPiece] = []
        for rec in history {
            if let cap = rec.capturedPiece {
                if cap.color == .black { byWhite.append(cap) }
                else { byBlack.append(cap) }
            }
        }
        byWhite.sort { $0.kind.materialValue > $1.kind.materialValue }
        byBlack.sort { $0.kind.materialValue > $1.kind.materialValue }
        return ChessCapturedSummary(
            capturedByWhite: byWhite,
            capturedByBlack: byBlack,
            whiteMaterialAdvantage: board.materialBalance()
        )
    }

    public var repetitionCounts: [String: Int] {
        var counts: [String: Int] = [initialBoard.repetitionKey: 1]
        for rec in history {
            let key = rec.boardAfter.repetitionKey
            counts[key, default: 0] += 1
        }
        return counts
    }

    // MARK: - Game Lifecycle

    public func newGame(
        mode: ChessMode? = nil,
        difficulty: ChessAIDifficulty? = nil,
        playerColor: ChessColor? = nil,
        flipBoardInTwoPlayer: Bool? = nil,
        startingBoard: ChessBoard = ChessBoard()
    ) {
        cancelBackgroundTasks()
        if let mode { self.mode = mode }
        if let difficulty { self.difficulty = difficulty }
        if let playerColor { self.playerColor = playerColor }
        if let flipBoardInTwoPlayer { self.flipBoardInTwoPlayer = flipBoardInTwoPlayer }

        self.initialBoard = startingBoard
        self.board = startingBoard
        self.history = []
        self.selectedSquare = nil
        self.legalMovesForSelection = []
        self.pendingPromotion = nil
        self.hintMove = nil
        self.hasRecordedTerminalOutcome = false
        recomputeStatus()
        persist()

        if self.mode == .vsAI && self.board.sideToMove != self.playerColor && !self.status.isTerminal {
            scheduleAIMove()
        }
    }

    private func restore(from saved: ChessSavedGame) {
        self.mode = saved.mode
        self.difficulty = saved.difficulty
        self.playerColor = saved.playerColor
        self.flipBoardInTwoPlayer = saved.flipBoardInTwoPlayer
        self.initialBoard = saved.initialBoard
        self.history = saved.history
        self.board = saved.history.last?.boardAfter ?? saved.initialBoard
        self.status = saved.status
        self.hasRecordedTerminalOutcome = saved.status.isTerminal
        self.selectedSquare = nil
        self.legalMovesForSelection = []
        self.pendingPromotion = nil
        self.hintMove = nil

        if self.mode == .vsAI && self.board.sideToMove != self.playerColor && !self.status.isTerminal {
            scheduleAIMove()
        }
    }

    // MARK: - Board Interaction

    public func selectSquare(_ square: ChessSquare) {
        guard isPlayersTurn, pendingPromotion == nil else { return }

        // If a piece is already selected, check whether tapping `square` executes a legal move.
        if selectedSquare != nil {
            let matching = legalMovesForSelection.filter { $0.to == square }
            if !matching.isEmpty {
                if matching.count > 1 || matching.first?.promotion != nil {
                    pendingPromotion = ChessPendingPromotion(
                        from: matching[0].from,
                        to: square,
                        color: board.sideToMove,
                        choices: matching
                    )
                    return
                }
                applyMove(matching[0], triggerAI: true)
                return
            }
        }

        // Toggle off if tapping the already-selected square.
        if selectedSquare == square {
            clearSelection()
            return
        }

        // Select another own piece if present.
        if let piece = board[square], piece.color == board.sideToMove {
            selectedSquare = square
            legalMovesForSelection = board.legalMoves(from: square)
            return
        }

        clearSelection()
    }

    public func commitPromotion(_ kind: ChessPieceKind) {
        guard let pending = pendingPromotion,
              let chosen = pending.choices.first(where: { $0.promotion == kind }) else { return }
        pendingPromotion = nil
        applyMove(chosen, triggerAI: true)
    }

    public func cancelPromotion() {
        pendingPromotion = nil
    }

    public func clearSelection() {
        selectedSquare = nil
        legalMovesForSelection = []
    }

    /// Direct programmatic move application (used by drag-drop and tests).
    @discardableResult
    public func performMove(_ move: ChessMove, triggerAI: Bool = true) -> Bool {
        guard !status.isTerminal, board.legalMoves(from: move.from).contains(move) else { return false }
        applyMove(move, triggerAI: triggerAI)
        return true
    }

    private func applyMove(_ move: ChessMove, triggerAI: Bool) {
        let captured = board.capturedPiece(for: move)
        let nextBoard = board.applyingUnchecked(move)
        history.append(ChessMoveRecord(move: move, capturedPiece: captured, boardAfter: nextBoard))
        board = nextBoard
        clearSelection()
        pendingPromotion = nil
        hintMove = nil

        recomputeStatus()
        recordTerminalOutcomeIfNeeded()
        persist()

        if triggerAI && mode == .vsAI && !status.isTerminal && board.sideToMove != playerColor {
            scheduleAIMove()
        }
    }

    // MARK: - Undo, Hint, Resign, Draw

    public func undo() {
        guard canUndo else { return }
        cancelBackgroundTasks()
        clearSelection()
        pendingPromotion = nil
        hintMove = nil

        switch mode {
        case .localTwoPlayer:
            _ = history.popLast()
        case .vsAI:
            // If AI was thinking (currently AI's turn), revert the player's last move (1 ply).
            // Otherwise if it is player's turn after AI responded, revert both AI move and player move (2 plies).
            if board.sideToMove != playerColor {
                _ = history.popLast()
            } else {
                if history.count >= 2 {
                    _ = history.popLast()
                    _ = history.popLast()
                } else if history.count == 1 && playerColor == .white {
                    _ = history.popLast()
                }
            }
        }

        board = history.last?.boardAfter ?? initialBoard
        hasRecordedTerminalOutcome = false
        recomputeStatus()
        persist()
    }

    public func requestHint() {
        guard isPlayersTurn, !isHintThinking else { return }
        hintToken?.cancel()
        let token = ChessCancellationToken()
        hintToken = token
        isHintThinking = true
        let snapshot = board
        let reps = repetitionCounts
        let engine = ai

        Task.detached(priority: .userInitiated) {
            let suggestion = engine.bestHintMove(board: snapshot, repetitionHistory: reps, cancellation: token)
            await MainActor.run { [weak self] in
                guard let self, !token.isCancelled else { return }
                self.isHintThinking = false
                if self.board == snapshot {
                    self.hintMove = suggestion
                }
            }
        }
    }

    public func resign() {
        guard !status.isTerminal else { return }
        cancelBackgroundTasks()
        clearSelection()
        pendingPromotion = nil
        hintMove = nil
        let loser: ChessColor = (mode == .vsAI) ? playerColor : board.sideToMove
        status = .resigned(winner: loser.opposite)
        recordTerminalOutcomeIfNeeded()
        persist()
    }

    public func agreeDraw() {
        guard mode == .localTwoPlayer, !status.isTerminal else { return }
        cancelBackgroundTasks()
        clearSelection()
        pendingPromotion = nil
        hintMove = nil
        status = .drawAgreed
        recordTerminalOutcomeIfNeeded()
        persist()
    }

    // MARK: - AI Execution

    private func scheduleAIMove() {
        aiToken?.cancel()
        let token = ChessCancellationToken()
        aiToken = token
        isAIThinking = true

        let snapshot = board
        let diff = difficulty
        let reps = repetitionCounts
        let engine = ai

        Task.detached(priority: .userInitiated) {
            let start = Date().timeIntervalSinceReferenceDate
            let chosen = engine.chooseMove(
                board: snapshot,
                difficulty: diff,
                repetitionHistory: reps,
                cancellation: token
            )
            // Keep a minimum 0.30s natural cadence per PRD unless cancelled
            let elapsed = Date().timeIntervalSinceReferenceDate - start
            if elapsed < 0.30 && !token.isCancelled {
                let waitNs = UInt64((0.30 - elapsed) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: waitNs)
            }
            await MainActor.run { [weak self] in
                guard let self, !token.isCancelled else { return }
                self.isAIThinking = false
                guard self.board == snapshot, !self.status.isTerminal, let move = chosen else { return }
                self.applyMove(move, triggerAI: false)
            }
        }
    }

    public func cancelBackgroundTasks() {
        aiToken?.cancel()
        aiToken = nil
        hintToken?.cancel()
        hintToken = nil
        isAIThinking = false
        isHintThinking = false
    }

    // MARK: - Status, Stats & Persistence

    private func recomputeStatus() {
        let count = repetitionCounts[board.repetitionKey] ?? 1
        status = board.status(repetitionCount: count)
    }

    private func recordTerminalOutcomeIfNeeded() {
        guard status.isTerminal, !hasRecordedTerminalOutcome else { return }
        hasRecordedTerminalOutcome = true
        switch mode {
        case .vsAI:
            if status.isDraw {
                stats.recordAIOutcome(difficulty: difficulty, playerWon: nil, isDraw: true)
            } else if let winner = status.winner {
                stats.recordAIOutcome(difficulty: difficulty, playerWon: winner == playerColor, isDraw: false)
            }
        case .localTwoPlayer:
            stats.recordTwoPlayerFinished()
        }
        store.saveStats(stats)
    }

    private func persist() {
        let saved = ChessSavedGame(
            mode: mode,
            difficulty: difficulty,
            playerColor: playerColor,
            flipBoardInTwoPlayer: flipBoardInTwoPlayer,
            initialBoard: initialBoard,
            history: history,
            status: status,
            updatedAt: Date()
        )
        store.saveGame(saved)
    }
}
