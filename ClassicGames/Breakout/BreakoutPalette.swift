import SwiftUI

/// 首页入口卡仍用暖色壳层色；局内与选关走科幻舱色。
enum BreakoutPalette {
    // 口袋游乐室暖色壳（首页打砖块卡沿用）
    static let pageTop = Color(red: 246/255, green: 241/255, blue: 230/255)
    static let pageBottom = Color(red: 233/255, green: 224/255, blue: 206/255)
    static let card = Color(red: 254/255, green: 251/255, blue: 244/255)
    static let cardMuted = Color(red: 245/255, green: 238/255, blue: 224/255)
    static let walnut = Color(red: 104/255, green: 70/255, blue: 44/255)
    static let walnutMid = Color(red: 138/255, green: 98/255, blue: 66/255)
    static let walnutDark = Color(red: 76/255, green: 49/255, blue: 30/255)
    static let felt = Color(red: 243/255, green: 234/255, blue: 214/255)
    static let rail = Color(red: 232/255, green: 217/255, blue: 196/255)
    static let forest = Color(red: 47/255, green: 108/255, blue: 78/255)
    static let softGreen = Color(red: 231/255, green: 243/255, blue: 235/255)
    static let gold = Color(red: 212/255, green: 148/255, blue: 42/255)
    static let softGold = Color(red: 254/255, green: 243/255, blue: 214/255)
    static let danger = Color(red: 206/255, green: 58/255, blue: 49/255)
    static let softDanger = Color(red: 253/255, green: 234/255, blue: 232/255)
    static let ink = Color(red: 48/255, green: 36/255, blue: 28/255)
    static let secondary = Color(red: 112/255, green: 95/255, blue: 78/255)
    static let border = Color(red: 201/255, green: 184/255, blue: 150/255)

    // 局内科幻舱（科幻探索 v0.2）
    static let cabinTop = Color(red: 10/255, green: 14/255, blue: 22/255)
    static let cabinBot = Color(red: 18/255, green: 24/255, blue: 34/255)
    static let textLight = Color(red: 232/255, green: 238/255, blue: 246/255)
    static let textMuted = Color(red: 138/255, green: 150/255, blue: 168/255)
    static let teal = Color(red: 28/255, green: 176/255, blue: 180/255)
    static let tealStroke = Color(red: 200/255, green: 250/255, blue: 252/255)
    static let cyanLine = Color(red: 70/255, green: 220/255, blue: 228/255)
    static let cyanDim = Color(red: 28/255, green: 128/255, blue: 136/255)
    static let navyPanel = Color(red: 10/255, green: 16/255, blue: 24/255)
    static let navyInset = Color(red: 6/255, green: 10/255, blue: 16/255)
    static let deck = Color(red: 16/255, green: 20/255, blue: 28/255)
    static let deckTrack = Color(red: 24/255, green: 30/255, blue: 40/255)
    static let metal = Color(red: 48/255, green: 56/255, blue: 68/255)
    static let metalLo = Color(red: 22/255, green: 28/255, blue: 36/255)
    static let metalHi = Color(red: 80/255, green: 90/255, blue: 104/255)
    static let cabinDanger = Color(red: 196/255, green: 80/255, blue: 72/255)
    static let cabinDangerBg = Color(red: 42/255, green: 18/255, blue: 20/255)
    static let cabinAmber = Color(red: 200/255, green: 156/255, blue: 72/255)
    static let cabinAmberBg = Color(red: 36/255, green: 28/255, blue: 16/255)

    static let ballAsset: CGFloat = 24
    static let tokenAsset: CGFloat = 22
    static let hudIcon: CGFloat = 16
}

/// 切角 HUD 框。
struct BreakoutCutCorner: Shape, InsettableShape {
    var cut: CGFloat = 8
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let c = min(cut, min(r.width, r.height) / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + c))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        p.closeSubpath()
        return p
    }

    func inset(by amount: CGFloat) -> BreakoutCutCorner {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

/// 场地顶墙：只切顶部两角，底边与左右墙齐平咬合。
struct BreakoutTopRail: Shape {
    var cut: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        let c = min(cut, min(rect.width, rect.height) / 2)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        p.closeSubpath()
        return p
    }
}

extension View {
    func breakoutHUDChrome(
        cut: CGFloat = 10,
        fill: Color = BreakoutPalette.navyPanel,
        line: Color = BreakoutPalette.cyanLine,
        lineWidth: CGFloat = 1.2
    ) -> some View {
        background(fill, in: BreakoutCutCorner(cut: cut))
            .overlay(BreakoutCutCorner(cut: cut).strokeBorder(line, lineWidth: lineWidth))
    }
}

extension BreakoutCeramic {
    /// 引擎行列色枚举保持不变；局内切图改走科幻 v0.2 的冰 / 金 / 琥珀 / 珊瑚 / 青绿。
    var sciFiTint: String {
        switch self {
        case .sage: return "ice"
        case .mustard: return "gold"
        case .terracotta: return "amber"
        case .rose: return "coral"
        case .sand: return "teal"
        }
    }
}

extension BreakoutPowerKind {
    var functionBrickAsset: String { "brick_func_\(mark)" }
    var tokenAssetName: String { "token_\(mark)" }
    var hudIconAsset: String { "icon_fx_\(mark)" }
}
