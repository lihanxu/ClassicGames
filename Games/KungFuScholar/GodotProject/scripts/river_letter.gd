extends Control

signal closed(page: String)

const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const Map := preload("res://scripts/river_map.gd")
const INK := Color("#103938")
const PAPER := Color("#ffedc7")
const CINNABAR := Color("#b23822")
const GOLD := Color("#edb755")
const SIZE := Vector2(1100,550)
const BITS := [1,8,2,4]
const CLUES := ["芦岸高台 · 登云折返","云栈双鼓 · 回跳踏诗","灯窟上层 · 反打三声","断峡高处 · 风珠接力"]

var page := ""
var album := 0
var age := 0.0
var button := Button.new()
var finger := -1

func _ready():
    process_mode = PROCESS_MODE_ALWAYS
    size = SIZE
    button.position = Vector2(641,414)
    button.size = Vector2(288,80)
    button.focus_mode = FOCUS_NONE
    button.add_theme_font_override("font",FONT)
    button.add_theme_font_size_override("font_size",36)
    button.add_theme_color_override("font_color",PAPER)
    for mode in ["normal","hover","pressed"]:
        var box := StyleBoxFlat.new()
        box.bg_color = CINNABAR if mode=="normal" else Color("#8f251c")
        box.set_corner_radius_all(10)
        button.add_theme_stylebox_override(mode,box)
    add_child(button)
    button.pressed.connect(finish)
    hide()

func fit(safe: Rect2):
    scale = Vector2.ONE*minf((safe.size.x-48)/SIZE.x,(safe.size.y-48)/SIZE.y)
    position = safe.get_center()-SIZE*scale/2

func line_count(bits: int) -> int:
    var count := 0
    for bit in BITS:
        if bits & bit:
            count += 1
    return count

func present(which: String, bits: int):
    page = which
    album = bits
    age = 0
    finger = -1
    button.text = {"start":"启程","end":"查看战绩","album":"收起诗卷"}[page]
    show()
    get_tree().paused = true
    queue_redraw()

func finish():
    if not visible:
        return
    hide()
    get_tree().paused = false
    closed.emit(page)

func _exit_tree():
    if visible:
        get_tree().paused = false

func _input(event: InputEvent):
    if not visible:
        return
    if event is InputEventScreenTouch:
        get_viewport().set_input_as_handled()
        var inside := button.get_global_rect().has_point(event.position)
        if event.pressed and inside and finger<0:
            finger = event.index
        elif not event.pressed and finger==event.index:
            finger = -1
            if inside and not event.canceled:
                finish()
    elif event is InputEventKey and event.pressed and not event.echo:
        get_viewport().set_input_as_handled()
        if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE]:
            finish()

func _process(dt: float):
    if visible:
        age += dt
        queue_redraw()

func _text(x: float,y: float,w: float,words: String,n: int,color:=INK):
    draw_string(FONT,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_CENTER,w,n,color)

func _poly(points: Array,color: Color):
    draw_colored_polygon(PackedVector2Array(points),color)

func _draw():
    if not visible:
        return
    draw_rect(Rect2(-5000,-5000,11000,11000),Color("#081e27bc"))
    draw_rect(Rect2(Vector2.ZERO,SIZE).grow(9),INK)
    draw_rect(Rect2(Vector2.ZERO,SIZE),PAPER)
    draw_rect(Rect2(Vector2.ZERO,SIZE).grow(-13),GOLD,false,3)
    for x in [-7,1107]:
        draw_line(Vector2(x,-10),Vector2(x,560),INK,24)
        for y in [-9,559]:
            draw_line(Vector2(x-12,y),Vector2(x+12,y),GOLD,13)
    _river()
    if page=="album":
        _text(490,98,590,"早发白帝城",54)
        _text(490,142,590,"唐 · 李白",26,CINNABAR)
        var lines := [Map.PAGES[0],"".join(Map.LINE),Map.PAGES[1],Map.PAGES[2]]
        for i in 4:
            var y := 203+i*56
            var lit: bool = (album & BITS[i])!=0
            draw_circle(Vector2(570,y-11),10,CINNABAR if lit else Color("#c6af89"))
            _text(592,y,390,lines[i] if lit else CLUES[i],36 if lit else 27,INK if lit else Color("#775f45"))
        return
    var start := page=="start"
    _text(490,104,590,"芦岸 · 一封急信" if start else "江陵 · 渡灯回信",30,CINNABAR)
    _text(490,199,590,"赶在墨潮之前" if start else "两岸灯火明",62)
    var words := ["小砚，墨潮冲断了渡索。","敲响双铃，把这封信交给船家。","对岸的人还在等船回家。"] if start else [
        "船家拆开信，点亮了渡灯。","江陵岸边，一盏盏灯也亮了。","小砚，最后一船人到家了。"]
    for i in 3:
        _text(490,273+i*47,590,words[i],32)

func _river():
    var dawn := page=="start"
    var lit := smoothstep(0.0,2.4,age)
    draw_rect(Rect2(33,33,441,484),Color("#f6d59a") if dawn else Color("#184455"))
    draw_circle(Vector2(328,175-43*lit),59,Color("#d75c31") if dawn else PAPER)
    for j in 3:
        var ridge := [Vector2(33,346)]
        for i in 64:
            var h := 207+j*53+sin(i*0.145+j)*40+sin(i*0.43+j)*16
            ridge.append(Vector2(33+i*7,minf(h,344)))
        ridge.append(Vector2(474,346))
        _poly(ridge,[Color("#95aca0"),Color("#477b77"),INK][j])
    draw_rect(Rect2(33,346,441,171),Color("#347e79") if dawn else Color("#1a5561"))
    for i in 30:
        var p := Vector2(54+fposmod(i*83-age*14,352),356+i*5)
        draw_line(p,p+Vector2(15+i%4*11,0),Color("#ffedc76b"),2)
    for i in 6:
        var x := 72+i*69
        var y := 306-int(14*sin(i*1.8))
        draw_rect(Rect2(x-19,y,38,346-y),INK)
        _poly([Vector2(x-30,y),Vector2(x,y-23),Vector2(x+30,y)],INK)
        if not dawn and age>0.21*i:
            draw_circle(Vector2(x,y+10),18,Color("#ffbb3640"))
            draw_rect(Rect2(x-6,y+3,12,15),GOLD)
            draw_line(Vector2(x,350),Vector2(x+4*sin(i+age*4),379),Color("#ffc65399"),4)
    var b := Vector2(139+lit*212,435+sin(age*3)*4)
    _poly([b+Vector2(-84,-8),b+Vector2(82,-8),b+Vector2(55,15),b+Vector2(-52,15)],INK)
    draw_line(b-Vector2(5,0),b-Vector2(5,108),INK,5)
    _poly([b-Vector2(2,105),b+Vector2(59,-22),b-Vector2(2,22)],PAPER)
    draw_circle(b-Vector2(36,22),10,GOLD)
    if page=="album" and album==15:
        draw_rect(Rect2(53,54,55,126),CINNABAR)
        _text(53,106,55,"完",35,PAPER)
        _text(53,153,55,"璧",35,PAPER)
