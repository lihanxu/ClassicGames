extends StaticBody2D

# A low, safe first obstacle. The leaf traces a real takeoff and landing.
const INK := Color("#302725")
const GOLD := Color("#ffdf80")
var time := 0.0

func _ready():
    var collider := CollisionShape2D.new()
    collider.shape = RectangleShape2D.new()
    collider.shape.size = Vector2(90, 48)
    collider.position.y = -24
    add_child(collider)

func _process(delta: float):
    time += delta
    queue_redraw()

func _draw():
    var bark := PackedVector2Array([Vector2(-80, 0), Vector2(-52,-21), Vector2(-39,-47),
        Vector2(-9,-53), Vector2(18,-38), Vector2(38,-45), Vector2(52,-16), Vector2(81,0)])
    draw_colored_polygon(bark, Color("#90532b"))
    draw_polyline(bark, INK, 7, true)
    draw_polyline(bark.slice(1,7), Color("#a6c052"), 4, true)
    for i in range(-2, 3):
        var a := Vector2(14*i, -28 + abs(i)*3)
        draw_line(a, Vector2(23*i, -2), Color("#5b3923"), 5, true)
    var u := clampf(fmod(time, 2.1) / 1.35, 0.0, 1.0)
    var c := Vector2(lerpf(-166,151,u), -62 - 445*u*(1-u))
    for i in 8:
        var v := u - i * 0.038
        if v > 0:
            draw_circle(Vector2(lerpf(-166,151,v), -62 - 445*v*(1-v)), 4 - i*0.4, GOLD)
    draw_set_transform(c, -0.8 + 1.35*u)
    var blade := PackedVector2Array([Vector2(-28,0), Vector2(-16,-11), Vector2(4,-12),
        Vector2(33,-5),Vector2(7,9),Vector2(-12,10),Vector2(-28,0)])
    draw_colored_polygon(blade, Color("#fff38a"))
    draw_polyline(blade, Color("#245638"), 4, true)
    draw_line(Vector2(-36,5), Vector2(17,-4), Color("#427433"), 3, true)
