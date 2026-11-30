import Foundation

public struct ChessBoard: Codable, Hashable, Sendable {
    /// 64 squares indexed by `rank * 8 + file` (a1 = 0, h8 = 63).
    public private(set) var squares: [ChessPiece?]
    public private(set) var sideToMove: ChessColor
    public private(set) var castlingRights: ChessCastlingRights
    public private(set) var enPassantTarget: ChessSquare?
    public private(set) var halfmoveClock: Int
    public private(set) var fullmoveNumber: Int

    public static let startingFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

    public init() {
        self = ChessBoard(fen: ChessBoard.startingFEN)!
    }

    public init(
        squares: [ChessPiece?],
        sideToMove: ChessColor = .white,
        castlingRights: ChessCastlingRights = [],
        enPassantTarget: ChessSquare? = nil,
        halfmoveClock: Int = 0,
        fullmoveNumber: Int = 1
    ) {
        precondition(squares.count == 64)
        self.squares = squares
        self.sideToMove = sideToMove
        self.castlingRights = castlingRights
        self.enPassantTarget = enPassantTarget
        self.halfmoveClock = halfmoveClock
        self.fullmoveNumber = fullmoveNumber
    }

    public init?(fen: String) {
        let parts = fen.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count >= 4 else { return nil }
        let ranks = parts[0].split(separator: "/")
        guard ranks.count == 8 else { return nil }

        var board = Array<ChessPiece?>(repeating: nil, count: 64)
        for (rankOffset, rankStr) in ranks.enumerated() {
            let rank = 7 - rankOffset
            var file = 0
            for ch in rankStr {
                if let empty = ch.wholeNumberValue {
                    file += empty
                } else if let piece = ChessPiece(fenCharacter: ch), file < 8 {
                    board[rank * 8 + file] = piece
                    file += 1
                } else {
                    return nil
                }
            }
            guard file == 8 else { return nil }
        }

        let side: ChessColor
        switch parts[1] {
        case "w": side = .white
        case "b": side = .black
        default: return nil
        }

        guard let rights = ChessCastlingRights(fenString: String(parts[2])) else { return nil }

        let ep: ChessSquare?
        if parts[3] == "-" {
            ep = nil
        } else {
            guard let sq = ChessSquare(algebraic: String(parts[3])) else { return nil }
            ep = sq
        }

        let halfmove = parts.count > 4 ? (Int(parts[4]) ?? 0) : 0
        let fullmove = parts.count > 5 ? (Int(parts[5]) ?? 1) : 1

        self.init(
            squares: board,
            sideToMove: side,
            castlingRights: rights,
            enPassantTarget: ep,
            halfmoveClock: halfmove,
            fullmoveNumber: fullmove
        )
    }

    public var fen: String {
        var rankStrings: [String] = []
        for rank in stride(from: 7, through: 0, by: -1) {
            var line = ""
            var empty = 0
            for file in 0..<8 {
                if let piece = squares[rank * 8 + file] {
                    if empty > 0 { line.append("\(empty)"); empty = 0 }
                    line.append(piece.fenCharacter)
                } else {
                    empty += 1
                }
            }
            if empty > 0 { line.append("\(empty)") }
            rankStrings.append(line)
        }
        let side = sideToMove == .white ? "w" : "b"
        let ep = enPassantTarget?.algebraic ?? "-"
        return "\(rankStrings.joined(separator: "/")) \(side) \(castlingRights.fenString) \(ep) \(halfmoveClock) \(fullmoveNumber)"
    }

    public subscript(square: ChessSquare) -> ChessPiece? {
        get { squares[square.index] }
        set { squares[square.index] = newValue }
    }

    public subscript(file: Int, rank: Int) -> ChessPiece? {
        guard (0..<8).contains(file), (0..<8).contains(rank) else { return nil }
        return squares[rank * 8 + file]
    }

    public func kingSquare(for color: ChessColor) -> ChessSquare? {
        for idx in 0..<64 {
            if let p = squares[idx], p.color == color, p.kind == .king {
                return ChessSquare(index: idx)
            }
        }
        return nil
    }

    /// Position key used for FIDE threefold repetition:
    /// board layout + side to move + castling rights + en passant square ONLY if a legal en passant capture actually exists.
    public var repetitionKey: String {
        var boardPart = ""
        boardPart.reserveCapacity(72)
        for rank in stride(from: 7, through: 0, by: -1) {
            var empty = 0
            for file in 0..<8 {
                if let piece = squares[rank * 8 + file] {
                    if empty > 0 { boardPart.append("\(empty)"); empty = 0 }
                    boardPart.append(piece.fenCharacter)
                } else {
                    empty += 1
                }
            }
            if empty > 0 { boardPart.append("\(empty)") }
            if rank > 0 { boardPart.append("/") }
        }
        let epString: String
        if let ep = enPassantTarget, hasLegalEnPassantCapture(at: ep) {
            epString = ep.algebraic
        } else {
            epString = "-"
        }
        let side = sideToMove == .white ? "w" : "b"
        return "\(boardPart) \(side) \(castlingRights.fenString) \(epString)"
    }

    private func hasLegalEnPassantCapture(at epSquare: ChessSquare) -> Bool {
        let pawnRank = sideToMove == .white ? epSquare.rank - 1 : epSquare.rank + 1
        guard (0..<8).contains(pawnRank) else { return false }
        for df in [-1, 1] {
            let f = epSquare.file + df
            guard let from = ChessSquare(file: f, rank: pawnRank),
                  let piece = self[from],
                  piece.color == sideToMove,
                  piece.kind == .pawn else { continue }
            let move = ChessMove(from: from, to: epSquare, isEnPassant: true)
            let next = applyingUnchecked(move)
            if !next.isInCheck(sideToMove) {
                return true
            }
        }
        return false
    }

    // MARK: - Attack Detection

    public func isInCheck(_ color: ChessColor) -> Bool {
        guard let kingSq = kingSquare(for: color) else { return false }
        return isSquareAttacked(kingSq, by: color.opposite)
    }

    public func isSquareAttacked(_ square: ChessSquare, by attacker: ChessColor) -> Bool {
        let f = square.file
        let r = square.rank

        // 1. Pawn attacks
        let pawnSourceRank = attacker == .white ? r - 1 : r + 1
        if (0..<8).contains(pawnSourceRank) {
            for df in [-1, 1] {
                let pf = f + df
                if (0..<8).contains(pf),
                   let p = squares[pawnSourceRank * 8 + pf],
                   p.color == attacker, p.kind == .pawn {
                    return true
                }
            }
        }

        // 2. Knight attacks
        let knightOffsets = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
        for (df, dr) in knightOffsets {
            let nf = f + df, nr = r + dr
            if (0..<8).contains(nf), (0..<8).contains(nr),
               let p = squares[nr * 8 + nf],
               p.color == attacker, p.kind == .knight {
                return true
            }
        }

        // 3. King attacks
        for df in -1...1 {
            for dr in -1...1 where !(df == 0 && dr == 0) {
                let kf = f + df, kr = r + dr
                if (0..<8).contains(kf), (0..<8).contains(kr),
                   let p = squares[kr * 8 + kf],
                   p.color == attacker, p.kind == .king {
                    return true
                }
            }
        }

        // 4. Orthogonal sliders (rook / queen)
        let orthoDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for (df, dr) in orthoDirs {
            var cf = f + df, cr = r + dr
            while (0..<8).contains(cf), (0..<8).contains(cr) {
                if let p = squares[cr * 8 + cf] {
                    if p.color == attacker && (p.kind == .rook || p.kind == .queen) {
                        return true
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        // 5. Diagonal sliders (bishop / queen)
        let diagDirs = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        for (df, dr) in diagDirs {
            var cf = f + df, cr = r + dr
            while (0..<8).contains(cf), (0..<8).contains(cr) {
                if let p = squares[cr * 8 + cf] {
                    if p.color == attacker && (p.kind == .bishop || p.kind == .queen) {
                        return true
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        return false
    }

    // MARK: - Move Generation

    public func legalMoves() -> [ChessMove] {
        var result: [ChessMove] = []
        result.reserveCapacity(40)
        let mover = sideToMove
        for idx in 0..<64 {
            guard let piece = squares[idx], piece.color == mover else { continue }
            let from = ChessSquare(uncheckedFile: idx & 7, rank: idx >> 3)
            appendPseudoLegalMoves(from: from, piece: piece, into: &result)
        }
        return result.filter { move in
            let next = applyingUnchecked(move)
            return !next.isInCheck(mover)
        }
    }

    public func legalMoves(from square: ChessSquare) -> [ChessMove] {
        guard let piece = self[square], piece.color == sideToMove else { return [] }
        var pseudo: [ChessMove] = []
        appendPseudoLegalMoves(from: square, piece: piece, into: &pseudo)
        let mover = sideToMove
        return pseudo.filter { move in
            let next = applyingUnchecked(move)
            return !next.isInCheck(mover)
        }
    }

    private func appendPseudoLegalMoves(from: ChessSquare, piece: ChessPiece, into list: inout [ChessMove]) {
        let f = from.file
        let r = from.rank
        let color = piece.color
        let enemy = color.opposite

        switch piece.kind {
        case .pawn:
            let dir = color == .white ? 1 : -1
            let startRank = color == .white ? 1 : 6
            let promoRank = color == .white ? 7 : 0
            let nextRank = r + dir

            if (0..<8).contains(nextRank) {
                // Single push
                let oneStep = ChessSquare(uncheckedFile: f, rank: nextRank)
                if squares[oneStep.index] == nil {
                    if nextRank == promoRank {
                        for promo in ChessPieceKind.promotionChoices {
                            list.append(ChessMove(from: from, to: oneStep, promotion: promo))
                        }
                    } else {
                        list.append(ChessMove(from: from, to: oneStep))
                        // Double push from starting rank
                        if r == startRank {
                            let twoStep = ChessSquare(uncheckedFile: f, rank: r + 2 * dir)
                            if squares[twoStep.index] == nil {
                                list.append(ChessMove(from: from, to: twoStep))
                            }
                        }
                    }
                }

                // Captures (normal & en passant)
                for df in [-1, 1] {
                    let nf = f + df
                    guard (0..<8).contains(nf) else { continue }
                    let target = ChessSquare(uncheckedFile: nf, rank: nextRank)
                    if let victim = squares[target.index], victim.color == enemy {
                        if nextRank == promoRank {
                            for promo in ChessPieceKind.promotionChoices {
                                list.append(ChessMove(from: from, to: target, promotion: promo))
                            }
                        } else {
                            list.append(ChessMove(from: from, to: target))
                        }
                    } else if let ep = enPassantTarget, ep == target {
                        // Ensure enemy pawn actually stands beside us
                        let capturedSq = ChessSquare(uncheckedFile: nf, rank: r)
                        if let victim = squares[capturedSq.index], victim.color == enemy, victim.kind == .pawn {
                            list.append(ChessMove(from: from, to: target, isEnPassant: true))
                        }
                    }
                }
            }

        case .knight:
            let offsets = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
            for (df, dr) in offsets {
                let nf = f + df, nr = r + dr
                guard (0..<8).contains(nf), (0..<8).contains(nr) else { continue }
                let target = ChessSquare(uncheckedFile: nf, rank: nr)
                if squares[target.index]?.color != color {
                    list.append(ChessMove(from: from, to: target))
                }
            }

        case .bishop:
            appendSliderMoves(from: from, color: color, dirs: [(1, 1), (1, -1), (-1, 1), (-1, -1)], into: &list)

        case .rook:
            appendSliderMoves(from: from, color: color, dirs: [(1, 0), (-1, 0), (0, 1), (0, -1)], into: &list)

        case .queen:
            appendSliderMoves(from: from, color: color, dirs: [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)], into: &list)

        case .king:
            for df in -1...1 {
                for dr in -1...1 where !(df == 0 && dr == 0) {
                    let nf = f + df, nr = r + dr
                    guard (0..<8).contains(nf), (0..<8).contains(nr) else { continue }
                    let target = ChessSquare(uncheckedFile: nf, rank: nr)
                    if squares[target.index]?.color != color {
                        list.append(ChessMove(from: from, to: target))
                    }
                }
            }
            appendCastlingMoves(from: from, color: color, into: &list)
        }
    }

    private func appendSliderMoves(from: ChessSquare, color: ChessColor, dirs: [(Int, Int)], into list: inout [ChessMove]) {
        for (df, dr) in dirs {
            var cf = from.file + df
            var cr = from.rank + dr
            while (0..<8).contains(cf), (0..<8).contains(cr) {
                let target = ChessSquare(uncheckedFile: cf, rank: cr)
                if let occupant = squares[target.index] {
                    if occupant.color != color {
                        list.append(ChessMove(from: from, to: target))
                    }
                    break
                } else {
                    list.append(ChessMove(from: from, to: target))
                }
                cf += df
                cr += dr
            }
        }
    }

    private func appendCastlingMoves(from: ChessSquare, color: ChessColor, into list: inout [ChessMove]) {
        let backRank = color == .white ? 0 : 7
        guard from.file == 4, from.rank == backRank else { return }
        let enemy = color.opposite
        guard !isSquareAttacked(from, by: enemy) else { return }

        // King-side castling (O-O): e->g, h->f
        let ksRight: ChessCastlingRights = color == .white ? .whiteKingSide : .blackKingSide
        if castlingRights.contains(ksRight) {
            let fSq = ChessSquare(uncheckedFile: 5, rank: backRank)
            let gSq = ChessSquare(uncheckedFile: 6, rank: backRank)
            let hSq = ChessSquare(uncheckedFile: 7, rank: backRank)
            if squares[fSq.index] == nil,
               squares[gSq.index] == nil,
               squares[hSq.index] == ChessPiece(color: color, kind: .rook),
               !isSquareAttacked(fSq, by: enemy),
               !isSquareAttacked(gSq, by: enemy) {
                list.append(ChessMove(from: from, to: gSq, isCastleKingSide: true))
            }
        }

        // Queen-side castling (O-O-O): e->c, a->d
        let qsRight: ChessCastlingRights = color == .white ? .whiteQueenSide : .blackQueenSide
        if castlingRights.contains(qsRight) {
            let dSq = ChessSquare(uncheckedFile: 3, rank: backRank)
            let cSq = ChessSquare(uncheckedFile: 2, rank: backRank)
            let bSq = ChessSquare(uncheckedFile: 1, rank: backRank)
            let aSq = ChessSquare(uncheckedFile: 0, rank: backRank)
            if squares[dSq.index] == nil,
               squares[cSq.index] == nil,
               squares[bSq.index] == nil,
               squares[aSq.index] == ChessPiece(color: color, kind: .rook),
               !isSquareAttacked(dSq, by: enemy),
               !isSquareAttacked(cSq, by: enemy) {
                list.append(ChessMove(from: from, to: cSq, isCastleQueenSide: true))
            }
        }
    }

    // MARK: - Applying Moves

    public func applying(_ move: ChessMove) -> ChessBoard? {
        guard legalMoves(from: move.from).contains(move) else { return nil }
        return applyingUnchecked(move)
    }

    public func applyingUnchecked(_ move: ChessMove) -> ChessBoard {
        var next = self
        guard let moving = next.squares[move.from.index] else { return next }
        let captured = next.squares[move.to.index]

        next.squares[move.from.index] = nil

        // En passant capture removes pawn on same rank as `from` and same file as `to`
        if move.isEnPassant {
            let victimSq = ChessSquare(uncheckedFile: move.to.file, rank: move.from.rank)
            next.squares[victimSq.index] = nil
        }

        // Place moved (or promoted) piece
        let placed = ChessPiece(color: moving.color, kind: move.promotion ?? moving.kind)
        next.squares[move.to.index] = placed

        // Castling rook relocation
        if move.isCastleKingSide {
            let backRank = moving.color == .white ? 0 : 7
            let rookFrom = ChessSquare(uncheckedFile: 7, rank: backRank)
            let rookTo = ChessSquare(uncheckedFile: 5, rank: backRank)
            next.squares[rookTo.index] = next.squares[rookFrom.index]
            next.squares[rookFrom.index] = nil
        } else if move.isCastleQueenSide {
            let backRank = moving.color == .white ? 0 : 7
            let rookFrom = ChessSquare(uncheckedFile: 0, rank: backRank)
            let rookTo = ChessSquare(uncheckedFile: 3, rank: backRank)
            next.squares[rookTo.index] = next.squares[rookFrom.index]
            next.squares[rookFrom.index] = nil
        }

        // Update castling rights when king or corner rooks move or are captured
        if moving.kind == .king {
            if moving.color == .white {
                next.castlingRights.remove([.whiteKingSide, .whiteQueenSide])
            } else {
                next.castlingRights.remove([.blackKingSide, .blackQueenSide])
            }
        }
        for sq in [move.from, move.to] {
            switch (sq.file, sq.rank) {
            case (0, 0): next.castlingRights.remove(.whiteQueenSide)
            case (7, 0): next.castlingRights.remove(.whiteKingSide)
            case (0, 7): next.castlingRights.remove(.blackQueenSide)
            case (7, 7): next.castlingRights.remove(.blackKingSide)
            default: break
            }
        }

        // Update en passant target square on double pawn push
        if moving.kind == .pawn && abs(move.to.rank - move.from.rank) == 2 {
            let midRank = (move.from.rank + move.to.rank) / 2
            next.enPassantTarget = ChessSquare(uncheckedFile: move.from.file, rank: midRank)
        } else {
            next.enPassantTarget = nil
        }

        // Update halfmove clock & fullmove number
        if moving.kind == .pawn || captured != nil || move.isEnPassant {
            next.halfmoveClock = 0
        } else {
            next.halfmoveClock += 1
        }
        if moving.color == .black {
            next.fullmoveNumber += 1
        }
        next.sideToMove = moving.color.opposite

        return next
    }

    /// Returns the captured piece if `move` is a capture on this board.
    public func capturedPiece(for move: ChessMove) -> ChessPiece? {
        if move.isEnPassant {
            let victimSq = ChessSquare(uncheckedFile: move.to.file, rank: move.from.rank)
            return squares[victimSq.index]
        }
        return squares[move.to.index]
    }

    // MARK: - Game Status & Draw Rules

    public var isInsufficientMaterial: Bool {
        var whiteMinors: [(ChessPieceKind, ChessSquare)] = []
        var blackMinors: [(ChessPieceKind, ChessSquare)] = []

        for idx in 0..<64 {
            guard let p = squares[idx], p.kind != .king else { continue }
            switch p.kind {
            case .queen, .rook, .pawn:
                return false
            case .bishop, .knight:
                let sq = ChessSquare(uncheckedFile: idx & 7, rank: idx >> 3)
                if p.color == .white {
                    whiteMinors.append((p.kind, sq))
                } else {
                    blackMinors.append((p.kind, sq))
                }
            case .king:
                break
            }
        }

        let totalMinors = whiteMinors.count + blackMinors.count
        // K vs K, K+N vs K, K+B vs K
        if totalMinors <= 1 {
            return true
        }
        // K+B vs K+B with both bishops on the same square color
        if whiteMinors.count == 1, blackMinors.count == 1,
           whiteMinors[0].0 == .bishop, blackMinors[0].0 == .bishop,
           whiteMinors[0].1.isLightSquare == blackMinors[0].1.isLightSquare {
            return true
        }
        return false
    }

    public func status(repetitionCount: Int = 1) -> ChessGameStatus {
        let moves = legalMoves()
        let inCheck = isInCheck(sideToMove)
        if moves.isEmpty {
            return inCheck ? .checkmate(winner: sideToMove.opposite) : .stalemate
        }
        if isInsufficientMaterial {
            return .drawInsufficientMaterial
        }
        if repetitionCount >= 3 {
            return .drawThreefoldRepetition
        }
        if halfmoveClock >= 100 {
            return .drawFiftyMoveRule
        }
        return inCheck ? .check(sideToMove) : .ongoing
    }

    /// Computes captured pieces relative to a standard initial set (accounting cleanly for promotions by comparing material).
    public func materialBalance() -> Int {
        var white = 0
        var black = 0
        for case let p? in squares {
            if p.color == .white { white += p.kind.materialValue }
            else { black += p.kind.materialValue }
        }
        return white - black
    }
}
