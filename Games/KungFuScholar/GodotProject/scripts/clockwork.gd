extends StaticBody2D

signal warning
signal release
signal struck(damage: int)
signal blocked

enum Phase { IDLE, AIM, ATTACK, OPEN, DOWN }
const INK := Color("#172f32")
const RED := Color("#b23922")
const GOLD := Color("#ffd576")
const JADE := Color("#22736b")
const WHITE := Color("#fff1ca")
const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const WINDUP := 1.25
var high := false
var phase := Phase.IDLE
var left := 0.0
var hp := 20
var clock := 0.0
var flash := 0.0
var body := CollisionShape2D.new()

func _ready():
    collision_layer = 2
    collision_mask = 0
    body.shape = RectangleShape2D.new()
    body.shape.size = Vector2(88,122)
    body.position.y = -61
    add_child(body)

func retire():
    hp = 0
    phase = Phase.DOWN
    body.set_deferred("disabled",true)
    hide()

func reset():
    hp = 20
    phase = Phase.IDLE
    left = 0
    flash = 0
    body.set_deferred("disabled",false)
    show()
    queue_redraw()

func tick(delta: float, feet: Vector2):
    clock += delta
    flash = maxf(0,flash-delta)
    left = maxf(0,left-delta)
    queue_redraw()
    if left > 0:
        return
    match phase:
        Phase.IDLE:
            if absf(feet.x-position.x) < 370:
                phase = Phase.AIM
                left = WINDUP
                warning.emit()
        Phase.AIM:
            phase = Phase.ATTACK
            left = 0.24
            release.emit()
        Phase.ATTACK:
            phase = Phase.OPEN
            left = 2.1
        Phase.OPEN:
            phase = Phase.IDLE

func reaches(feet: Vector2) -> bool:
    return absf(feet.x-position.x) < 316 and (feet.y < 612 if high else feet.y > 600)

func take_hit(amount: int, _facing: int, _powered: bool) -> bool:
    if phase != Phase.OPEN:
        blocked.emit()
        return false
    var dealt := mini(hp,amount)
    hp -= dealt
    flash = 0.16
    if hp == 0:
        retire()
    struck.emit(dealt)
    return true

func hint() -> String:
    if phase == Phase.OPEN:
        return "收招了！靠近连打两拳"
    if high:
        return "高招  站在地上等风过去" if phase != Phase.IDLE else "向右靠近纸鹤，留意头顶"
    return "现在跳！避开低扫" if phase == Phase.AIM and left <= 0.42 else "铜獾贴地扫尾，看准时机起跳"

func _line(a: Vector2,b: Vector2,w: float,color: Color):
    draw_line(a,b,INK,w+5,true)
    draw_line(a,b,color,w,true)

func _disk(at: Vector2, radius: float, color: Color):
    draw_circle(at,radius+3,INK,true,-1,true)
    draw_circle(at,radius,color,true,-1,true)

func _fold(points: Array, color: Color):
    var outline := PackedVector2Array(points)
    draw_colored_polygon(outline,color)
    outline.append(outline[0])
    draw_polyline(outline,INK,4,true)

func _crane(open: bool):
    var wing := 27*sin(clock*5) if not open else 40.0
    var neck := Vector2(-8, -137 if not open else -71)
    for x in [-18,20]:
        _line(Vector2(x,-52),Vector2(x,0),6,GOLD)
    _fold([Vector2(-42,-62),Vector2(63,-88),Vector2(17,-24)],WHITE)
    _fold([Vector2(-19,-63),Vector2(61,-157+wing),Vector2(42,-59)], JADE)
    _fold([Vector2(-19,-63),Vector2(61,-157+wing),Vector2(5,-62)],WHITE)
    _line(Vector2(2,-52),neck,14,WHITE)
    _fold([Vector2(5,-61),Vector2(67,-131+wing),Vector2(39,-57)], WHITE)
    _fold([neck+Vector2(-6,-9),neck+Vector2(-45,13),neck+Vector2(-3,9)],GOLD)
    _disk(neck,20,WHITE)
    draw_circle(neck+Vector2(1,-16),9,RED)
    draw_circle(neck+Vector2(-7,0),5,INK)
    _disk(Vector2(1,-54),12,GOLD)

func _badger(open: bool):
    var end := Vector2(-58,-16) if phase == Phase.ATTACK else Vector2(82,-84+sin(5*clock)*12)
    _line(Vector2(32,-27),end,25,RED)
    _disk(end,19,GOLD)
    for side in [-1,1]:
        _disk(Vector2(side*33,-14),16,INK)
    _disk(Vector2(9,-48),43,Color("#c77635"))
    for i in 3:
        draw_arc(Vector2(8,-45),39-i*8,-1.15,0.75,16,GOLD,4,true)
    var head := Vector2(-10,-54 if open else -90)
    for side in [-1,1]:
        _disk(head+Vector2(side*27,-28),12,RED)
    _disk(head,34,WHITE)
    for side in [-1,1]:
        _line(head+Vector2(side*24,-18),head+Vector2(side*13,6),12,INK)
        draw_circle(head+Vector2(side*17,-3),4,GOLD)
    _disk(head+Vector2(0,13),6,INK)

func _draw():
    var open := phase == Phase.OPEN
    var active := phase in [Phase.AIM,Phase.ATTACK]
    draw_set_transform(Vector2.ZERO,0,Vector2(1,0.19))
    draw_circle(Vector2.ZERO,78,Color("#172f3277"))
    draw_set_transform(Vector2.ZERO)
    if active:
        var y := -181 if high else -14
        var progress := 1-left/WINDUP if phase == Phase.AIM else 1.0
        draw_rect(Rect2(-316,y-12,284,24),Color("#502521ca"))
        draw_rect(Rect2(-32-284*progress,y-12,284*progress,24),RED)
        for i in 7:
            var tip := Vector2(-294+39*i,y+(6 if high else -6))
            var dy := -12 if high else 12
            draw_polyline(PackedVector2Array([tip+Vector2(-8,dy),tip,tip+Vector2(8,dy)]),GOLD,4,true)
        if phase == Phase.ATTACK:
            for i in 3:
                _line(Vector2(-300,y-12+i*12),Vector2(-39,y-12+i*12),5,WHITE)
    draw_set_transform(Vector2(flash*96,0),flash)
    if high:
        _crane(open)
    else:
        _badger(open)
    draw_set_transform(Vector2.ZERO)
    var nameplate := "纸鹤" if high else "铜獾"
    if active:
        nameplate += "  贴地" if high else "  起跳"
    if open:
        nameplate += "  出拳"
    draw_rect(Rect2(-72,-262,154,52), RED if active else INK)
    draw_rect(Rect2(-72,-262,154,52),GOLD,false,2)
    draw_string(FONT,Vector2(-70,-232),nameplate,HORIZONTAL_ALIGNMENT_CENTER,150,24,WHITE)
    draw_rect(Rect2(-60,-223,130.0*hp/20,6),GOLD)
