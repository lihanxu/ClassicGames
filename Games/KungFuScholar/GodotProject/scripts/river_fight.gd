extends RefCounted

var g
var enemies: Array = []
var shots: Array = []
var counters := 0
var phase_two := false
const SURGE_SPEED := 1060.0
const SURGE_HEIGHT := 66.0
const ROAR_TIME := 1.05
var surge_hit := false
const PARRY_RANGE := 340.0
var parries := 0
var parry_flash := 0.0

func setup(rows: Array):
    enemies = []
    shots = []
    counters = 0
    phase_two = false
    surge_hit = false
    parries = 0
    parry_flash = 0
    for row in rows:
        var life: int = {"mask":2,"lantern":2,"elite":6,"lion":14,"gong":9}[row[0]]
        enemies.append({"kind":row[0],"at":Vector2(row[1],row[2]),"home":row[1],"range":row[3],
            "ambush":row.size()>4 and row[4]=="ambush","hp":life,"max":life,"face":-1,"phase":"rest","left":0.55,"attacks":0,"hit":-1,"flash":0.0})

func guarded() -> bool:
    for e in enemies:
        if e.kind in ["lion","elite","gong"] and e.hp>0:
            return true
    return false

func tip() -> String:
    for e in enemies:
        if e.hp<=0:
            continue
        match e.phase:
            "draw": return "金球近身时出拳，打回去！"
            "aim": return "红线起跳    或等青环亮时迎拳"
            "rush": return "迎面点拳截停！" if in_reach(e) else "跃过狮头，转身追击"
            "open": return "露出破绽！快出拳"
            "roar": return "地波将至    跳上石台或等金圈收拢再跳"
            "surge": return "越过地波    当心接下来的连扑"
    return "敲响渡钟    奔向右岸" if not guarded() else "出拳反弹金球    红线要跳"

# Only a new ground strike can stop an oncoming lion. A lingering fist,
# a projectile or a flying punch must not count as a second counter.
func in_reach(e: Dictionary) -> bool:
    if e.kind!="lion" or e.hp<=0 or e.phase!="rush":
        return false
    if g.player.velocity.y<0 or not g.player.is_on_floor():
        return false
    var gap: float = (g.player.position.x-e.at.x)*e.face
    return gap>0 and gap<=PARRY_RANGE and absf(g.player.position.y-e.at.y)<50

func parry() -> bool:
    for e in enemies:
        if not in_reach(e) or g.facing==e.face:
            continue
        e.hit = g.swing
        parries += 1
        parry_flash = 0.34
        _damage(e,4 if g.strong else 3,true)
        if e.hp>0 and e.phase=="open":
            g.say("截住了！趁势追击",0.92)
        g.effects.play("bell")
        return true
    return false

func send(p: Vector2, face: int, powered: bool):
    shots.append({"pos":p,"vx":face*790,"team":1,"life":0.92,"dmg":3 if powered else 1,"source":null})

func _damage(e: Dictionary, amount: int, counter:=false):
    if e.hp<=0:
        return
    if e.kind=="gong" and not counter:
        return
    if e.kind=="lion" and e.phase in ["rush","roar","surge"] and not counter:
        return
    if e.kind in ["elite","lion"] and not counter and e.phase not in ["open","rest"]:
        if amount<3:
            g.burst(e.at+Vector2.UP*60,g.JADE,4)
            return
        amount = 1
    if e.kind=="lion" and not phase_two and e.hp-amount<=7:
        amount = e.hp-7
        phase_two = true
        e.phase = "roar"
        e.left = ROAR_TIME
        e.attacks = 1
        shots.clear()
        g.effects.play("warning")
    elif counter and e.kind in ["elite","lion"]:
        e.phase = "open"
        e.left = 1.15
    if e.kind=="mask":
        e.recoil = 38.0 * signf(e.at.x-g.player.position.x)
    e.flash = 0.115
    e.hp = maxi(0,e.hp-amount)
    g.impact(e.at+Vector2.UP*65,counter or e.hp==0)
    if e.kind=="gong":
        e.phase = "rest"
        e.left = 0.2
    if e.hp==0:
        g.burst(e.at+Vector2.UP*61,g.JADE,18)
        if e.kind in ["elite","lion"]:
            shots.clear()
            g.effects.play("bell")
            g.say("渡钟重鸣！向右追舟" if e.kind=="lion" else "镇灯将已退    水铃门开",1.1)
            g.player.health = 5

func wave_radius(e: Dictionary) -> float:
    return maxf(0, (e.wave_time-e.left)*SURGE_SPEED)

func _ambush(e: Dictionary, dx: float, dt: float):
    # Lock direction on sight, commit to one short rush, then retreat.
    e.left -= dt
    if e.flash>0:
        e.phase = "retreat"
        e.left = 0.65
        e.at.x += e.get("recoil",0.0)*dt*6
    elif e.phase=="rest" and absf(dx)<315 and absf(g.player.position.y-e.at.y)<170:
        e.face = 1 if dx>0 else -1
        e.phase = "crouch"
        e.left = 0.58
        g.effects.play("warning")
    elif e.phase=="crouch" and e.left<=0:
        e.phase = "lunge"
        e.left = 0.31
    elif e.phase=="lunge":
        e.at.x += e.face*540*dt
        if e.left<=0:
            e.phase = "retreat"
            e.left = 1.35
    elif e.phase=="retreat":
        e.at.x = move_toward(e.at.x,e.home,150*dt)
        if e.left<=0:
            e.phase = "rest"
    e.at.x = clampf(e.at.x,e.home-205,e.home+110)

func _act(e: Dictionary, dt: float):
    var p: Vector2 = g.player.position
    var dx: float = p.x-e.at.x
    var boss: bool = e.kind=="lion"
    e.flash = maxf(0,e.flash-dt)
    if e.kind=="mask" and e.ambush:
        _ambush(e,dx,dt)
        return
    if e.kind=="mask":
        var recoil: float = e.get("recoil",0.0)
        e.at.x = e.home + sin(g.clock*1.9)*e.range + recoil
        e.recoil = move_toward(recoil,0,dt*135)
        e.face = 1 if cos(g.clock*1.9)>0 else -1
        return
    if e.phase=="rest" and absf(dx)>850 and not boss:
        return
    e.left -= dt
    if e.phase=="surge":
        if not surge_hit and absf(absf(dx)-wave_radius(e))<46 and p.y>e.at.y-SURGE_HEIGHT:
            surge_hit = true
            g.hurt(1 if dx>=0 else -1)
        if e.left<=0:
            e.phase = "rest"
            e.left = 0.36
        return
    if e.phase=="rush":
        var low: float = 160 if boss else e.home-440
        var high: float = 1460 if boss else e.home+191
        e.at.x += e.face*(875 if phase_two else 690)*dt
        if e.at.x<=low or e.at.x>=high or e.left<=0:
            e.at.x = clampf(e.at.x,low,high)
            e.phase = "open"
            e.left = 1.32
        return
    if e.left>0:
        return
    match e.phase:
        "roar":
            e.phase = "surge"
            e.wave_time = maxf(e.at.x,g.area.width-e.at.x)/SURGE_SPEED
            e.left = e.wave_time
            g.shake = 7
            g.burst(e.at,g.GOLD,18)
            g.effects.play("wave")
        "draw":
            shots.append({"pos":e.at-Vector2(0,62),"vx":e.face*(425 if phase_two else 335),"team":-1,"life":3.8,"dmg":1,"source":e})
            e.phase = "watch"
            e.left = 1.5
            g.effects.play("wave")
        "watch":
            e.phase = "open"
            e.left = 0.84
        "aim":
            e.phase = "rush"
            e.left = 2.05
            g.effects.play("wave")
        _:
            e.face = 1 if dx>0 else -1
            var rush: bool = e.kind not in ["lantern","gong"] and (e.attacks%2==1 or (phase_two and e.attacks%4==2))
            e.phase = "aim" if rush else "draw"
            e.left = (0.82 if phase_two else 1.08) if rush else 0.83
            e.attacks += 1
            g.effects.play("warning")

func tick(dt: float):
    parry_flash = maxf(0,parry_flash-dt)
    var p: Vector2 = g.player.position
    for e in enemies:
        if e.hp<=0:
            continue
        _act(e,dt)
        var dx: float = e.at.x-p.x
        var height: float = e.at.y-p.y
        var big: bool = e.kind in ["elite","lion"]
        var reach := 99 if big else 67
        if g.fist>0 and g.swing!=e.hit and absf(dx)<reach+81 and absf(height)<113 and (dx*g.facing>=-44 or g.dash>0):
            e.hit = g.swing
            _damage(e,3 if g.strong else 2 if g.dash>0 else 1)
        if e.hp<=0:
            continue
        if not big and e.kind!="gong" and absf(dx)<reach and height>=56 and height<=101 and g.player.velocity.y>0:
            _damage(e,2)
            g.spring(795)
        elif absf(dx)<reach and height>=-89 and height<(108 if big else 62) and e.phase!="open" and e.flash==0:
            g.hurt(-1 if dx>=0 else 1)
            if g.clock==0:
                return
    for ball in shots.duplicate():
        if not shots.has(ball):
            continue
        ball.pos.x += ball.vx*dt
        ball.life -= dt
        var offset: Vector2 = ball.pos-p+Vector2(0,62)
        if ball.team<0:
            if absf(offset.y)<92 and absf(offset.x)<168 and offset.x*g.facing>=-28 and g.fist>0:
                ball.team = 1
                ball.dmg = 4 if g.paper&2 else 3
                ball.vx = -signf(ball.vx)*870
                ball.life = 2.3
                counters += 1
                g.impact(ball.pos,true)
                g.say("回击！",0.5)
            elif absf(offset.y)<74 and absf(offset.x)<46:
                ball.life = 0
                g.hurt(int(signf(ball.vx)))
                if g.clock==0:
                    return
        else:
            for e in enemies:
                if e.hp>0 and (ball.pos-e.at+Vector2(0,62)).length()<89:
                    _damage(e,ball.dmg,ball.source!=null)
                    ball.life = 0
                    break
    shots = shots.filter(func(b): return b.life>0)
