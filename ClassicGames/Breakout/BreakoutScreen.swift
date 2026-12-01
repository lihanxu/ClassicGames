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
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                circleIconButton("icon_back", id: "breakout.select.back") {
                    model.leaveToHome(router: router)
                }
                Spacer()
            }
            Text("选择关卡")
                .font(.largeTitle.bold())
                .foregroundStyle(BreakoutPalette.textLight)
                .accessibilityIdentifier("breakout.select.title")
            Text("共 \(BreakoutCatalog.deliveredLevelCount) 关")
                .font(.subheadline)
                .foregroundStyle(BreakoutPalette.textMuted)
            VStack(spacing: 12) {
                levelRow(index: 1, subtitle: "教学关 · 40 块全 1 击")
                levelRow(index: 2, subtitle: "坚固砖、障碍与功能砖")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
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

    private func levelRow(index: Int, subtitle: String) -> some View {
        let records = model.session.records
        let unlocked = records.isUnlocked(index)
        let inProgress = model.session.persistence.snapshot()?.world.levelIndex == index && !model.session.phase.isTerminal
        let best = records.levelBest(index)
        let current = inProgress ? model.session.tripScore : nil
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("第 \(index) 关")
                    .font(.title3.bold())
                    .foregroundStyle(BreakoutPalette.textLight)
                Spacer()
                if !unlocked {
                    Text("未解锁")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BreakoutPalette.textMuted)
                } else if inProgress {
                    Text("进行中")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(BreakoutPalette.cabinAmber)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .breakoutHUDChrome(cut: 4, fill: BreakoutPalette.cabinAmberBg, line: BreakoutPalette.cabinAmber, lineWidth: 1)
                } else if best != nil {
                    Text("已通关")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(BreakoutPalette.cyanLine)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .breakoutHUDChrome(cut: 4, fill: Color(red: 10/255, green: 32/255, blue: 36/255), line: BreakoutPalette.cyanLine, lineWidth: 1)
                }
            }
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(BreakoutPalette.textMuted)
            if let current {
                Text("当前  " + String(current) + " 分")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
            } else if let best {
                Text("最高分  " + String(best))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
            } else if unlocked {
                Text("—")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
            }
            if unlocked {
                BreakoutCapsuleButton(
                    title: inProgress ? "继续本关" : "开始本关",
                    identifier: "breakout.select.level\(index)"
                ) {
                    if inProgress {
                        model.continueInProgress()
                    } else {
                        model.openLevel(index)
                    }
                }
            }
        }
        .padding(16)
        .breakoutHUDChrome(cut: 12, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1.4)
        .opacity(unlocked ? 1 : 0.55)
        .accessibilityIdentifier("breakout.select.row\(index)")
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
