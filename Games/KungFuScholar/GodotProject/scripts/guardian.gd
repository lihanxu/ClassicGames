extends StaticBody2D
signal struck(amount: int)
signal blocked

const MAX_HP := 90
var hp := MAX_HP
var shield := true
var warning := 0.0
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
    hp = MAX_HP
    warning = 0
    flash = 0
    body.set_deferred("disabled", false)
    show()

func take_hit(amount: int, _facing: int, powered: bool) -> bool:
    if hp <= 0:
        return false
    if shield and not powered:
        blocked.emit()
        return false
    shield = false
    flash = 0.23
    var dealt := mini(hp, amount)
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
    draw_line(Vector2(-46,-42+bob),Vector2(46,-42+bob),ink,19)
    draw_line(Vector2(-46,-42+bob),Vector2(46,-42+bob),red,12)
    draw_circle(Vector2(-10,-42+bob),10,gold)
    draw_set_transform(Vector2(flash*70-6,-142+bob),flash*0.65)
    for side in [-1,1]:
        draw_circle(Vector2(48*side,-39),24,ink)
        draw_circle(Vector2(48*side,-39),13,Color("#58424a"))
    draw_circle(Vector2.ZERO,66,ink)
    draw_circle(Vector2.ZERO,61,cream if flash < 0.13 else Color.WHITE)
    for side in [-1,1]:
        var eye := Vector2(22*side-7,2)
        draw_circle(eye,18,ink)
        draw_circle(eye+Vector2(-5,0),5,cream)
        draw_line(eye+Vector2(side*20,-23),eye+Vector2(-side*11,-12),ink,7,true)
    draw_circle(Vector2(-7,19),8,ink)
    draw_arc(Vector2(-7,21),14,0.42,2.64,18,ink,3,true)
    draw_arc(Vector2(0,-113),87,0.86,2.28,30,red,14,true)
    draw_circle(Vector2(-6,-26),10,gold)
    for side in [-1,1]:
        var paw := Vector2(side*54-9,68-warning*39+side*6)
        draw_circle(paw,25,ink)
        draw_circle(paw,18,Color("#39334a"))
        draw_arc(paw,20,0.3,2.8,20,gold,6,true)
    draw_set_transform(Vector2.ZERO)
    if shield:
        draw_circle(Vector2(0,-106),123,Color("#9bfff533"))
        draw_arc(Vector2(0,-106),123,0,TAU,80,Color("#2d7658"),8,true)
        draw_arc(Vector2(0,-106),122,0,TAU,80,Color("#c5ffdb"),4,true)
        for i in 6:
            draw_circle(Vector2(0,-106)+Vector2.from_angle(clock+i*TAU/6)*122,6,gold)
    draw_rect(Rect2(-105,-279,210,48),Color("#11352f"))
    var font := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
    draw_string(font,Vector2(-100,-251),"灵盾    熊猫师父" if shield else "熊猫师父",HORIZONTAL_ALIGNMENT_CENTER,200,24,cream)
    draw_rect(Rect2(-94,-243,188,6),ink)
    draw_rect(Rect2(-94,-243,188.0*hp/MAX_HP,6),gold)
    if flash > 0:
        draw_arc(Vector2(-48,-68),70*(1-flash/0.23),0,TAU,30,gold,6,true)
