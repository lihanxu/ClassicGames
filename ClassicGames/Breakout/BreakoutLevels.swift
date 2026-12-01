import Foundation

/// 首轮竖切的 2 个代表关。扩包时只在此追加布局，不改计分与规则。
public enum BreakoutLevels {
    public static func layout(levelIndex: Int, field: BreakoutField) -> [BreakoutBrick] {
        switch levelIndex {
        case 1:
            return regularGrid(field: field, rows: 5, kinds: Array(repeating: .oneHit, count: 40))
        case 2:
            return level2(field: field)
        default:
            // 竖切阶段不应请求未交付关；返回空阵列以便测试立刻失败。
            return []
        }
    }

    public static func perfectScore(levelIndex: Int) -> Int {
        switch levelIndex {
        case 1: return 2000
        case 2: return 2200
        default: return 0
        }
    }

    public static func isLastDeliveredLevel(_ levelIndex: Int) -> Bool {
        levelIndex >= BreakoutCatalog.deliveredLevelCount
    }

    public static func inspect(_ bricks: [BreakoutBrick]) -> (oneHit: Int, twoHit: Int, unbreakable: Int, power: Int) {
        let live = bricks.filter { !$0.isDestroyed }
        return (
            live.filter { $0.kind == .oneHit }.count,
            live.filter { $0.kind == .twoHit }.count,
            live.filter { $0.kind == .unbreakable }.count,
            live.filter { $0.kind == .power }.count
        )
    }

    /// 第 1 关：8×5 规整阵列，全部 1 击。
    /// 第 1 关自上而下的行列色：鼠尾草、芥末、陶土、尘玫瑰、暖沙。
    public static let level1RowCeramics: [BreakoutCeramic] = [.sage, .mustard, .terracotta, .rose, .sand]

    private static func regularGrid(field: BreakoutField, rows: Int, kinds: [BreakoutBrickKind]) -> [BreakoutBrick] {
        var bricks: [BreakoutBrick] = []
        var nextID = 1
        var kindIndex = 0
        for row in 0..<rows {
            let ceramic = row < level1RowCeramics.count ? level1RowCeramics[row] : .terracotta
            for col in 0..<field.brickColumns {
                let kind = kinds[kindIndex]
                kindIndex += 1
                bricks.append(makeBrick(id: nextID, kind: kind, field: field, row: row, col: col, offset: false, ceramic: ceramic))
                nextID += 1
            }
        }
        return bricks
    }

    /// 第 2 关：用 6 块预定功能砖替换 6 块普通 1 击，骨架与 v1.0 浅檐一致。满分仍为 2200。
    /// Row 0：S 2 1 U 1 U 2 P
    /// Row 1：  2 1 1 U 1 1 2
    /// Row 2：1 2 W 1 1 C 2 1
    /// Row 3：  1 1 2 1 2 1 1
    /// Row 4：E 1 2 _ 2 1 1 F
    private static func level2(field: BreakoutField) -> [BreakoutBrick] {
        enum Cell {
            case kind(BreakoutBrickKind, BreakoutPowerKind?)
            case empty
            static func one() -> Cell { .kind(.oneHit, nil) }
            static func two() -> Cell { .kind(.twoHit, nil) }
            static func u() -> Cell { .kind(.unbreakable, nil) }
            static func p(_ power: BreakoutPowerKind) -> Cell { .kind(.power, power) }
        }
        let rows: [(offset: Bool, cells: [Cell])] = [
            (false, [.p(.split), .two(), .one(), .u(), .one(), .u(), .two(), .p(.pierce)]),
            (true,  [.two(), .one(), .one(), .u(), .one(), .one(), .two()]),
            (false, [.one(), .two(), .p(.slow), .one(), .one(), .p(.sticky), .two(), .one()]),
            (true,  [.one(), .one(), .two(), .one(), .two(), .one(), .one()]),
            (false, [.p(.expand), .one(), .two(), .empty, .two(), .one(), .one(), .p(.floor)])
        ]
        var bricks: [BreakoutBrick] = []
        var nextID = 1
        for (row, spec) in rows.enumerated() {
            for (col, cell) in spec.cells.enumerated() {
                guard case .kind(let kind, let power) = cell else { continue }
                bricks.append(makeBrick(id: nextID, kind: kind, field: field, row: row, col: col, offset: spec.offset, ceramic: .terracotta, power: power))
                nextID += 1
            }
        }
        return bricks
    }

    private static func makeBrick(
        id: Int,
        kind: BreakoutBrickKind,
        field: BreakoutField,
        row: Int,
        col: Int,
        offset: Bool,
        ceramic: BreakoutCeramic,
        power: BreakoutPowerKind? = nil
    ) -> BreakoutBrick {
        let stride = field.brickWidth + field.brickGap
        let originX = field.innerMinX + field.sideMargin + (offset ? stride / 2 : 0)
        let x = originX + Double(col) * stride
        let top = field.innerMaxY - field.topBrickMargin
        let y = top - field.brickHeight - Double(row) * (field.brickHeight + field.brickGap)
        return BreakoutBrick(
            id: id,
            kind: kind,
            hitsRemaining: kind.initialHits,
            x: x,
            y: y,
            width: field.brickWidth,
            height: field.brickHeight,
            ceramic: ceramic,
            power: power
        )
    }
}
