import SwiftUI

/// 打砖块正式界面：选关、主场地、暂停 / 结算弹层。设计基线通过后接入。
struct BreakoutScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = BreakoutPlayModel()
    @State private var cabinDragging = false
    @State private var cabinConsumedServe = false
    private var isAX5: Bool { dynamicTypeSize >= .accessibility5 }

    var body: some View {
        ZStack {
            LinearGradient(colors: [BreakoutPalette.cabinTop, BreakoutPalette.cabinBot], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if model.showsLevelSelect {
                levelSelect
            } else if model.showsCorrupted {
                corruptedRestorePage
            } else {
                playView
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            let frozen = ProcessInfo.processInfo.environment["CLASSICGAMES_BREAKOUT_FREEZE"] == "1"
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_666)
                if !frozen { model.tick() }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                model.pauseForBackground()
            }
        }
        .onAppear { model.enterAudio() }
        .onDisappear {
            model.pauseForBackground()
            model.leaveAudio()
        }
        .accessibilityIdentifier("breakout.screen")
        .accessibilityElement(children: .contain)
    }

    // MARK: - Play

    /// HUD 槽位下沿相对安全区顶的距离（画布 152 − 典型安全顶 47）。
    private let hudClearFromSafeTop: CGFloat = 105
    /// 对局窗在剩余舱带里垂直居中后再上移 16 pt。
    private let fieldOpticalBias: CGFloat = 16

    private var playView: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                VStack(spacing: 10) {
                    topBar
                    if isAX5 {
                        ax5HUD
                    } else {
                        hud
                        effectsBar
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 8)
                .padding(.horizontal, 23)
                playWindow(in: geo.size)
            }
        }
    }

    /// 默认档和 AX5 共用同一块场地原点：按屏幕舱带钉死，不随 HUD 实际高度下推。
    private func playWindow(in size: CGSize) -> some View {
        let field = model.world.field
        let fieldW = CGFloat(field.width)
        let fieldH = CGFloat(field.height)
        let bandTop = hudClearFromSafeTop
        let bandHeight = max(0, size.height - bandTop)
        var fieldY = bandTop + (bandHeight - fieldH) / 2 - fieldOpticalBias
        fieldY = min(max(fieldY, bandTop), max(bandTop, size.height - fieldH))
        let fieldX = (size.width - fieldW) / 2
        // 热区：整扇 328×524 窗口，加上左右留白和窗下舱体；止于安全区下沿，不进 Home 条。
        return ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: size.width, height: max(0, size.height - fieldY))
                .contentShape(Rectangle())
                .gesture(cabinPlayGesture)
                .padding(.top, fieldY)
            VStack(spacing: 8) {
                fieldAndOverlays
                    .frame(width: fieldW, height: fieldH, alignment: .top)
                    .coordinateSpace(name: "breakoutField")
                if model.world.awaitingServe, !model.inputLocked, !model.showsHint {
                    Text("拖动挡板，点按发球")
                        .font(.subheadline)
                        .foregroundStyle(BreakoutPalette.textMuted)
                        .frame(maxWidth: .infinity, minHeight: 22)
                        .allowsHitTesting(false)
                        .accessibilityIdentifier("breakout.serve.hint")
                        .accessibilityHidden(true)
                }
            }
            .frame(width: fieldW, alignment: .top)
            .padding(.top, fieldY)
            .padding(.leading, fieldX)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    /// 左右留白和窗下舱体的扩大热区，坐标换算到场地；弹层锁定时不抢按钮。
    private var cabinPlayGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("breakoutField"))
            .onChanged { value in
                guard !model.inputLocked else { return }
                let translation = hypot(value.translation.width, value.translation.height)
                if !cabinDragging && translation > 8 {
                    cabinDragging = true
                }
                if cabinDragging && !cabinConsumedServe {
                    model.movePaddle(toX: value.location.x)
                }
            }
            .onEnded { value in
                defer {
                    cabinDragging = false
                    cabinConsumedServe = false
                }
                guard !model.inputLocked else { return }
                let translation = hypot(value.translation.width, value.translation.height)
                if !cabinDragging && translation <= 8 && (model.world.awaitingServe || model.world.hasStuckBall) {
                    cabinConsumedServe = true
                    model.serve()
                }
            }
    }

    /// 场地、遮罩和弹层同一坐标系。弹层铺满闭合舱窗，细框仍露在外侧。
    private var fieldAndOverlays: some View {
        let field = model.world.field
        return ZStack(alignment: .top) {
            BreakoutFieldView(
                world: model.world,
                inputLocked: model.inputLocked,
                onMovePaddle: { model.movePaddle(toX: $0) },
                onServe: { model.serve() }
            )
            if isPlayDimmed {
                Color.black.opacity(0.38)
                    .frame(width: field.width, height: field.height)
                    .accessibilityHidden(true)
            }
            Group {
                if model.showsHint {
                    BreakoutFirstHint(
                        field: field,
                        paddleX: model.world.paddle.x,
                        paddleY: model.world.paddle.y,
                        paddleWidth: model.world.paddle.width,
                        paddleHeight: model.world.paddle.height,
                        onStart: { model.markHintSeen() },
                        onSkip: { model.markHintSeen() }
                    )
                } else {
                    playOverlays
                        .padding(8)
                }
            }
            .frame(width: field.width, height: field.height)
        }
        .frame(width: field.width, height: field.height)
    }

    private var isPlayDimmed: Bool {
        (model.phase.isInputLocked || model.showsHint || model.showsRestartConfirm) && !isCountdownOnly
    }

    private var corruptedRestorePage: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                circleIconButton("icon_back", id: "breakout.back") {
                    model.leaveToHome(router: router)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("打砖块")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(BreakoutPalette.textLight)
                    Text("存档恢复")
                        .font(.subheadline)
                        .foregroundStyle(BreakoutPalette.textMuted)
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .padding(.horizontal, 23)
            .padding(.top, 8)
            .accessibilityElement(children: .contain)
            Spacer(minLength: 0)
            BreakoutCorruptedSheet(
                onNewRun: { model.startNewAfterCorruption() },
                onHome: { model.leaveToHome(router: router) }
            )
            Spacer(minLength: 0)
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            circleIconButton("icon_back", id: "breakout.back") {
                model.leaveToHome(router: router)
            }
            Spacer(minLength: 0)
            if isAX5 {
                Text("第 \(model.world.levelIndex) 关")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(BreakoutPalette.textLight)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("breakout.hud.level")
                Spacer(minLength: 0)
                Text(String(model.session.tripScore) + " 分")
                    .font(.headline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("breakout.hud.score")
            } else {
                Text("第 \(model.world.levelIndex) 关")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(BreakoutPalette.textLight)
                    .padding(.horizontal, 18)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .breakoutHUDChrome(cut: 8, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1.2)
                    .accessibilityIdentifier("breakout.hud.level")
            }
            Spacer(minLength: 0)
            circleIconButton("icon_pause", id: "breakout.pause") {
                model.pause()
            }
        }
        .frame(minHeight: 44)
    }

    private var hud: some View {
        HStack {
            Text("分数  " + String(model.session.tripScore))
                .font(.headline.monospacedDigit())
                .foregroundStyle(BreakoutPalette.textLight)
                .accessibilityIdentifier("breakout.hud.score")
            Spacer()
            livesRow
        }
        .frame(maxWidth: .infinity)
    }

    private var ax5HUD: some View {
        let items = effectItems
        let ballItem = items.first(where: { $0.id == "breakout.effect.split" })
        let otherItems = items.filter { $0.id != "breakout.effect.split" }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                livesRow
                Text(statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BreakoutPalette.textLight)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("breakout.hud.status")
                if let ballItem {
                    effectChip(ballItem)
                }
                Spacer(minLength: 0)
            }
            if !otherItems.isEmpty {
                EffectFlow(spacing: 8) {
                    ForEach(otherItems) { item in
                        effectChip(item)
                    }
                }
                .accessibilityIdentifier("breakout.hud.effects")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .breakoutHUDChrome(cut: 8, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1)
        .accessibilityIdentifier("breakout.hud.ax5")
        .accessibilityElement(children: .contain)
    }

    private var livesRow: some View {
        HStack(spacing: 6) {
            Text("生命")
                .font(.headline)
                .foregroundStyle(BreakoutPalette.textLight)
            ForEach(0..<BreakoutCatalog.livesPerRun, id: \.self) { index in
                Image("life_icon")
                    .resizable()
                    .frame(width: 16, height: 16)
                    .opacity(index < model.session.lives ? 1 : 0.28)
                    .saturation(index < model.session.lives ? 1 : 0)
            }
        }
        .accessibilityIdentifier("breakout.hud.lives")
        .accessibilityLabel("生命 \(model.session.lives)")
    }

    private var statusText: String {
        switch model.phase {
        case .readyToServe, .paused(wasInFlight: false):
            return "待发球"
        case .inFlight, .paused(wasInFlight: true), .resuming:
            return "飞行中"
        case .levelCleared:
            return "本关完成"
        case .runFailed:
            return "已结束"
        case .allComplete:
            return "全部完成"
        }
    }

    @ViewBuilder
    private var playOverlays: some View {
        let dimmed = model.phase.isInputLocked || model.showsHint || model.showsRestartConfirm
        ZStack {
            switch model.phase {
            case .paused:
                if !model.showsRestartConfirm {
                    BreakoutPauseSheet(
                        onResume: { model.resumeFromPause() },
                        onRestart: { model.requestRestart() },
                        onSelectLevel: { model.showLevelSelect() },
                        onHome: { model.leaveToHome(router: router) }
                    )
                }
            case .resuming(let left):
                BreakoutCountdownOverlay(secondsLeft: left)
            case .levelCleared:
                BreakoutLevelClearSheet(
                    levelIndex: model.world.levelIndex,
                    levelScore: model.session.levelScore,
                    lives: model.session.lives,
                    isNewRecord: model.session.brokeLevelRecord,
                    onNext: { model.advanceToNextLevel() },
                    onHome: { model.leaveToHome(router: router) }
                )
            case .runFailed:
                BreakoutFailSheet(
                    levelScore: model.session.levelScore,
                    tripScore: model.session.tripScore,
                    onRetry: { model.retryAfterFailure() },
                    onSelectLevel: { model.showLevelSelect() },
                    onHome: { model.leaveToHome(router: router) }
                )
            case .allComplete:
                BreakoutAllCompleteSheet(
                    levelScore: model.session.levelScore,
                    tripScore: model.session.tripScore,
                    isNewRecord: model.session.brokeTripRecord,
                    onSelectLevel: { model.showLevelSelect() },
                    onHome: { model.leaveToHome(router: router) }
                )
            default:
                EmptyView()
            }
            if model.showsRestartConfirm {
                BreakoutRestartConfirm(
                    onCancel: { model.showsRestartConfirm = false },
                    onConfirm: { model.confirmRestart() }
                )
            }
        }
        .allowsHitTesting(dimmed || model.showsHint || model.showsRestartConfirm || model.showsCorrupted || model.phase.isInputLocked)
    }

    private var isCountdownOnly: Bool {
        if case .resuming = model.phase { return true }
        return false
    }


    private var effectsBar: some View {
        let items = effectItems
        return Group {
            if !items.isEmpty {
                EffectFlow(spacing: 8) {
                    ForEach(items) { item in
                        effectChip(item)
                    }
                }
                .accessibilityIdentifier("breakout.hud.effects")
            }
        }
    }

    private func effectChip(_ item: EffectItem) -> some View {
        HStack(spacing: 4) {
            Image(item.icon)
                .resizable()
                .interpolation(.high)
                .frame(width: BreakoutPalette.hudIcon, height: BreakoutPalette.hudIcon)
            Text(item.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(BreakoutPalette.textLight)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .breakoutHUDChrome(cut: 5, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1)
        .accessibilityIdentifier(item.id)
        .accessibilityLabel(item.label)
    }

    private var effectItems: [EffectItem] {
        // 结束态清掉效果芯片，与基线结算页一致
        if model.phase.isTerminal { return [] }
        var items: [EffectItem] = []
        if model.world.isPaddleExpanded {
            items.append(EffectItem(id: "breakout.effect.expand", icon: BreakoutPowerKind.expand.hudIconAsset, title: "延展", value: nil))
        }
        if model.world.hasFloor {
            items.append(EffectItem(id: "breakout.effect.floor", icon: BreakoutPowerKind.floor.hudIconAsset, title: "底托", value: nil))
        }
        if model.world.stickyCharges > 0 {
            items.append(EffectItem(id: "breakout.effect.sticky", icon: BreakoutPowerKind.sticky.hudIconAsset, title: "粘着", value: "\(model.world.stickyCharges)"))
        }
        if model.world.pierceRemaining > 0 {
            items.append(EffectItem(id: "breakout.effect.pierce", icon: BreakoutPowerKind.pierce.hudIconAsset, title: "穿透", value: "\(model.world.pierceRemaining)"))
        }
        if model.world.slowRemaining > 0 {
            items.append(EffectItem(id: "breakout.effect.slow", icon: BreakoutPowerKind.slow.hudIconAsset, title: "徐行", value: "\(Int(ceil(model.world.slowRemaining)))秒"))
        }
        if model.world.balls.count > 1 {
            items.append(EffectItem(id: "breakout.effect.split", icon: BreakoutPowerKind.split.hudIconAsset, title: "球", value: "×\(model.world.balls.count)"))
        }
        return items
    }

    // MARK: - Level select

    private var levelSelect: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                circleIconButton("icon_back", id: "breakout.select.back") {
                    model.leaveToHome(router: router)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("选择关卡")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(BreakoutPalette.textLight)
                        .accessibilityIdentifier("breakout.select.title")
                    Text("共 \(BreakoutCatalog.deliveredLevelCount) 关")
                        .font(.system(size: 13))
                        .foregroundStyle(BreakoutPalette.textMuted)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 16)
            .padding(.trailing, 22)
            .padding(.top, 8)

            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                    spacing: 12
                ) {
                    ForEach(1...BreakoutCatalog.deliveredLevelCount, id: \.self) { index in
                        levelTile(index: index)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
        }
        .accessibilityIdentifier("breakout.select")
        .accessibilityElement(children: .contain)
        .overlay {
            if model.showsAbandonConfirm {
                ZStack {
                    Color.black.opacity(0.38).ignoresSafeArea()
                    BreakoutAbandonConfirm(
                        onCancel: { model.showsAbandonConfirm = false },
                        onConfirm: { model.confirmAbandon() }
                    )
                }
            }
        }
    }

    /// 进行中只标当前行程所在关；高亮同一张卡。
    private var inProgressSelectLevel: Int? {
        guard let snap = model.session.persistence.snapshot(), !model.session.phase.isTerminal else {
            return nil
        }
        return snap.world.levelIndex
    }

    private var highlightedSelectLevel: Int? {
        if let current = inProgressSelectLevel {
            return current
        }
        let records = model.session.records
        return (1...BreakoutCatalog.deliveredLevelCount).first {
            records.isUnlocked($0) && records.levelBest($0) == nil
        }
    }

    private func levelTile(index: Int) -> some View {
        let records = model.session.records
        let unlocked = records.isUnlocked(index)
        let inProgress = inProgressSelectLevel == index
        let best = records.levelBest(index)
        let selected = unlocked && highlightedSelectLevel == index
        let line = tileLine(unlocked: unlocked, selected: selected)
        let fill = tileFill(unlocked: unlocked, selected: selected)
        let titleColor = unlocked ? BreakoutPalette.textLight : BreakoutPalette.textMuted
        let midrunBricks = inProgress ? model.session.world.bricks : nil

        return Button {
            guard unlocked else { return }
            if inProgress {
                model.continueInProgress()
            } else {
                model.openLevel(index)
            }
        } label: {
            VStack(spacing: 0) {
                ZStack {
                    if unlocked {
                        BreakoutLevelThumbnail(levelIndex: index, bricks: midrunBricks)
                    } else {
                        lockedPreview
                    }
                }
                .frame(height: 50)
                .padding(.horizontal, 8)
                .padding(.top, 8)

                Text("第 \(index) 关")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(titleColor)
                    .padding(.top, 4)

                if !unlocked {
                    Text("未解锁")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(red: 88/255, green: 104/255, blue: 118/255))
                        .padding(.top, 8)
                } else if inProgress {
                    Text("进行中")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(BreakoutPalette.cabinAmber)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .breakoutHUDChrome(
                            cut: 4,
                            fill: BreakoutPalette.cabinAmberBg,
                            line: BreakoutPalette.cabinAmber,
                            lineWidth: 1
                        )
                        .padding(.top, 4)
                    Text("当前  \(model.session.levelScore) 分")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(BreakoutPalette.textLight)
                        .padding(.top, 6)
                } else if let best {
                    Text("已通关")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(BreakoutPalette.cyanLine)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .breakoutHUDChrome(
                            cut: 4,
                            fill: Color(red: 10/255, green: 32/255, blue: 36/255),
                            line: BreakoutPalette.cyanLine,
                            lineWidth: 1
                        )
                        .padding(.top, 4)
                    Text("最高分  \(best)")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(BreakoutPalette.textLight)
                        .padding(.top, 6)
                } else {
                    Text("—")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(BreakoutPalette.textLight)
                        .padding(.top, 10)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 136, maxHeight: 136)
            .background(fill, in: BreakoutCutCorner(cut: 8))
            .overlay {
                BreakoutSelectTileChrome(line: line, selected: selected, unlocked: unlocked)
            }
            .shadow(
                color: selected ? Color(red: 40/255, green: 180/255, blue: 190/255).opacity(0.45) : .clear,
                radius: selected ? 8 : 0
            )
            .contentShape(BreakoutCutCorner(cut: 8))
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityAddTraits(unlocked ? AccessibilityTraits() : .isStaticText)
        .accessibilityLabel(tileAccessibilityLabel(index: index, unlocked: unlocked, best: best, inProgress: inProgress, current: inProgress ? model.session.levelScore : nil))
        .accessibilityIdentifier(unlocked ? "breakout.select.level\(index)" : "breakout.select.row\(index)")
    }

    private func tileLine(unlocked: Bool, selected: Bool) -> Color {
        if !unlocked { return Color(red: 22/255, green: 72/255, blue: 80/255) }
        if selected { return Color(red: 160/255, green: 240/255, blue: 244/255) }
        return BreakoutPalette.cyanLine
    }

    private func tileFill(unlocked: Bool, selected: Bool) -> Color {
        if !unlocked { return BreakoutPalette.navyInset }
        if selected { return Color(red: 16/255, green: 24/255, blue: 34/255) }
        return BreakoutPalette.navyPanel
    }

    private var lockedPreview: some View {
        ZStack {
            BreakoutCutCorner(cut: 6)
                .fill(BreakoutPalette.deck)
                .overlay(BreakoutCutCorner(cut: 6).strokeBorder(Color(red: 22/255, green: 72/255, blue: 80/255), lineWidth: 1))
            BreakoutSelectLockGlyph()
                .frame(width: 26, height: 26)
        }
    }

    private func tileAccessibilityLabel(index: Int, unlocked: Bool, best: Int?, inProgress: Bool, current: Int?) -> String {
        if !unlocked { return "第 \(index) 关，未解锁" }
        if inProgress, let current {
            return "第 \(index) 关，进行中，当前 \(current) 分"
        }
        if let best {
            return "第 \(index) 关，已通关，最高分 \(best)"
        }
        return "第 \(index) 关"
    }

    private func circleIconButton(_ image: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(image)
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .contentShape(BreakoutCutCorner(cut: 8))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier(id)
        .accessibilityLabel(id.contains("back") ? "返回" : "暂停")
    }
}





/// 选关格的切角框、刻度与选中短齿。
private struct BreakoutSelectTileChrome: View {
    var line: Color
    var selected: Bool
    var unlocked: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let cut: CGFloat = 8
            let tick: CGFloat = 7
            ZStack(alignment: .topLeading) {
                BreakoutCutCorner(cut: cut)
                    .strokeBorder(line, lineWidth: selected ? 1.6 : 1.2)
                if unlocked {
                    Path { p in
                        let pairs: [(CGPoint, CGPoint)] = [
                            (CGPoint(x: cut, y: 0), CGPoint(x: cut + tick, y: 0)),
                            (CGPoint(x: w - cut - tick, y: 0), CGPoint(x: w - cut, y: 0)),
                            (CGPoint(x: w, y: cut), CGPoint(x: w, y: cut + tick)),
                            (CGPoint(x: w, y: h - cut - tick), CGPoint(x: w, y: h - cut)),
                            (CGPoint(x: w - cut, y: h), CGPoint(x: w - cut - tick, y: h)),
                            (CGPoint(x: cut + tick, y: h), CGPoint(x: cut, y: h)),
                            (CGPoint(x: 0, y: h - cut), CGPoint(x: 0, y: h - cut - tick)),
                            (CGPoint(x: 0, y: cut + tick), CGPoint(x: 0, y: cut))
                        ]
                        for (a, b) in pairs {
                            p.move(to: a)
                            p.addLine(to: b)
                        }
                    }
                    .stroke(line, style: StrokeStyle(lineWidth: 1.2, lineCap: .butt))

                    ForEach(Array(selectNodeSpots(width: w, height: h, cut: cut).enumerated()), id: \.offset) { _, pt in
                        Circle()
                            .fill(line)
                            .frame(width: 3.2, height: 3.2)
                            .position(pt)
                    }
                }
                if selected {
                    Path { p in
                        let gap: CGFloat = 3
                        let length: CGFloat = 8
                        for i in 0..<4 {
                            let ox = w - cut - 4 - CGFloat(i) * gap
                            p.move(to: CGPoint(x: ox, y: 3))
                            p.addLine(to: CGPoint(x: ox + 3, y: 3 + length))
                            let ox2 = cut + 4 + CGFloat(i) * gap
                            p.move(to: CGPoint(x: ox2, y: h - 3 - length))
                            p.addLine(to: CGPoint(x: ox2 - 3, y: h - 3))
                        }
                    }
                    .stroke(line.opacity(0.85), style: StrokeStyle(lineWidth: 1, lineCap: .butt))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func selectNodeSpots(width w: CGFloat, height h: CGFloat, cut: CGFloat) -> [CGPoint] {
        [
            CGPoint(x: cut, y: 0),
            CGPoint(x: w, y: cut),
            CGPoint(x: w - cut, y: h),
            CGPoint(x: 0, y: h - cut)
        ]
    }
}

/// 未解锁预览区的锁形示意。
private struct BreakoutSelectLockGlyph: View {
    private let color = Color(red: 78/255, green: 112/255, blue: 122/255)

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let line = max(1.6, w * 0.10)
            let bodyW = w * 0.64
            let bodyH = h * 0.48
            let bodyX = (w - bodyW) / 2
            let bodyY = h * 0.42
            var body = Path()
            let cut = max(1.5, w * 0.12)
            body.move(to: CGPoint(x: bodyX + cut, y: bodyY))
            body.addLine(to: CGPoint(x: bodyX + bodyW - cut, y: bodyY))
            body.addLine(to: CGPoint(x: bodyX + bodyW, y: bodyY + cut))
            body.addLine(to: CGPoint(x: bodyX + bodyW, y: bodyY + bodyH - cut))
            body.addLine(to: CGPoint(x: bodyX + bodyW - cut, y: bodyY + bodyH))
            body.addLine(to: CGPoint(x: bodyX + cut, y: bodyY + bodyH))
            body.addLine(to: CGPoint(x: bodyX, y: bodyY + bodyH - cut))
            body.addLine(to: CGPoint(x: bodyX, y: bodyY + cut))
            body.closeSubpath()
            context.fill(body, with: .color(Color(red: 8/255, green: 12/255, blue: 16/255)))
            context.stroke(body, with: .color(color), lineWidth: line)

            let shW = w * 0.40
            let lx = w / 2 - shW / 2
            let rx = w / 2 + shW / 2
            let top = bodyY - h * 0.34
            var shackle = Path()
            shackle.move(to: CGPoint(x: lx, y: bodyY + line / 2))
            shackle.addLine(to: CGPoint(x: lx, y: top + shW / 2))
            shackle.addArc(
                center: CGPoint(x: w / 2, y: top + shW / 2),
                radius: shW / 2,
                startAngle: .degrees(180),
                endAngle: .degrees(0),
                clockwise: false
            )
            shackle.addLine(to: CGPoint(x: rx, y: bodyY + line / 2))
            context.stroke(shackle, with: .color(color), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))

            let kr = max(1.1, w * 0.055)
            let kcy = bodyY + bodyH * 0.36
            let hole = Path(ellipseIn: CGRect(x: w / 2 - kr, y: kcy - kr, width: kr * 2, height: kr * 2))
            context.fill(hole, with: .color(color))
            let slotW = max(1.2, w * 0.06)
            let slot = Path(CGRect(x: w / 2 - slotW / 2, y: kcy, width: slotW, height: bodyH * 0.36))
            context.fill(slot, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}

/// 已解锁关的砖阵缩略图；未解锁关不得调用。进行中关传入当前砖面，以免画回完整布局。
private struct BreakoutLevelThumbnail: View {
    let levelIndex: Int
    var bricks: [BreakoutBrick]? = nil

    var body: some View {
        Canvas { context, size in
            let inset = CGRect(x: 0, y: 0, width: size.width, height: size.height)
            let frame = BreakoutCutCorner(cut: 6).path(in: inset)
            context.fill(frame, with: .color(BreakoutPalette.deck))
            context.stroke(frame, with: .color(BreakoutPalette.cyanLine), lineWidth: 1)

            let field = BreakoutField()
            let source = (bricks ?? BreakoutLevels.layout(levelIndex: levelIndex, field: field))
                .filter { !$0.isDestroyed }
            guard !source.isEmpty else { return }
            let padX: CGFloat = 5
            let gap: CGFloat = 0.9
            let innerW = size.width - padX * 2
            let brickW = (innerW - 7 * gap) / 8
            let brickH = max(3.2, brickW * 16 / 36)
            // 进行中也按完整关卡行数留白，中局缺砖不会把缩略图撑满。
            let catalog = BreakoutLevels.layout(levelIndex: levelIndex, field: field)
            let rowCount = 1 + (catalog.map { rowIndex(of: $0, field: field) }.max() ?? 0)
            let stackH = CGFloat(rowCount) * brickH + CGFloat(max(rowCount - 1, 0)) * gap
            let padY = max(3, (size.height - stackH) / 2)
            let originX = field.innerMinX + field.sideMargin
            let stride = field.brickWidth + field.brickGap
            let top = field.innerMaxY - field.topBrickMargin

            for brick in source {
                let col = (brick.x - originX) / stride
                let row = ((top - field.brickHeight - brick.y) / (field.brickHeight + field.brickGap))
                let x = padX + CGFloat(col) * (brickW + gap)
                let y = padY + CGFloat(row) * (brickH + gap)
                let rect = CGRect(x: x, y: y, width: brickW, height: brickH)
                let colors = thumbnailColors(for: brick)
                context.fill(Path(rect), with: .color(colors.fill))
                context.stroke(Path(rect), with: .color(colors.edge), lineWidth: 0.6)
            }
        }
        .accessibilityHidden(true)
    }

    private func rowIndex(of brick: BreakoutBrick, field: BreakoutField) -> Int {
        let top = field.innerMaxY - field.topBrickMargin
        return Int(((top - field.brickHeight - brick.y) / (field.brickHeight + field.brickGap)).rounded())
    }

    private func thumbnailColors(for brick: BreakoutBrick) -> (fill: Color, edge: Color) {
        switch brick.kind {
        case .oneHit:
            return oneHitTint(brick.ceramic.sciFiTint)
        case .twoHit:
            return (
                Color(red: 32/255, green: 59/255, blue: 70/255),
                Color(red: 64/255, green: 132/255, blue: 148/255)
            )
        case .unbreakable:
            return (
                Color(red: 40/255, green: 44/255, blue: 52/255),
                Color(red: 90/255, green: 100/255, blue: 112/255)
            )
        case .power:
            return (
                Color(red: 28/255, green: 40/255, blue: 48/255),
                BreakoutPalette.cyanLine
            )
        }
    }

    private func oneHitTint(_ name: String) -> (fill: Color, edge: Color) {
        let rgb = edgeRGB(name)
        let fill = Color(
            red: (20 + (rgb.0 - 20) * 0.45) / 255,
            green: (22 + (rgb.1 - 22) * 0.45) / 255,
            blue: (30 + (rgb.2 - 30) * 0.45) / 255
        )
        let edge = Color(red: rgb.0 / 255, green: rgb.1 / 255, blue: rgb.2 / 255)
        return (fill, edge)
    }

    private func edgeRGB(_ name: String) -> (Double, Double, Double) {
        switch name {
        case "ice": return (86, 132, 164)
        case "gold": return (158, 136, 70)
        case "coral": return (158, 96, 96)
        case "teal": return (52, 140, 136)
        default: return (168, 118, 64)
        }
    }
}


private struct EffectItem: Identifiable {
    let id: String
    let icon: String
    let title: String
    let value: String?
    var label: String {
        if let value, !value.isEmpty {
            return "\(title) \(value)"
        }
        return title
    }
}

private struct EffectFlow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x + size.width)
            x += size.width + spacing
        }
        let width = maxWidth.isFinite ? maxWidth : maxX
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
    }
}
