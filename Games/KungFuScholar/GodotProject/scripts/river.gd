extends "res://scripts/main.gd"

const Map := preload("res://scripts/river_map.gd")
const Paint := preload("res://scripts/river_paint.gd")
const Fight := preload("res://scripts/river_fight.gd")
const RUN := 394.0
const FALL := 1510.0
const MAX_HP := 5
const GOLD := Color("#ffe291")
const JADE := Color("#6ff6ea")
var letter := preload("res://scripts/river_letter.gd").new()
var album := 0
var menu := preload("res://scripts/trial_menu.gd").new()
var effects := preload("res://scripts/trial_audio.gd").new()
var profile := preload("res://scripts/trial_progress.gd").new()
var fight := Fight.new()
var bells: Array[int] = []
var kite_step := 0
var kite_guard := false
var art := Paint.new()
var camera: Camera2D
var hint: Label
var meter: Label
var pause_button: Button
var zone := 0
var area: Dictionary
var land: Array = []
var flag := 0
var arts := 0
var paper := 0
var dew := 0
var taken: Array = []
var falls := 0
var hits := 0
var verse_step := 0
var sailing := false
var chain := 0
var best_chain := 0
var elapsed := 0.0
var clock := 0.0
var wall := -130.0
var wave_started := false
const TIDE_SPEED := [0.0,210.0,276.0,324.0]
const ARRIVAL_TIME := 2.6
var chase_stage := 0
var drum_wind := false
var arrival := 0.0
var tide_braked := false
var tide_close := false
var spawn := Vector2.ZERO
var span := 1280.0
var facing := 1
var jump_left := 0.0
var rising_jump := false
var lead := 0.0
var grace := 0.0
var air_step := false
var dash_ready := true
var dash := 0.0
var fist := 0.0
var cooldown := 0.0
var punch_buffer := 0.0
var queued_face := 0
var swing := 0
var strong := false
var shield := 0.0
var stun := 0.0
var knock := 0.0
var landing := 0.0
var landing_at := Vector2.ZERO
var hit_marks: Array[Dictionary] = []
var slow := 0.0
var shake := 0.0
var message := ""
var message_left := 0.0
var finished := false
var sparks: Array = []
var trail: Array = []
var spent: Dictionary = {}
var last_safe := Rect2i()
var land_index := -1
var bookmark: Dictionary = {}
var blink := 0.0
var saved_by_cloud := false
var wave_grace := 0.0

func _ready():
    $BambooCourt.hide()
    $Terrain.process_mode = PROCESS_MODE_DISABLED
    for shape in $Terrain.get_children():
        shape.disabled = true
    training_dummy.hide()
    training_dummy.get_node("Body").disabled = true
    training_dummy.set_physics_process(false)
    shadow.hide()
    camera = $Player/Camera2D
    camera.position_smoothing_enabled = false
    camera.top_level = true
    player.set_physics_process(false)
    player.z_index = 3
    player.health = MAX_HP
    court_width = 5000
    _create_touch_hud()
    ui.get_node("CourtTitle").text = "芦岸"
    charge_label.hide()
    $HUD.add_child(scroll)
    $HUD.add_child(menu)
    $HUD.add_child(letter)
    letter.closed.connect(_close_letter)
    menu.selected.connect(_action)
    scroll.closed.connect(_answer)
    profile.open(get_tree())
    get_tree().set_meta("trial_muted", profile.data.muted)
    add_child(effects)
    effects.mix(profile.data.get("music", true),profile.data.get("wind", true))
    hint = _label(ui, "", Rect2(-267,26,534,54),25)
    hint.set_anchors_preset(Control.PRESET_CENTER_TOP,true)
    hint.add_theme_stylebox_override("normal",_style(Color("#103338df"),21))
    meter = _label(ui,"",Rect2(28,86,277,48),23)
    meter.add_theme_stylebox_override("normal",_style(Color("#123836de"),17))
    pause_button = Button.new()
    pause_button.position = Vector2(-130,24)
    pause_button.size = Vector2(102,65)
    pause_button.focus_mode = Control.FOCUS_NONE
    pause_button.icon = preload("res://assets/controls/pause.svg")
    pause_button.expand_icon = true
    pause_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_button.accessibility_name = "暂停"
    for state in ["normal","hover","pressed"]:
        var style := _style(Color("#123836bd"),30)
        style.set_content_margin_all(12)
        pause_button.add_theme_stylebox_override(state,style)
    ui.add_child(pause_button)
    pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT,true)
    pause_button.pressed.connect(_action.bind("pause"))
    art.level = self
    add_child(art)
    fight.g = self
    get_viewport().size_changed.connect(_layout)
    _layout()
    var save: Dictionary = profile.data.get("river",{})
    album = int(save.get("album",0)) | int(save.get("paper",0))
    if save.has("zone"):
        arts = int(save.arts)
        paper = int(save.paper)
        hits = int(save.hits)
        falls = int(save.falls)
        best_chain = int(save.chain)
        dew = int(save.dew)
        player.health = int(save.hearts)
        elapsed = save.elapsed
        taken = save.taken.duplicate()
        enter(int(save.zone),int(save.flag))
    else:
        enter(Map.BANK)
        if save.get("best",0)==0:
            ui.hide()
            letter.present("start",album)

func _close_letter(which: String):
    if which=="start":
        ui.show()
    elif finished:
        _results()
    else:
        _action("pause")

func _layout():
    var view := get_viewport_rect().size
    if OS.has_feature("mobile"):
        last_safe = DisplayServer.get_display_safe_area()
    var safe := safe_rect(view,DisplayServer.window_get_size(),last_safe)
    ui.position = safe.position
    ui.size = safe.size
    menu.fit(safe)
    letter.fit(safe)
    scroll.fit(safe)
    camera.zoom = Vector2.ONE * minf(view.y / 820.0,view.x / 1350.0)
    span = view.x/camera.zoom.x

func _process(_delta):
    if OS.has_feature("mobile") and last_safe != DisplayServer.get_display_safe_area():
        _layout()

func _notification(what: int):
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready() and not finished:
        if scroll.visible:
            scroll.interrupt()
        if not menu.visible and not letter.visible:
            _action("pause")

func page_count() -> int:
    return (paper & 1) + ((paper >> 1) & 1) + ((paper >> 2) & 1)

func _save():
    var stats: Dictionary = profile.data.get("river",{"best":0,"medals":0})
    if not bookmark.is_empty():
        # A poem pocket is optional. Resume from the main route on cold start.
        stats.elapsed = elapsed
        stats.hits = hits
        stats.falls = falls
    elif finished:
        var previous := float(stats.best)
        stats = {"best":elapsed if previous == 0 else minf(elapsed,previous),"medals":maxi(menu.medals,int(stats.medals))}
    else:
        stats.merge({"zone":zone,"flag":flag,"arts":arts,"paper":paper,"pages":page_count(),
            "hits":hits,"falls":falls,"elapsed":elapsed,"taken":taken,"chain":best_chain,
            "hearts":maxi(1,player.health),"dew":dew},true)
    stats.album = album
    profile.data.river = stats
    if not profile.save():
        say("存档未写入，请检查可用空间",4)

func _action(a: String):
    match a:
        "pause":
            if menu.visible or scroll.visible or letter.visible or finished:
                return
            jump_left = 0
            punch_buffer = 0
            _save()
            ui.hide()
            menu.chapter.text = "一苇渡江    " + Map.NAMES[zone]
            var abilities := "踏云%s    回澜%s    诗笺 %d/3" % ["已得" if arts&1 else "未得","已得" if arts&2 else "未得",page_count()]
            menu.present("pause","歇脚",abilities,profile.warning if profile.warning else _goal(),
                [["继续","resume"],["离开诗境" if bookmark else ("回渡口" if zone in [Map.SKY,Map.CAVE] else "重试本段"),"back"],["行囊","bag"]])
        "bag":
            menu.present("bag","行囊","早发白帝城    已收 %d/4 句" % letter.line_count(album),
                "完成诗境或踏亮云栈诗台，补全诗卷",
                [["诗卷","album"],["返回首页","home"],["返回","pause"]])
        "back":
            if bookmark:
                _leave_poem(false)
            elif zone in [Map.SKY,Map.CAVE]:
                enter(Map.FORK)
            else:
                falls += 1
                player.health = MAX_HP
                enter(zone,flag)
            ui.show()
        "resume":
            ui.show()
        "album":
            letter.present("album",album)
        "restart":
            menu.present("restart","重走水路","从芦岸重新开始？","本局进度会重置，最佳成绩保留", [["取消","pause"],["重新开始","new"]])
        "new":
            profile.data.river = {"best":profile.data.river.best,"medals":profile.data.river.medals,"album":album}
            profile.save()
            get_tree().reload_current_scene.call_deferred()
        "home":
            get_tree().change_scene_to_file.call_deferred("res://scenes/main/adventure.tscn")
        "settings","music","wind":
            effects.mix(not effects.music_on if a=="music" else effects.music_on,not effects.wind_on if a=="wind" else effects.wind_on)
            profile.data.music = effects.music_on
            profile.data.wind = effects.wind_on
            _save()
            menu.present("settings","设置","点卷轴蓄力，空中点拳飞渡","八滴露水回一格体力",
                [["声音设置","sound"],["重新开始","restart"],["返回","pause"]])
        "sound","mute":
            if a=="mute":
                effects.toggle()
                profile.data.muted = effects.muted
                _save()
            menu.present("settings","声音","竹径小调    江上清风","设置在本机保留",
                [["开启声音" if effects.muted else "静音","mute"],["返回","pause"]])

func _answer(solved: bool):
    if solved:
        player.charged = true
        ui.set_charged(true)
        effects.play("charge")
        say("竹影拳蓄满    下次出拳破甲",1.3)
    ui.show()

func say(text: String, seconds:=1.5):
    message = text
    message_left = seconds

func enter(next: int, checkpoint:=0):
    for platform in land:
        platform.body.queue_free()
        platform.shape.set_deferred("disabled",true)
    land.clear()
    zone = next
    area = Map.room(zone)
    flag = checkpoint
    var point: Array = area.spawn if flag == 0 else area.flags[flag-1]
    spawn = Vector2(point[0],point[1])
    for row in area.land:
        var body := StaticBody2D.new()
        var shape := CollisionShape2D.new()
        var tile := RectangleShape2D.new()
        tile.size = Vector2(row[1]-row[0],24)
        shape.shape = tile
        shape.one_way_collision = true
        body.add_child(shape)
        body.position = Vector2((row[0]+row[1])*0.5,row[2]+12)
        add_child(body)
        land.append({"body":body,"shape":shape,"x":row[0],"end":row[1],"y":float(row[2]),"base":row[2],
            "verse":row[4] if row.size()>4 else -1,"type":row[3] if row.size()>3 else "rock","timer":-1.0})
    clock = 0
    saved_by_cloud = false
    wave_grace = 1.5 if paper&4 else 0.0
    wall = -130
    wave_started = false
    chase_stage = 0
    drum_wind = false
    arrival = 0.0
    tide_braked = false
    tide_close = false
    spent.clear()
    bells.clear()
    kite_guard = zone==Map.BEAST and "sky_kites" in taken
    fight.setup(area.get("enemies",[]))
    _stand()
    ui.get_node("CourtTitle").text = Map.NAMES[zone]
    message_left = 0
    scroll.start_with(["春晓","登鹳雀楼","登鹳雀楼","静夜思","江雪","鹿柴","春晓","","登鹳雀楼","鹿柴","江雪"][zone])
    _save()
    _hud()

func _stand():
    verse_step = 0
    kite_step = 0
    sailing = false
    player.position = spawn
    player.velocity = Vector2.ZERO
    rising_jump = false
    lead = 0.0
    camera.offset = Vector2.ZERO
    player.reset_fight()
    player.charged = false
    ui.set_charged(false)
    facing = 1
    player.sprite.flip_h = false
    jump_left = 0
    grace = 0
    punch_buffer = 0
    dash = 0
    fist = 0
    cooldown = 0
    stun = 0
    slow = 0
    shake = 0
    chain = 0
    land_index = -1
    blink = 0
    shield = 1.0
    air_step = bool(arts & Map.CLOUD)
    dash_ready = true
    trail.clear()
    sparks.clear()
    landing = 0
    hit_marks.clear()
    player.sprite.scale = Vector2.ONE*0.5
    player.sprite.speed_scale = 1
    player.sprite.rotation = 0
    camera.position = Vector2(_focus(),410)
    art.queue_redraw()

func _focus() -> float:
    if zone==Map.FORK:
        return clampf(player.position.x, minf(area.width*0.5,span*0.41), maxf(area.width*0.5,area.width-span*0.41))
    var edge := minf(area.width/2.0,span*0.342)
    return clampf(player.position.x + lead,edge,area.width-edge)

func burst(pos: Vector2, color: Color, amount:=8):
    for i in amount:
        var v := Vector2.from_angle(i * TAU/amount)*randf_range(85,270)
        sparks.append({"pos":pos,"v":v,"life":randf_range(0.19,0.42),"color":color})

func impact(pos: Vector2, big:=false):
    shake = maxf(shake, 7.0 if big else 3.0)
    slow = maxf(slow, 0.055 if big else 0.032)
    hit_marks.append({"at":pos,"big":big,"age":0.0})
    burst(pos,GOLD,10 if big else 5)
    if big:
        if OS.get_name()=="iOS" and not effects.muted:
            Input.vibrate_handheld(24)
        for i in 6:
            var v := Vector2(facing*randf_range(320,540),randf_range(-145,145))
            sparks.append({"pos":pos,"v":v,"life":0.20,"color":JADE})
    effects.play("hit")

func hurt(direction: int):
    if shield > 0 or dash > 0:
        return
    if kite_guard:
        kite_guard = false
        shield = 1.35
        effects.play("bell")
        burst(player.position+Vector2.UP*60,JADE,16)
        say("纸鸢护身    挡下一击",1.1)
        return
    hits += 1
    player.health -= 1
    shield = 1.35
    blink = 1.35
    chain = 0
    stun = 0.16
    knock = direction * 300.0
    player.velocity.y = -235
    shake = 10
    fist = 0
    effects.play("hurt")
    burst(player.position+Vector2.UP*60,Color("#ff7a53"))
    if player.health <= 0:
        _retry()

func _retry():
    falls += 1
    player.health = MAX_HP
    enter(zone,flag)
    say("渡灯重燃    再来一次",1)

func _fall():
    if paper&1 and not bookmark and zone!=Map.FLOOD and not saved_by_cloud:
        saved_by_cloud = true
        _stand()
        say("彩云护送    此段免一次落水",1.3)
        return
    if zone == Map.FLOOD:
        _retry()
        say("连跳后出拳    甩开墨潮")
        return
    player.health -= 1
    hits += 1
    effects.play("hurt")
    if player.health <= 0:
        _retry()
    else:
        falls += 1
        _stand()
        var advice := "按住跳远    半空出拳越过断岸"
        match zone:
            Map.SKY: advice = "踩鼓自动弹高    推住方向"
            Map.RIDGE,Map.SAIL: advice = "碰到风珠再按拳    可连续飞渡"
            Map.CLOUDS: advice = "踏上碎台就向左跳"
            Map.CAVE: advice = "向右飞拳过缺口    落地再跳"
        say(advice,1.8)

func _win():
    finished = true
    effects.play("clear")
    ui.hide()
    menu.medals = 1 + int(paper==7) + int(hits==0 and falls==0)
    _save()
    player.velocity = Vector2.ZERO
    player.sprite.flip_h = false
    player.sprite.play(&"idle")
    player.sprite.modulate = Color.WHITE
    camera.offset = Vector2.ZERO
    trail.clear()
    sparks.clear()
    landing = 0
    hit_marks.clear()
    player.sprite.scale = Vector2.ONE*0.5
    player.sprite.speed_scale = 1
    player.sprite.rotation = 0
    fight.shots.clear()
    fist = 0

func _finish_arrival():
    arrival = ARRIVAL_TIME
    letter.present("end",album)

func _input(event: InputEvent):
    if not finished or arrival<0.25 or arrival>=ARRIVAL_TIME:
        return
    if ((event is InputEventScreenTouch and event.pressed and not event.canceled)
            or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)
            or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER])):
        get_viewport().set_input_as_handled()
        _finish_arrival()

func _arrival_tick(dt: float):
    arrival += dt
    clock += dt
    camera.position = camera.position.lerp(Vector2(area.exits[0][0],420),minf(1,dt*4))
    art.queue_redraw()
    if arrival>=ARRIVAL_TIME:
        _finish_arrival()

func _chase(dt: float) -> bool:
    var x: float = player.position.x
    var next := 3 if x>=3180 else 2 if x>=1700 else 1 if x>355 else 0
    if next>chase_stage:
        chase_stage = next
        wave_started = true
        ui.get_node("CourtTitle").text = ["追舟","碎岸","借风","冲舟"][chase_stage]
        message_left = 0
    if wave_started and wave_grace>0:
        wave_grace = maxf(0,wave_grace-dt)
    elif wave_started:
        wall += dt * maxf(TIDE_SPEED[chase_stage],(x-wall-510)*1.5)
    var gap := x-wall-40
    if gap<235 and not tide_close:
        tide_close = true
        effects.play("warning")
    elif gap>335:
        tide_close = false
    return gap<0

func _results():
    menu.chapter.text = "一苇渡江    信已送达"
    menu.present("won","轻舟已过","%d 分 %02d 秒    诗笺 %d/3" % [int(elapsed/60),int(elapsed)%60,page_count()],
        "受伤 %d    重试 %d    最长接力 %d" % [hits,falls,best_chain], [["再渡一次","new"],["返回首页","home"],["诗卷","album"]])

func _tiles(dt: float):
    for p in land:
        if p.type == "lift":
            var y: float = p.base + 67*sin(clock*2)
            if player.is_on_floor() and land_index >= 0 and land[land_index].body == p.body:
                player.position.y += y-p.y
            p.y = y
            p.body.position.y = y+12
        if p.type == "crack" and p.timer >= 0:
            p.timer += dt
            if p.timer >= 2.3:
                p.timer = -1
                p.shape.disabled = false
            elif p.timer >= 0.68 and not p.shape.disabled:
                p.shape.disabled = true
                burst(Vector2(p.body.position.x,p.y),GOLD)

func spring(speed: float):
    rising_jump = false
    player.velocity.y = -speed
    dash = 0
    grace = 0
    jump_left = 0
    air_step = bool(arts&1)
    dash_ready = true
    chain += 1
    best_chain = maxi(chain,best_chain)
    burst(player.position,JADE,12)
    effects.play("jump")

func _read_stone(index: int):
    if index!=verse_step:
        if index>verse_step:
            say("先踏「%s」"%Map.LINE[verse_step],1.0)
        return
    verse_step += 1
    effects.play("bell")
    burst(player.position,GOLD,14)
    if verse_step==Map.LINE.size():
        album |= 8
        _save()
        say("千里江陵一日还    点拳乘风",3.0)
    else:
        say("再向左跳    寻「%s」"%Map.LINE[verse_step],1.3)

func _movement(dt: float):
    var ground: bool = player.is_on_floor() and player.velocity.y >= 0
    if ground:
        grace = 0.10
        air_step = bool(arts & 1)
        dash_ready = true
    else:
        grace = maxf(0,grace-dt)
    stun = maxf(0,stun-dt)
    cooldown = maxf(0,cooldown-dt)
    fist = maxf(0,fist-dt)
    dash = maxf(0,dash-dt)
    if sailing and player.position.x>=3950:
        sailing = false
        dash = 0
        shield = maxf(shield,1.35)
        burst(player.position,JADE,16)
    var axis := Input.get_axis("move_left","move_right")
    var on_last_stone: bool = land_index>=0 and land[land_index].verse==Map.LINE.size()-1
    if ground and verse_step==Map.LINE.size() and on_last_stone and punch_buffer>0:
        sailing = true
        swing += 1
        strong = false
        facing = 1
        dash = 2.0
        dash_ready = false
        jump_left = 0
        punch_buffer = 0
        effects.play("wave")
        say("千里江陵一日还",1.45)
    if axis != 0 and dash == 0 and stun == 0:
        facing = int(signf(axis))
    if jump_left > 0 and (ground or grace>0 or air_step) and stun == 0 and dash == 0:
        var second := not ground and grace <= 0
        if second:
            air_step = false
        rising_jump = true
        player.velocity.y = -722 if second else -752
        ground = false
        grace = 0
        jump_left = 0
        burst(player.position,JADE if second else GOLD)
        effects.play("jump")
    if stun <= 0 and punch_buffer>0 and dash<=0 and (cooldown<=0 or (not ground and dash_ready)):
        if axis==0 and queued_face!=0:
            facing = queued_face
        strong = player.charged
        if strong:
            player.charged = false
            ui.set_charged(false)
        punch_buffer = 0
        cooldown = 0.285
        fist = 0.208
        swing += 1
        if not ground and dash_ready:
            dash_ready = false
            dash = 0.184
            grace = 0
            effects.play("wave")
        elif strong or (arts&Map.WAVE and ground):
            if not fight.parry():
                fight.send(player.position-Vector2(0,61),facing,strong)
                effects.play("wave")
    # Trim only deliberate jumps. Drums and enemy rebounds keep their launch.
    if rising_jump and (dash>0 or player.velocity.y>=0 or stun>0):
        rising_jump = false
    if rising_jump and not Input.is_action_pressed("jump"):
        player.velocity.y = maxf(player.velocity.y, -550)
        rising_jump = false
    if dash>0:
        player.velocity = Vector2(1240*facing,-48 if sailing else 0)
        if sailing:
            fist = 0.12
        trail.append([player.position,facing,0.18])
    else:
        player.velocity.x = knock * stun/0.16 if stun>0 else RUN * axis
        player.velocity.y = minf(1090,player.velocity.y+FALL*dt)
    var fall_speed: float = player.velocity.y
    player.move_and_slide()
    player.position.x = clampf(player.position.x,62,area.width-55)
    player.position.y = maxf(135,player.position.y)
    land_index = -1
    if player.is_on_floor():
        if not ground:
            if fall_speed>340:
                landing = 0.18
                landing_at = player.position
            burst(player.position,Color("#d6fff3"),4)
            chain = 0
        for i in land.size():
            var p: Dictionary = land[i]
            if absf(player.position.y-p.y)>3 or player.position.x<p.x-34 or player.position.x>p.end+34:
                continue
            land_index = i
            if p.type=="crack" and p.timer<0:
                p.timer = 0.0
            if p.type=="verse" and not ground:
                _read_stone(p.verse)
            if p.type=="bell" and fight.guarded() and i not in bells:
                bells.append(i)
                burst(Vector2((p.x+p.end)/2,p.y-145),GOLD,14)
                effects.play("bell")
                if bells.size()==2:
                    player.health = mini(MAX_HP,player.health+2)
                    shield = maxf(shield,4.0)
                    say("双铃共鸣    回两心，护身四秒",1.45)
                else:
                    say("再登另一座铃台    回血护身",1.35)
            if p.type=="drum":
                spring(965)
                if zone==Map.FLOOD and not drum_wind:
                    drum_wind = true
                    wall -= 210
                    burst(player.position,JADE,20)
                    say("鼓风退潮    跃上高台",0.86)
            break
    player.sprite.flip_h = facing < 0
    player.sprite.modulate = Color("#ffbc99",0.55) if blink>0 and int(blink*12)%2 else Color.WHITE
    player.sprite.rotation = 0.24*facing if dash>0 else (-0.2*facing if stun>0 else 0.0)
    var compression := sin(PI*landing/0.18) if player.is_on_floor() and dash<=0 else 0.0
    player.sprite.scale = Vector2(1.0+0.055*compression,1.0-0.095*compression)*0.5
    player.sprite.speed_scale = 1.0
    if fist>0:
        player.sprite.play(&"attack")
        player.sprite.pause()
        player.sprite.frame = clampi(1+int((0.208-fist)*20),1,4)
    else:
        if player.is_on_floor() and axis:
            player.sprite.speed_scale = lerpf(0.55,1.13,absf(axis))
        player.sprite.play((&"jump" if player.velocity.y<0 else &"fall") if not player.is_on_floor() else (&"run" if axis else &"idle"))

func near(row: Array, r: float) -> bool:
    return (player.position-Vector2(0,62)).distance_to(Vector2(row[0],row[1])) < r

func _kite_relay():
    if "sky_kites" in taken:
        return
    if player.is_on_floor():
        kite_step = 0
        return
    if dash<=0 or facing<0 or not near(area.kites[kite_step],102):
        return
    var target: Array = area.kites[kite_step]
    kite_step += 1
    chain += 1
    best_chain = maxi(chain,best_chain)
    dash = 0
    cooldown = 0
    dash_ready = true
    player.velocity.y = -405
    effects.play("charge")
    burst(Vector2(target[0],target[1]),JADE,16)
    if kite_step==area.kites.size():
        taken.append("sky_kites")
        effects.play("bell")
        say("再飞一拳上岸    镇水台可挡一击",2.3)
        _save()
    else:
        say("纸鸢 %d / 3    下落时再飞拳"%kite_step,0.56)

func _gather():
    if area.has("kites"):
        _kite_relay()
    # Upper and lower cave routes share a safe respawn on the floor.
    if area.has("lantern") and not "cave_light" in taken and near(area.lantern,90) and player.is_on_floor():
        taken.append("cave_light")
        player.health = MAX_HP
        shield = maxf(shield,4.0)
        flag = 1
        spawn = Vector2(area.flags[0][0],area.flags[0][1])
        burst(player.position+Vector2.UP*65,GOLD,22)
        effects.play("bell")
        say("明灯照路    回满体力，渡灯已亮",1.6)
        _save()
    for row in area.get("orbs",[]):
        if spent.get(row[0],0)>clock or not near(row,105):
            continue
        spent[row[0]] = clock+0.8
        if zone==Map.SAIL:
            dash = 0
            player.velocity.y = -165
            air_step = true
        dash_ready = true
        cooldown = 0
        if zone!=Map.SAIL:
            player.velocity.y = minf(player.velocity.y,-350)
        chain += 1
        best_chain = maxi(chain,best_chain)
        effects.play("charge")
        burst(Vector2(row[0],row[1]),JADE,16)
        if zone==Map.FLOOD and not tide_braked:
            tide_braked = true
            wave_grace += 0.88
            say("风珠定潮！再出拳冲向舟头",1.1)
        else:
            say("借风！可再次飞拳",0.75)
    for d in area.get("dew",[]):
        var key := "%d-%d" % [zone,d[0]]
        if key in taken or not near(d,78):
            continue
        taken.append(key)
        dew = (dew+1)%8
        effects.play("seal")
        burst(Vector2(d[0],d[1]),GOLD,5)
        if dew==0:
            player.health = mini(player.health+1,MAX_HP)
            shield = maxf(shield,2.0)
            say("露水成珠    回一心，护身两秒",1.1)
    var flags: Array = area.get("flags",[])
    # A long jump can skip a lamp. Never send a runner back past a later landing.
    for index in range(flags.size()-1,flag-1,-1):
        if not near(flags[index],109) or not player.is_on_floor():
            continue
        spawn = Vector2(flags[index][0],flags[index][1])
        flag = index+1
        effects.play("bell")
        say("二段跳接飞拳    连击三鸢得护身" if zone==Map.RIDGE and flag==3 else "渡灯已点亮",1.3)
        _save()
        break

func _poem_at_feet() -> int:
    for row in area.get("pages",[]):
        if not (paper & (1<<int(row[2]))) and near(row,96) and player.is_on_floor():
            return row[2]
    return -1

func _visit_poem(index: int):
    _save()
    bookmark = {"zone":zone,"flag":flag,"pos":player.position,"health":player.health,
        "enemies":fight.enemies.duplicate(true),"cloud":saved_by_cloud,"slot":index}
    player.health = MAX_HP
    enter(Map.CLOUDS+index)

func _leave_poem(won: bool):
    var back := bookmark
    bookmark = {}
    if won:
        paper |= 1<<int(back.slot)
        album |= paper
    player.health = MAX_HP if won else back.health
    enter(back.zone,back.flag)
    saved_by_cloud = back.cloud
    fight.enemies = back.enemies
    player.position = back.pos
    camera.position = Vector2(_focus(),410-clampf(347-player.position.y,0,172))
    if won:
        burst(player.position,GOLD,20)
        say(["彩云护身    每段免一次落水","回声入拳    反弹威力增强","轻舟破浪    墨潮慢来一息"][back.slot],2.5)
    else:
        say("已回主路    仍可再试")

func locked(to: int) -> bool:
    if zone == Map.FORK:
        return (to==Map.SKY and (arts&1)!=0) or (to==Map.CAVE and (arts&2)!=0) or (to==Map.RIDGE and arts!=3)
    return fight.guarded()

func _doors():
    for gate in area.exits:
        if absf(player.position.x-gate[0])>67 or absf(player.position.y-gate[1])>10 or not player.is_on_floor():
            continue
        if locked(gate[2]):
            continue
        effects.play("bell")
        if bookmark:
            _leave_poem(true)
            return
        var leaving := zone
        if leaving==Map.SKY:
            arts |= Map.CLOUD
        if leaving==Map.CAVE:
            arts |= Map.WAVE
        player.health = MAX_HP
        if gate[2]==Map.BOAT:
            _win()
            return
        enter(gate[2])
        if gate[2]==Map.FORK and arts==3:
            say("双铃唤醒镇水狮    连跳登高去敲渡钟",2.4)
        elif gate[2]==Map.FORK and leaving==Map.BANK:
            say("渡索断了    去两岸各取一铃",2.1)
        elif gate[2]==Map.BEAST and kite_guard:
            say("纸鸢护身    可挡一次伤害",1.25)
        elif gate[2]==Map.FLOOD:
            say("渡钟响了    带信追上最后一船",2.2)
        elif leaving==Map.SKY:
            say("踏云已得    空中再点跳跃",2.4)
        if leaving==Map.CAVE:
            say("回澜已得    在地上出拳发射气刃",2.4)
        return

func _goal() -> String:
    var x: float = player.position.x
    match zone:
        Map.CLOUDS:
            return "彩云间    先向右登高，再折向左"
        Map.ECHO:
            return "猿声谷    反弹金球敲钟 %d / 3" % mini(3,fight.counters) if fight.guarded() else "回声已齐    向右取笺"
        Map.SAIL:
            return "万重山    碰风珠，接连出飞拳"
        Map.BANK:
            if x<660:
                return "向右跑    轻点小跳，按住跳远"
            if x<1220:
                return "踩头能弹起，地上出拳能击退"
            if x<1940:
                return "起跳后滑到拳键，或点拳飞渡" if OS.has_feature("mobile") else "跳到半空点拳头，向前飞渡"
            return "沿露珠去双铃渡    集八滴回血"
        Map.FORK:
            if arts==3:
                return "双铃齐鸣！原地连跳两次登高"
            if arts==Map.CLOUD:
                return "向右进灯窟    迎着灯弹出拳"
            if arts==Map.WAVE:
                return "向左进云栈    踩鼓登高"
            return "往左学二段跳    往右学气刃"
        Map.SKY:
            if land_index>=0 and land[land_index].verse>=0:
                return "点拳乘风过云栈" if verse_step==3 else "依次踏亮    千里 · 江陵 · 一日还"
            if x>2820 and x<3110:
                return "向右过桥    回跳左上方寻诗"
            if x<1140 or (x>2190 and x<2800):
                return "落在红鼓上    借力弹上云栈"
            if x>3770:
                return "穿过铃门    习得踏云"
            return "碰到青色风珠    可再出飞拳"
        Map.CAVE:
            if x>1200 and x<2200 and player.position.y<480 and not "cave_light" in taken:
                return "连跳走上层取明灯    失手可走下层"
            if x<1460:
                return "迎着灯弹按拳反打，也能跳过"
            if x<2240:
                return "下路迎击灯弹    上路跳过面具"
            if fight.guarded():
                return "镇灯将    反弹金球，跳过冲撞"
            return "水铃已开    右行取回澜"
        Map.RIDGE:
            if x<915:
                return "跳到最高处再跳一次，越上断崖"
            if x<2360:
                return "裂纹石会坠落，接连起跳"
            if x<3450:
                return "二段跳接飞拳    碰风珠再点拳"
            if 4850<x and x<6500 and not "sky_kites" in taken:
                return "二段跳接飞拳打纸鸢    下层走石桥" if kite_step==0 else "下落再出拳    连打三只纸鸢"
            return "向右去敲渡钟"
        Map.BEAST:
            return fight.tip()
        _:
            if not wave_started:
                return "起跑后墨潮追来    看准碎台再出发"
            if tide_close:
                return "墨潮近身！向右飞拳"
            if x>3980:
                return "轻舟在前    跑向船帆"
            if x>2700:
                return "高跳越过    或下落碰风珠定潮"
            if x>1650:
                return "踏红鼓借力    越过浪头"
            return "墨潮来了！向右跑，别停下"

func _hud():
    var airborne: bool = not player.is_on_floor() and stun<=0 and dash<=0 and not finished
    ui.show_air_actions(airborne and dash_ready,airborne and air_step)
    hint.text = message if message_left>0 else _goal()
    var scroll_id := _poem_at_feet()
    if scroll_id>=0:
        hint.text = "点卷轴入诗境    "+Map.PAGES[scroll_id]
    meter.text = "心 %d / 5    露 %d / 8    笺 %d" % [player.health,dew,page_count()]
    var torso := player.get_global_transform_with_canvas()*Vector2(0,-60)-ui.position

    hint.modulate.a = smoothstep(100.0,186.0,torso.y)
    var actors := [torso]
    var transform := get_viewport().canvas_transform
    for foe in fight.enemies:
        if foe.hp>0:
            actors.append(transform*(foe.at-Vector2(0,64))-ui.position)
    for ball in fight.shots:
        actors.append(transform*ball.pos-ui.position)
    var pad_distance := 9999.0
    for pos in actors:
        pad_distance = minf(pad_distance,pos.distance_to(ui.pad_center()))
    ui.fade_pad_near(pad_distance)
    for key in ["jump","attack","skill"]:
        var control: Button = ui.get_node(key)
        var closest := 9999.0
        for pos in actors:
            closest = minf(closest,pos.distance_to(control.get_rect().get_center()))
        # Keep ready moves readable when an enemy passes under the button.
        var ready: bool = airborne and ((key=="attack" and dash_ready) or (key=="jump" and air_step))
        control.modulate.a = lerpf(0.62 if ready else 0.16,1,smoothstep(67,157,closest))
    ui.get_node("skill").icon = TouchControls.SCROLL if scroll_id>=0 or not player.charged else TouchControls.FIST
    ui.get_node("skill").modulate = Color("#ffdd82") if scroll_id>=0 else Color(1,1,1,ui.get_node("skill").modulate.a)
    art.queue_redraw()

func _physics_process(dt: float):
    if finished and arrival<ARRIVAL_TIME:
        _arrival_tick(dt)
        return
    if finished or menu.visible or scroll.visible or letter.visible:
        return
    if Input.is_action_just_pressed("skill") and _poem_at_feet()>=0:
        _visit_poem(_poem_at_feet())
        return
    if Input.is_action_just_pressed("skill") and not player.charged:
        jump_left = 0
        punch_buffer = 0
        ui.hide()
        scroll.open()
        return
    # Capture taps even during hit stop. Only gameplay ticks age the queue.
    if Input.is_action_just_pressed("jump"):
        jump_left = 0.135
    if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("skill"):
        queued_face = int(signf(Input.get_axis("move_left","move_right")))
        punch_buffer = 0.15
    if slow>0:
        slow -= dt
        return
    landing = maxf(0,landing-dt)
    for mark in hit_marks:
        mark.age += dt
    while not hit_marks.is_empty() and hit_marks[0].age>=0.17:
        hit_marks.pop_front()
    elapsed += dt
    clock += dt
    shield = maxf(0,shield-dt)
    blink = maxf(0,blink-dt)
    message_left = maxf(0,message_left-dt)
    _tiles(dt)
    _movement(dt)
    jump_left = maxf(0,jump_left-dt)
    punch_buffer = maxf(0,punch_buffer-dt)
    if zone==Map.FLOOD and _chase(dt):
        _fall()
        return
    if player.position.y > 794:
        _fall()
        return
    _gather()
    fight.tick(dt)
    _doors()
    for s in sparks:
        s.pos += s.v*dt
        s.v.y += dt*530
        s.life -= dt
    sparks = sparks.filter(func(s): return s.life>0)
    for t in trail:
        t[2] -= dt
    trail = trail.filter(func(t): return t[2]>0)
    var look := clampf(player.velocity.x / RUN,-1.0,1.0)
    var desired := look * minf(span * 0.09, 152.0) if stun==0 else 0.0
    lead = move_toward(lead, desired, dt * (520 if absf(look)>0.1 else 230))
    camera.position.x = lerpf(camera.position.x,_focus(),minf(1,dt*9))
    # Only the upper terraces need vertical tracking. Keep takeoff and landing
    # stable on the low route while reserving space below the hint ribbon.
    var rise := clampf(347-player.position.y,0,172)
    var focus_y := lerpf(camera.position.y,410-rise,minf(1,dt*10))
    camera.position.y = minf(focus_y,player.position.y+145)
    camera.offset = Vector2(sin(clock*77),cos(clock*99))*shake
    shake = maxf(0,shake-65*dt)
    _hud()
