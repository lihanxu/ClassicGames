import Foundation

public final class ChessCancellationToken: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false

    public init() {}

    public func cancel() {
        lock.lock()
        cancelled = true
        lock.unlock()
    }

    public var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }
}

public struct ChessAI: Sendable {
    private static let mateScore = 100_000

    // Piece-square tables from White's perspective (index 0 = a8 ... index 63 = h1, standard chess table order).
    // Convert square (file, rank 0..7 where 0=rank1): whiteTableIndex = (7 - rank) * 8 + file; blackTableIndex = rank * 8 + file.
    private static let pawnPST: [Int] = [
         0,  0,  0,  0,  0,  0,  0,  0,
        50, 50, 50, 50, 50, 50, 50, 50,
        10, 10, 20, 30, 30, 20, 10, 10,
         5,  5, 10, 25, 25, 10,  5,  5,
         0,  0,  0, 22, 22,  0,  0,  0,
         5, -5,-10,  0,  0,-10, -5,  5,
         5, 10, 10,-20,-20, 10, 10,  5,
         0,  0,  0,  0,  0,  0,  0,  0
    ]

    private static let knightPST: [Int] = [
        -50,-40,-30,-30,-30,-30,-40,-50,
        -40,-20,  0,  0,  0,  0,-20,-40,
        -30,  0, 10, 15, 15, 10,  0,-30,
        -30,  5, 15, 20, 20, 15,  5,-30,
        -30,  0, 15, 20, 20, 15,  0,-30,
        -30,  5, 10, 15, 15, 10,  5,-30,
        -40,-20,  0,  5,  5,  0,-20,-40,
        -50,-40,-30,-30,-30,-30,-40,-50
    ]

    private static let bishopPST: [Int] = [
        -20,-10,-10,-10,-10,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5, 10, 10,  5,  0,-10,
        -10,  5,  5, 10, 10,  5,  5,-10,
        -10,  0, 10, 10, 10, 10,  0,-10,
        -10, 10, 10, 10, 10, 10, 10,-10,
        -10,  5,  0,  0,  0,  0,  5,-10,
        -20,-10,-10,-10,-10,-10,-10,-20
    ]

    private static let rookPST: [Int] = [
          0,  0,  0,  0,  0,  0,  0,  0,
          5, 10, 10, 10, 10, 10, 10,  5,
         -5,  0,  0,  0,  0,  0,  0, -5,
         -5,  0,  0,  0,  0,  0,  0, -5,
         -5,  0,  0,  0,  0,  0,  0, -5,
         -5,  0,  0,  0,  0,  0,  0, -5,
         -5,  0,  0,  0,  0,  0,  0, -5,
          0,  0,  0,  5,  5,  0,  0,  0
    ]

    private static let queenPST: [Int] = [
        -20,-10,-10, -5, -5,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5,  5,  5,  5,  0,-10,
         -5,  0,  5,  5,  5,  5,  0, -5,
          0,  0,  5,  5,  5,  5,  0, -5,
        -10,  5,  5,  5,  5,  5,  0,-10,
        -10,  0,  5,  0,  0,  0,  0,-10,
        -20,-10,-10, -5, -5,-10,-10,-20
    ]

    private static let kingMidPST: [Int] = [
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -10,-20,-20,-20,-20,-20,-20,-10,
         20, 20,  0,  0,  0,  0, 20, 20,
         20, 30, 10,  0,  0, 10, 30, 20
    ]

    private static let kingEndPST: [Int] = [
        -50,-40,-30,-20,-20,-30,-40,-50,
        -30,-20,-10,  0,  0,-10,-20,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 30, 40, 40, 30,-10,-30,
        -30,-10, 20, 30, 30, 20,-10,-30,
        -30,-30,  0,  0,  0,  0,-30,-30,
        -50,-30,-30,-30,-30,-30,-30,-50
    ]

    public init() {}

    /// Picks a legal move for `board.sideToMove` according to difficulty.
    /// Hard-capped by time budget; respects `cancellation`.
    public func chooseMove(
        board: ChessBoard,
        difficulty: ChessAIDifficulty,
        repetitionHistory: [String: Int] = [:],
        cancellation: ChessCancellationToken? = nil,
        timeLimitSeconds: Double? = nil
    ) -> ChessMove? {
        let moves = board.legalMoves()
        guard !moves.isEmpty else { return nil }
        if moves.count == 1 { return moves[0] }

        switch difficulty {
        case .beginner:
            return chooseBeginnerMove(board: board, moves: moves, cancellation: cancellation)
        case .intermediate:
            let cap = timeLimitSeconds ?? 0.45
            return chooseSearchMove(
                board: board,
                moves: moves,
                maxDepth: 2,
                useQuiescence: true,
                jitterTopWindow: 25,
                repetitionHistory: repetitionHistory,
                deadline: Date().timeIntervalSinceReferenceDate + cap,
                cancellation: cancellation
            )
        case .master:
            let cap = timeLimitSeconds ?? 0.95
            return chooseSearchMove(
                board: board,
                moves: moves,
                maxDepth: 4,
                useQuiescence: true,
                jitterTopWindow: 0,
                repetitionHistory: repetitionHistory,
                deadline: Date().timeIntervalSinceReferenceDate + cap,
                cancellation: cancellation
            )
        }
    }

    /// Computes a strong recommended hint move for the current side to move (capped ≤ 0.4s).
    public func bestHintMove(
        board: ChessBoard,
        repetitionHistory: [String: Int] = [:],
        cancellation: ChessCancellationToken? = nil
    ) -> ChessMove? {
        chooseMove(
            board: board,
            difficulty: .master,
            repetitionHistory: repetitionHistory,
            cancellation: cancellation,
            timeLimitSeconds: 0.35
        )
    }

    // MARK: - Beginner (depth 1 + friendly randomness, still spots mate-in-1)

    private func chooseBeginnerMove(
        board: ChessBoard,
        moves: [ChessMove],
        cancellation: ChessCancellationToken?
    ) -> ChessMove {
        var scored: [(ChessMove, Int)] = []
        scored.reserveCapacity(moves.count)
        let perspective = board.sideToMove
        for move in moves {
            if cancellation?.isCancelled == true { break }
            let next = board.applyingUnchecked(move)
            if next.legalMoves().isEmpty {
                if next.isInCheck(next.sideToMove) {
                    return move // Immediate checkmate!
                }
                scored.append((move, 0))
                continue
            }
            let raw = evaluate(board: next, for: perspective)
            // Add mild random noise (±95cp) so beginner plays varied, beatable lines
            let noisy = raw + Int.random(in: -95...95)
            scored.append((move, noisy))
        }
        scored.sort { $0.1 > $1.1 }
        let poolCount = min(3, scored.count)
        let picked = scored.prefix(poolCount).randomElement()
        return picked?.0 ?? moves[0]
    }

    // MARK: - Iterative Deepening Alpha-Beta

    private final class SearchContext {
        let deadline: TimeInterval
        let cancellation: ChessCancellationToken?
        let useQuiescence: Bool
        let repetitionHistory: [String: Int]
        var aborted = false
        var nodes = 0

        init(deadline: TimeInterval, cancellation: ChessCancellationToken?, useQuiescence: Bool, repetitionHistory: [String: Int]) {
            self.deadline = deadline
            self.cancellation = cancellation
            self.useQuiescence = useQuiescence
            self.repetitionHistory = repetitionHistory
        }

        func shouldAbort() -> Bool {
            if aborted { return true }
            nodes += 1
            if (nodes & 255) == 0 {
                if cancellation?.isCancelled == true || Date().timeIntervalSinceReferenceDate >= deadline {
                    aborted = true
                    return true
                }
            }
            return false
        }
    }

    private func chooseSearchMove(
        board: ChessBoard,
        moves: [ChessMove],
        maxDepth: Int,
        useQuiescence: Bool,
        jitterTopWindow: Int,
        repetitionHistory: [String: Int],
        deadline: TimeInterval,
        cancellation: ChessCancellationToken?
    ) -> ChessMove {
        let ctx = SearchContext(
            deadline: deadline,
            cancellation: cancellation,
            useQuiescence: useQuiescence,
            repetitionHistory: repetitionHistory
        )

        var ordered = orderMoves(moves, on: board, principalMove: nil)
        var bestMove = ordered[0]
        var lastScores: [(ChessMove, Int)] = []

        for depth in 1...maxDepth {
            if ctx.shouldAbort() { break }
            ordered = orderMoves(ordered, on: board, principalMove: bestMove)

            var alpha = -Self.mateScore - 100
            let beta = Self.mateScore + 100
            var depthBestMove = ordered[0]
            var depthBestScore = Int.min
            var depthScores: [(ChessMove, Int)] = []

            for move in ordered {
                if ctx.shouldAbort() { break }
                let next = board.applyingUnchecked(move)
                let repKey = next.repetitionKey
                let repCount = (repetitionHistory[repKey] ?? 0) + 1
                let score: Int
                let searchAlpha = jitterTopWindow > 0 ? max(-Self.mateScore - 100, alpha - jitterTopWindow - 1) : alpha
                if repCount >= 3 || next.halfmoveClock >= 100 || next.isInsufficientMaterial {
                    score = 0
                } else {
                    score = -negamax(board: next, depth: depth - 1, alpha: -beta, beta: -searchAlpha, ply: 1, ctx: ctx)
                }
                if ctx.aborted { break }
                if score > searchAlpha {
                    depthScores.append((move, score))
                }
                if score > depthBestScore {
                    depthBestScore = score
                    depthBestMove = move
                }
                if score > alpha {
                    alpha = score
                }
            }

            if !ctx.aborted && !depthScores.isEmpty {
                bestMove = depthBestMove
                lastScores = depthScores
                if depthBestScore >= Self.mateScore - 1_000 {
                    break // Found forced mate
                }
            }
        }

        if jitterTopWindow > 0 && !lastScores.isEmpty {
            let sorted = lastScores.sorted { $0.1 > $1.1 }
            let topScore = sorted[0].1
            if topScore < Self.mateScore - 1_000 {
                let nearTop = sorted.filter { topScore - $0.1 <= jitterTopWindow }
                if let choice = nearTop.randomElement()?.0 {
                    return choice
                }
            }
        }
        return bestMove
    }

    private func negamax(
        board: ChessBoard,
        depth: Int,
        alpha initialAlpha: Int,
        beta: Int,
        ply: Int,
        ctx: SearchContext
    ) -> Int {
        if ctx.shouldAbort() { return 0 }
        if board.halfmoveClock >= 100 || board.isInsufficientMaterial {
            return 0
        }

        let moves = board.legalMoves()
        if moves.isEmpty {
            if board.isInCheck(board.sideToMove) {
                return -Self.mateScore + ply
            }
            return 0
        }

        if depth <= 0 {
            if ctx.useQuiescence {
                return quiescence(board: board, alpha: initialAlpha, beta: beta, ply: ply, qDepth: 0, ctx: ctx)
            }
            return evaluate(board: board, for: board.sideToMove)
        }

        var alpha = initialAlpha
        let ordered = orderMoves(moves, on: board, principalMove: nil)
        var best = -Self.mateScore - 100

        for move in ordered {
            let next = board.applyingUnchecked(move)
            let score = -negamax(board: next, depth: depth - 1, alpha: -beta, beta: -alpha, ply: ply + 1, ctx: ctx)
            if ctx.aborted { return 0 }
            if score > best { best = score }
            if score > alpha { alpha = score }
            if alpha >= beta { break }
        }
        return best
    }

    private func quiescence(
        board: ChessBoard,
        alpha initialAlpha: Int,
        beta: Int,
        ply: Int,
        qDepth: Int,
        ctx: SearchContext
    ) -> Int {
        if ctx.shouldAbort() { return 0 }
        let standPat = evaluate(board: board, for: board.sideToMove)
        if qDepth >= 4 { return standPat }
        var alpha = initialAlpha
        if standPat >= beta { return beta }
        if standPat > alpha { alpha = standPat }

        let tactical = board.legalMoves().filter { move in
            board.capturedPiece(for: move) != nil || move.promotion != nil
        }
        let ordered = orderMoves(tactical, on: board, principalMove: nil)

        for move in ordered {
            let next = board.applyingUnchecked(move)
            let score = -quiescence(board: next, alpha: -beta, beta: -alpha, ply: ply + 1, qDepth: qDepth + 1, ctx: ctx)
            if ctx.aborted { return 0 }
            if score >= beta { return beta }
            if score > alpha { alpha = score }
        }
        return alpha
    }

    // MARK: - Move Ordering (PV + MVV-LVA + Promotion)

    private func orderMoves(_ moves: [ChessMove], on board: ChessBoard, principalMove: ChessMove?) -> [ChessMove] {
        moves.sorted { lhs, rhs in
            movePriority(lhs, on: board, principalMove: principalMove) > movePriority(rhs, on: board, principalMove: principalMove)
        }
    }

    private func movePriority(_ move: ChessMove, on board: ChessBoard, principalMove: ChessMove?) -> Int {
        if move == principalMove { return 1_000_000 }
        var score = 0
        if let victim = board.capturedPiece(for: move) {
            let attacker = board[move.from]?.kind.centipawnValue ?? 100
            score += 10_000 + victim.kind.centipawnValue * 10 - attacker
        }
        if let promo = move.promotion {
            score += 8_000 + promo.centipawnValue
        }
        if move.isCastle {
            score += 500
        }
        return score
    }

    // MARK: - Static Evaluation

    public func evaluate(board: ChessBoard, for perspective: ChessColor) -> Int {
        var nonPawnMaterial = 0
        for case let p? in board.squares where p.kind != .king && p.kind != .pawn {
            nonPawnMaterial += p.kind.centipawnValue
        }
        let isEndgame = nonPawnMaterial <= 2_600

        var whiteScore = 0
        var blackScore = 0

        for idx in 0..<64 {
            guard let piece = board.squares[idx] else { continue }
            let file = idx & 7
            let rank = idx >> 3
            let pstIdx = piece.color == .white ? ((7 - rank) * 8 + file) : (rank * 8 + file)
            let pstBonus: Int
            switch piece.kind {
            case .pawn: pstBonus = Self.pawnPST[pstIdx]
            case .knight: pstBonus = Self.knightPST[pstIdx]
            case .bishop: pstBonus = Self.bishopPST[pstIdx]
            case .rook: pstBonus = Self.rookPST[pstIdx]
            case .queen: pstBonus = Self.queenPST[pstIdx]
            case .king: pstBonus = isEndgame ? Self.kingEndPST[pstIdx] : Self.kingMidPST[pstIdx]
            }
            let total = piece.kind.centipawnValue + pstBonus
            if piece.color == .white {
                whiteScore += total
            } else {
                blackScore += total
            }
        }

        let diff = whiteScore - blackScore
        return perspective == .white ? diff : -diff
    }
}
