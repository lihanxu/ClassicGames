extends Node2D

const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const INK := Color("#142f31")
const GOLD := Color("#ffe295")
const RED := Color("#aa3622")
var bridge_age := 1.0
var level
var bursts: Array[Dictionary] = []

func burst(where: Vector2, color: Color):
    bursts.append({"origin": where, "color": color, "age": 0.0})

func _process(delta: float):
    bridge_age = minf(1.0, bridge_age + delta)
    for b in bursts:
        b.age += delta
    while bursts and bursts.front().age > 0.46:
        bursts.pop_front()
    queue_redraw()

func _sparkles():
    for b in bursts:
        var progress: float = b.age / 0.46
        var color: Color = b.color
        color.a = 1-progress
        for i in 16:
            var ray := Vector2.from_angle(TAU*i/16+0.3)
            var tip: Vector2 = b.origin+ray*(20+progress*(70+i%4*20))+Vector2(0,95*progress*progress)
            draw_line(tip-ray*14,tip,INK.lerp(color,0.7)*Color(1,1,1,color.a),6,true)
            draw_line(tip-ray*12,tip,color,4,true)

func _barrier(x: float, text: String):
    for y in [530,615]:
        draw_line(Vector2(x-12,y),Vector2(x+12,y+13),INK,8)
    draw_line(Vector2(x,490),Vector2(x,662),INK,12)
    draw_line(Vector2(x,486),Vector2(x,660),Color("#83532e"),7)
    draw_rect(Rect2(x-77,485,154,51), INK)
    draw_rect(Rect2(x-74,488,148,45), GOLD, false, 2)
    draw_string(FONT,Vector2(x-70,519),text,HORIZONTAL_ALIGNMENT_CENTER,140,23,GOLD)

func _takeoff(x: float, side: float, t: float):
    # Paint on the stone lip below the player's soles, visible through takeoff.
    var near: bool = absf(x - level.player.position.x) <= level.MARK_HALF
    draw_set_transform(Vector2(x, 683), 0, Vector2(side, 1))
    var tile := PackedVector2Array([Vector2(-48,0),Vector2(-34,-22),Vector2(34,-22),
        Vector2(48,0),Vector2(34,22),Vector2(-34,22),Vector2(-48,0)])
    draw_colored_polygon(tile, Color("#a63b1c") if near else Color("#133e38"))
    draw_polyline(tile, INK, 6, true)
    draw_polyline(tile, GOLD, 2.5, true)
    var tint := Color("#fff3b0") if near else GOLD
    for foot in [-1, 1]:
        var at := Vector2(foot * 11, -foot * 3)
        draw_set_transform(Vector2(x + at.x * side, 683 + at.y), side * 0.49)
        draw_circle(Vector2(0, -6), 7, tint, true, -1, true)
        draw_rect(Rect2(-5, -5, 10, 8), tint)
        draw_circle(Vector2(0, 9), 5, tint, true, -1, true)
    draw_set_transform(Vector2(x, 683), 0, Vector2(side, 1))
    var tip := 33.0 + sin(t * 5) * 2
    draw_polyline(PackedVector2Array([Vector2(tip-6, -6), Vector2(tip, 0), Vector2(tip-6, 6)]), tint, 3, true)
    draw_set_transform(Vector2.ZERO)

func _bridge(start: float, end: float):
    # Unroll the planks in the player's direction without locking movement.
    var count := ceili((end - start) / 56)
    var width := (end - start) / count
    var left := maxf(0, floorf((level.player.position.x - 1480 - start) / width))
    var right := mini(count, ceili((level.player.position.x + 1480 - start) / width))
    for i in range(int(left), right):
        var u := clampf((bridge_age - 0.5*i/count) * 4.0, 0, 1)
        if u == 0:
            continue
        var x := start + i * width
        var y := 659.0 - 108 * (1 - smoothstep(0, 1, u))
        var wood := Color("#b8743c") if i % 2 == 0 else Color("#cc9052")
        draw_rect(Rect2(x,y,width+1,55), Color("#452719"))
        draw_rect(Rect2(x+1,y+3,width-2,36), wood)
        draw_line(Vector2(x+3,y+6), Vector2(x+width-3,y+6), Color("#ffce81"), 3)
        draw_line(Vector2(x+5,y+28), Vector2(x+width-7,y+25), Color("#805026"), 2)
        draw_rect(Rect2(x,y+43,width+1,6), Color("#9c5226"))
        if i % 4 == 0:
            for offset in [9, 15, 21]:
                draw_line(Vector2(x+offset,y),Vector2(x+offset-3,y+52),INK,6)
                draw_line(Vector2(x+offset,y),Vector2(x+offset-3,y+52),GOLD,3)

func _draw():
    var t: float = level.clock
    var trial = level.trial
    if level.step == level.Step.PATH:
        _takeoff(level.root_step.position.x - 166, 1.0, t)
    if level.step >= level.Step.TRAIL and not trial.letter.is_empty():
        _bridge(trial.trail_start - 60, trial.trail_limit() + 52)
    if level.step == level.Step.POST:
        _barrier(trial.post_limit() + 60, "破桩通行")
    if level.step == level.Step.TRAIL:
        _barrier(trial.trail_limit() + 60, "集齐字印")
        var next: int = level.saved.find(false)
        if next >= 0:
            var side := 1.0 if level.player.position.x <= trial.seals[next] else -1.0
            _takeoff(trial.seals[next] - side * level.JUMP_MARK, side, t)
    if level.step == level.Step.LOOKOUT:
        _barrier(trial.lookout_x + 320, "登台读诗")
        _takeoff(trial.lookout_x - level.CLIMB_MARK, 1.0, t)
    if level.step == level.Step.VERSE:
        _barrier(trial.verse_x+966,"点亮四灯")
    for i in trial.seals.size():
        if level.saved[i]:
            continue
        var x: float = trial.seals[i]
        var seal := Vector2(x, 447+sin(t*3+i)*8)
        draw_circle(seal, 49, Color("#ffd04445"))
        draw_circle(seal, 38, INK)
        draw_circle(seal, 35, GOLD)
        draw_circle(seal, 30, RED)
        draw_string(FONT,seal+Vector2(-28,15),trial.seal_text[i],HORIZONTAL_ALIGNMENT_CENTER,56,42,GOLD)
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
    var boss: float = trial.boss_x
    if trial.high_guard and absf(boss-level.player.position.x)<1500:
        _arena(boss, t)
    if level.guardian.warning > 0 and level.guardian.hp > 0:
        var y := 466 if level.guardian.high_next else 636
        var c := Color(1,0.2,0.05,0.45+level.guardian.warning*0.5)
        draw_rect(Rect2(boss-710,y,640,29),Color("#761b19bf"))
        draw_rect(Rect2(boss-70-640*level.guardian.warning,y+1,640*level.guardian.warning,26),c)
        for i in 12:
            var x := boss-80-i*52-fposmod(t*150,52)
            var offset := 20 if level.guardian.high_next else 4
            draw_polyline(PackedVector2Array([Vector2(x,y+24-offset),Vector2(x-12,y+offset),Vector2(x-24,y+24-offset)]),GOLD,4,true)
    if level.pulse > 0:
        var point := Vector2(level.pulse,498 if level.high_pulse else 650)
        for i in 4:
            draw_arc(point+Vector2(i*15,0),50-i*6,PI,TAU,26,RED,12,true)
            draw_arc(point+Vector2(i*15,0),50-i*6,PI,TAU,26,GOLD,5,true)
    var goal: float = trial.finish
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
    for side in [-1,1]:
        var roof := PackedVector2Array([Vector2(goal,385),Vector2(goal+120*side,380),
            Vector2(goal+170*side,367),Vector2(goal+204*side,346),
            Vector2(goal+178*side,393),Vector2(goal,398)])
        draw_colored_polygon(roof,Color("#235753"))
        draw_polyline(roof,INK,5,true)
        draw_line(Vector2(goal+146*side,398),Vector2(goal+146*side,525),RED,4)
        var lamp := Vector2(goal+146*side,460+sin(t*3)*3)
        draw_circle(lamp,28,INK)
        draw_circle(lamp,25,RED)
        draw_circle(lamp,18,Color("#f88c36"))
        draw_circle(lamp,12,GOLD)
        for offset in [-1,1]:
            draw_rect(Rect2(lamp.x-14,lamp.y+offset*25-4,28,8),INK)
    draw_rect(Rect2(goal-70,391,140,53),INK)
    draw_string(FONT,Vector2(goal-68,429),trial.gate_name,HORIZONTAL_ALIGNMENT_CENTER,136,34,GOLD)
    if level.guardian.hp == 0:
        _gate_bell(Vector2(goal, 444), t)
        for i in 22:
            var point := Vector2(goal+sin(i*2.5)*83,660-fposmod(i*34+t*70,210))
            draw_circle(point,3+sin(t*4+i),GOLD)
    _sparkles()


func _gate_bell(pivot: Vector2, t: float):
    var swing := sin(t * 4.0) * 0.23
    draw_set_transform(pivot, swing)
    draw_line(Vector2.ZERO, Vector2(0, 15), RED, 5)
    draw_line(Vector2(0, 35), Vector2(0, 72), INK, 3)
    draw_circle(Vector2(0, 44), 6, GOLD)
    draw_rect(Rect2(-6, 59, 12, 28), RED)
    draw_rect(Rect2(-6, 59, 12, 28), GOLD, false, 2)
    draw_circle(Vector2(0, 29), 17, INK)
    draw_circle(Vector2(0, 29), 14, Color("#de9633"))
    draw_rect(Rect2(-19, 32, 38, 9), INK)
    draw_rect(Rect2(-16, 34, 32, 4), GOLD)
    for side in [-1, 1]:
        var a := PI if side < 0 else 0.0
        draw_arc(Vector2(0, 28), 24 + 9 * absf(sin(t * 4)), a - 0.5, a + 0.5, 12, GOLD, 3, true)
    draw_set_transform(Vector2.ZERO)

func _arena(boss: float, t: float):
    # Place the two banners outside the mentor's attack silhouette.
    var floor_left := boss-754
    draw_rect(Rect2(floor_left,660,943,51),Color("#4a3028"))
    for i in 17:
        var x := floor_left+55*i
        draw_rect(Rect2(x+2,663,53,37),Color("#a7572e") if i%2 else Color("#914522"))
        draw_line(Vector2(x+8,682),Vector2(x+49,687),Color("#d5864e"),3)
    for y in [661,701]:
        draw_line(Vector2(floor_left,y),Vector2(boss+182,y),GOLD,3)
    for side in [-1,1]:
        var at := Vector2(boss + (188 if side == 1 else -770),656)
        draw_line(at,at-Vector2(0,321),INK,14)
        draw_line(at,at-Vector2(0,327),GOLD,5)
        draw_circle(at-Vector2(0,336),10,INK)
        draw_circle(at-Vector2(0,336),6,GOLD)
        draw_set_transform(at-Vector2(0,300),0.04*sin(t*3+side))
        draw_rect(Rect2(-42,0,84,168), INK)
        draw_rect(Rect2(-39,3,78,162),RED if level.guardian.second_form else Color("#176c62"))
        draw_rect(Rect2(-33,8,66,152), GOLD,false,2)
        var words := "听风" if side < 0 else "问武"
        for i in 2:
            draw_string(FONT,Vector2(-34,70+57*i),words[i],HORIZONTAL_ALIGNMENT_CENTER,68,43,GOLD)
        draw_set_transform(Vector2.ZERO)
