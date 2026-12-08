import Foundation

/// 已交付关卡布局。第 1–2 关保持竖切锁定稿；第 3–12 关按 LevelPack L3–L12 v0.2 网格。
public enum BreakoutLevels {
    public static let titles: [Int: String] = [
        1: "教学关 · 40 块全 1 击",
        2: "坚固砖、障碍与功能砖",
        3: "金字塔",
        4: "边框",
        5: "浅檐折线",
        6: "中央通道",
        7: "侧柱走廊",
        8: "密列分流",
        9: "顶檐宽窗",
        10: "双层齿檐",
        11: "宽窗堡垒",
        12: "末关齿窗"
    ]

    public static func title(levelIndex: Int) -> String {
        titles[levelIndex] ?? "第 \(levelIndex) 关"
    }

    public static func layout(levelIndex: Int, field: BreakoutField) -> [BreakoutBrick] {
        switch levelIndex {
        case 1:
            return regularGrid(field: field, rows: 5, kinds: Array(repeating: .oneHit, count: 40))
        case 2:
            return level2(field: field)
        case 3...12:
            return packedGrid(marks: packedMarks[levelIndex] ?? [], field: field)
        default:
            return []
        }
    }

    public static func perfectScore(levelIndex: Int) -> Int {
        switch levelIndex {
        case 1: return 2000
        case 2: return 2200
        case 3: return 2000
        case 4: return 2100
        case 5: return 2150
        case 6: return 2500
        case 7: return 2750
        case 8, 9, 10: return 3200
        case 11, 12: return 3400
        default: return 0
        }
    }

    /// 第 1–12 关满分合计。
    public static var tripPerfectScore: Int {
        (1...BreakoutCatalog.deliveredLevelCount).reduce(0) { $0 + perfectScore(levelIndex: $1) }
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

    /// 锁定的 v0.2 网格：偶数行 8 格齐左，奇数行 7 格右移半格。记号与第 2 关相同。
    private static let packedMarks: [Int: [[String]]] = [
        3: [
            ["_", "_", "1", "2", "2", "1", "_", "_"],
            ["1", "1", "2", "2", "1", "1", "1"],
            ["1", "1", "2", "E", "2", "1", "1", "1"],
            ["1", "1", "1", "1", "1", "1", "1"],
            ["1", "1", "1", "1", "S", "1", "1", "1"]
        ],
        4: [
            ["2", "1", "1", "1", "1", "1", "1", "2"],
            ["1", "1", "1", "_", "1", "1", "1"],
            ["1", "1", "2", "C", "P", "2", "1", "1"],
            ["1", "1", "1", "_", "1", "1", "1"],
            ["2", "1", "1", "1", "W", "1", "1", "2"]
        ],
        5: [
            ["1", "2", "1", "U", "1", "2", "1", "1"],
            ["2", "1", "1", "1", "1", "2", "1"],
            ["E", "1", "2", "1", "1", "2", "1", "F"],
            ["1", "1", "U", "1", "U", "1", "1"],
            ["1", "2", "1", "S", "1", "2", "1", "1"]
        ],
        6: [
            ["2", "2", "1", "U", "U", "1", "2", "2"],
            ["1", "2", "_", "_", "_", "2", "1"],
            ["P", "2", "1", "1", "1", "1", "2", "C"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["1", "1", "2", "S", "2", "1", "1", "F"],
            ["1", "1", "E", "1", "W", "1", "1"]
        ],
        7: [
            ["2", "U", "2", "1", "1", "2", "U", "2"],
            ["2", "1", "1", "1", "1", "2", "1"],
            ["1", "2", "U", "1", "1", "U", "2", "1"],
            ["E", "1", "2", "2", "1", "C", "1"],
            ["S", "1", "2", "1", "1", "2", "1", "P"],
            ["1", "2", "1", "F", "1", "2", "W"]
        ],
        8: [
            ["2", "2", "U", "2", "2", "U", "2", "1"],
            ["1", "2", "1", "_", "2", "1", "2"],
            ["U", "1", "2", "1", "1", "2", "1", "U"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["P", "2", "1", "2", "2", "1", "2", "C"],
            ["S", "1", "1", "E", "1", "1", "F"],
            ["1", "1", "2", "W", "2", "1", "1", "1"]
        ],
        9: [
            ["2", "2", "2", "U", "U", "2", "2", "2"],
            ["2", "1", "_", "_", "_", "1", "2"],
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["1", "2", "U", "1", "U", "2", "1"],
            ["2", "1", "1", "P", "1", "1", "1", "2"],
            ["S", "2", "2", "2", "2", "C", "1"],
            ["E", "1", "1", "W", "1", "1", "1", "F"]
        ],
        10: [
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["2", "U", "2", "1", "2", "U", "2"],
            ["1", "2", "1", "U", "U", "1", "2", "1"],
            ["2", "_", "_", "1", "_", "_", "2"],
            ["2", "1", "2", "P", "2", "1", "2", "C"],
            ["2", "2", "1", "2", "1", "2", "2"],
            ["S", "E", "1", "W", "1", "1", "F", "1"]
        ],
        11: [
            ["1", "2", "2", "2", "2", "2", "2", "1"],
            ["U", "2", "2", "2", "2", "2", "U"],
            ["1", "U", "_", "_", "_", "_", "U", "1"],
            ["2", "2", "U", "2", "U", "2", "2"],
            ["P", "2", "1", "1", "1", "1", "2", "C"],
            ["2", "2", "2", "2", "2", "2", "2"],
            ["S", "1", "E", "W", "1", "F", "1", "1"]
        ],
        12: [
            ["2", "2", "U", "2", "2", "U", "2", "2"],
            ["2", "1", "U", "1", "U", "1", "2"],
            ["U", "2", "2", "1", "1", "2", "2", "U"],
            ["_", "_", "1", "1", "1", "_", "_"],
            ["2", "2", "P", "2", "2", "C", "2", "2"],
            ["S", "2", "2", "2", "2", "2", "E"],
            ["2", "1", "W", "1", "1", "F", "1", "2"]
        ]
    ]

    private static func packedGrid(marks: [[String]], field: BreakoutField) -> [BreakoutBrick] {
        var bricks: [BreakoutBrick] = []
        var nextID = 1
        for (row, cells) in marks.enumerated() {
            let offset = row % 2 == 1
            let ceramic = level1RowCeramics[row % level1RowCeramics.count]
            for (col, mark) in cells.enumerated() {
                guard mark != "_" else { continue }
                let kind: BreakoutBrickKind
                let power: BreakoutPowerKind?
                switch mark {
                case "1":
                    kind = .oneHit
                    power = nil
                case "2":
                    kind = .twoHit
                    power = nil
                case "U":
                    kind = .unbreakable
                    power = nil
                default:
                    guard let decoded = BreakoutPowerKind.allCases.first(where: { $0.mark == mark }) else {
                        continue
                    }
                    kind = .power
                    power = decoded
                }
                bricks.append(
                    makeBrick(
                        id: nextID,
                        kind: kind,
                        field: field,
                        row: row,
                        col: col,
                        offset: offset,
                        ceramic: ceramic,
                        power: power
                    )
                )
                nextID += 1
            }
        }
        return bricks
    }

    /// 把已生成的砖阵还原成记号网格，供布局单测对照锁定稿。
    public static func marks(levelIndex: Int, field: BreakoutField = BreakoutField()) -> [[String]] {
        let bricks = layout(levelIndex: levelIndex, field: field)
        guard !bricks.isEmpty else { return [] }
        let stride = field.brickWidth + field.brickGap
        let rowStride = field.brickHeight + field.brickGap
        let top = field.innerMaxY - field.topBrickMargin
        var rowWidth: [Int: Int] = [:]
        var placed: [(Int, Int, String)] = []
        for brick in bricks {
            let row = Int(((top - field.brickHeight - brick.y) / rowStride).rounded())
            let offset = row % 2 == 1
            let originX = field.innerMinX + field.sideMargin + (offset ? stride / 2 : 0)
            let col = Int(((brick.x - originX) / stride).rounded())
            let mark: String
            if brick.kind == .unbreakable {
                mark = "U"
            } else if brick.kind == .twoHit {
                mark = "2"
            } else if let power = brick.power {
                mark = power.mark
            } else {
                mark = "1"
            }
            placed.append((row, col, mark))
            rowWidth[row] = max(rowWidth[row] ?? 0, (offset ? 7 : 8))
        }
        guard let maxRow = rowWidth.keys.max() else { return [] }
        var grid: [[String]] = []
        for row in 0...maxRow {
            let width = rowWidth[row] ?? (row % 2 == 1 ? 7 : 8)
            var cells = Array(repeating: "_", count: width)
            for item in placed where item.0 == row {
                if item.1 >= 0 && item.1 < width {
                    cells[item.1] = item.2
                }
            }
            grid.append(cells)
        }
        return grid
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
