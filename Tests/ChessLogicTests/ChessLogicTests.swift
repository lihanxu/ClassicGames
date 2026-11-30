import XCTest
@testable import ChessLogic

final class ChessLogicTests: XCTestCase {

    // MARK: - Perft (Gold-Standard Move Generation Verification)

    private func perft(_ board: ChessBoard, depth: Int) -> Int {
        if depth == 0 { return 1 }
        let moves = board.legalMoves()
        if depth == 1 { return moves.count }
        var total = 0
        for move in moves {
            total += perft(board.applyingUnchecked(move), depth: depth - 1)
        }
        return total
    }

    func testStartingPositionPerft1To3() {
        let board = ChessBoard()
        XCTAssertEqual(board.fen, ChessBoard.startingFEN)
        XCTAssertEqual(perft(board, depth: 1), 20)
        XCTAssertEqual(perft(board, depth: 2), 400)
        XCTAssertEqual(perft(board, depth: 3), 8_902)
    }

    // MARK: - Castling Rules (O-O / O-O-O & Forbidden Conditions)

    func testCastlingBothSidesLegalAndRelocatesRook() throws {
        let board = try XCTUnwrap(ChessBoard(fen: "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"))
        let moves = board.legalMoves(from: ChessSquare(algebraic: "e1")!)
        let ks = moves.first { $0.isCastleKingSide }
        let qs = moves.first { $0.isCastleQueenSide }
        XCTAssertNotNil(ks)
        XCTAssertNotNil(qs)

        let afterKS = try XCTUnwrap(board.applying(ks!))
        XCTAssertEqual(afterKS[ChessSquare(algebraic: "g1")!], ChessPiece(color: .white, kind: .king))
        XCTAssertEqual(afterKS[ChessSquare(algebraic: "f1")!], ChessPiece(color: .white, kind: .rook))
        XCTAssertNil(afterKS[ChessSquare(algebraic: "h1")!])
        XCTAssertFalse(afterKS.castlingRights.contains(.whiteKingSide))
        XCTAssertFalse(afterKS.castlingRights.contains(.whiteQueenSide))

        let afterQS = try XCTUnwrap(board.applying(qs!))
        XCTAssertEqual(afterQS[ChessSquare(algebraic: "c1")!], ChessPiece(color: .white, kind: .king))
        XCTAssertEqual(afterQS[ChessSquare(algebraic: "d1")!], ChessPiece(color: .white, kind: .rook))
        XCTAssertNil(afterQS[ChessSquare(algebraic: "a1")!])
    }

    func testCastlingForbiddenWhenInCheckOrThroughCheckOrBlocked() throws {
        // King in check from e8 rook -> neither castling allowed
        let inCheck = try XCTUnwrap(ChessBoard(fen: "4r3/8/8/8/8/8/8/R3K2R w KQ - 0 1"))
        XCTAssertTrue(inCheck.legalMoves(from: ChessSquare(algebraic: "e1")!).filter { $0.isCastle }.isEmpty)

        // Transit square f1 attacked by f8 rook -> O-O forbidden, O-O-O allowed
        let transitAttacked = try XCTUnwrap(ChessBoard(fen: "5r2/8/8/8/8/8/8/R3K2R w KQ - 0 1"))
        let moves = transitAttacked.legalMoves(from: ChessSquare(algebraic: "e1")!)
        XCTAssertFalse(moves.contains { $0.isCastleKingSide })
        XCTAssertTrue(moves.contains { $0.isCastleQueenSide })

        // Destination square c1 attacked by c8 rook -> O-O-O forbidden, O-O allowed
        let destAttacked = try XCTUnwrap(ChessBoard(fen: "2r5/8/8/8/8/8/8/R3K2R w KQ - 0 1"))
        let moves2 = destAttacked.legalMoves(from: ChessSquare(algebraic: "e1")!)
        XCTAssertTrue(moves2.contains { $0.isCastleKingSide })
        XCTAssertFalse(moves2.contains { $0.isCastleQueenSide })

        // Capturing corner rook strips opponent's castling right
        let rookCapture = try XCTUnwrap(ChessBoard(fen: "r3k2r/8/8/8/8/8/1B6/4K3 w kq - 0 1"))
        let takeH8 = ChessMove(from: ChessSquare(algebraic: "b2")!, to: ChessSquare(algebraic: "h8")!)
        let afterTake = try XCTUnwrap(rookCapture.applying(takeH8))
        XCTAssertFalse(afterTake.castlingRights.contains(.blackKingSide))
        XCTAssertTrue(afterTake.castlingRights.contains(.blackQueenSide))
    }

    // MARK: - En Passant (Valid, Expiry, Horizontal Pin Edge Case)

    func testEnPassantCaptureAndExpiry() throws {
        var board = ChessBoard()
        // 1. e4 a6 2. e5 d5 -> White can play exd6 e.p.
        for uci in [("e2", "e4"), ("a7", "a6"), ("e4", "e5"), ("d7", "d5")] {
            let from = ChessSquare(algebraic: uci.0)!
            let to = ChessSquare(algebraic: uci.1)!
            let move = try XCTUnwrap(board.legalMoves(from: from).first { $0.to == to })
            board = try XCTUnwrap(board.applying(move))
        }
        XCTAssertEqual(board.enPassantTarget, ChessSquare(algebraic: "d6")!)
        let epMove = try XCTUnwrap(board.legalMoves(from: ChessSquare(algebraic: "e5")!).first { $0.isEnPassant })
        XCTAssertEqual(epMove.to, ChessSquare(algebraic: "d6")!)
        let afterEP = try XCTUnwrap(board.applying(epMove))
        XCTAssertEqual(afterEP[ChessSquare(algebraic: "d6")!], ChessPiece(color: .white, kind: .pawn))
        XCTAssertNil(afterEP[ChessSquare(algebraic: "d5")!])

        // If White plays a waiting move instead, en passant expires
        let wait = try XCTUnwrap(board.legalMoves(from: ChessSquare(algebraic: "a2")!).first { $0.to == ChessSquare(algebraic: "a3")! })
        let afterWait = try XCTUnwrap(board.applying(wait))
        XCTAssertNil(afterWait.enPassantTarget)
    }

    func testEnPassantIllegalWhenHorizontallyPinned() throws {
        // White king a5, White pawn d5, Black pawn e5, Black rook h5 -> dxe6 e.p. removes both pawns and exposes king on rank 5!
        let board = try XCTUnwrap(ChessBoard(fen: "4k3/8/8/K2pP2r/8/8/8/8 w - d6 0 1"))
        let moves = board.legalMoves(from: ChessSquare(algebraic: "e5")!)
        XCTAssertFalse(moves.contains { $0.isEnPassant }, "En passant exposing horizontal rook pin must be illegal")
    }

    // MARK: - Pawn Promotion

    func testPawnPromotionGeneratesAllFourChoices() throws {
        let board = try XCTUnwrap(ChessBoard(fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1"))
        let moves = board.legalMoves(from: ChessSquare(algebraic: "a7")!)
        let promos = Set(moves.compactMap { $0.promotion })
        XCTAssertEqual(promos, Set([.queen, .rook, .bishop, .knight]))

        let knightPromo = try XCTUnwrap(moves.first { $0.promotion == .knight })
        let after = try XCTUnwrap(board.applying(knightPromo))
        XCTAssertEqual(after[ChessSquare(algebraic: "a8")!], ChessPiece(color: .white, kind: .knight))
    }

    // MARK: - Pins, Checkmate & All 4 Draw Rules

    func testFoolsMateCheckmate() throws {
        var board = ChessBoard()
        for (f, t) in [("f2", "f3"), ("e7", "e5"), ("g2", "g4"), ("d8", "h4")] {
            let move = try XCTUnwrap(board.legalMoves(from: ChessSquare(algebraic: f)!).first { $0.to == ChessSquare(algebraic: t)! })
            board = try XCTUnwrap(board.applying(move))
        }
        XCTAssertEqual(board.status(), .checkmate(winner: .black))
    }

    func testStalemateDetection() throws {
        let board = try XCTUnwrap(ChessBoard(fen: "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"))
        XCTAssertEqual(board.status(), .stalemate)
    }

    func testInsufficientMaterialRules() throws {
        XCTAssertTrue(try XCTUnwrap(ChessBoard(fen: "4k3/8/8/8/8/8/8/4K3 w - - 0 1")).isInsufficientMaterial)
        XCTAssertTrue(try XCTUnwrap(ChessBoard(fen: "4k3/8/8/8/8/8/4N3/4K3 w - - 0 1")).isInsufficientMaterial)
        XCTAssertTrue(try XCTUnwrap(ChessBoard(fen: "4k3/8/8/8/8/8/4B3/4K3 w - - 0 1")).isInsufficientMaterial)
        // Same-color bishops: c1 (dark: 2+0=2) and f8 (dark: 5+7=12) -> draw
        XCTAssertTrue(try XCTUnwrap(ChessBoard(fen: "4kb2/8/8/8/8/8/8/2B1K3 w - - 0 1")).isInsufficientMaterial)
        // Opposite-color bishops: f1 (light: 5+0=5) and f8 (dark: 5+7=12) -> NOT insufficient material
        XCTAssertFalse(try XCTUnwrap(ChessBoard(fen: "4kb2/8/8/8/8/8/8/4KB2 w - - 0 1")).isInsufficientMaterial)
    }

    func testFiftyMoveRule() throws {
        let board = try XCTUnwrap(ChessBoard(fen: "4k3/8/8/8/8/8/8/4K2R w - - 100 60"))
        XCTAssertEqual(board.status(), .drawFiftyMoveRule)
    }

    @MainActor
    func testThreefoldRepetitionInModel() throws {
        let store = InMemoryChessStore()
        let model = ChessModel(store: store, autoResume: false)
        model.newGame(mode: .localTwoPlayer)

        // Repeat Nf3 Nf6 Ng1 Ng8 twice to reach starting position 3 times
        let seq = [("g1", "f3"), ("g8", "f6"), ("f3", "g1"), ("f6", "g8"),
                   ("g1", "f3"), ("g8", "f6"), ("f3", "g1"), ("f6", "g8")]
        for (f, t) in seq {
            let move = try XCTUnwrap(model.board.legalMoves(from: ChessSquare(algebraic: f)!).first { $0.to == ChessSquare(algebraic: t)! })
            XCTAssertTrue(model.performMove(move, triggerAI: false))
        }
        XCTAssertEqual(model.status, .drawThreefoldRepetition)
    }

    // MARK: - Model Undo, Promotion Flow, Persistence & Stats

    @MainActor
    func testUndoBehaviorInTwoPlayerAndVsAI() throws {
        let store = InMemoryChessStore()
        let model = ChessModel(store: store, autoResume: false)

        // Two-player: undo pops 1 ply
        model.newGame(mode: .localTwoPlayer)
        XCTAssertFalse(model.canUndo)
        let e2e4 = try XCTUnwrap(model.board.legalMoves(from: ChessSquare(algebraic: "e2")!).first { $0.to == ChessSquare(algebraic: "e4")! })
        XCTAssertTrue(model.performMove(e2e4, triggerAI: false))
        XCTAssertTrue(model.canUndo)
        model.undo()
        XCTAssertEqual(model.board.fen, ChessBoard.startingFEN)
        XCTAssertFalse(model.canUndo)

        // vsAI: after player move + AI move (2 plies), undo reverts both back to player's turn
        model.newGame(mode: .vsAI, difficulty: .beginner, playerColor: .white)
        XCTAssertTrue(model.performMove(e2e4, triggerAI: false))
        let e7e5 = try XCTUnwrap(model.board.legalMoves(from: ChessSquare(algebraic: "e7")!).first { $0.to == ChessSquare(algebraic: "e5")! })
        XCTAssertTrue(model.performMove(e7e5, triggerAI: false))
        XCTAssertEqual(model.history.count, 2)
        model.undo()
        XCTAssertEqual(model.history.count, 0)
        XCTAssertEqual(model.board.sideToMove, .white)
    }

    @MainActor
    func testPersistenceRoundTripAndCorruptedSaveFallback() throws {
        let suiteName = "chess.test.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsChessStore(defaults: defaults, namespace: "test.chess")
        let model = ChessModel(store: store, autoResume: false)
        model.newGame(mode: .vsAI, difficulty: .master, playerColor: .white)
        let e2e4 = try XCTUnwrap(model.board.legalMoves(from: ChessSquare(algebraic: "e2")!).first { $0.to == ChessSquare(algebraic: "e4")! })
        XCTAssertTrue(model.performMove(e2e4, triggerAI: false))

        // Relaunch restores exact board and mode
        let restored = ChessModel(store: store, autoResume: true)
        XCTAssertEqual(restored.difficulty, .master)
        XCTAssertEqual(restored.history.count, 1)
        XCTAssertEqual(restored.board, model.board)

        // Record a win via resign/checkmate stats check, then corrupt save data -> stats preserved, game resets cleanly
        var stats = store.loadStats()
        stats.recordAIOutcome(difficulty: .master, playerWon: true, isDraw: false)
        store.saveStats(stats)

        defaults.set(Data("corrupted-json".utf8), forKey: store.saveKey)
        let recovered = ChessModel(store: store, autoResume: true)
        XCTAssertEqual(recovered.history.count, 0)
        XCTAssertEqual(recovered.stats.master.wins, 1)
        XCTAssertEqual(recovered.stats.master.currentStreak, 1)
    }

    // MARK: - 3-Tier AI Legality, Tactical Awareness & Time Budget

    func testAllThreeAIDifficultiesReturnLegalMovesAndRespectTimeBudget() throws {
        let ai = ChessAI()
        let startBoard = ChessBoard()

        for diff in ChessAIDifficulty.allCases {
            let t0 = Date().timeIntervalSinceReferenceDate
            let move = ai.chooseMove(board: startBoard, difficulty: diff)
            let elapsed = Date().timeIntervalSinceReferenceDate - t0
            let chosen = try XCTUnwrap(move, "\(diff) should return a move")
            XCTAssertTrue(startBoard.legalMoves().contains(chosen), "\(diff) move must be legal")
            XCTAssertLessThan(elapsed, 1.35, "\(diff) exceeded time budget: \(elapsed)s")
        }
    }

    func testIntermediateAndMasterFindMateInOne() throws {
        // White queen on f7 / rook on a1? Let's use clean back-rank mate-in-1: White Re1->e8#
        let board = try XCTUnwrap(ChessBoard(fen: "6k1/5ppp/8/8/8/8/8/4R1K1 w - - 0 1"))
        let ai = ChessAI()
        let expected = ChessMove(from: ChessSquare(algebraic: "e1")!, to: ChessSquare(algebraic: "e8")!)

        XCTAssertEqual(ai.chooseMove(board: board, difficulty: .intermediate), expected)
        XCTAssertEqual(ai.chooseMove(board: board, difficulty: .master), expected)
        XCTAssertEqual(ai.bestHintMove(board: board), expected)
    }
}

private final class InMemoryChessStore: ChessPersistenceStore {
    var saved: ChessSavedGame?
    var stats = ChessStats()
    func loadGame() -> ChessSavedGame? { saved }
    func saveGame(_ game: ChessSavedGame) { saved = game }
    func clearGame() { saved = nil }
    func loadStats() -> ChessStats { stats }
    func saveStats(_ stats: ChessStats) { self.stats = stats }
}
