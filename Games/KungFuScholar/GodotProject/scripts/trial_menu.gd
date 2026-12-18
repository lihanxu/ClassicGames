extends Control

signal selected(action: String)
const CREAM := Color("#fff0c3")
const GOLD := Color("#e6c17a")
const INK := Color("#103c37")
var card := Control.new()
var portrait := AnimatedSprite2D.new()
var headline: Label
var chapter: Label
var message: Label
var detail: Label
var buttons: Array[Button] = []
var actions: Array
var settings := Button.new()
var info: Button
var guide := preload("res://scripts/player_guide.gd").new()
var mode := ""
var medals := 0
var route_stop := -1
var pages := 0
var _press := -1
var _finger := -1

func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    mouse_filter = MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color("#09282488")
    add_child(shade)
    shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    add_child(card)
    card.size = Vector2(894, 458)
    card.draw.connect(_art)
    portrait.sprite_frames = preload("res://assets/characters/kung_fu_boy/animations.tres")
    portrait.play("idle")
    card.add_child(portrait)
    chapter = _label(50, 38, 26, Color("#a83d24"))
    headline = _label(92, 101, 78, INK)
    message = _label(202, 46, 30, INK)
    detail = _label(251, 42, 23, Color("#795532"))
    for i in 3:
        var button := Button.new()
        button.focus_mode = FOCUS_NONE
        button.add_theme_font_size_override("font_size", 31)
        for state in ["normal", "hover", "pressed"]:
            var box := StyleBoxFlat.new()
            box.bg_color = (Color("#aa3820") if i == 0 else INK).lightened(0.12 if state != "normal" else 0)
            box.border_color = GOLD
            box.set_border_width_all(2)
            box.set_corner_radius_all(12)
            box.shadow_size = 5
            box.shadow_offset.y = 3
            box.shadow_color = Color("#41241955")
            button.add_theme_stylebox_override(state, box)
            button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", CREAM)
        button.position = Vector2(397 + i * 222, 320)
        button.size = Vector2(207, 76)
        button.pressed.connect(_select.bind(i))
        card.add_child(button)
        buttons.append(button)
    settings.position = Vector2(777, 34)
    settings.size = Vector2(74, 74)
    settings.accessibility_name = "声音设置"
    settings.focus_mode = FOCUS_NONE
    settings.expand_icon = true
    settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings.icon = preload("res://assets/controls/sound.svg")
    for state in ["normal", "pressed", "hover"]:
        var box := StyleBoxFlat.new()
        box.bg_color = INK.lightened(0.15) if state != "normal" else INK
        box.set_corner_radius_all(37)
        box.set_content_margin_all(15)
        settings.add_theme_stylebox_override(state, box)
    card.add_child(settings)
    info = settings.duplicate(0) as Button
    info.icon = preload("res://assets/controls/info.svg")
    info.accessibility_name = "隐私说明与许可"
    info.position.x = 44
    info.pressed.connect(guide.select.bind(0))
    card.add_child(info)
    card.add_child(guide)
    settings.pressed.connect(_settings)
    hide()

func _settings():
    if not visible or not settings.visible:
        return
    hide()
    get_tree().paused = false
    selected.emit("settings")

func _label(y: int, height: int, font_size: int, color: Color) -> Label:
    var node := Label.new()
    node.position = Vector2(340, y)
    node.size = Vector2(542, height)
    node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    node.add_theme_font_size_override("font_size", font_size)
    node.add_theme_color_override("font_color", color)
    card.add_child(node)
    return node

func fit(safe: Rect2) -> void:
    var room := safe.size - Vector2(80, 72)
    card.scale = Vector2.ONE * minf(1, minf(room.x / card.size.x, room.y / card.size.y))
    card.position = (safe.get_center() - card.size * card.scale / 2).round()

func present(state: String, title: String, text: String, extra: String, options: Array) -> void:
    mode = state
    settings.visible = state in ["pause", "start"]
    info.visible = settings.visible
    portrait.position = Vector2(210, 199 if state == "won" else 233)
    portrait.scale = Vector2.ONE * (0.96 if state == "won" else 1.15)
    portrait.visible = state not in ["letter","farewell"] and not (state == "pause" and route_stop >= 0)
    card.queue_redraw()
    _finger = -1
    _press = -1
    headline.text = title
    message.text = text
    detail.text = extra
    actions = options
    for i in buttons.size():
        buttons[i].visible = i < options.size()
        if not buttons[i].visible:
            continue
        buttons[i].position.x = 356 + i * 174 if options.size() == 3 else 397 + i * 222
        buttons[i].size.x = 160 if options.size() == 3 else 207
        if options.size() == 1:
            buttons[i].position.x = 508
        buttons[i].text = options[i][0]
    show()
    get_tree().paused = true

func _select(index: int) -> void:
    if not visible or index >= actions.size():
        return
    hide()
    get_tree().paused = false
    mode = ""
    selected.emit(actions[index][1])

func _input(event: InputEvent) -> void:
    if visible and guide.visible:
        guide.handle(event)
        return
    if not visible:
        if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not get_tree().paused:
            get_viewport().set_input_as_handled()
            selected.emit("pause")
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
            _select(0)
        elif event.keycode == KEY_I and info.visible:
            guide.select(0)
        elif event.keycode == KEY_S and settings.visible:
            _settings()
        elif event.keycode == KEY_ESCAPE and mode == "pause":
            _select(0)
        elif event.keycode == KEY_2:
            _select(1)
        elif event.keycode == KEY_3 and actions.size() == 3:
            _select(2)
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch:
        get_viewport().set_input_as_handled()
        if event.pressed and _finger < 0:
            if info.visible and info.get_global_rect().has_point(event.position):
                _press = -3
                _finger = event.index
            if settings.visible and settings.get_global_rect().has_point(event.position):
                _press = -2
                _finger = event.index
            for i in actions.size():
                if buttons[i].get_global_rect().has_point(event.position):
                    _press = i
                    _finger = event.index
        elif not event.pressed and event.index == _finger:
            _finger = -1
            if not event.canceled and _press == -3 and info.get_global_rect().has_point(event.position):
                guide.select(0)
            elif not event.canceled and _press == -2 and settings.get_global_rect().has_point(event.position):
                _settings()
            elif not event.canceled and _press >= 0 and buttons[_press].get_global_rect().has_point(event.position):
                _select(_press)

func _exit_tree() -> void:
    if visible:
        get_tree().paused = false

func _art() -> void:
    var surface := Rect2(0, 0, 894, 458)
    card.draw_rect(surface.grow(8), Color("#0a2d2b"))
    card.draw_rect(surface, Color("#ffedc7"))
    card.draw_rect(surface.grow(-13), GOLD, false, 2.0)
    for y in [0, 458]:
        card.draw_rect(Rect2(-17, y-6, 928, 14), Color("#71361d"))
        card.draw_rect(Rect2(-17, y-4, 928, 3), GOLD)
        for x in [-25, 905]:
            card.draw_rect(Rect2(x, y-12, 14, 26), GOLD)
    if mode == "pause" and route_stop >= 0:
        _draw_route()
        return
    var sun := Vector2(200, 213)
    card.draw_circle(sun, 145, Color("#efab5c"))
    card.draw_arc(sun, 154, 0.2, 5.9, 100, Color("#ca652c"), 3.5, true)
    for i in 12:
        var a := Vector2(35, 340) + Vector2(0, i*3)
        var b := a + Vector2.from_angle(-1.54+i*0.115)*(170-i*5)
        var blade := (b-a).orthogonal()*0.055
        card.draw_colored_polygon(PackedVector2Array([a,a.lerp(b,0.5)+blade,b,a.lerp(b,0.5)-blade]), Color("#16564491"))
    for i in 6:
        var a := Vector2(351, 110)
        var b := a + Vector2.from_angle(2.65-i*0.23)*(96-i*4)
        var blade := (b-a).orthogonal()*0.07
        card.draw_colored_polygon(PackedVector2Array([a,a.lerp(b,0.5)+blade,b,a.lerp(b,0.5)-blade]), Color("#1c5b46b0"))
    if mode in ["letter", "farewell"]:
        _draw_letter()
    var shadow_y := 337 if mode == "won" else 398
    for i in 6:
        card.draw_line(Vector2(82+i*14,shadow_y+i*2), Vector2(335-i*10,shadow_y-4+i*2), Color("#58322240"), 5.0, true)
    for side in [-1, 1]:
        card.draw_line(Vector2(611+side*128,69),Vector2(611+side*203,69),GOLD,2)
    if mode == "won":
        for i in 3:
            var pos := Vector2(132+78*i, 405)
            var color := Color("#b03921") if i < medals else Color("#796f5c")
            card.draw_circle(pos, 33, INK)
            card.draw_circle(pos, 30, GOLD)
            card.draw_circle(pos, 26, color)
            if i < medals:
                var points := PackedVector2Array()
                for j in 10:
                    points.append(pos + Vector2.from_angle(-PI/2+j*PI/5)*(21 if j%2==0 else 11))
                card.draw_colored_polygon(points, CREAM)


func _draw_letter():
    var center := Vector2(205, 219)
    card.draw_set_transform(center, -0.14)
    card.draw_rect(Rect2(-113,-77,236,175),Color("#52231f5e"))
    card.draw_rect(Rect2(-118,-88,236,175),INK)
    card.draw_rect(Rect2(-112,-82,224,163),Color("#fff2d0"))
    for y in [-53,-26,1]:
        card.draw_line(Vector2(-91,y),Vector2(86,y),Color("#d4af76"),2)
    card.draw_colored_polygon(PackedVector2Array([Vector2(-112,-42),Vector2(0,23),Vector2(112,-42),
        Vector2(112,81),Vector2(-112,81)]),Color("#d69151"))
    card.draw_colored_polygon(PackedVector2Array([Vector2(-112,81),Vector2(0,7),Vector2(112,81)]),Color("#f5bb6f"))
    card.draw_circle(Vector2(0,24),33,Color("#8b2415"))
    card.draw_circle(Vector2(0,24),29,Color("#ba3821"))
    card.draw_arc(Vector2(0,24),25,0,TAU,40,GOLD,2,true)
    card.draw_string(preload("res://assets/fonts/MaShanZheng-Regular.ttf"),Vector2(-25,36),
        "信" if mode == "letter" else "武", HORIZONTAL_ALIGNMENT_CENTER,50,34,CREAM)
    if mode == "letter":
        for point in [Vector2(-66,-44),Vector2(-45,-52),Vector2(-31,-32), Vector2(92,43)]:
            card.draw_circle(point,11,Color("#273844ac"))
    card.draw_set_transform(Vector2.ZERO)

func _draw_route():
    const FONT = preload("res://assets/fonts/MaShanZheng-Regular.ttf")
    var trail := PackedVector2Array([Vector2(89,344),Vector2(187,349),Vector2(286,327),
        Vector2(240,235),Vector2(114,224),Vector2(164,139),Vector2(284,129)])
    var places := ["竹径","竹桥","登高","山楼","花廊","木偶","问武"]
    card.draw_circle(Vector2(199,230),144,Color("#ecd59b"))
    card.draw_arc(Vector2(199,230),149,0,TAU,96,Color("#b57838"),2,true)
    for i in range(1,trail.size()):
        var color := INK if i <= route_stop else Color("#aa8d64")
        card.draw_dashed_line(trail[i-1],trail[i],color,4,9)
    for i in trail.size():
        var at := trail[i]
        if i == route_stop:
            card.draw_circle(at,33,Color("#cb6725"))
            card.draw_circle(at,30,CREAM)
        card.draw_circle(at,26, INK if i < route_stop else Color("#a3371a") if i == route_stop else Color("#685542"))
        card.draw_string(FONT,at+Vector2(-26,8),places[i],HORIZONTAL_ALIGNMENT_CENTER,52,21,CREAM)
        if i in [2,3,4]:
            var found := (pages & (1 << (i-2))) != 0
            var tag := at + Vector2(24,-31)
            card.draw_rect(Rect2(tag-Vector2(12,14),Vector2(24,28)),INK)
            card.draw_rect(Rect2(tag-Vector2(10,12),Vector2(20,24)),GOLD if found else CREAM)
            card.draw_string(FONT,tag+Vector2(-11,7),"笺" if found else "?",HORIZONTAL_ALIGNMENT_CENTER,22,18,INK)
    card.draw_string(FONT,Vector2(42,422),"朱圈标位置    问号藏画笺",HORIZONTAL_ALIGNMENT_CENTER,305,22,INK)
