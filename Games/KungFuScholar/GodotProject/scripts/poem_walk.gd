extends Node2D
# World-space scenery and collisions share the same platform centres.
const INK := Color("#133537")
const RED := Color("#9e3926")
const GOLD := Color("#ffd27d")
const TEAL := Color("#21786d")
const PAPER := Color("#fff0c8")
const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const WORDS := "山日河海"
const ORDER := [1, 0, 2, 3]
const STEP := 230.0
const RAIN := [-230.0, 0.0, 230.0]
const PERIOD := 2.8
const DROP := 1.48
const END := 1.86
var level
var platforms: Array[Vector2] = []
var lit := 0
var searching := 0.0
var last := -1
var leaves := 0
var rain_clock := 0.0
var raining := false

func _ready():
    var route = level.trial
    for i in range(-1, 4):
        _place(Vector2(route.verse_x + STEP * i, 468 if i % 2 != 0 else 564))
    for i in range(-2, 3):
        _place(Vector2(route.rain_x + STEP * i, 564 if abs(i) == 2 else 468))

func _place(top: Vector2):
    platforms.append(top)
    var base := StaticBody2D.new()
    base.position = top + Vector2(0, 10)
    var plate := CollisionShape2D.new()
    plate.shape = RectangleShape2D.new()
    plate.shape.size = Vector2(168, 20)
    plate.one_way_collision = true
    base.add_child(plate)
    add_child(base)

func target() -> float:
    return level.trial.verse_x + ORDER[lit] * STEP

func clue() -> String:
    var feet: Vector2 = level.player.position
    var start: float = level.trial.verse_x
    if feet.x < start - 410:
        return "前往山楼，按诗句次序踩亮四盏灯"
    var word := WORDS[ORDER[lit]]
    var text := "白日依山尽" if lit < 2 else "黄河入海流"
    if searching < 6:
        return "%s    按诗序踩灯    %d/4" % [text,lit]
    if feet.y > 610 and ORDER[lit] % 2:
        return text + "    借矮台跳上「" + word + "」"
    var direction := "向左" if target() < feet.x else "向右"
    return "%s    %s踩「%s」    %d/4" % [text, direction, word, lit]

func reset_rain():
    raining = false
    rain_clock = 0

func rain_phase(index: int) -> float:
    return fposmod(rain_clock - index * 0.64, PERIOD)

func tick(delta: float):
    var feet: Vector2 = level.player.position
    if level.step == level.Step.VERSE and feet.x >= level.trial.verse_x - 410:
        searching += delta
    var landed: bool = level.player.is_on_floor()
    var pad := -1
    if landed:
        for i in platforms.size():
            var gap := feet - platforms[i]
            if absf(gap.x) <= 117 and absf(gap.y) < 3:
                pad = i
                break
    if pad != last:
        last = pad
        if pad == 0 or pad == 7:
            _leaf(1 if pad == 0 else 2, platforms[pad])
        if level.step == level.Step.VERSE and pad >= 1 and pad <= 4:
            if pad - 1 == ORDER[lit]:
                lit += 1
                searching = 0
                level.path.burst(platforms[pad], GOLD)
                level.effects.play("seal")
                if lit == 4:
                    level.step = level.Step.CRANE
                    level._notify("山楼已开！纸鹤出招时站稳别跳", 1.3)
                else:
                    level.notice_left = 0
                level._checkpoint()
            elif ORDER.find(pad - 1) > lit and not (lit == 0 and pad == 1):
                searching = 6
                level._notify("未按诗序，已点亮的灯会保留", 0.9)
    var dx: float = feet.x - level.trial.rain_x
    if level.step == level.Step.BADGER and dx >= -600 and dx <= 570:
        if not raining:
            raining = true
            level.effects.play("warning")
        rain_clock += delta
        for i in RAIN.size():
            var phase := rain_phase(i)
            if phase >= DROP and phase < END and absf(dx - RAIN[i]) < 64 and feet.y > 600:
                level._damage()
                break
    else:
        reset_rain()
    queue_redraw()

func _leaf(bit: int, point: Vector2):
    if leaves & bit:
        return
    leaves |= bit
    var title := "鹿柴" if bit == 1 else "春晓"
    level.record.leaves = int(level.record.get("leaves", 0)) | bit
    if not level.record.poems.has(title):
        level.record.poems.append(title)
    level.path.burst(point, GOLD)
    level.effects.play("bell")
    level._checkpoint()
    level._notify("《鹿柴》  空山不见人，但闻人语响" if bit == 1 else "《春晓》  夜来风雨声，花落知多少", 2.6)

func _line(a: Vector2, b: Vector2, w: float, color: Color):
    draw_line(a, b, INK, w+5, true)
    draw_line(a, b, color, w, true)

func _sign(at: Vector2, text: String, width: int, color: Color):
    var panel := Rect2(at - Vector2(width / 2.0, 21), Vector2(width,42))
    draw_rect(panel, color)
    draw_rect(panel.grow(-2), GOLD, false, 2)
    draw_string(FONT, panel.position + Vector2(0,30), text, HORIZONTAL_ALIGNMENT_CENTER, width, 25, PAPER)

func _roof(x: float, y: float, half: float):
    var ridge := PackedVector2Array()
    for n in range(-10,11):
        var u := n / 10.0
        ridge.append(Vector2(x+half*u, y-28*pow(absf(u),5)))
    var poly := ridge.duplicate()
    poly.append(Vector2(x+half*0.79,y+28))
    poly.append(Vector2(x-half*0.79,y+28))
    draw_colored_polygon(poly, INK)
    draw_polyline(ridge,GOLD,4,true)
    for i in range(2,19):
        draw_line(ridge[i]+Vector2(0,6),Vector2(ridge[i].x,y+21),TEAL,9)

func _scroll(at: Vector2):
    var center := at + Vector2(0,-51+4*sin(level.clock*3))
    draw_circle(center,40,Color("#ffdd6f60"))
    draw_set_transform(center,-0.2)
    draw_rect(Rect2(-19,-26,38,52),PAPER)
    for y in [-26,26]:
        _line(Vector2(-23,y),Vector2(23,y),4,RED)
    draw_string(FONT,Vector2(-18,9),"笺",HORIZONTAL_ALIGNMENT_CENTER,36,25,RED)
    draw_set_transform(Vector2.ZERO)

func _platform(at: Vector2, index: int):
    var tower := index < 5
    var target_pad: bool = index in [1,2,3,4] and searching >= 6 and lit < 4 and ORDER[lit] == index-1
    var on := index in [1,2,3,4] and ORDER.find(index-1) < lit
    for side in [-1,1]:
        var post := at + Vector2(65*side,0)
        _line(post,Vector2(post.x,660),11,Color("#974d32") if tower else TEAL)
        _line(post+Vector2(0,50),at,6,Color("#c68048"))
        draw_rect(Rect2(post.x-13,648,26,12),INK)
    draw_rect(Rect2(at.x-87,at.y,174,23),INK)
    draw_rect(Rect2(at.x-84,at.y,168,6),GOLD if target_pad or on else PAPER)
    draw_rect(Rect2(at.x-79,at.y+9,158,9),RED if tower else TEAL)
    if not tower:
        for i in 7:
            draw_circle(at + Vector2(-69+i*23,13),3,GOLD)
    if index in [1,2,3,4]:
        var pos := at + Vector2(0,50)
        if target_pad:
            draw_circle(pos,36+4*sin(level.clock*4),Color("#ffdf719c"))
            for side in [-1,1]:
                var tip := pos + Vector2(36*side,0)
                draw_polyline(PackedVector2Array([tip+Vector2(10*side,-7),tip,tip+Vector2(10*side,7)]), GOLD,4,true)
        draw_circle(pos,28,INK)
        draw_circle(pos,24,GOLD if on else RED if target_pad else TEAL)
        draw_string(FONT,pos+Vector2(-20,11),WORDS[index-1],HORIZONTAL_ALIGNMENT_CENTER,40,30,INK if on else PAPER)
        if on:
            draw_circle(at + Vector2(-72,14),5,GOLD)
    if (index == 0 and not (leaves & 1)) or (index == 7 and not (leaves & 2)):
        _scroll(at)

func _flowers(x: float):
    for side in [-1,1]:
        var root := Vector2(x+side*504,650)
        var fork := root+Vector2(76*side,-246)
        _line(root,fork,21,Color("#794331"))
        _line(fork,fork+Vector2(-258*side,-101),11,Color("#794331"))
        for i in 20:
            var center := fork+Vector2(-side*i*13,-i*5-24*sin(i*1.7))
            for petal in 5:
                draw_circle(center+Vector2.from_angle(petal*TAU/5)*9,10,Color("#f7a9a1") if i%2 else Color("#fbe1c2"))
            draw_circle(center,4,GOLD)
    for i in 25:
        var point := Vector2(x-535+fposmod(i*77+level.clock*27,1060),320+fposmod(i*41+level.clock*43,320))
        draw_circle(point,4,Color("#ffa4a1"))
    for i in RAIN.size():
        var phase := rain_phase(i) if raining else 2.0
        var start := Vector2(x+RAIN[i],660)
        var danger := phase >= DROP and phase < END
        draw_rect(Rect2(start-Vector2(65,12),Vector2(130,12)),RED if danger else INK)
        if phase < DROP:
            draw_rect(Rect2(start-Vector2(64,10),Vector2(128*phase/DROP,8)), GOLD)
            for n in 3:
                draw_line(start + Vector2(n*42-43,-15),start + Vector2(n*42-43,-35), GOLD, 4)
        if phase < END:
            for n in 5:
                var pos := start+Vector2(25*n-50, -156+133*minf(1,phase/DROP)+sin(n*2+level.clock*9)*6)
                draw_circle(pos,14,INK)
                for j in 5:
                    draw_circle(pos+Vector2.from_angle(j*TAU/5)*6,6,RED if danger else Color("#ee8d79"))
                draw_circle(pos,4,GOLD)

func _draw():
    var x: float = level.player.position.x
    var tower: float = level.trial.verse_x
    var rain: float = level.trial.rain_x
    if absf(x-tower-280)<1580:
        var sun := Vector2(tower+345,352)
        draw_circle(sun,105,Color("#ffb05955"))
        draw_circle(sun,80,Color("#ffc05eaa"))
        for side in [-1,1]:
            var pole := Vector2(sun.x+side*520,660)
            _line(pole,pole-Vector2(0,361),17,Color("#ac512e"))
        _roof(sun.x,291,640)
        _sign(Vector2(sun.x,319),"日落山楼",164,RED)

    if absf(x-rain)<1550:
        _flowers(rain)
    for i in platforms.size():
        if absf(x-platforms[i].x)<1250:
            _platform(platforms[i], i)
