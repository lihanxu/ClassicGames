import SwiftUI

/// 主场地：4 pt 切角青线闭合舱窗，底框是失球边。整块都是拖动面。
struct BreakoutFieldView: View {
    let world: BreakoutWorld
    let inputLocked: Bool
    var onMovePaddle: (Double) -> Void
    var onServe: () -> Void

    @State private var isDragging = false
    @State private var consumedServe = false

    private var outerCut: CGFloat { 10 }
    private var innerCut: CGFloat { max(1, outerCut - CGFloat(world.field.wall)) }

    var body: some View {
        let f = world.field
        ZStack(alignment: .topLeading) {
            cabinDeck
            playObjects
                .frame(width: f.width, height: f.height)
                .mask(
                    BreakoutCutCorner(cut: innerCut)
                        .fill(Color.white)
                        .padding(f.wall)
                )
            slimBezel
            if world.hasFloor {
                floorTray
                    .accessibilityHidden(true)
            }
        }
        .frame(width: f.width, height: f.height)
        .contentShape(Rectangle())
        .gesture(fieldGesture)
        .accessibilityIdentifier("breakout.field")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fieldLabel)
        .accessibilityAddTraits((world.awaitingServe || world.hasStuckBall) ? .isButton : [])
        .accessibilityAction { if (world.awaitingServe || world.hasStuckBall) && !inputLocked { onServe() } }
    }

    private var fieldLabel: String {
        if world.awaitingServe { return "待发球，拖动挡板后点按发球" }
        return "打砖块场地"
    }

    @ViewBuilder
    private var playObjects: some View {
        let f = world.field
        ZStack(alignment: .topLeading) {
            ForEach(world.bricks.filter { !$0.isDestroyed }) { brick in
                Image(brickAsset(brick))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: brick.width, height: brick.height)
                    .position(x: brick.midX, y: viewY(brick.midY))
                    .accessibilityHidden(true)
            }
            Image(world.isPaddleExpanded ? "paddle_extended" : "paddle")
                .resizable()
                .interpolation(.high)
                .frame(width: world.paddle.width, height: world.paddle.height)
                .position(x: world.paddle.x, y: viewY(world.paddle.y))
                .accessibilityHidden(true)
            if let token = world.token {
                Image(token.kind.tokenAssetName)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: BreakoutPalette.tokenAsset, height: BreakoutPalette.tokenAsset)
                    .position(x: token.x, y: viewY(token.y))
                    .accessibilityHidden(true)
            }
            ForEach(world.balls, id: \.spawnIndex) { ball in
                Image("ball")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: BreakoutPalette.ballAsset, height: BreakoutPalette.ballAsset)
                    .position(x: ball.x, y: viewY(ball.y))
                    .accessibilityHidden(true)
            }
        }
        .frame(width: f.width, height: f.height)
    }

    private var cabinDeck: some View {
        let f = world.field
        return ZStack(alignment: .top) {
            BreakoutPalette.deck
            VStack(spacing: 35) {
                ForEach(0..<14, id: \.self) { _ in
                    Rectangle()
                        .fill(BreakoutPalette.deckTrack.opacity(0.55))
                        .frame(height: 1)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 6)
        }
        .padding(f.wall)
        .clipShape(BreakoutCutCorner(cut: innerCut))
        .background(
            BreakoutCutCorner(cut: outerCut)
                .fill(Color(red: 8/255, green: 12/255, blue: 18/255))
        )
    }

    private var slimBezel: some View {
        let f = world.field
        let wall = CGFloat(f.wall)
        let cut = outerCut
        let tick: CGFloat = 7
        let w = CGFloat(f.width)
        let h = CGFloat(f.height)
        return ZStack(alignment: .topLeading) {
            BreakoutCutCorner(cut: cut)
                .strokeBorder(BreakoutPalette.cyanLine, lineWidth: 1.2)
            BreakoutCutCorner(cut: innerCut)
                .strokeBorder(BreakoutPalette.cyanLine.opacity(0.82), lineWidth: 1)
                .padding(wall)
            ticks(width: w, height: h, cut: cut, tick: tick)
            nodes(width: w, height: h, cut: cut)
        }
        .allowsHitTesting(false)
    }

    private func ticks(width w: CGFloat, height h: CGFloat, cut: CGFloat, tick: CGFloat) -> some View {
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
        return Path { p in
            for (a, b) in pairs {
                p.move(to: a)
                p.addLine(to: b)
            }
        }
        .stroke(BreakoutPalette.cyanLine, style: StrokeStyle(lineWidth: 1.2, lineCap: .butt))
    }

    private func nodes(width w: CGFloat, height h: CGFloat, cut: CGFloat) -> some View {
        // 与稿面一致：隔角打节点
        let spots: [CGPoint] = [
            CGPoint(x: cut, y: 0),
            CGPoint(x: w, y: cut),
            CGPoint(x: w - cut, y: h),
            CGPoint(x: 0, y: h - cut)
        ]
        return ZStack {
            ForEach(Array(spots.enumerated()), id: \.offset) { _, pt in
                Circle()
                    .fill(BreakoutPalette.cyanLine)
                    .frame(width: 3.2, height: 3.2)
                    .position(pt)
            }
        }
    }

    /// 分段护唇：贴在底框内侧，高 5 pt，左右再内缩 6，不是第四面墙。
    private var floorTray: some View {
        let f = world.field
        let x0 = f.innerMinX + 6
        let x1 = f.innerMaxX - 6
        let y = f.height - f.innerMinY - f.trayHeight
        let h: CGFloat = f.trayHeight
        let seg: CGFloat = 18
        let gap: CGFloat = 4
        var segments: [CGRect] = []
        var x = x0
        while x < x1 - 2 {
            let x2 = min(x1, x + seg)
            segments.append(CGRect(x: x, y: y, width: x2 - x, height: h))
            x = x2 + gap
        }
        return ZStack(alignment: .topLeading) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, rect in
                BreakoutCutCorner(cut: 2)
                    .fill(Color(red: 12/255, green: 28/255, blue: 32/255))
                    .overlay(BreakoutCutCorner(cut: 2).strokeBorder(BreakoutPalette.cyanLine, lineWidth: 1))
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
            }
        }
        .frame(width: f.width, height: f.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private var fieldGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                guard !inputLocked else { return }
                let translation = hypot(value.translation.width, value.translation.height)
                if !isDragging && translation > 8 {
                    isDragging = true
                }
                if isDragging && !consumedServe {
                    onMovePaddle(value.location.x)
                }
            }
            .onEnded { value in
                defer {
                    isDragging = false
                    consumedServe = false
                }
                guard !inputLocked else { return }
                let translation = hypot(value.translation.width, value.translation.height)
                if !isDragging && translation <= 8 && (world.awaitingServe || world.hasStuckBall) {
                    consumedServe = true
                    onServe()
                }
            }
    }

    private func viewY(_ engineY: Double) -> CGFloat {
        CGFloat(world.field.height - engineY)
    }

    private func viewY(_ engineY: CGFloat) -> CGFloat {
        CGFloat(world.field.height) - engineY
    }

    private func brickAsset(_ brick: BreakoutBrick) -> String {
        switch brick.kind {
        case .oneHit:
            return "brick_1hit_\(brick.ceramic.sciFiTint)"
        case .twoHit:
            return brick.isDamaged ? "brick_2hit_damaged" : "brick_2hit"
        case .unbreakable:
            return "brick_unbreakable"
        case .power:
            return brick.power?.functionBrickAsset ?? "brick_1hit_\(brick.ceramic.sciFiTint)"
        }
    }
}
