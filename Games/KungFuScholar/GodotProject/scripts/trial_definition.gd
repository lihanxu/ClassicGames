extends Resource

# Authored once per route. Per-run state always belongs to the scene.
@export_group("Story")
@export var id: StringName
@export var chapter: String
@export var opening: String
@export var closing: String
@export var gate_name: String
@export var victory: String
@export var first_poem: String
@export var letter: PackedStringArray
@export var farewell: PackedStringArray

@export_group("Route")
@export var length: int
@export var post_x: float
@export var trail_start: float
@export var seal_text: String
@export var seals: PackedFloat32Array
@export var lookout_x := 0.0
@export var lookout_lines: PackedStringArray
@export var puppet_x := 0.0
@export var guard_start: float
@export var boss_x: float
@export var finish: float

@export_group("Poetry trail")
@export var verse_x := 0.0
@export var crane_x := 0.0
@export var rain_x := 0.0
@export var badger_x := 0.0
@export var high_guard := false

@export_group("Challenge")
@export_range(0, 60) var wheel_travel: int = 54
@export var wheel_scales: PackedFloat32Array
@export_range(1.2, 6.0, 0.05) var first_wave_delay := 2.5
@export_range(30, 300, 10) var guard_hp: int = 90
@export_range(2.0, 6.0, 0.1) var wave_interval: float = 2.6

func best_key() -> StringName:
    return StringName("trial_best_" + str(id))

func post_limit() -> float:
    return trail_start - 50

func trail_limit() -> float:
    if lookout_x > 0:
        return lookout_x - 740
    return puppet_x - 1030 if puppet_x > 0 else guard_start - 270

func wheel_radius(index: int) -> float:
    return wheel_travel * (1.0 if wheel_scales.is_empty() else wheel_scales[index])

func validate() -> String:
    if not String(id).is_valid_identifier():
        return "id 需要稳定的标识符"
    for field in ["chapter", "opening", "closing", "gate_name", "victory", "first_poem"]:
        if str(get(field)).strip_edges().is_empty():
            return field + " 不能为空"
    if chapter.length() > 11 or gate_name.length() > 3 or victory.length() > 6:
        return "关名或门匾超出显示范围"
    if opening.length() > 21 or closing.length() > 21:
        return "开场或结尾文案过长"
    if seals.is_empty() or seals.size() != seal_text.length() or seals.size() > 6:
        return "每个字印需对应一个位置，限 1 至 6 枚"
    for pair in [letter, farewell]:
        if not pair.is_empty() and pair.size() != 2:
            return "开场和收信对白各需两句，留空可关闭"
        for line in pair:
            if line.strip_edges().is_empty() or line.length() > 16:
                return "对白每句限 1～16 字"
    if post_x < 820 or post_limit() - post_x < 150:
        return "木桩与出生点或第一道门过近"
    var previous := trail_start
    for x in seals:
        if not is_finite(x) or x - previous < 380:
            return "字印须向右排列，并为助跑和落地留足距离"
        previous = x
    if lookout_x > 0:
        var next := puppet_x if puppet_x > 0 else guard_start
        if next < lookout_x + 920 or lookout_lines.size() < 2:
            return "观景台须提供两句对白，并距下一段至少 920"
        for line in lookout_lines:
            if line.strip_edges().is_empty() or line.length() > 20:
                return "观景台对白应为 1 至 20 字"
    for point in [post_x, trail_start, lookout_x, verse_x, crane_x, rain_x, badger_x, puppet_x, guard_start, boss_x, finish]:
        if not is_finite(point) or point < 0:
            return "路线坐标无效"
    if verse_x or crane_x or rain_x or badger_x:
        if not lookout_x or verse_x - lookout_x < 1100 or crane_x - verse_x < 1420:
            return "诗台需要观景台和足够的助跑距离"
        if rain_x - crane_x < 1000 or badger_x - rain_x < 1110 or puppet_x - badger_x < 750:
            return "花廊两侧要留出安全落脚点"
    if high_guard and (guard_hp < 80 or not crane_x):
        return "高低招须先练习纸鹤并为换招保留体力"
    if puppet_x != 0 and (puppet_x <= post_x or guard_start - puppet_x < 520):
        return "木偶与守关检查点之间至少留 520"
    if trail_limit() - previous < 210 or boss_x - guard_start < 400:
        return "集印出口或守关检查点过近"
    if finish - boss_x < 420 or length - finish < 240 or length <= 3200:
        return "山门须位于守关者之后，并预留场景边界"
    if not wheel_scales.is_empty() and wheel_scales.size() != seals.size():
        return "每个滚轮对应一个移动幅度系数，或留空统一使用默认值"
    for scale in wheel_scales:
        if not is_finite(scale) or scale < 0 or scale > 1:
            return "滚轮幅度系数应在 0 到 1 之间"
    if not is_finite(first_wave_delay) or first_wave_delay < 1.2:
        return "破盾后须至少留出 1.2 秒观察地波"
    if wheel_travel < 0 or wheel_travel > 60 or guard_hp < 30 or wave_interval < 2:
        return "检查滚轮振幅、守关者体力与地波间隔"
    return ""
