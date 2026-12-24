extends Node2D

const SKY := preload("res://assets/environments/bamboo/valley.png")
const FONT := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const Map := preload("res://scripts/river_map.gd")
const INK := Color("#0b3036")
const DARK := Color("#14202c")
const GOLD := Color("#ffcb62")
const PAPER := Color("#fff1bb")
const RED := Color("#ca4227")
const MINT := Color("#62eed7")
const PINE := Color("#116358")
var level
var t := 0.0
var left := 0.0
var right := 0.0
var mid := 0.0

func poly(points: Array,color: Color):
    draw_colored_polygon(PackedVector2Array(points),color)

func path(points: Array,color: Color,width: float):
    draw_polyline(PackedVector2Array(points),color,width,true)

func oval(p: Vector2, rx: float,ry: float,c: Color):
    var points := PackedVector2Array()
    for i in 22:
        points.append(p+Vector2.from_angle(i*TAU/22)*Vector2(rx,ry))
    draw_colored_polygon(points,c)

func disk(p: Vector2,r: float,c: Color):
    draw_circle(p,r,c,true,-1,true)

func ring(p: Vector2,r: float,c: Color,w:=2.0):
    draw_arc(p,r,0,TAU,44,c,w,true)

func label(p: Vector2,s: String,n:=23,c:=PAPER):
    var at := p+Vector2(-145,n*0.34)
    draw_string_outline(FONT,at,s,HORIZONTAL_ALIGNMENT_CENTER,290,n,6,INK)
    draw_string(FONT,at,s,HORIZONTAL_ALIGNMENT_CENTER,290,n,c)

func _draw():
    if level==null or level.area.is_empty():
        return
    t = level.clock
    mid = level.camera.position.x
    left = mid-level.span/2-60
    right = mid+level.span/2+60
    _background()
    if level.zone==Map.FLOOD:
        _storm()
    for gate in level.area.exits:
        if visible_x(gate[0]):
            _arch(gate)
    for f in level.area.get("flags",[]):
        if visible_x(f[0]):
            _lamp(Vector2(f[0],f[1]),level.flag>level.area.flags.find(f))
    for p in level.land:
        if p.end>=left and p.x<=right and not p.shape.disabled:
            _island(p)
    if not level.finished:
        _items()
    _actors()
    _water()
    if level.zone==Map.FLOOD and visible_x(4660):
        _ferryman()

func visible_x(x: float) -> bool:
    return x>left-170 and x<right+170

func _background():
    var tint := Color(Map.TINT[level.zone])
    var sky_w: float = maxf(level.span+380,2470)
    var h: float = maxf(965,level.get_viewport_rect().size.y/level.camera.zoom.y+80)
    var sx: float = mid-sky_w*0.5-0.085*(mid-level.area.width/2.0)
    for x in 5:
        var a := floorf(x*SKY.get_width()/5.0)
        var b := floorf((x+1)*SKY.get_width()/5.0)
        draw_texture_rect_region(SKY,Rect2(sx+sky_w*a/SKY.get_width(),level.camera.position.y-h/2,sky_w*(b-a)/SKY.get_width(),h),
            Rect2(a,0,b-a,SKY.get_height()),tint,false,false)
    if level.zone in [Map.CAVE,Map.ECHO]:
        disk(Vector2(mid+233,205),84,Color("#ffe29730"))
        disk(Vector2(mid+233,205),61,Color("#ffedbd"))
        for i in range(52):
            var at := Vector2(left+fposmod(i*131.2-mid*0.1,right-left),fposmod(i*211.5,610))
            disk(at,1.8+sin(t*2+i),GOLD)
    for i in range(9):
        var x := left+fposmod(i*351.0-mid*0.2+t*11,right-left+400)-200
        var y := 212+58*(i%6)
        oval(Vector2(x,y),115+i*8,3,Color("#fff7d645"))
    # Reed silhouettes along the far bank frame the water and leave jump arcs clear.
    if level.zone in [Map.BANK,Map.FORK,Map.RIDGE,Map.FLOOD]:
        var bend := 0.35*sin(t*1.3)
        for i in range(-6,7):
            var x := mid + i*218 - fposmod(mid*0.38,218)
            var height := 50+41*cos(floor(mid*0.38/218)+i)
            for j in range(6):
                var root := Vector2(x+j*11,742)
                var top := root+Vector2(j*9-20+14*bend,-height-31*sin(j)-52)
                var blade := Color("#1654508e")
                draw_line(root,top,blade,3)
                draw_line(top,top+Vector2((top.x-root.x)*0.2,-16),blade,6)
                poly([root+Vector2(2,0),root+Vector2(-22-j*4,-48),root+Vector2(-6,0)],blade)
    else:
        for i in range(8):
            var x := left+fposmod(i*374.0-mid*0.23+t*20,right-left+270)-135
            var y := 615+62*sin(i*51)
            for n in 5:
                oval(Vector2(x+n*38,y-28*sin(n)),84,19,Color("#fff8d424"))
    if level.zone in [Map.BANK,Map.FORK,Map.SKY,Map.RIDGE]:
        for i in 15:
            var u := t*(0.8+0.13*(i%4))+i*2.8
            var leaf := Vector2(left+fposmod(357*i+t*64-mid*0.63+28*sin(u),right-left),fposmod(237*i+t*47,819)-85)
            var tip := Vector2.from_angle(0.63*sin(u)+0.44)*float(10+i%7)
            var edge := tip.orthogonal()*0.28
            poly([leaf-tip,leaf+edge,leaf+tip,leaf-edge],Color("#386545ad") if i%3 else Color("#eac75cc2"))
            draw_line(leaf-tip,leaf+tip,Color("#fff8c37e"),1.3)
    for n in range(23):
        var p := Vector2(left+fposmod(n*183+t*17-mid*0.5,right-left),246+fposmod(n*87+t*11,465))
        disk(p,2+sin(t+n),Color("#fff4aaad"))
    if level.zone in [Map.CAVE,Map.ECHO]:
        for i in range(24):
            var x := floorf(left/105)*105 + i*105
            var y := 75+57*sin(x*2)
            poly([Vector2(x-100,-150),Vector2(x+132,-150),Vector2(x+28,y),Vector2(x,y+55),Vector2(x-55,y)],INK)
    if level.zone in [Map.CAVE,Map.ECHO]:
        for i in 13:
            var x := floorf(left/173)*173+i*173
            var y := 152+50*sin(x)+6*cos(t+i*3)
            var glow := Vector2(x,y)
            draw_line(Vector2(x,0),glow,INK,3)
            disk(glow,34,Color("#ffc14c27"))
            oval(glow,12,19,RED)
            oval(glow,7,15,GOLD)
            draw_line(glow+Vector2(0,18),glow+Vector2(0,29),GOLD,3)
    if level.zone==Map.BEAST:
        for x in [62,1568]:
            _standard(Vector2(x,625))

func _standard(b: Vector2):
    draw_line(b,b+Vector2.UP*455,INK,12)
    var p := b-Vector2(0,425)
    draw_line(p+Vector2.LEFT*74,p+Vector2.RIGHT*74,INK,13)
    draw_rect(Rect2(p-Vector2(50,0),Vector2(100,213)),RED)
    draw_rect(Rect2(p-Vector2(44,0),Vector2(88,206)),GOLD,false,3)
    label(p+Vector2(0,70),"镇",48)
    label(p+Vector2(0,133),"水",48)

func _island(p: Dictionary):
    var x: float = p.x
    var y: float = p.y
    var w: float = p.end-x
    if x<=0:
        w += x+550
        x = -550
    if p.end>=level.area.width:
        w = level.area.width+550-x
    var base := Vector2(x,y)
    if p.type=="verse":
        var lit: bool = p.verse<level.verse_step
        var focus: bool = p.verse==level.verse_step
        var ink := MINT if lit else (GOLD if focus else PAPER)
        var midpt := base+Vector2(w/2,26)
        poly([base,base+Vector2(w,0),base+Vector2(w-22,53),base+Vector2(22,53)],INK)
        draw_line(base,base+Vector2(w,0),ink,7)
        for side in [-1,1]:
            disk(midpt+Vector2(68*side,0),6,ink)
        label(midpt,Map.LINE[p.verse],31,ink)
        if focus:
            var mark := midpt-Vector2(0,62+sin(t*5)*5)
            path([mark+Vector2(-11,-9),mark,mark+Vector2(11,-9)],GOLD,5)
        return
    if p.type=="boat":
        poly([base-Vector2(19,14),base+Vector2(913,-14),base+Vector2(837,134),base+Vector2(130,134)],Color("#733322"))
        for i in 4:
            draw_line(base+Vector2(i*24,25*i),base+Vector2(882,25*i),INK,6)
        var mast := base+Vector2(153,0)
        draw_line(mast,mast-Vector2(0,360),INK,11)
        poly([mast-Vector2(0,360),mast-Vector2(0,62),mast+Vector2(200,-89)],PAPER)
        for i in range(1,5):
            draw_line(mast+Vector2(0,-360+i*51),mast+Vector2(37*i,-360+i*51),RED,4)
        return
    var floating: bool = y<525 or p.type!="rock"
    var shade := Color("#1f5053") if not floating else Color("#603e32")
    var lip := Color("#b1de63") if not floating else Color("#fdb953")
    if p.type=="crack":
        lip = RED if p.timer>0 else Color("#ed9773")
    if p.type=="bridge":
        var hub := base+Vector2(w/2,158)
        shade = Color("#536f72")
        lip = MINT
        for side in [-1,1]:
            var foot := hub+Vector2(side*106-24,-23)
            draw_rect(Rect2(foot,Vector2(48,136)),INK)
            draw_rect(Rect2(foot+Vector2(6,0),Vector2(36,122)),shade)
        draw_arc(hub,108,PI,TAU,36,INK,60,true)
        for i in 11:
            var start := PI+i*PI/11
            draw_arc(hub,108,start+0.022,start+PI/11-0.022,6,shade.lightened((i%2)*0.12),47,true)
        draw_arc(hub,82,PI,TAU,36,Color("#9cbdb5"),3,true)
    elif not floating:
        draw_rect(Rect2(x+7,y+15,w-14,360),INK)
        for i in range(ceili(w/68)):
            var q := base+Vector2(15+68*i,51)
            var width := minf(61,p.end-q.x-8)
            if width>2:
                var dy := 85+48*sin(x+i*7)
                poly([q,q+Vector2(width,0),q+Vector2(width,dy),q+Vector2(3,dy+33)],shade)
                draw_line(q+Vector2(5,5),q+Vector2(5,dy-7),Color("#528175"),3)
    else:
        path([base+Vector2(4,13),base+Vector2(w*0.22,62),base+Vector2(w*0.78,62),base+Vector2(w-4,13)],INK,13)
        for pos in [x+36,p.end-36]:
            var knot := Vector2(pos,y+48)
            draw_line(knot,knot+Vector2(0,34),GOLD,4)
            disk(knot+Vector2(0,32),8,RED)
            disk(knot+Vector2(0,36),4,GOLD)
    draw_rect(Rect2(x-4,y-3,w+8,49),INK)
    for i in range(ceili(w/70)):
        var width := minf(68,w-i*70)
        var q := base+Vector2(i*70,4)
        draw_rect(Rect2(q,Vector2(width,35)),shade.lightened((i%3)*0.05))
        draw_line(q+Vector2(4,28),q+Vector2(width-3,28),INK,3)
        disk(q+Vector2(10,17),3,GOLD)
    draw_line(base,base+Vector2(w,0),lip,10)
    draw_line(base-Vector2(0,4),base+Vector2(w,-4),PAPER,2)
    if p.type=="drum":
        for i in 2:
            var peak := Vector2(x+w/2,y-16-i*14)
            path([peak+Vector2(-21,9),peak,peak+Vector2(21,9)],RED,8)
        draw_rect(Rect2(x,y+5,w,33),RED)
        for i in 9:
            disk(Vector2(x+14+i*(w-28)/8,y+21),4,GOLD)
    elif p.type=="crack":
        if p.timer>=0:
            draw_line(base-Vector2(0,8),base+Vector2(w*maxf(0,1-p.timer/0.68),-8),GOLD,6)
        for n in [0.23,0.64]:
            var a := base+Vector2(w*n,-5)
            path([a,a+Vector2(16,17),a+Vector2(5,30),a+Vector2(35,48)],INK,6)
    elif p.type=="lift":
        draw_line(Vector2(x+w/2,p.base-75),Vector2(x+w/2,p.base+94),Color("#efffcd98"),4)
    elif not floating:
        for i in range(int(w/54)):
            var root := base+Vector2(i*54+26,-6)
            for n in 3:
                var tip := root+Vector2(-14+n*15, -17-11*sin(i+n*15))
                poly([root-Vector2(4,0),tip,root+Vector2(4,0)],Color("#40814f"))
            if i%4==0:
                disk(root+Vector2(6,-13),5,Color("#ffc45a"))

func _lamp(b: Vector2,on: bool):
    draw_line(b,b-Vector2(0,154),INK,10)
    var p := b-Vector2(0,142)
    disk(p,45,Color("#ffe99255") if on else Color("#ffffff33"))
    oval(p,25,32,INK)
    oval(p,21,28,GOLD if on else Color("#bdd4cb"))
    draw_line(p-Vector2(27,30),p+Vector2(27,-30),INK,8)
    draw_line(p-Vector2(22,-27),p+Vector2(22,27),INK,6)
    draw_line(p,p+Vector2(0,17),RED,6)

func _storm():
    var strength := smoothstep(350,3300,level.player.position.x)
    var dusk := smoothstep(0,1.6,level.arrival)
    draw_rect(Rect2(left,-600,right-left,1900),Color(0.08,0.12,0.24,(0.12+strength*0.31)*(1-dusk)))
    if level.wave_started and not level.finished:
        for i in int(38+strength*70):
            var at := Vector2(left+fposmod(i*197-t*245,right-left),fposmod(i*77+t*756,1020)-175)
            draw_line(at,at+Vector2(-9,26),Color("#d7f4ff55"),2)
    if level.drum_wind and level.chase_stage==2:
        for i in 12:
            var p := Vector2(2330+fposmod(t*663+i*183,790),481-fposmod(t*266+i*117,355))
            path([p,p+Vector2(53,-12),p+Vector2(83,-35)],Color("#a5ffe79a"),4)
    if right>3800:
        for i in 13:
            var pos := Vector2(3880+i*132,514+sin(i*7.3)*36)
            draw_rect(Rect2(pos,Vector2(112,230)),Color("#24414c"))
            poly([pos-Vector2(16,0),pos+Vector2(56,-48),pos+Vector2(130,0)],DARK)
            if level.arrival>0.55+absf(i-5)*0.15:
                for j in 3:
                    var window := pos+Vector2(14+j*32,19)
                    disk(window+Vector2(8,11),27,Color("#ffc14333"))
                    draw_rect(Rect2(window,Vector2(18,24)),GOLD)

func _ferryman():
    var q := Vector2(4690,616)
    draw_line(q+Vector2(55,0),q+Vector2(90,-196),INK,8)
    poly([q-Vector2(36,0),q-Vector2(20,89),q+Vector2(19,-89),q+Vector2(38,0)],INK)
    disk(q-Vector2(0,104),23,Color("#d78d55"))
    disk(q-Vector2(11,103),3,INK)
    poly([q+Vector2(-54,-111),q+Vector2(0,-149),q+Vector2(52,-111)],GOLD)
    draw_line(q+Vector2(-53,-111),q+Vector2(52,-111),INK,6)
    path([q+Vector2(9,-88),q+Vector2(-22,-55),q+Vector2(-55,-77)],Color("#437874"),19)
    disk(q+Vector2(-55,-77),9,Color("#f1be7c"))
    if not level.finished:
        label(q-Vector2(0,185),"船家",28)
        return
    var u := smoothstep(0.08,1.08,level.arrival)
    var note: Vector2 = (level.player.position+Vector2(48,-82)).lerp(q+Vector2(-56,-76),u)
    note.y -= 84*sin(PI*u)
    draw_rect(Rect2(note-Vector2(29,19),Vector2(58,38)),PAPER)
    path([note-Vector2(28,18),note,note+Vector2(28,-18)],INK,3)
    disk(note,7,RED)
    for i in 18:
        var life: float = level.arrival-0.65-fposmod(i*0.29,1.1)
        if life<=0:
            continue
        var lamp := Vector2(3860+i*79+sin(t*3+i)*16,565-life*(154+i%5*41))
        if absf(lamp.x-4510)<205 and (lamp.y>390 or lamp.y<252):
            continue
        disk(lamp,39,Color("#ffcb613b"))
        oval(lamp,16,22,RED)
        oval(lamp,11,20,GOLD)
        draw_line(lamp+Vector2(-9,20),lamp+Vector2(9,20),INK,5)
    if level.arrival>1.08:
        var title := Vector2(4510,175)
        draw_rect(Rect2(title-Vector2(177,40),Vector2(354,80)),INK)
        draw_rect(Rect2(title-Vector2(170,33),Vector2(340,66)),GOLD,false,2)
        label(title,"信达江陵",48,GOLD)

func _arch(row: Array):
    if level.zone==Map.FLOOD:
        return
    var p := Vector2(row[0],row[1])
    if level.zone==Map.CLOUDS:
        var token := p-Vector2(0,68)
        disk(token,53,Color("#ffca5b6a"))
        ring(token,44,INK,5)
        disk(token,39,RED)
        ring(token,35,GOLD,3)
        label(token,"笺",40)
        return
    var locked: bool = level.locked(row[2])
    var post := Color("#944327") if not locked else Color("#455652")
    for side in [-1,1]:
        var b := p+Vector2(side*80,0)
        draw_line(b,b-Vector2(0,205),INK,25)
        draw_line(b,b-Vector2(0,205),post,16)
        for y in [23,176]:
            draw_line(b-Vector2(0,y),b-Vector2(0,y+6),GOLD,24)
    var r := p-Vector2(0,205)
    poly([r+Vector2(-133,-26),r+Vector2(-75,-9),r+Vector2(0,-39),r+Vector2(75,-9),r+Vector2(133,-26),
        r+Vector2(100,11),r+Vector2(-100,11)],INK)
    path([r+Vector2(-130,-25),r+Vector2(-75,-9),r+Vector2(0,-39),r+Vector2(75,-9),r+Vector2(130,-25)],GOLD,4)
    var sign_pos := r+Vector2(0,24)
    draw_rect(Rect2(sign_pos-Vector2(86,22),Vector2(172,44)),INK)
    draw_rect(Rect2(sign_pos-Vector2(82,18),Vector2(164,36)),GOLD,false,2)
    var done: bool = locked and row[2] in [Map.SKY,Map.CAVE]
    label(sign_pos,"已取铃" if done else row[3],24)
    var at := p-Vector2(0,84+sin(t*3)*7)
    disk(at,48,Color("#fece5a3e"))
    disk(at,34,INK)
    ring(at,32,GOLD,3)
    label(at,"封" if locked else "入",31,GOLD)


func _bell(pos: Vector2, active: bool):
    var color := MINT if active else GOLD
    var q := pos+Vector2(sin(t*3)*6,0)
    if active:
        ring(q,42+6*sin(t*5),Color(MINT,0.58),3)
    draw_line(pos-Vector2(0,55),q,INK,5)
    disk(q+Vector2(0,23),9,INK)
    disk(q+Vector2(0,23),6,color)
    oval(q,24,28,INK)
    oval(q,19,23,color)
    for width in [12,5]:
        path([q+Vector2(-30,19),q+Vector2(30,19)],INK if width==12 else color,width)
    label(q,"鸣" if active else "铃",22,PAPER)

func _kite(p: Vector2, active: bool, number: int):
    var tint := MINT if active else GOLD
    var a := p-Vector2(0,56)
    var b := p+Vector2(61,-11)
    var c := p+Vector2(0,52)
    var d := p-Vector2(61,11)
    var last := c
    for j in range(1,8):
        var next := c+Vector2(-j*11,8*j+sin(t*5+j*0.8)*8)
        draw_line(last,next,RED,5)
        if j%3==0:
            poly([next-Vector2(10,8),next+Vector2(11,1),next+Vector2(2,10)],GOLD)
        last = next
    if active:
        ring(p,73+sin(6*t)*5,MINT,4)
    poly([a,b,c,d],PAPER)
    poly([a,b,p],tint)
    poly([c,d,p],tint)
    path([a,b,c,d,a],INK,5)
    draw_line(a,c,INK,3)
    path([d,p,b],INK,3)
    disk(p,22,RED)
    label(p,["一","二","三"][number],28)

func _items():
    if level.area.has("kites") and not "sky_kites" in level.taken:
        if visible_x(5250):
            draw_line(Vector2(5250,548),Vector2(5250,343),INK,9)
            for i in 2:
                var start := Vector2(5164,344+i*62)
                var tip := start+Vector2(195,25)
                poly([start,start+Vector2(166,0),tip,start+Vector2(166,50),start+Vector2(0,50)],INK)
                label(start+Vector2(85,24),"飞拳逐鸢" if i==0 else "石桥过峡",29,GOLD if i==0 else MINT)
        for i in range(level.kite_step,level.area.kites.size()):
            var row: Array = level.area.kites[i]
            if visible_x(row[0]):
                _kite(Vector2(row[0],row[1]+sin(t*3+i)*5),i==level.kite_step,i)
    if level.zone==Map.BEAST and level.fight.guarded():
        for i in level.land.size():
            var stone: Dictionary = level.land[i]
            if stone.type=="bell":
                _bell(Vector2((stone.x+stone.end)/2,stone.y-158),i in level.bells)
    if level.area.has("lantern") and not "cave_light" in level.taken:
        var lamp: Array = level.area.lantern
        var p := Vector2(lamp[0],lamp[1]+sin(t*3)*5)
        disk(p,64+sin(t*4)*6,Color("#ffe26836"))
        oval(p,35,40,INK)
        oval(p,30,35,GOLD)
        oval(p,17,34,PAPER)
        for i in [-1,1]:
            draw_line(p+Vector2(-19,i*34),p+Vector2(19,i*34),RED,9)
        draw_line(p+Vector2(0,38),p+Vector2(0,54),GOLD,4)
        label(p,"心",26,RED)
    for d in level.area.get("dew",[]):
        if not visible_x(d[0]) or "%d-%d"%[level.zone,d[0]] in level.taken:
            continue
        var p := Vector2(d[0],d[1]+sin(t*3+d[0])*5)
        disk(p,22,Color("#ffe95751"))
        disk(p,13,INK)
        disk(p,11,GOLD)
        disk(p+Vector2(-3,-3),5,Color.WHITE)
    for row in level.area.get("orbs",[]):
        var p := Vector2(row[0],row[1])
        disk(p,52,Color("#58f5eb55"))
        disk(p,33,INK)
        ring(p,34,MINT,4)
        if level.spent.get(row[0],0)<=t:
            for i in 3:
                draw_arc(p,18+i*8,t*5+i,t*5+i+3,22,PAPER,4,true)
            disk(p,10,MINT)
    for row in level.area.get("pages",[]):
        if level.paper & (1<<int(row[2])):
            continue
        var p := Vector2(row[0],row[1]+sin(t*3)*6)
        disk(p,46,Color("#ffe77777"))
        draw_rect(Rect2(p-Vector2(22,28),Vector2(44,56)),PAPER)
        for side in [-1,1]:
            draw_line(p+Vector2(-27,side*28),p+Vector2(27,side*28),RED,8)
        label(p,"笺",27)

func _actors():
    for e in level.fight.enemies:
        if not visible_x(e.at.x) or e.hp<=0:
            continue
        var s: Vector2 = e.at
        var large: bool = e.kind in ["lion","elite"]
        var r := 68.0 if large else 40.0
        if large:
            oval(s,r+10,10,Color("#12152766"))
            if e.phase=="roar":
                var charge: float = e.left/level.fight.ROAR_TIME
                for side in [-1,1]:
                    var tip := s+Vector2(side*(88+charge*360),-12)
                    path([tip+Vector2(18*side,-18),tip,tip+Vector2(18*side,12)],GOLD,7)
                ring(s-Vector2(0,80),82+charge*95,GOLD,6)
            elif e.phase=="surge":
                for side in [-1,1]:
                    var crest := s+Vector2(side*level.fight.wave_radius(e),0)
                    var h: float = level.fight.SURGE_HEIGHT
                    poly([crest+Vector2(-side*113,-4),crest+Vector2(-side*39,-28),
                        crest+Vector2(side*8,-h),crest+Vector2(side*31,-4)],RED)
                    path([crest+Vector2(-side*102,-6),crest+Vector2(-side*36,-31),
                        crest+Vector2(side*8,-h),crest+Vector2(side*26,-39)],GOLD,7)
            if e.kind=="lion" and (level.fight.in_reach(e) or level.fight.parry_flash>0):
                var guard: Vector2 = level.player.position-Vector2(0,64)
                var hit: bool = level.fight.parry_flash>0
                var radius: float = 77 if not hit else 77+150*(1-level.fight.parry_flash/0.34)
                var side: int = -e.face
                var angle := PI if side<0 else 0.0
                for width in [13,7]:
                    draw_arc(guard,radius,angle-1.2,angle+1.2,36,INK if width==13 else MINT,width,true)
                label(guard-Vector2(0,99),"破" if hit else "迎拳",32,MINT)
            if e.phase=="aim":
                var end: float = (1460 if e.face==1 else 160) if e.kind=="lion" else (e.home+191 if e.face==1 else e.home-440)
                draw_line(s-Vector2(0,19),Vector2(end,s.y-19),Color("#cf3117d2"),33)
                # The white front reaches the end of the warning just before launch.
                var duration := 0.82 if level.fight.phase_two else 1.08
                var progress := clampf(1.0-e.left/duration,0.0,1.0)
                draw_line(s-Vector2(0,37),Vector2(lerpf(s.x,end,progress),s.y-37),PAPER,5)
                for i in int(absf(end-s.x)/54):
                    var a := s+Vector2(e.face*i*54,-19)
                    path([a+Vector2(-10*e.face,-10),a,a+Vector2(-10*e.face,10)],PAPER,4)
        var p := s-Vector2(0,r+13+sin(t*5+e.home)*4)
        if e.phase=="crouch":
            p.y += 11
            var tip := s+Vector2(165*e.face,-12)
            draw_line(s-Vector2(0,12),tip,RED,9)
            path([tip+Vector2(-18*e.face,-11),tip,tip+Vector2(-18*e.face,11)],GOLD,6)
        if e.kind=="lantern":
            p.y -= 10
        if e.kind=="gong":
            draw_line(s-Vector2(80,0),s-Vector2(80,200),INK,15)
            draw_line(s+Vector2(80,0),s+Vector2(80,-200),INK,15)
            draw_line(s+Vector2(-106,-200),s+Vector2(106,-200),RED,15)
            p.y = s.y-99
            draw_line(p,s-Vector2(0,194),GOLD,5)
            disk(p,74,INK)
            disk(p,67,GOLD)
            ring(p,59,RED,3)
            ring(p,37,INK,4)
            disk(p,34,RED)
            label(p,"鸣",31)
            if e.phase=="draw":
                ring(p,81+e.left*55,PAPER,5)
            continue
        var red := Color("#a22639") if level.fight.phase_two else RED
        if e.flash>0:
            red = PAPER
        if large and e.kind=="elite":
            for side in [-1,1]:
                var b := p+Vector2(side*r,0)
                poly([b+Vector2(0,12),b+Vector2(43*side,-58),b+Vector2(32*side,34),b+Vector2(0,47)],INK)
                path([b,b+Vector2(35*side,-37),b+Vector2(20*side,15)],GOLD,5)
            for n in 3:
                oval(p-Vector2(0,r+n*10),r+24-18*n,14,INK)
                oval(p-Vector2(0,r+n*10+3),r+21-18*n,9,Color("#699ead"))
            red = Color("#236d7a") if e.flash==0 else PAPER
        if e.kind=="lion":
            var mane := GOLD if e.kind=="lion" else Color("#799fbd")
            for i in 13:
                var root := p+Vector2.from_angle(i*TAU/13)*(r+3)
                disk(root,23,INK)
                disk(root,19,mane)
                disk(root,11,red)
            for side in [-1,1]:
                var horn := p+Vector2(43*side,-58)
                poly([horn-Vector2(26,0),horn+Vector2(18*side,-53),horn+Vector2(27,8)],INK)
                poly([horn-Vector2(18,0),horn+Vector2(15*side,-36),horn+Vector2(19,8)],PAPER)
        else:
            for side in [-1,1]:
                var wing := p+Vector2(side*r,0)
                poly([wing+Vector2(-12*side,15),wing+Vector2(26*side,-28+sin(t*8)*10),wing+Vector2(-15*side,-20)],INK)
        disk(p,r+6,DARK)
        disk(p,r,red if e.kind!="mask" else Color("#214358"))
        if e.kind=="lion":
            for side in [-1,1]:
                var spot := p+Vector2(52*side,27)
                disk(spot,17,PAPER)
                disk(spot,13,RED)
                draw_arc(spot,8,-1,4,12,GOLD,4,true)
            for i in 7:
                var b := p+Vector2(-36+12*i,54)
                var end := b+Vector2(5*sin(t*6+i),24+13*sin(i*0.5))
                draw_line(b,end,INK,9)
                draw_line(b,end,PAPER,5)
        if e.kind=="lantern":
            for y in [-38,38]:
                draw_line(p+Vector2(-26,y),p+Vector2(26,y),INK,9)
            for x in [-9,0,9]:
                draw_line(s+Vector2(x,-16),s+Vector2(x,-2),GOLD,4)
        for side in [-1,1]:
            var eye := p+Vector2(r*0.45*side,-r*0.1)
            disk(eye,0.37*r,INK)
            disk(eye,0.30*r,PAPER)
            disk(eye+Vector2(5*e.face,1),r*0.156,DARK)
            path([eye+Vector2(side*0.42*r,-r*0.43),eye-Vector2(0,r*0.34),eye+Vector2(-side*0.28*r,-r*0.19)],GOLD,6)
        oval(p+Vector2(0,r*0.48),r*0.5,r*0.23,DARK)
        for side in [-1,1]:
            var fang := p+Vector2(side*0.28*r,r*0.3)
            poly([fang+Vector2(-6,0),fang+Vector2(6,0),fang+Vector2(0,r*0.25)],PAPER)
        if large:
            disk(p+Vector2(0,-47),15,INK)
            disk(p+Vector2(0,-47),10,MINT if e.phase=="open" else GOLD)
            var bar := s-Vector2(101,203)
            draw_rect(Rect2(bar,Vector2(202,18)),INK)
            draw_rect(Rect2(bar+Vector2(3,3),Vector2(196.0*e.hp/e.max,12)),GOLD)
            label(bar+Vector2(101,-21),("镇水狮 · 二式" if level.fight.phase_two else "镇水狮") if e.kind=="lion" else "镇灯将")
        if e.phase=="draw":
            var q := p+Vector2(r*e.face,0)
            disk(q,16+(0.84-e.left)*20,Color("#ffc13f99"))
            ring(q,26+12*e.left,PAPER,3)
            disk(q,13,GOLD)
        if large and e.phase=="open":
            draw_arc(p, r+9, -PI/2, -PI/2+TAU*clampf(e.left/1.32,0,1),48,MINT,5,true)
        if e.phase=="open":
            for i in 3:
                disk(p+Vector2(cos(t*7+i*2)*44,-105+sin(t*7+i*2)*7),6,GOLD)
    for mark in level.hit_marks:
        var progress: float = mark.age/0.17
        var radius := (108.0 if mark.big else 72.0)*(0.55+progress*0.65)
        var center: Vector2 = mark.at
        var color := Color(GOLD if mark.big else PAPER,1-progress)
        for i in 8:
            var dir := Vector2.from_angle(i*PI/4+0.19)
            var root := center+dir*radius*(0.36+progress*0.5)
            var edge := dir.orthogonal()*(6.0-progress*5.0)
            poly([root+edge,center+dir*radius*(1.26 if i%2 else 1.04),root-edge],color)
        if mark.big:
            ring(center,radius*0.74,Color(MINT,0.9-progress*0.89),4)
    for ball in level.fight.shots:
        var c: Color = GOLD if ball.team<0 else MINT
        draw_line(ball.pos,ball.pos+Vector2(-ball.vx*0.095,0),Color(c,0.5),17)
        disk(ball.pos,25,INK)
        disk(ball.pos,21,c)
        disk(ball.pos,11,Color.WHITE)
    var hero: Vector2 = level.player.position
    if level.land_index>=0 and level.player.is_on_floor():
        oval(hero,48,7,Color("#14222970"))
    if level.kite_guard:
        var emblem := hero+Vector2(-78*level.facing,-119)
        poly([emblem+Vector2.UP*24,emblem+Vector2.RIGHT*24,emblem+Vector2.DOWN*24,emblem+Vector2.LEFT*24],MINT)
        label(emblem,"护",24)
    if level.zone==Map.BEAST and level.bells.size()==2 and level.shield>0:
        var arc_end := -PI/2+TAU*clampf(level.shield/4.0,0,1)
        draw_arc(hero-Vector2(0,63),69,-PI/2,arc_end,48,Color(GOLD,0.86),5,true)
    if level.sailing:
        for i in 5:
            var q := hero+Vector2(-138-i*110,-44+sin(t*6+i)*40)
            var wing := 24.0+16*sin(t*11+i)
            poly([q-Vector2(40,4),q+Vector2(31,-9),q+Vector2(0,8)],PAPER)
            poly([q-Vector2(25,0),q-Vector2(33,wing),q+Vector2(8,-4)],GOLD)
            poly([q-Vector2(20,0),q+Vector2(-8,wing*0.65),q+Vector2(9,1)],PAPER)
            draw_line(q,q+Vector2(-94,9),Color(MINT,0.65),4)
    if level.landing>0:
        var amount: float = level.landing/0.18
        for side in [-1,1]:
            var foot: Vector2 = level.landing_at
            for i in 3:
                var center := foot+Vector2(side*(41+(1-amount)*(85+i*22)), -4-(1-amount)*i*12)
                oval(center,amount*(21-i*4),amount*7,Color(PAPER,0.7*amount))
    if level.fist>0:
        var a := 0.0 if level.facing==1 else PI
        var progress := clampf(1-level.fist/0.208,0,1)
        var ink := GOLD if level.strong else MINT
        var origin := hero-Vector2(0,64)
        for i in 12:
            var angle: float = a+level.facing*(-1.18+progress*0.65+i*0.14)
            draw_arc(origin,99+progress*21,angle-0.078,angle+0.078,4,ink,2+9*sin((i+1)*PI/13),true)
        if level.dash>0:
            for side in [-1,1]:
                var start := origin+Vector2(-level.facing*62,side*41)
                draw_line(start,start+Vector2(-level.facing*108,side*9),Color(MINT,0.75),5)
    if not level.player.is_on_floor():
        if level.dash_ready:
            draw_arc(hero,33,0.31,2.8,21,MINT,6,true)
        if level.air_step:
            draw_arc(hero,42,0.31,2.8,21,GOLD,4,true)
    for trace in level.trail:
        var pt: Vector2 = trace[0]-Vector2(0,55)
        draw_line(pt,pt-Vector2(52*trace[1],0),Color(MINT,trace[2]*3),16)
    for s in level.sparks:
        draw_line(s.pos,s.pos-s.v*0.042,Color(s.color,minf(s.life*5,1)),4)

func _water():
    var swell := 0.0
    if level.zone==Map.FLOOD:
        swell = 37*smoothstep(350,3150,level.player.position.x)*(1-smoothstep(0,1.2,level.arrival))
    for i in 3:
        var points := PackedVector2Array()
        for j in range(ceili((right-left)/19)+1):
            var x := left+19*j
            points.append(Vector2(x,727-swell+i*21+sin(x*0.024+t*(1+i))*8+sin(x*0.055-t*3)*4))
        draw_polyline(points,Color("#bcffea"),6,true)
        points.append(Vector2(right+35,1300))
        points.append(Vector2(left,1300))
        draw_colored_polygon(points,[Color("#298582"),Color("#176263"),INK][i])
    for i in range(24):
        var at := Vector2(left+fposmod(i*111-t*51-mid*0.75,right-left),750+fposmod(i*31,107))
        draw_line(at,at+Vector2(12+24*sin(i),0),Color("#c6eee596"),2)
    if level.zone==Map.FLOOD and not level.finished:
        var front: float = level.wall
        if front>left-100:
            draw_rect(Rect2(left-180,-180,front-left+180,1290),DARK)
            var frozen: bool = level.wave_grace>0
            var rim := MINT if frozen else (RED if level.tide_close else Color("#af87b9"))
            for i in range(-6,22):
                var p := Vector2(front-35+10*sin(t*6+i),40*i)
                disk(p,70,DARK)
                draw_arc(p,65,-1.2,1.22,17,rim,6,true)
            for i in 34:
                var drift := fposmod(i*83-t*195,910)
                var drop := Vector2(front+14+sin(i*31+t*5)*33,drift-100)
                draw_line(drop,drop+Vector2(-13,19),rim,3)
            # Show the remaining lead even when the wall has left the viewport.
            if level.wave_started:
                var feet: Vector2 = level.player.position
                var lead := clampf((feet.x-front-40)/510,0,1)
                var origin := feet-Vector2(55,149)
                draw_line(origin,origin+Vector2(110,0),INK,12)
                draw_line(origin,origin+Vector2(110*lead,0),MINT if frozen else (RED if level.tide_close else GOLD),7)
                if level.tide_close:
                    path([origin+Vector2(-8,-8),origin+Vector2(-16,0),origin+Vector2(-8,8)],PAPER,4)
