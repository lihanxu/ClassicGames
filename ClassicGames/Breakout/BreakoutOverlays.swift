import SwiftUI

/// 可复用的打砖块按钮：切角 HUD 板，尺寸、背景和 `.contentShape` 写在 label 内，热区 ≥ 44 pt。
struct BreakoutCapsuleButton: View {
    enum Style { case primary, secondary, danger }

    let title: String
    var style: Style = .primary
    var identifier: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(foreground)
                .background(background, in: BreakoutCutCorner(cut: 10))
                .overlay(BreakoutCutCorner(cut: 10).strokeBorder(border, lineWidth: 1.4))
                .contentShape(BreakoutCutCorner(cut: 10))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(title)
    }

    private var foreground: Color {
        switch style {
        case .primary: return BreakoutPalette.navyInset
        case .secondary: return BreakoutPalette.textLight
        case .danger: return BreakoutPalette.cabinDanger
        }
    }

    private var background: Color {
        switch style {
        case .primary: return BreakoutPalette.teal
        case .secondary: return BreakoutPalette.navyPanel
        case .danger: return BreakoutPalette.cabinDangerBg
        }
    }

    private var border: Color {
        switch style {
        case .primary: return BreakoutPalette.tealStroke
        case .secondary: return BreakoutPalette.cyanLine
        case .danger: return BreakoutPalette.cabinDanger
        }
    }
}

struct BreakoutSheetCard<Content: View, Emblem: View>: View {
    let title: String
    var subtitle: String? = nil
    var titleColor: Color = BreakoutPalette.textLight
    var fillsField: Bool = false
    @ViewBuilder var content: Content
    @ViewBuilder var emblem: Emblem

    init(
        title: String,
        subtitle: String? = nil,
        titleColor: Color = BreakoutPalette.textLight,
        fillsField: Bool = false,
        @ViewBuilder content: () -> Content,
        @ViewBuilder emblem: () -> Emblem
    ) {
        self.title = title
        self.subtitle = subtitle
        self.titleColor = titleColor
        self.fillsField = fillsField
        self.content = content()
        self.emblem = emblem()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            emblem
                .frame(maxWidth: .infinity)
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(titleColor)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content
        }
        .padding(fillsField ? 20 : 22)
        .frame(maxWidth: fillsField ? .infinity : 320)
        .frame(maxHeight: fillsField ? .infinity : nil)
        .breakoutHUDChrome(cut: 14, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1.4)
        .accessibilityIdentifier("breakout.sheet")
        .accessibilityElement(children: .contain)
    }
}

extension BreakoutSheetCard where Emblem == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        titleColor: Color = BreakoutPalette.textLight,
        fillsField: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.init(title: title, subtitle: subtitle, titleColor: titleColor, fillsField: fillsField, content: content, emblem: { EmptyView() })
    }
}

struct BreakoutPauseSheet: View {
    var onResume: () -> Void
    var onRestart: () -> Void
    var onSelectLevel: () -> Void
    var onHome: () -> Void

    var body: some View {
        BreakoutSheetCard(title: "暂停", fillsField: true) {
            VStack(alignment: .center, spacing: 6) {
                Text("拖动挡板接球，点按场地发球。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                Text("清完可击碎砖过关，掉球扣一命。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                Text("击碎带印记的砖会掉下信物，用挡板接住可获得能力。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(12)
            .breakoutHUDChrome(cut: 8, fill: BreakoutPalette.navyInset, line: BreakoutPalette.cyanDim, lineWidth: 1)
            .fixedSize(horizontal: false, vertical: true)
            BreakoutCapsuleButton(title: "继续", identifier: "breakout.pause.resume", action: onResume)
            BreakoutCapsuleButton(title: "重开本关", style: .secondary, identifier: "breakout.pause.restart", action: onRestart)
            BreakoutCapsuleButton(title: "选择关卡", style: .secondary, identifier: "breakout.pause.levels", action: onSelectLevel)
            BreakoutCapsuleButton(title: "返回首页", style: .secondary, identifier: "breakout.pause.home", action: onHome)
        }
    }
}

struct BreakoutReticle: View {
    var diameter: CGFloat = 68
    var body: some View {
        ZStack {
            Circle()
                .fill(BreakoutPalette.navyPanel.opacity(0.94))
            Circle()
                .strokeBorder(BreakoutPalette.cyanLine, lineWidth: 2)
            Circle()
                .strokeBorder(BreakoutPalette.cyanDim, lineWidth: 1)
                .padding(diameter * 0.14)
            ForEach(0..<4, id: \.self) { i in
                Rectangle()
                    .fill(BreakoutPalette.cyanLine)
                    .frame(width: 2, height: diameter * 0.13)
                    .offset(y: -diameter * 0.465)
                    .rotationEffect(.degrees(Double(i) * 90))
            }
            ForEach(0..<8, id: \.self) { i in
                Circle()
                    .fill(BreakoutPalette.cyanLine.opacity(0.8))
                    .frame(width: 3, height: 3)
                    .offset(y: -diameter * 0.275)
                    .rotationEffect(.degrees(Double(i) * 45 + 22.5))
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

struct BreakoutSettlementEmblem: View {
    enum Kind { case success, complete, fail, corrupt }
    let kind: Kind

    var body: some View {
        ZStack {
            switch kind {
            case .success, .complete:
                BreakoutReticle(diameter: 68)
            case .fail, .corrupt:
                BreakoutCutCorner(cut: 10)
                    .fill(kind == .fail ? BreakoutPalette.cabinDangerBg : BreakoutPalette.navyInset)
                    .overlay(
                        BreakoutCutCorner(cut: 10)
                            .strokeBorder(kind == .fail ? BreakoutPalette.cabinDanger : BreakoutPalette.cyanLine, lineWidth: 2)
                    )
            }
            switch kind {
            case .success:
                Image("ball")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 28, height: 28)
                    .offset(y: -2)
            case .complete:
                Image("life_icon")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 28, height: 28)
            case .fail, .corrupt:
                Image("brick_2hit_damaged")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: kind == .fail ? 36 : 44, height: kind == .fail ? 16 : 20)
            }
        }
        .frame(width: 68, height: 68)
        .accessibilityHidden(true)
    }
}

struct BreakoutScoreBox<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 8) {
            content
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .breakoutHUDChrome(cut: 6, fill: BreakoutPalette.navyInset, line: BreakoutPalette.cyanDim, lineWidth: 1)
    }
}

struct BreakoutRecordBadge: View {
    var identifier: String
    var body: some View {
        Text("新纪录")
            .font(.caption.weight(.bold))
            .foregroundStyle(BreakoutPalette.navyInset)
            .frame(minWidth: 88, minHeight: 26)
            .padding(.horizontal, 12)
            .background(BreakoutPalette.cabinAmber, in: BreakoutCutCorner(cut: 4))
            .accessibilityIdentifier(identifier)
    }
}

struct BreakoutCountdownOverlay: View {
    let secondsLeft: Double
    var body: some View {
        let shown = max(1, Int(ceil(secondsLeft)))
        VStack(spacing: 8) {
            ZStack {
                BreakoutReticle(diameter: 96)
                Text(String(shown))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(BreakoutPalette.textLight)
                    .monospacedDigit()
            }
            Text("即将继续")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BreakoutPalette.textLight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("breakout.countdown")
        .accessibilityLabel("倒计时 \(shown)")
    }
}

struct BreakoutRestartConfirm: View {
    var onCancel: () -> Void
    var onConfirm: () -> Void
    var body: some View {
        BreakoutSheetCard(
            title: "重开本关",
            subtitle: "将恢复到进入本关时的砖块与分数，已失去的生命不会补回。"
        ) {
            HStack(spacing: 10) {
                BreakoutCapsuleButton(title: "取消", style: .secondary, identifier: "breakout.restart.cancel", action: onCancel)
                BreakoutCapsuleButton(title: "确认重开", style: .danger, identifier: "breakout.restart.confirm", action: onConfirm)
            }
        }
    }
}

struct BreakoutAbandonConfirm: View {
    var onCancel: () -> Void
    var onConfirm: () -> Void
    var body: some View {
        BreakoutSheetCard(
            title: "开启新局",
            subtitle: "当前还有未完成的行程，开始新局会替换这份进度。"
        ) {
            HStack(spacing: 10) {
                BreakoutCapsuleButton(title: "取消", style: .secondary, identifier: "breakout.abandon.cancel", action: onCancel)
                BreakoutCapsuleButton(title: "确认开启", style: .danger, identifier: "breakout.abandon.confirm", action: onConfirm)
            }
        }
    }
}

struct BreakoutLevelClearSheet: View {
    let levelIndex: Int
    let levelScore: Int
    let lives: Int
    let isNewRecord: Bool
    var onNext: () -> Void
    var onHome: () -> Void
    var body: some View {
        BreakoutSheetCard(title: "本关完成", subtitle: "第 \(levelIndex) 关已全部击碎", titleColor: BreakoutPalette.cyanLine, fillsField: true) {
            BreakoutScoreBox {
                Text("本关得分  " + String(levelScore))
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                Text("剩余生命  " + String(lives))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                if isNewRecord {
                    BreakoutRecordBadge(identifier: "breakout.record.level")
                }
            }
            BreakoutCapsuleButton(title: "下一关", identifier: "breakout.clear.next", action: onNext)
            BreakoutCapsuleButton(title: "返回首页", style: .secondary, identifier: "breakout.clear.home", action: onHome)
        } emblem: {
            BreakoutSettlementEmblem(kind: .success)
        }
    }
}

struct BreakoutFailSheet: View {
    let levelScore: Int
    let tripScore: Int
    var onRetry: () -> Void
    var onSelectLevel: () -> Void
    var onHome: () -> Void
    var body: some View {
        BreakoutSheetCard(title: "游戏结束", subtitle: "3 条生命已用尽", titleColor: BreakoutPalette.cabinDanger, fillsField: true) {
            BreakoutScoreBox {
                Text("本关得分  " + String(levelScore))
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                Text("行程得分  " + String(tripScore))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
            }
            BreakoutCapsuleButton(title: "再试一次", identifier: "breakout.fail.retry", action: onRetry)
            BreakoutCapsuleButton(title: "选择关卡", style: .secondary, identifier: "breakout.fail.levels", action: onSelectLevel)
            BreakoutCapsuleButton(title: "返回首页", style: .secondary, identifier: "breakout.fail.home", action: onHome)
        } emblem: {
            BreakoutSettlementEmblem(kind: .fail)
        }
    }
}

struct BreakoutAllCompleteSheet: View {
    let levelScore: Int
    let tripScore: Int
    let isNewRecord: Bool
    var onSelectLevel: () -> Void
    var onHome: () -> Void
    var body: some View {
        BreakoutSheetCard(title: "全部完成", subtitle: "已通关全部关卡", titleColor: BreakoutPalette.cyanLine, fillsField: true) {
            BreakoutScoreBox {
                Text("本关得分  " + String(levelScore))
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                Text("行程得分  " + String(tripScore))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(BreakoutPalette.textLight)
                if isNewRecord {
                    BreakoutRecordBadge(identifier: "breakout.record.trip")
                }
            }
            BreakoutCapsuleButton(title: "返回选关", identifier: "breakout.complete.levels", action: onSelectLevel)
            BreakoutCapsuleButton(title: "返回首页", style: .secondary, identifier: "breakout.complete.home", action: onHome)
        } emblem: {
            BreakoutSettlementEmblem(kind: .complete)
        }
    }
}

struct BreakoutCorruptedSheet: View {
    var onNewRun: () -> Void
    var onHome: () -> Void
    var body: some View {
        BreakoutSheetCard(title: "这局进度无法恢复", subtitle: "已验证的最高分仍会保留。") {
            Text("可以返回首页，或开始一局新的行程。")
                .font(.subheadline)
                .foregroundStyle(BreakoutPalette.textMuted)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            BreakoutCapsuleButton(title: "开始新局", identifier: "breakout.corrupt.new", action: onNewRun)
            BreakoutCapsuleButton(title: "返回首页", style: .secondary, identifier: "breakout.corrupt.home", action: onHome)
        } emblem: {
            BreakoutSettlementEmblem(kind: .corrupt)
        }
    }
}

struct BreakoutFirstHint: View {
    let field: BreakoutField
    var paddleX: Double
    var paddleY: Double
    var paddleWidth: Double
    var paddleHeight: Double
    var onStart: () -> Void
    var onSkip: () -> Void

    var body: some View {
        let wall = field.wall
        let cardPad: CGFloat = 8
        let cardHeight: CGFloat = 196
        let bricksBot = wall + field.topBrickMargin + 5 * (field.brickHeight + field.brickGap) - field.brickGap
        let paddleTop = viewY(paddleY + paddleHeight / 2)
        let chevronY = paddleTop - 16
        var cardY = bricksBot + 16
        if cardY + cardHeight > chevronY - 16 {
            cardY = chevronY - 16 - cardHeight
        }
        let cardX = wall + cardPad
        let cardW = field.innerWidth - cardPad * 2
        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                Text("第一次来")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(BreakoutPalette.textLight)
                    .padding(.top, 8)
                Text("拖动挡板接球，点按场地发球。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
                Text("清完可击碎砖过关，掉球扣一命。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                Text("击碎带印记的砖会掉下信物，用挡板接住可获得能力。")
                    .font(.subheadline)
                    .foregroundStyle(BreakoutPalette.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.top, 4)
                Spacer(minLength: 8)
                HStack(spacing: 12) {
                    BreakoutCapsuleButton(title: "跳过", style: .secondary, identifier: "breakout.hint.skip", action: onSkip)
                        .frame(width: 100)
                    BreakoutCapsuleButton(title: "开始", identifier: "breakout.hint.start", action: onStart)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .frame(width: cardW, height: cardHeight)
            .breakoutHUDChrome(cut: 14, fill: BreakoutPalette.navyPanel, line: BreakoutPalette.cyanLine, lineWidth: 1.4)
            .offset(x: cardX, y: cardY)

            paddleCue(paddleTop: paddleTop)
        }
        .frame(width: field.width, height: field.height, alignment: .topLeading)
        .contentShape(Rectangle())
        .accessibilityIdentifier("breakout.hint")
        .accessibilityElement(children: .contain)
    }

    private func paddleCue(paddleTop: CGFloat) -> some View {
        let cx = CGFloat(paddleX)
        let py = viewY(paddleY)
        let captionY = min(CGFloat(field.height - field.wall) - 10, paddleTop + CGFloat(paddleHeight) + 14)
        return ZStack(alignment: .topLeading) {
            ghostPaddle(at: cx - 42, y: py, opacity: 0.28)
            ghostPaddle(at: cx + 42, y: py, opacity: 0.28)
            Canvas { context, _ in
                func chevron(_ point: CGPoint, direction: CGFloat) {
                    var path = Path()
                    let w: CGFloat = 10
                    let h: CGFloat = 8
                    if direction < 0 {
                        path.move(to: point)
                        path.addLine(to: CGPoint(x: point.x + w, y: point.y - h))
                        path.addLine(to: CGPoint(x: point.x + w, y: point.y + h))
                    } else {
                        path.move(to: point)
                        path.addLine(to: CGPoint(x: point.x - w, y: point.y - h))
                        path.addLine(to: CGPoint(x: point.x - w, y: point.y + h))
                    }
                    path.closeSubpath()
                    context.fill(path, with: .color(BreakoutPalette.cyanLine))
                }
                chevron(CGPoint(x: cx - 70, y: paddleTop - 16), direction: -1)
                chevron(CGPoint(x: cx + 70, y: paddleTop - 16), direction: 1)
            }
            Text("左右拖动挡板")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BreakoutPalette.cyanLine)
                .frame(width: field.width)
                .position(x: field.width / 2, y: captionY)
        }
        .frame(width: field.width, height: field.height, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func ghostPaddle(at x: CGFloat, y: CGFloat, opacity: Double) -> some View {
        Image("paddle")
            .resizable()
            .scaledToFit()
            .frame(width: paddleWidth, height: paddleHeight)
            .opacity(opacity)
            .position(x: x, y: y)
    }

    private func viewY(_ engineY: Double) -> CGFloat {
        CGFloat(field.height - engineY)
    }

    private func viewY(_ engineY: CGFloat) -> CGFloat {
        CGFloat(field.height) - engineY
    }
}
