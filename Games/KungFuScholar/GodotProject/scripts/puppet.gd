extends StaticBody2D

signal windup
signal sweep
signal struck(damage: int)
signal blocked

enum Phase { WAIT, RAISE, SWEEP, OPEN, DOWN }
const REACH := 195.0
const TELEGRAPH := 1.20
const RECOVERY := 2.50
const MAX_HP := 30
const INK := Color("#382221")
const WOOD := Color("#bd5927")
const BRASS := Color("#ffc258")
const JADE := Color("#19675b")
const RED := Color("#ca3924")
const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")

var phase := Phase.WAIT
var left := 0.0
var hp := MAX_HP
var impact := 0.0
var clock := 0.0
var label_offset := 0.0
var body: CollisionShape2D

func _ready():
    collision_layer = 2
    collision_mask = 0
    body = CollisionShape2D.new()
    body.shape = RectangleShape2D.new()
    body.shape.size = Vector2(84, 165)
    body.position.y = -82.5
    add_child(body)

func reset():
    hp = MAX_HP
    phase = Phase.WAIT
    left = 0
    impact = 0
    body.set_deferred("disabled", false)
    show()
    queue_redraw()

func tick(delta: float, feet: Vector2) -> void:
    clock += delta
    label_offset = 112 if feet.y < 580 and absf(position.x - feet.x) < 190 else 0
    impact = maxf(0, impact - delta)
    left = maxf(0, left - delta)
    queue_redraw()
    if left > 0:
        return
    match phase:
        Phase.WAIT:
            if absf(feet.x - position.x) < 300:
                phase = Phase.RAISE
                left = TELEGRAPH
                windup.emit()
        Phase.RAISE:
            phase = Phase.SWEEP
            left = 0.20
            sweep.emit()
        Phase.SWEEP:
            phase = Phase.OPEN
            left = RECOVERY
        Phase.OPEN:
            phase = Phase.WAIT

func take_hit(amount: int, _facing: int, _powered: bool) -> bool:
    if phase == Phase.DOWN:
        return false
    if phase != Phase.OPEN:
        blocked.emit()
        return false
    var dealt := mini(amount, hp)
    hp -= dealt
    impact = 0.19
    if hp == 0:
        phase = Phase.DOWN
        body.set_deferred("disabled", true)
        hide()
    struck.emit(dealt)
    return true

func _bar(a: Vector2, b: Vector2, width: float, color: Color):
    draw_line(a, b, INK, width + 7, true)
    draw_line(a, b, color, width, true)
    draw_line(a + Vector2(0, -3), b + Vector2(0, -3), BRASS, 3, true)

func _joint(at: Vector2, r: float, color: Color):
    draw_circle(at, r + 3, INK, true, -1, true)
    draw_circle(at, r, color, true, -1, true)
    draw_circle(at, r * 0.53, BRASS, false, 2, true)
    draw_circle(at, r * 0.21, INK)

func _draw():
    var raising := phase == Phase.RAISE
    var open := phase == Phase.OPEN
    var progress := 1.0 - left / TELEGRAPH if raising else 0.0
    draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.18))
    draw_circle(Vector2.ZERO, 84, Color("#24152966"))
    draw_set_transform(Vector2.ZERO)
    if raising or phase == Phase.SWEEP:
        draw_rect(Rect2(-REACH, -20, REACH, 23), Color("#6a211adb"))
        draw_rect(Rect2(-REACH * progress, -20, REACH * progress, 23), RED)
        for i in 6:
            var x := -REACH + i * 31
            draw_line(Vector2(x, 0), Vector2(x + 13, -19), BRASS, 4, true)
    for side in [-1, 1]:
        _bar(Vector2(side * 15, -55), Vector2(side * 34, -11), 19, WOOD)
        _bar(Vector2(side * 15, -10), Vector2(side * 55, -10), 15, JADE)
    var lean := impact * 1.25 + (0.11 * progress if raising else -0.10 if open else 0.0)
    draw_set_transform(Vector2(0,-45), lean)
    _bar(Vector2(0,-63), Vector2.ZERO, 66, WOOD)
    _bar(Vector2(-39,-12),Vector2(39,-12),13,JADE)
    _joint(Vector2(0,-43), 20, RED if raising else JADE)
    var head := Vector2(-6,-95 + (9 if open else sin(clock * 4) * 2))
    _bar(head - Vector2(34,0),head + Vector2(34,0),53, WOOD)
    _bar(head - Vector2(35,0),head + Vector2(35,0),18, INK)
    for x in [-22, 4]:
        draw_circle(head + Vector2(x, 3), 6, Color("#ff5635") if raising else BRASS)
    var hat := head - Vector2(0,26)
    var roof := PackedVector2Array([hat + Vector2(-60,8),hat + Vector2(-2,-21),hat + Vector2(55,8)])
    draw_colored_polygon(roof, JADE)
    draw_polyline(roof, INK, 5, true)
    _bar(hat - Vector2(60,-8), hat + Vector2(55,8), 6, BRASS)
    _joint(hat - Vector2(2,21), 7, RED)
    var pivot := Vector2(-28,-35)
    var hand := Vector2(-55, -11)
    if raising:
        hand = Vector2(-67 + progress * 43, -70 - progress * 41)
    elif phase == Phase.SWEEP:
        hand = Vector2(-160, 11)
        draw_arc(pivot, 124, PI-0.35, PI+0.55, 24, BRASS, 6, true)
    elif open:
        hand = Vector2(65, 7)
    _bar(pivot, hand, 15, WOOD)
    _joint(pivot, 14, JADE)
    _joint(hand, 24, RED)
    draw_set_transform(Vector2.ZERO)
    draw_set_transform(Vector2(label_offset, 0))
    var caption := "破绽    出拳" if open else "横扫    起跳" if raising else "机关木偶"
    draw_rect(Rect2(-92,-257,184,52), RED if raising else JADE)
    draw_rect(Rect2(-92,-257,184,52), BRASS, false, 2)
    draw_string(FONT, Vector2(-87,-226), caption, HORIZONTAL_ALIGNMENT_CENTER, 174, 24, Color("#fff3cc"))
    draw_rect(Rect2(-79,-219,158,6), INK)
    draw_rect(Rect2(-79,-219,158.0*hp/MAX_HP,6), BRASS)
