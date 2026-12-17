extends Node2D

const LOWER := Vector2(-238, -96)
const UPPER := Vector2(0, -192)
const INK := Color("#253436")
const BRASS := Color("#f3ce83")
const RED := Color("#a9341f")
const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
var page_found := false
var read := false
var time := 0.0

func _ready() -> void:
    for center in [LOWER, UPPER]:
        var platform := StaticBody2D.new()
        platform.position = center + Vector2(0, 9)
        var shape := CollisionShape2D.new()
        shape.shape = RectangleShape2D.new()
        shape.shape.size = Vector2(198, 18)
        shape.one_way_collision = true
        platform.add_child(shape)
        add_child(platform)

func _process(delta: float) -> void:
    time += delta
    queue_redraw()

func _beam(a: Vector2, b: Vector2, width: float):
    draw_line(a, b, INK, width + 5)
    draw_line(a, b, Color("#9a492d"), width)
    draw_line(a + Vector2(-3,0), b + Vector2(-3,0), Color("#ca7643"), 3)

func _draw():
    for center in [LOWER, UPPER]:
        for side in [-1, 1]:
            var footing := Vector2(center.x + side*73, 0)
            _beam(footing, center + Vector2(side*73, 10), 14)
            _beam(center + Vector2(side*73, 57), center + Vector2(side*32, 14), 9)
            draw_rect(Rect2(footing - Vector2(18,13), Vector2(36,16)), INK)
            draw_rect(Rect2(footing - Vector2(18,13), Vector2(36,4)), BRASS)
        draw_rect(Rect2(center-Vector2(103,0),Vector2(206,23)), INK)
        draw_rect(Rect2(center-Vector2(101,0),Vector2(202,5)), BRASS)
        draw_rect(Rect2(center-Vector2(96,-8),Vector2(192,10)), RED)
        for i in 9:
            draw_circle(center+Vector2(i*22-88,13),3,BRASS)
    draw_rect(Rect2(-58,-154,116,44),INK)
    draw_rect(Rect2(-58,-154,116,44),BRASS,false,2)
    draw_string(FONT,Vector2(-56,-122),"观景台",HORIZONTAL_ALIGNMENT_CENTER,112,26,BRASS)
    if not read:
        var beacon := UPPER + Vector2(0,-67+5*sin(time*3))
        draw_circle(beacon,46,Color("#ffe8904a"))
        draw_circle(beacon,32,INK)
        draw_circle(beacon,31,BRASS,false,3,true)
        draw_string(FONT,beacon+Vector2(-27,13),"诗",HORIZONTAL_ALIGNMENT_CENTER,54,34,BRASS)
    if not page_found:
        var paper := Vector2(0,-47+4*sin(time*4))
        draw_set_transform(paper, -0.18)
        draw_rect(Rect2(-22,-29,44,58),INK)
        draw_rect(Rect2(-19,-26,38,52),Color("#fff0c4"))
        for i in 3:
            draw_line(Vector2(-13,i*8-16), Vector2(12,i*8-16),INK,3)
        draw_rect(Rect2(2,7,11,11),RED)
