extends StaticBody2D
signal struck(amount: int)
signal blocked

var teaching := false
var max_hp := 90
var hp := max_hp
var shield := true
var warning := 0.0
var second_form := false
var parrying := false
var high_next := false
var changing_style := false
var flash := 0.0
var clock := 0.0
var body := CollisionShape2D.new()

func _ready():
    collision_layer = 2
    collision_mask = 0
    body.shape = RectangleShape2D.new()
    body.shape.size = Vector2(90, 140)
    body.position.y = -70
    add_child(body)

func reset():
    modulate.a = 1
    shield = true
    hp = max_hp
    second_form = false
    parrying = false
    high_next = false
    warning = 0
    flash = 0
    body.set_deferred("disabled", false)
    show()

func take_hit(amount: int, _facing: int, powered: bool) -> bool:
    if hp <= 0:
        return false
    if parrying or (shield and not powered):
        blocked.emit()
        return false
    if changing_style and shield:
        parrying = true
    shield = false
    flash = 0.23
    var dealt := mini(hp, amount)
    if changing_style and not second_form:
        var threshold := floori(max_hp / 2.0)
        dealt = mini(dealt, hp-threshold)
        if hp-dealt == threshold:
            second_form = true
            high_next = true
            parrying = true
            warning = 0
    elif changing_style and second_form and not high_next:
        # Closing the second stance requires reading the low follow-up as well.
        var last_stand := floori(max_hp / 2.0) - 20
        if hp > last_stand and hp - dealt <= last_stand:
            dealt = hp - last_stand
            parrying = true
    hp -= dealt
    if hp == 0:
        body.set_deferred("disabled", true)
    struck.emit(dealt)
    return true

func _process(delta: float):
    clock += delta
    flash = maxf(0, flash - delta)
    if hp == 0:
        modulate.a = flash / 0.23
        if flash <= 0:
            hide()
    queue_redraw()

func _draw():
    var ink := Color("#202532")
    var cream := Color("#fff1c9")
    var jade := Color("#27846c")
    var gold := Color("#ffcf61")
    var red := Color("#b62e22")
    draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.2))
    draw_circle(Vector2.ZERO,78,Color("#24152970"))
    var bob := 3*sin(clock*4.5) + 13*warning
    draw_set_transform(Vector2(flash*70,0), flash*0.55)
    for side in [-1,1]:
        draw_circle(Vector2(side*32,-20),21,ink)
    draw_circle(Vector2(0,-69+bob),60,ink)
    draw_circle(Vector2(0,-68+bob),54,jade)
    draw_arc(Vector2(0,-69+bob),49,0.12,2.95,32,Color("#12504c"),10,true)
    var collar := PackedVector2Array([Vector2(-38,-96+bob),Vector2(-7,-55+bob),Vector2(37,-96+bob)])
    draw_polyline(collar,ink,14,true)
    draw_polyline(collar,gold,7,true)
    draw_line(Vector2(-46,-42+bob),Vector2(46,-42+bob),ink,19)
    draw_line(Vector2(-46,-42+bob),Vector2(46,-42+bob),red,12)
    draw_circle(Vector2(-10,-42+bob),10,gold)
    draw_circle(Vector2(-10,-42+bob),5,red)
    var tie := Vector2(45,-38+bob)
    draw_colored_polygon(PackedVector2Array([tie,tie+Vector2(40,-4+sin(clock*5)*6),
        tie+Vector2(28,6),tie+Vector2(42,14),tie+Vector2(2,12)]),red)
    draw_set_transform(Vector2(flash*70-6,-142+bob),flash*0.65)
    for side in [-1,1]:
        draw_circle(Vector2(48*side,-39),24,ink)
        draw_circle(Vector2(48*side,-39),13,Color("#58424a"))
        draw_arc(Vector2(48*side,-39),17,3.6,5.7,16,Color("#746077"),4,true)
    draw_circle(Vector2.ZERO,66,ink)
    draw_circle(Vector2.ZERO,61,cream if flash < 0.13 else Color.WHITE)
    draw_arc(Vector2(0,-2),57,0.4,2.68,32,Color("#eec590"),7,true)
    draw_circle(Vector2(-8,22),19,Color("#fffbdf"))
    for side in [-1,1]:
        var eye := Vector2(22*side-7,2)
        draw_circle(eye,18,ink)
        draw_circle(eye+Vector2(-4,0),10,cream)
        draw_circle(eye+Vector2(-7,1),8,ink)
        draw_circle(eye+Vector2(-9,-2),3,Color.WHITE)
        draw_line(eye+Vector2(side*9,22),eye+Vector2(side*19,20),Color("#e79d79"),5,true)
        draw_line(eye+Vector2(side*20,-23),eye+Vector2(-side*11,-12),ink,7,true)
    draw_circle(Vector2(-7,19),8,ink)
    draw_arc(Vector2(-7,21),14,0.42,2.64,18,ink,3,true)
    draw_arc(Vector2(0,-120),87,0.89,2.25,30,red,16,true)
    draw_arc(Vector2(0,-120),82,0.89,2.25,30,gold,3,true)
    draw_circle(Vector2(-6,-26),10,gold)
    for side in [-1,1]:
        var paw := Vector2(side*54-9,68-warning*39+side*6)
        draw_circle(paw,25,ink)
        draw_circle(paw,18,Color("#39334a"))
        draw_arc(paw,20,0.3,2.8,20,gold,6,true)
        draw_arc(paw,13,3.4,5.8,16,Color("#675566"),4,true)
        for i in 3:
            draw_line(paw+Vector2(-9+i*8,-7),paw+Vector2(-11+i*8,1),ink,3,true)
    draw_set_transform(Vector2.ZERO)
    if teaching:
        return
    if shield or parrying:
        draw_circle(Vector2(0,-106),123,Color("#9bfff533"))
        draw_arc(Vector2(0,-106),123,0,TAU,80,Color("#2d7658"),8,true)
        draw_arc(Vector2(0,-106),122,0,TAU,80,Color("#c5ffdb"),4,true)
        for i in 6:
            draw_circle(Vector2(0,-106)+Vector2.from_angle(clock+i*TAU/6)*122,6,gold)
    draw_rect(Rect2(-105,-279,210,48),Color("#11352f"))
    var font := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
    var title := "灵盾    熊猫师父" if shield else "一式    地波" if changing_style else "熊猫师父"
    if second_form:
        title = "二式    高掌" if high_next else "二式    地波"
    if not shield and not parrying and warning == 0:
        title = "破绽    出拳"
    draw_string(font,Vector2(-100,-251),title,HORIZONTAL_ALIGNMENT_CENTER,200,24,cream)
    draw_rect(Rect2(-94,-243,188,6),ink)
    draw_rect(Rect2(-94,-243,188.0*hp/max_hp,6),gold)
    if flash > 0:
        draw_arc(Vector2(-48,-68),70*(1-flash/0.23),0,TAU,30,gold,6,true)
