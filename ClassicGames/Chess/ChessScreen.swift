import SwiftUI

private enum ChessTheme {
    static let bgTop = Color(red: 0xF6/255, green: 0xF1/255, blue: 0xE6/255)
    static let bgBottom = Color(red: 0xE9/255, green: 0xE0/255, blue: 0xCE/255)
    static let cardBg = Color(red: 0xFE/255, green: 0xFB/255, blue: 0xF4/255)
    static let cardSecondary = Color(red: 0xF5/255, green: 0xEE/255, blue: 0xE0/255)
    static let walnutFrame = Color(red: 0x68/255, green: 0x46/255, blue: 0x2C/255)
    static let walnutBevel = Color(red: 0x8A/255, green: 0x62/255, blue: 0x42/255)
    static let walnutDark = Color(red: 0x4C/255, green: 0x31/255, blue: 0x1E/255)
    static let lightTile = Color(red: 0xF3/255, green: 0xEA/255, blue: 0xD6/255)
    static let darkTile = Color(red: 0x7C/255, green: 0x9C/255, blue: 0x76/255)
    static let coordOnLight = Color(red: 0x74/255, green: 0x8E/255, blue: 0x6C/255)
    static let coordOnDark = Color(red: 0xEA/255, green: 0xE2/255, blue: 0xCC/255)
    static let forestGreen = Color(red: 0x2F/255, green: 0x6C/255, blue: 0x4E/255)
    static let softGreen = Color(red: 0xE7/255, green: 0xF3/255, blue: 0xEB/255)
    static let hintGold = Color(red: 0xD4/255, green: 0x94/255, blue: 0x2A/255)
    static let softGold = Color(red: 0xFE/255, green: 0xF3/255, blue: 0xD6/255)
    static let checkRed = Color(red: 0xCE/255, green: 0x3A/255, blue: 0x31/255)
    static let softRed = Color(red: 0xFD/255, green: 0xEA/255, blue: 0xE8/255)
    static let ink = Color(red: 0x2C/255, green: 0x24/255, blue: 0x1E/255)
    static let mutedInk = Color(red: 0x6F/255, green: 0x62/255, blue: 0x54/255)
    static let border = Color(red: 0xC9/255, green: 0xB8/255, blue: 0x96/255)
    static let disabledBg = Color(red: 0xE0/255, green: 0xDB/255, blue: 0xD2/255)
    static let disabledBorder = Color(red: 0xB6/255, green: 0xAE/255, blue: 0xA2/255)
    static let disabledText = Color(red: 0x8A/255, green: 0x84/255, blue: 0x7C/255)
}

extension ChessPiece {
    var assetName: String {
        "piece_\(color.rawValue)_\(kind.rawValue)"
    }
}

struct ChessScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var model: ChessModel
    @State private var showNewGameSheet = false
    @State private var showConfirmNewGame = false
    @State private var showPauseMenu = false
    @State private var showRulesHelp = false
    @State private var showConfirmResign = false
    @State private var showRecords = false
    @State private var showEndgameCard = false

    // New-game draft choices
    @State private var draftMode: ChessMode = .vsAI
    @State private var draftDifficulty: ChessAIDifficulty = .intermediate
    @State private var draftPlayerColor: ChessColor = .white
    @State private var draftFlipTwoPlayer: Bool = false

    init() {
        let env = ProcessInfo.processInfo.environment
        let ns = env["CLASSICGAMES_CHESS_NS"] ?? "classicgames.chess"
        let store = UserDefaultsChessStore(namespace: ns)
        let autoResume = env["CLASSICGAMES_CHESS_FRESH"] != "1"
        let m = ChessModel(store: store, autoResume: autoResume)
        if let fen = env["CLASSICGAMES_CHESS_FEN"], let customBoard = ChessBoard(fen: fen) {
            m.newGame(mode: .localTwoPlayer, startingBoard: customBoard)
        }
        _model = State(initialValue: m)
    }

    private var isAX: Bool { typeSize.isAccessibilitySize }

    private var topColor: ChessColor { model.bottomColor.opposite }
    private var bottomColor: ChessColor { model.bottomColor }

    var body: some View {
        ZStack {
            LinearGradient(colors: [ChessTheme.bgTop, ChessTheme.bgBottom], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: isAX ? 8 : 10) {
                topBar
                playerBar(color: topColor, isBottom: false)
                chessBoardView
                playerBar(color: bottomColor, isBottom: true)
                if !isAX {
                    Text(statusHintText)
                        .font(.footnote)
                        .foregroundStyle(ChessTheme.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .accessibilityIdentifier("chess.subtitle")
                }
                Spacer(minLength: 0)
                bottomControls
            }
            .padding(.horizontal, isAX ? 14 : 18)
            .padding(.top, 6)
            .padding(.bottom, isAX ? 8 : 12)

            if let pending = model.pendingPromotion {
                dimBackdrop { model.cancelPromotion() }
                promotionOverlay(pending)
            }

            if showNewGameSheet {
                dimBackdrop { showNewGameSheet = false }
                newGameCard
            }

            if showConfirmNewGame {
                dimBackdrop { showConfirmNewGame = false }
                confirmNewGameCard
            }

            if showPauseMenu {
                dimBackdrop { showPauseMenu = false }
                pauseCard
            }

            if showConfirmResign {
                dimBackdrop { showConfirmResign = false }
                confirmResignCard
            }

            if showRecords {
                dimBackdrop { showRecords = false }
                recordsCard
            }

            if showEndgameCard && model.status.isTerminal {
                dimBackdrop { showEndgameCard = false }
                endgameCard
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            syncDraftFromModel()
            if ChessLaunchIntent.openNewGameOnAppear {
                ChessLaunchIntent.openNewGameOnAppear = false
                showNewGameSheet = true
            }
            if model.status.isTerminal {
                showEndgameCard = true
            }
        }
        .onDisappear {
            model.cancelBackgroundTasks()
        }
        .onChange(of: model.status) { _, newStatus in
            if newStatus.isTerminal {
                showEndgameCard = true
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                model.cancelBackgroundTasks()
                router.pop()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ChessTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(ChessTheme.cardBg, in: Circle())
                    .overlay(Circle().strokeBorder(ChessTheme.border, lineWidth: 1.2))
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回")
            .accessibilityIdentifier("chess.back")

            Spacer(minLength: 4)

            Button {
                syncDraftFromModel()
                showNewGameSheet = true
            } label: {
                Text(headerTitle)
                    .font(isAX ? .system(size: 17, weight: .bold) : .subheadline.weight(.bold))
                    .foregroundStyle(ChessTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(ChessTheme.cardBg, in: Capsule())
                    .overlay(Capsule().strokeBorder(ChessTheme.walnutFrame, lineWidth: 1.4))
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chess.title")

            Spacer(minLength: 4)

            Button {
                showRecords = true
            } label: {
                Text("战绩")
                    .font(isAX ? .system(size: 17, weight: .semibold) : .subheadline.weight(.semibold))
                    .foregroundStyle(ChessTheme.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .frame(minWidth: 56, minHeight: 44)
                    .background(ChessTheme.cardBg, in: Capsule())
                    .overlay(Capsule().strokeBorder(ChessTheme.border, lineWidth: 1.2))
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chess.records.open")
        }
    }

    private var headerTitle: String {
        switch model.mode {
        case .vsAI:
            return isAX
                ? "\(model.difficulty.displayName) AI · \(model.playerColor.displayName)"
                : "国际象棋 · \(model.difficulty.displayName) AI"
        case .localTwoPlayer:
            return isAX ? "双人同屏" : "国际象棋 · 双人同屏"
        }
    }

    private var statusHintText: String {
        if model.isAIThinking {
            return "AI 正在思考最佳着法…"
        }
        if model.hintMove != nil {
            return "已用暖金虚线标出推荐走法，点击棋子即可自行落子"
        }
        if case .check(let c) = model.status {
            return "\(c.displayName)正在被将军，请立即解将！"
        }
        return "点选棋子查看合法落点 · 支持王车易位与吃过路兵"
    }

    // MARK: - Player Info Bar

    private func playerBar(color: ChessColor, isBottom: Bool) -> some View {
        let isTurn = !model.status.isTerminal && model.board.sideToMove == color
        let isChecked: Bool = {
            if case .check(let c) = model.status { return c == color }
            return false
        }()
        let isAIHere = model.mode == .vsAI && color != model.playerColor
        let captured = color == .white ? model.capturedSummary.capturedByWhite : model.capturedSummary.capturedByBlack
        let adv = model.capturedSummary.advantage(for: color)

        let name: String = {
            switch model.mode {
            case .vsAI:
                if color == model.playerColor {
                    return "我 · \(color.displayName)"
                } else {
                    return "\(model.difficulty.displayName) AI · \(color.displayName)"
                }
            case .localTwoPlayer:
                return color == .white ? "白方（先手）" : "黑方（后手）"
            }
        }()

        return HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(ChessTheme.cardSecondary)
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1))
                Image(ChessPiece(color: color, kind: .king).assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            }
            .frame(width: isAX ? 32 : 36, height: isAX ? 32 : 36)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(isAX ? .system(size: 16, weight: .bold) : .subheadline.weight(.bold))
                    .foregroundStyle(ChessTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if !isAX {
                    HStack(spacing: 2) {
                        if captured.isEmpty && adv == 0 {
                            Text("尚未吃子")
                                .font(.caption2)
                                .foregroundStyle(ChessTheme.mutedInk.opacity(0.7))
                        } else {
                            ForEach(Array(captured.prefix(10).enumerated()), id: \.offset) { _, p in
                                Image(p.assetName)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 15, height: 15)
                            }
                            if adv > 0 {
                                Text("+\(adv)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(ChessTheme.forestGreen)
                                    .padding(.leading, 3)
                            }
                        }
                    }
                    .frame(height: 16)
                }
            }

            Spacer(minLength: 4)

            if isChecked {
                Text("将军！")
                    .font(isAX ? .system(size: 15, weight: .bold) : .caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(ChessTheme.checkRed, in: Capsule())
                    .accessibilityIdentifier("chess.badge.check")
            } else if isAIHere && model.isAIThinking {
                HStack(spacing: 5) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("思考中")
                        .font(isAX ? .system(size: 15, weight: .semibold) : .caption.weight(.semibold))
                        .foregroundStyle(ChessTheme.forestGreen)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(ChessTheme.softGreen, in: Capsule())
                .overlay(Capsule().strokeBorder(ChessTheme.forestGreen.opacity(0.35), lineWidth: 1))
                .accessibilityIdentifier("chess.badge.thinking")
            } else if isTurn {
                Text("当前回合")
                    .font(isAX ? .system(size: 15, weight: .semibold) : .caption.weight(.semibold))
                    .foregroundStyle(ChessTheme.forestGreen)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(ChessTheme.softGreen, in: Capsule())
                    .overlay(Capsule().strokeBorder(ChessTheme.forestGreen.opacity(0.4), lineWidth: 1))
                    .accessibilityIdentifier(isBottom ? "chess.turn.bottom" : "chess.turn.top")
            } else if isAX && adv > 0 {
                Text("+\(adv)")
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
                    .foregroundStyle(ChessTheme.forestGreen)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ChessTheme.softGreen, in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, isAX ? 6 : 8)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isChecked ? ChessTheme.checkRed : (isTurn ? ChessTheme.forestGreen : ChessTheme.border),
                    lineWidth: (isChecked || isTurn) ? 1.8 : 1
                )
        )
        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
    }

    // MARK: - 8x8 Chessboard

    private var chessBoardView: some View {
        let ranks: [Int] = bottomColor == .white ? Array(stride(from: 7, through: 0, by: -1)) : Array(0..<8)
        let files: [Int] = bottomColor == .white ? Array(0..<8) : Array(stride(from: 7, through: 0, by: -1))
        let legalTargets = Set(model.legalMovesForSelection.map(\.to))
        let lastFrom = model.lastMove?.from
        let lastTo = model.lastMove?.to
        let hintFrom = model.hintMove?.from
        let hintTo = model.hintMove?.to
        let checkedSq = model.checkedKingSquare

        return VStack(spacing: 0) {
            ForEach(Array(ranks.enumerated()), id: \.element) { rowIdx, rank in
                HStack(spacing: 0) {
                    ForEach(Array(files.enumerated()), id: \.element) { colIdx, file in
                        let sq = ChessSquare(uncheckedFile: file, rank: rank)
                        let isLight = sq.isLightSquare
                        let piece = model.board[sq]
                        let isSelected = model.selectedSquare == sq
                        let isLast = sq == lastFrom || sq == lastTo
                        let isHint = sq == hintFrom || sq == hintTo
                        let isChecked = sq == checkedSq
                        let isLegal = legalTargets.contains(sq)
                        let isCaptureTarget = isLegal && (piece != nil || model.legalMovesForSelection.contains { $0.to == sq && $0.isEnPassant })

                        Button {
                            model.selectSquare(sq)
                        } label: {
                            ZStack {
                                Rectangle()
                                    .fill(isLight ? ChessTheme.lightTile : ChessTheme.darkTile)

                                if isLast {
                                    Image("tile_highlight_last_move")
                                        .resizable()
                                        .allowsHitTesting(false)
                                }
                                if isSelected {
                                    Image("tile_highlight_selected")
                                        .resizable()
                                        .allowsHitTesting(false)
                                }
                                if isChecked {
                                    Image("tile_highlight_check")
                                        .resizable()
                                        .allowsHitTesting(false)
                                }
                                if isHint {
                                    Image("tile_hint_frame")
                                        .resizable()
                                        .allowsHitTesting(false)
                                }

                                // Coordinates: rank on left column (top-left), file on bottom row (bottom-right)
                                if colIdx == 0 {
                                    Text("\(rank + 1)")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(isLight ? ChessTheme.coordOnLight : ChessTheme.coordOnDark)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                        .padding(.top, 2)
                                        .padding(.leading, 2.5)
                                        .allowsHitTesting(false)
                                }
                                if rowIdx == 7 {
                                    let letter = String(UnicodeScalar(Int(UnicodeScalar("a").value) + file)!)
                                    Text(letter)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(isLight ? ChessTheme.coordOnLight : ChessTheme.coordOnDark)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                        .padding(.bottom, 1.5)
                                        .padding(.trailing, 3)
                                        .allowsHitTesting(false)
                                }

                                if let piece {
                                    Image(piece.assetName)
                                        .resizable()
                                        .scaledToFit()
                                        .padding(2)
                                        .allowsHitTesting(false)
                                }

                                if isLegal {
                                    Image(isCaptureTarget ? "tile_legal_capture_ring" : "tile_legal_dot")
                                        .resizable()
                                        .scaledToFit()
                                        .allowsHitTesting(false)
                                }
                            }
                            .aspectRatio(1, contentMode: .fit)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("chess.sq.\(sq.algebraic)")
                        .accessibilityLabel(squareAccessibilityLabel(sq: sq, piece: piece, isLegal: isLegal))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(ChessTheme.walnutDark, lineWidth: 1.2)
        )
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [ChessTheme.walnutBevel, ChessTheme.walnutFrame, ChessTheme.walnutDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(ChessTheme.walnutDark, lineWidth: 1.5)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 10, y: 5)
        .frame(maxWidth: 420)
        .accessibilityElement(children: .contain)
    }

    private func squareAccessibilityLabel(sq: ChessSquare, piece: ChessPiece?, isLegal: Bool) -> String {
        var parts = [sq.algebraic]
        if let piece {
            parts.append("\(piece.color.displayName)\(piece.kind.displayName)")
        } else {
            parts.append("空位")
        }
        if isLegal { parts.append("可落子") }
        return parts.joined(separator: " ")
    }

    // MARK: - Bottom Controls (4-in-row default, 2x2 in AX5)

    private var bottomControls: some View {
        let undoBtn = actionButton(
            title: "悔棋",
            systemImage: "arrow.uturn.backward",
            id: "chess.undo",
            accent: .normal,
            disabled: !model.canUndo
        ) {
            model.undo()
        }
        let hintBtn = actionButton(
            title: model.isHintThinking ? "计算中" : "提示",
            systemImage: "lightbulb.fill",
            id: "chess.hint",
            accent: .gold,
            disabled: !model.isPlayersTurn || model.isHintThinking
        ) {
            model.requestHint()
        }
        let newBtn = actionButton(
            title: "新局",
            systemImage: "arrow.clockwise",
            id: "chess.new",
            accent: .normal,
            disabled: false
        ) {
            if model.history.isEmpty || model.status.isTerminal {
                syncDraftFromModel()
                showNewGameSheet = true
            } else {
                showConfirmNewGame = true
            }
        }
        let pauseBtn = actionButton(
            title: "暂停",
            systemImage: "pause.fill",
            id: "chess.pause",
            accent: .normal,
            disabled: false
        ) {
            showPauseMenu = true
        }

        return Group {
            if isAX {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    undoBtn
                    hintBtn
                    newBtn
                    pauseBtn
                }
            } else {
                HStack(spacing: 10) {
                    undoBtn
                    hintBtn
                    newBtn
                    pauseBtn
                }
            }
        }
    }

    private enum ActionAccent { case normal, gold }

    private func actionButton(
        title: String,
        systemImage: String,
        id: String,
        accent: ActionAccent,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let bg: Color = disabled ? ChessTheme.disabledBg : (accent == .gold ? ChessTheme.softGold : ChessTheme.cardBg)
        let border: Color = disabled ? ChessTheme.disabledBorder : (accent == .gold ? ChessTheme.hintGold : ChessTheme.border)
        let fg: Color = disabled ? ChessTheme.disabledText : (accent == .gold ? Color(red: 0x8C/255, green: 0x57/255, blue: 0x0A/255) : ChessTheme.ink)

        return Button(action: action) {
            Group {
                if isAX {
                    HStack(spacing: 8) {
                        Image(systemName: systemImage)
                            .font(.system(size: 17, weight: .semibold))
                        Text(title)
                            .font(.system(size: 17, weight: .semibold))
                            .lineLimit(1)
                    }
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: systemImage)
                            .font(.system(size: 16, weight: .semibold))
                        Text(title)
                            .font(.footnote.weight(.semibold))
                            .lineLimit(1)
                    }
                }
            }
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(border, lineWidth: accent == .gold && !disabled ? 1.6 : 1.2))
            .shadow(color: .black.opacity(disabled ? 0 : 0.05), radius: 4, y: 2)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityIdentifier(id)
    }

    // MARK: - Promotion Overlay

    private func promotionOverlay(_ pending: ChessPendingPromotion) -> some View {
        VStack(spacing: 14) {
            Text("选择升变棋子")
                .font(.headline.bold())
                .foregroundStyle(ChessTheme.ink)

            let choices = ChessPieceKind.promotionChoices
            let cols = isAX ? [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
                            : Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(choices, id: \.self) { kind in
                    let isQueen = kind == .queen
                    Button {
                        model.commitPromotion(kind)
                    } label: {
                        VStack(spacing: 6) {
                            Image(ChessPiece(color: pending.color, kind: kind).assetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 44, height: 44)
                            Text(kind.displayName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(ChessTheme.ink)
                            if isQueen {
                                Text("推荐")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Color(red: 0x8C/255, green: 0x57/255, blue: 0x0A/255))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(ChessTheme.softGold, in: Capsule())
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 92)
                        .padding(.vertical, 6)
                        .background(isQueen ? ChessTheme.softGold.opacity(0.6) : ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isQueen ? ChessTheme.hintGold : ChessTheme.border, lineWidth: isQueen ? 1.8 : 1.1)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("chess.promo.\(kind.rawValue)")
                }
            }
        }
        .padding(18)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .contain)
    }

    // MARK: - New Game Setup Card

    private var newGameCard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("新局设置")
                        .font(.title3.bold())
                        .foregroundStyle(ChessTheme.ink)
                    Spacer()
                    Button {
                        showNewGameSheet = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(ChessTheme.mutedInk)
                            .frame(width: 44, height: 44)
                            .background(ChessTheme.cardSecondary, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("关闭")
                    .accessibilityIdentifier("chess.newgame.close")
                }

                // Mode selector
                Text("对战模式")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ChessTheme.mutedInk)
                HStack(spacing: 10) {
                    ForEach(ChessMode.allCases, id: \.self) { m in
                        let selected = draftMode == m
                        Button { draftMode = m } label: {
                            Text(m.displayName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(selected ? .white : ChessTheme.ink)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(selected ? ChessTheme.forestGreen : ChessTheme.cardSecondary, in: Capsule())
                                .overlay(Capsule().strokeBorder(selected ? ChessTheme.forestGreen : ChessTheme.border, lineWidth: 1))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("chess.mode.\(m.rawValue)")
                    }
                }

                if draftMode == .vsAI {
                    Text("AI 难度")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ChessTheme.mutedInk)
                    VStack(spacing: 8) {
                        ForEach(ChessAIDifficulty.allCases, id: \.self) { diff in
                            let selected = draftDifficulty == diff
                            Button { draftDifficulty = diff } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(diff.displayName)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(ChessTheme.ink)
                                        Text(difficultySubtitle(diff))
                                            .font(.caption)
                                            .foregroundStyle(ChessTheme.mutedInk)
                                    }
                                    Spacer()
                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selected ? ChessTheme.forestGreen : ChessTheme.border)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                                .background(selected ? ChessTheme.softGreen : ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(selected ? ChessTheme.forestGreen : ChessTheme.border, lineWidth: selected ? 1.6 : 1))
                                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("chess.diff.\(diff.rawValue)")
                        }
                    }

                    Text("执棋方")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ChessTheme.mutedInk)
                    HStack(spacing: 10) {
                        ForEach([ChessColor.white, .black], id: \.self) { c in
                            let selected = draftPlayerColor == c
                            Button { draftPlayerColor = c } label: {
                                HStack(spacing: 6) {
                                    Image(ChessPiece(color: c, kind: .king).assetName)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 22, height: 22)
                                    Text(c == .white ? "执白先手" : "执黑后手")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(selected ? ChessTheme.ink : ChessTheme.mutedInk)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(selected ? ChessTheme.softGold : ChessTheme.cardSecondary, in: Capsule())
                                .overlay(Capsule().strokeBorder(selected ? ChessTheme.hintGold : ChessTheme.border, lineWidth: selected ? 1.6 : 1))
                                .contentShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("chess.side.\(c.rawValue)")
                        }
                    }
                } else {
                    Toggle(isOn: $draftFlipTwoPlayer) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("轮流翻转棋盘视角")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ChessTheme.ink)
                            Text("默认关闭，保持白方在下更不易头晕")
                                .font(.caption)
                                .foregroundStyle(ChessTheme.mutedInk)
                        }
                    }
                    .tint(ChessTheme.forestGreen)
                    .padding(12)
                    .background(ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityIdentifier("chess.flip.toggle")
                }

                fullWidthCapsuleButton("开始新局", style: .primary, id: "chess.newgame.start") {
                    showNewGameSheet = false
                    showEndgameCard = false
                    model.newGame(
                        mode: draftMode,
                        difficulty: draftDifficulty,
                        playerColor: draftPlayerColor,
                        flipBoardInTwoPlayer: draftFlipTwoPlayer
                    )
                }
                .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(maxHeight: 580)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
        .padding(.horizontal, 18)
        .accessibilityElement(children: .contain)
    }

    private func difficultySubtitle(_ diff: ChessAIDifficulty) -> String {
        switch diff {
        case .beginner: return "轻度前瞻与随机变化，适合轻松上手"
        case .intermediate: return "基础攻防与子力计算，节奏均衡"
        case .master: return "深度战术搜索，思考更严谨犀利"
        }
    }

    // MARK: - Confirm New Game Card

    private var confirmNewGameCard: some View {
        VStack(spacing: 12) {
            Text("开启新局？")
                .font(.title3.bold())
                .foregroundStyle(ChessTheme.ink)
            Text("当前对局已有 \(model.history.count) 步，开启新局将覆盖当前进度。")
                .font(.subheadline)
                .foregroundStyle(ChessTheme.mutedInk)
                .multilineTextAlignment(.center)
            fullWidthCapsuleButton("继续当前对局", style: .secondary, id: "chess.confirm.new.cancel") {
                showConfirmNewGame = false
            }
            fullWidthCapsuleButton("重开并设置新局", style: .danger, id: "chess.confirm.new.confirm") {
                showConfirmNewGame = false
                syncDraftFromModel()
                showNewGameSheet = true
            }
        }
        .padding(22)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
        .padding(.horizontal, 26)
    }

    // MARK: - Pause Card

    private var pauseCard: some View {
        VStack(spacing: 10) {
            Text("已暂停")
                .font(.title3.bold())
                .foregroundStyle(ChessTheme.ink)
                .padding(.bottom, 4)

            fullWidthCapsuleButton("继续对局", style: .primary, id: "chess.pause.resume") {
                showPauseMenu = false
            }
            fullWidthCapsuleButton("切换模式与难度", style: .secondary, id: "chess.pause.newgame") {
                showPauseMenu = false
                syncDraftFromModel()
                showNewGameSheet = true
            }
            if !model.status.isTerminal {
                if model.mode == .localTwoPlayer {
                    fullWidthCapsuleButton("协商和棋", style: .secondary, id: "chess.pause.draw") {
                        showPauseMenu = false
                        model.agreeDraw()
                    }
                }
                fullWidthCapsuleButton("认输", style: .danger, id: "chess.pause.resign") {
                    showPauseMenu = false
                    showConfirmResign = true
                }
            }
            fullWidthCapsuleButton("战绩纪录", style: .secondary, id: "chess.pause.records") {
                showPauseMenu = false
                showRecords = true
            }
            fullWidthCapsuleButton("规则说明", style: .secondary, id: "chess.pause.rules") {
                showRulesHelp.toggle()
            }
            if showRulesHelp {
                Text("完整 FIDE 标准规则：支持王车易位（选中王点目标格）、吃过路兵、兵底线四选一升变；严防送王，支持将死与逼和 / 子力不足 / 三次重复 / 50 回合和棋。")
                    .font(.caption)
                    .foregroundStyle(ChessTheme.mutedInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            fullWidthCapsuleButton("返回首页", style: .secondary, id: "chess.pause.home") {
                showPauseMenu = false
                model.cancelBackgroundTasks()
                router.pop()
            }
        }
        .padding(22)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
        .padding(.horizontal, 28)
    }

    // MARK: - Confirm Resign Card

    private var confirmResignCard: some View {
        VStack(spacing: 12) {
            Text("确认认输？")
                .font(.title3.bold())
                .foregroundStyle(ChessTheme.ink)
            Text("认输后本局将立即判负并计入战绩。")
                .font(.subheadline)
                .foregroundStyle(ChessTheme.mutedInk)
                .multilineTextAlignment(.center)
            fullWidthCapsuleButton("取消", style: .secondary, id: "chess.resign.cancel") {
                showConfirmResign = false
            }
            fullWidthCapsuleButton("确认认输", style: .danger, id: "chess.resign.confirm") {
                showConfirmResign = false
                model.resign()
            }
        }
        .padding(22)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
        .padding(.horizontal, 28)
    }

    // MARK: - Endgame Card

    private var endgameCard: some View {
        let (title, subtitle) = endgameTexts()
        return VStack(spacing: 12) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(ChessTheme.ink)
                .accessibilityIdentifier("chess.endgame.title")
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(ChessTheme.mutedInk)
                .multilineTextAlignment(.center)

            if model.mode == .vsAI {
                let rec = model.stats.record(for: model.difficulty)
                Text("\(model.difficulty.displayName) AI · \(rec.wins) 胜 \(rec.draws) 平 \(rec.losses) 负 · 当前连胜 \(rec.currentStreak)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(ChessTheme.forestGreen)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(ChessTheme.softGreen, in: Capsule())
            }

            fullWidthCapsuleButton("再来一局", style: .primary, id: "chess.endgame.rematch") {
                showEndgameCard = false
                model.newGame()
            }
            fullWidthCapsuleButton("切换模式与难度", style: .secondary, id: "chess.endgame.setup") {
                showEndgameCard = false
                syncDraftFromModel()
                showNewGameSheet = true
            }
            fullWidthCapsuleButton("返回首页", style: .secondary, id: "chess.endgame.home") {
                showEndgameCard = false
                router.pop()
            }
        }
        .padding(22)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.22), radius: 20, y: 10)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .contain)
    }

    private func endgameTexts() -> (String, String) {
        switch model.status {
        case .checkmate(let winner):
            if model.mode == .vsAI {
                return winner == model.playerColor
                    ? ("你赢了！", "精彩将死，共走 \(model.board.fullmoveNumber) 回合。")
                    : ("AI 获胜", "对方完成将死，换个思路再来一局。")
            }
            return ("\(winner.displayName)胜", "将死对手，共走 \(model.board.fullmoveNumber) 回合。")
        case .resigned(let winner):
            if model.mode == .vsAI {
                return winner == model.playerColor ? ("你赢了！", "对方认输。") : ("已认输", "本局判负，随时可以重开。")
            }
            return ("\(winner.displayName)胜", "\(winner.opposite.displayName)认输。")
        case .stalemate:
            return ("和棋", "逼和：当前回合无合法着法且未被将军。")
        case .drawInsufficientMaterial:
            return ("和棋", "子力不足，双方已无法完成将死。")
        case .drawThreefoldRepetition:
            return ("和棋", "三次重复局面，按 FIDE 规则判和。")
        case .drawFiftyMoveRule:
            return ("和棋", "连续 50 回合无吃子且无兵移动，按规则判和。")
        case .drawAgreed:
            return ("和棋", "双方协商和棋。")
        case .ongoing, .check:
            return ("对局中", "")
        }
    }

    // MARK: - Records Card

    private var recordsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("国际象棋战绩")
                    .font(.title3.bold())
                    .foregroundStyle(ChessTheme.ink)
                Spacer()
                Button { showRecords = false } label: {
                    Text("完成")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(ChessTheme.ink)
                        .padding(.horizontal, 16)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(ChessTheme.cardSecondary, in: Capsule())
                        .overlay(Capsule().strokeBorder(ChessTheme.border, lineWidth: 1.2))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("chess.records.close")
            }

            ForEach(ChessAIDifficulty.allCases, id: \.self) { diff in
                let rec = model.stats.record(for: diff)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(diff.displayName) AI")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(ChessTheme.ink)
                        Text("\(rec.wins) 胜 · \(rec.draws) 平 · \(rec.losses) 负")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(ChessTheme.mutedInk)
                    }
                    Spacer()
                    Text("连胜 \(rec.currentStreak)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(ChessTheme.forestGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(ChessTheme.softGreen, in: Capsule())
                }
                .padding(12)
                .background(ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack {
                Text("双人同屏累计")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ChessTheme.ink)
                Spacer()
                Text("\(model.stats.twoPlayerGames) 局")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(ChessTheme.ink)
            }
            .padding(12)
            .background(ChessTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(20)
        .background(ChessTheme.cardBg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(ChessTheme.border, lineWidth: 1.2))
        .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Shared Helpers

    private enum CapsuleButtonStyle { case primary, secondary, danger }

    private func fullWidthCapsuleButton(
        _ title: String,
        style: CapsuleButtonStyle,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        let bg: Color
        let fg: Color
        let border: Color
        switch style {
        case .primary:
            bg = ChessTheme.forestGreen; fg = .white; border = ChessTheme.forestGreen
        case .secondary:
            bg = ChessTheme.cardSecondary; fg = ChessTheme.ink; border = ChessTheme.border
        case .danger:
            bg = ChessTheme.checkRed; fg = .white; border = ChessTheme.checkRed
        }
        return Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(fg)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(bg, in: Capsule())
                .overlay(Capsule().strokeBorder(border, lineWidth: 1.2))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func dimBackdrop(onTap: @escaping () -> Void) -> some View {
        Color.black.opacity(0.36)
            .ignoresSafeArea()
            .onTapGesture(perform: onTap)
    }

    private func syncDraftFromModel() {
        draftMode = model.mode
        draftDifficulty = model.difficulty
        draftPlayerColor = model.playerColor
        draftFlipTwoPlayer = model.flipBoardInTwoPlayer
    }
}
