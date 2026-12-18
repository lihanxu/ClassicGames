extends Control

signal answered(title: String, correct: bool)
signal closed(solved: bool)

# Title, poet, opening line, continuation, clue.
const VERSES := [
    ["登鹳雀楼", "王之涣", "欲穷千里目", "更上一层楼", "想看得更远，应该往高处走。"],
    ["春晓", "孟浩然", "夜来风雨声", "花落知多少", "昨夜风雨过后，诗人惦记着花儿。"],
    ["静夜思", "李白", "举头望明月", "低头思故乡", "抬头望月，低头又想起了哪里？"],
    ["江雪", "柳宗元", "孤舟蓑笠翁", "独钓寒江雪", "小船上只有一位垂钓的老人。"],
    ["悯农", "李绅", "谁知盘中餐", "粒粒皆辛苦", "每一粒粮食都来自辛勤的劳动。"],
    ["鹿柴", "王维", "空山不见人", "但闻人语响", "山里看不见人，却能听到说话声。"],
]
const PAPER := Vector2(888, 422)
const INK := Color("#173d38")
const RED := Color("#a73421")
const GOLD := Color("#d9ac61")
const CREAM := Color("#fff0c8")

var paper := Control.new()
var heading: Label
var author: Label
var line: Label
var feedback: Label
var choices: Array[Button] = []
var back: Button
var verse := 0
var _correct := 0
var _solved := false
var reward_timer := Timer.new()
var _finger := -1
var _pressed: Button

func _ready() -> void:
    name = "PoetryScroll"
    reward_timer.one_shot = true
    reward_timer.timeout.connect(_close.bind(true))
    add_child(reward_timer)
    process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    hide()
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shade := ColorRect.new()
    shade.color = Color("#051f24ad")
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(paper)
    paper.size = PAPER
    paper.draw.connect(_draw_paper)
    _label("诗", Rect2(37, 32, 42, 42), 31, CREAM)
    _label("补全诗句", Rect2(84, 32, 116, 42), 25, INK)
    back = _button("返回", Rect2(734, 26, 120, 62), 25)
    back.pressed.connect(_close.bind(false))
    heading = _label("", Rect2(200, 33, 488, 62), 46, INK)
    author = _label("", Rect2(200, 94, 488, 40), 24, Color("#84613d"))
    line = _label("", Rect2(18, 153, 852, 67), 42, INK)
    for i in 3:
        var option := _button("", Rect2(40 + i * 274, 247, 260, 82), 31)
        option.pressed.connect(_choose.bind(i))
        choices.append(option)
    feedback = _label("", Rect2(16, 342, 856, 58), 25, INK)

func fit(safe: Rect2) -> void:
    var room := safe.size - Vector2(84, 68)
    paper.scale = Vector2.ONE * minf(1.0, minf(room.x / PAPER.x, room.y / PAPER.y))
    paper.position = (safe.get_center() - PAPER * paper.scale * 0.5).round()

func start_with(title: String) -> bool:
    for i in VERSES.size():
        if VERSES[i][0] == title:
            verse = i
            return true
    return false

func open() -> void:
    if visible or get_tree().paused:
        return
    var poem: Array = VERSES[verse]
    _solved = false
    heading.text = poem[0]
    author.text = "唐   " + poem[1]
    line.text = poem[2] + "，＿＿＿＿＿。"
    feedback.text = "选出下一句，为竹影拳蓄力"
    feedback.add_theme_color_override("font_color", INK)
    var answers := [poem[3], VERSES[(verse + 1) % VERSES.size()][3], VERSES[(verse + 3) % VERSES.size()][3]]
    answers.shuffle()
    _correct = answers.find(poem[3])
    for i in choices.size():
        var option := choices[i]
        option.text = "%d   %s" % [i + 1, answers[i]]
        option.disabled = false
        option.modulate = Color.WHITE
    back.disabled = false
    get_tree().paused = true
    show()

func _choose(index: int) -> void:
    if _solved or choices[index].disabled:
        return
    var poem: Array = VERSES[verse]
    var option := choices[index]
    answered.emit(poem[0], index == _correct)
    if index != _correct:
        option.disabled = true
        option.modulate.a = 0.48
        feedback.text = poem[4]
        feedback.add_theme_color_override("font_color", RED)
        return
    _solved = true
    line.text = poem[2] + "，" + poem[3] + "。"
    feedback.text = "答对了！竹影拳蓄力完成"
    feedback.add_theme_color_override("font_color", RED)
    back.disabled = true
    for item in choices:
        item.disabled = true
        if item != option:
            item.modulate.a = 0.38
    verse = (verse + 1) % VERSES.size()
    reward_timer.start(1.15)

func interrupt() -> void:
    # A solved verse belongs to the player even if iOS interrupts its reveal.
    if visible:
        reward_timer.stop()
        _close(_solved)

func _close(solved: bool) -> void:
    if not visible or _solved != solved:
        return
    _finger = -1
    _pressed = null
    hide()
    get_tree().paused = false
    closed.emit(solved)

func _exit_tree() -> void:
    if visible:
        get_tree().paused = false

func _input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE:
            _close(false)
        elif event.keycode in [KEY_1, KEY_2, KEY_3]:
            _choose(event.keycode - KEY_1)
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch:
        # Match a press and release from one finger, including after a resize.
        get_viewport().set_input_as_handled()
        if event.pressed and _finger == -1:
            for button in choices + [back]:
                if not button.disabled and button.get_global_rect().has_point(event.position):
                    _finger = event.index
                    _pressed = button
                    break
        elif not event.pressed and event.index == _finger and _pressed:
            var button := _pressed
            _finger = -1
            _pressed = null
            if not event.canceled and not button.disabled and button.get_global_rect().has_point(event.position):
                button.pressed.emit()

func _label(text: String, rect: Rect2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text
    label.position = rect.position
    label.size = rect.size
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_size_override("font_size", font_size)
    paper.add_child(label)
    return label

func _button(text: String, rect: Rect2, font_size: int) -> Button:
    var button := Button.new()
    button.text = text
    button.position = rect.position
    button.size = rect.size
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", font_size)
    for state in ["normal", "pressed", "hover", "disabled"]:
        var box := StyleBoxFlat.new()
        box.bg_color = RED if state == "pressed" else (Color("#256455") if state == "hover" else INK)
        box.set_corner_radius_all(10)
        box.set_border_width_all(2)
        box.border_color = GOLD
        box.shadow_size = 3
        box.shadow_offset.y = 2
        box.shadow_color = Color("#45250855")
        button.add_theme_stylebox_override(state, box)
        button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", CREAM)
    paper.add_child(button)
    return button

func _draw_paper() -> void:
    paper.draw_rect(Rect2(Vector2(-4, 8), PAPER + Vector2(8, 2)), Color("#03141066"))
    paper.draw_rect(Rect2(Vector2.ZERO, PAPER), Color("#ffedc3"))
    paper.draw_rect(Rect2(13, 12, 862, 398), GOLD, false, 2)
    paper.draw_rect(Rect2(37, 32, 42, 42), RED)
    for y in [0, 422]:
        paper.draw_rect(Rect2(-24, y - 8, 936, 20), Color("#492a1c"))
        paper.draw_rect(Rect2(-10, y - 12, 908, 24), Color("#8c4126"))
        paper.draw_rect(Rect2(-10, y - 7, 908, 5), Color("#cb8549"))
        for x in [-13, 891]:
            paper.draw_rect(Rect2(x, y - 13, 10, 27), GOLD)
    for side in [-1, 1]:
        var center := Vector2(444, 115)
        paper.draw_line(center + Vector2(96 * side, 0), center + Vector2(188 * side, 0), GOLD, 2)
        # Ink leaves fan out from both margins of the verse.
        var root := Vector2(444 + side * 426, 193)
        for i in 5:
            var direction := Vector2(-side, -0.95 + i * 0.41).normalized()
            var tip := root + direction * (126.0 - absf(i - 2) * 23)
            var middle := root.lerp(tip, 0.55)
            var edge := direction.orthogonal() * 9
            paper.draw_colored_polygon(PackedVector2Array([root, middle + edge, tip, middle - edge]), Color("#39745632"))
