extends Node2D

const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const INK := Color("#142f31")
const GOLD := Color("#ffe295")
const RED := Color("#aa3622")
var level

func _process(_delta: float):
    queue_redraw()

func _draw():
    var t: float = level.clock
    for i in 3:
        if level.saved[i]:
            continue
        var x: float = level.SEALS[i]
        var seal := Vector2(x, 447+sin(t*3+i)*8)
        draw_circle(seal, 49, Color("#ffd04445"))
        draw_circle(seal, 38, INK)
        draw_circle(seal, 35, GOLD)
        draw_circle(seal, 30, RED)
        draw_string(FONT,seal+Vector2(-28,15),"风竹月"[i],HORIZONTAL_ALIGNMENT_CENTER,56,42,GOLD)
        for j in 4:
            var pos := seal+Vector2.from_angle(t*1.8+j*PI/2)*(48+sin(t*4+j)*4)
            draw_line(pos-Vector2(5,0),pos+Vector2(5,0),GOLD,3)
            draw_line(pos-Vector2(0,6),pos+Vector2(0,6),GOLD,3)
        var wheel := Vector2(level.wheel_x(i),630)
        draw_set_transform(wheel, 0)
        draw_circle(Vector2.ZERO,33,INK)
        draw_circle(Vector2.ZERO,29,Color("#ab5225"))
        draw_circle(Vector2.ZERO,24,Color("#f2b955"))
        draw_circle(Vector2.ZERO,20,RED)
        for j in 6:
            var ray := Vector2.from_angle(wheel.x/31.0+j*TAU/6)
            draw_line(ray*7,ray*19,GOLD,4,true)
        draw_circle(Vector2.ZERO,9,INK)
        draw_set_transform(Vector2.ZERO)
    var boss: float = level.BOSS_X
    if level.guardian.warning > 0 and level.guardian.hp > 0:
        var c := Color(1,0.2,0.05,0.2+level.guardian.warning*0.5)
        draw_rect(Rect2(boss-710,641,640,21),c)
        for i in 12:
            var x := boss-110-i*52
            draw_polyline(PackedVector2Array([Vector2(x,642),Vector2(x-12,651),Vector2(x,660)]),GOLD,4,true)
    if level.pulse > 0:
        var point := Vector2(level.pulse,650)
        for i in 4:
            draw_arc(point+Vector2(i*15,0),50-i*6,PI,TAU,26,RED,12,true)
            draw_arc(point+Vector2(i*15,0),50-i*6,PI,TAU,26,GOLD,5,true)
    var goal: float = level.FINISH
    for s in [-1,1]:
        var foot := Vector2(goal+s*106,660)
        draw_line(foot,foot-Vector2(0,244),INK,28)
        draw_line(foot,foot-Vector2(0,244),RED,20)
        draw_rect(Rect2(foot-Vector2(24,22),Vector2(48,24)),INK)
        for y in [42,200,231]:
            draw_line(foot-Vector2(14,y),foot+Vector2(14,-y),GOLD,6)
    draw_rect(Rect2(goal-140,428,280,18),INK)
    draw_rect(Rect2(goal-158,391,316,26),RED)
    draw_rect(Rect2(goal-178,386,356,14),INK)
    draw_rect(Rect2(goal-70,391,140,53),INK)
    draw_string(FONT,Vector2(goal-68,429),"竹影关",HORIZONTAL_ALIGNMENT_CENTER,136,34,GOLD)
    if level.guardian.hp == 0:
        for i in 22:
            var point := Vector2(goal+sin(i*2.5)*83,660-fposmod(i*34+t*70,210))
            draw_circle(point,3+sin(t*4+i),GOLD)
