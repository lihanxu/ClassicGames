extends "res://scripts/main.gd"

enum Step { PATH, POST, TRAIL, LOOKOUT, VERSE, CRANE, BADGER, PUPPET, GUARD, EXIT }
const TrialDefinition := preload("res://scripts/trial_definition.gd")
@export var trial: TrialDefinition
const MENU := ["回到首页", "home"]

var menu := preload("res://scripts/trial_menu.gd").new()
const Lookout := preload("res://scripts/lookout.gd")
var lookout: Lookout
var page := 0
var root_step: StaticBody2D
var mentor: StaticBody2D
var stationary := 0.0
var last_feet := Vector2.ZERO
var first_clear := false
var puppet := preload("res://scripts/puppet.gd").new()
var guardian := preload("res://scripts/guardian.gd").new()
var path := preload("res://scripts/trial_path.gd").new()
var effects := preload("res://scripts/trial_audio.gd").new()
var sound_button: Button
var guard_combo := 0
var combo_left := 0.0
var step := Step.POST
var clock := 0.0
var elapsed := 0.0
var attempts := 0
var hurt := 0
var immune := 0.0
var saved: Array[bool] = []
var pulse := -1.0
var high_pulse := false
const PoemWalk := preload("res://scripts/poem_walk.gd")
var walk: PoemWalk
const Sentry := preload("res://scripts/clockwork.gd")
var crane: Sentry
var badger: Sentry
const WAVE_SPEED := 420.0
const WAVE_REACH := 48.0
const JUMP_MARK := 187.0
const MARK_HALF := 34.0
const CLIMB_MARK := 510.0
var cooldown := 0.0
var hint: Label
var lives: Label
var pause_button: Button
var notice := ""
var notice_left := 0.0
var started := false
var legacy := false
var profile := preload("res://scripts/trial_progress.gd").new()
var record: Dictionary
var reading := 0
var chapters: Array = []

func _ready():
    var problem := trial.validate() if trial else "缺少关卡配置"
    if problem.is_empty() and not scroll.start_with(trial.first_poem):
        problem = "找不到引导诗 " + trial.first_poem
    if not problem.is_empty():
        push_error(scene_file_path + " " + problem)
        process_mode = PROCESS_MODE_DISABLED
        return
    saved.resize(trial.seals.size())
    saved.fill(false)
    cooldown = trial.first_wave_delay
    court_width = trial.length
    training_dummy.position.x = trial.post_x
    $Terrain/Floor.shape = $Terrain/Floor.shape.duplicate()
    $Terrain/Floor.shape.size.x = court_width
    $Terrain/Floor.position.x = court_width / 2.0
    $Terrain/Right.position.x = court_width - 12
    var court := $BambooCourt
    for branch in ["Forest", "Near"]:
        var layer := court.get_node(branch)
        for x in range(3290, court_width, 550):
            var grove := layer.get_node("East").duplicate() as Sprite2D
            grove.position.x = x + (155 if branch == "Near" else -280)
            grove.flip_h = (x - 3290) % 1100 == 0
            layer.add_child(grove)
    court.get_node("EastBanner").position.x = trial.guard_start - 20
    if trial.high_guard:
        court.get_node("EastBanner").hide()
    var wind := court.get_node("Wind").duplicate() as Node2D
    wind.position.x = 3200
    court.add_child(wind)
    super()
    if get_tree().has_meta("pending_trial_profile"):
        profile = get_tree().get_meta("pending_trial_profile")
    else:
        profile.open(get_tree())
    record = profile.route(trial.id)
    if trial.verse_x > 0:
        _upgrade_route()
    if record.best > 0:
        get_tree().set_meta(trial.best_key(), int(record.best))
    get_tree().set_meta("trial_muted", profile.data.muted)
    scroll.answered.connect(_remember)
    add_child(effects)
    effects.mix(profile.data.get("music", true), profile.data.get("wind", true))
    player.sprite.animation_changed.connect(func():
        if player.sprite.animation == &"jump":
            effects.play("jump"))
    player.charge_changed.connect(func(ready):
        if ready:
            effects.play("charge")
        elif started:
            _checkpoint())
    training_dummy.streak_changed.connect(func(count, _duration):
        if count > 0:
            effects.play("hit"))
    path.level = self
    add_child(path)
    if not trial.letter.is_empty():
        mentor = preload("res://scripts/guardian.gd").new()
        mentor.teaching = true
        mentor.shield = false
        mentor.scale = Vector2.ONE * 0.82
        mentor.position = Vector2(trial.post_x + 118, floor_y)
        add_child(mentor)
        mentor.collision_layer = 0
        player.punch_missed.connect(_missed)
    if trial.lookout_x > 0:
        lookout = Lookout.new()
        lookout.position = Vector2(trial.lookout_x, floor_y)
        add_child(lookout)
    if trial.verse_x > 0:
        walk = PoemWalk.new()
        walk.level = self
        add_child(walk)
        crane = _add_sentry(trial.crane_x, true)
        badger = _add_sentry(trial.badger_x, false)
    if trial.puppet_x > 0:
        add_child(puppet)
        puppet.position = Vector2(trial.puppet_x, 660)
        puppet.windup.connect(func(): effects.play("warning"))
        puppet.sweep.connect(_sweep)
        puppet.blocked.connect(func(): _notify("等木偶收招，再出拳！", 0.65))
        puppet.struck.connect(_puppet_hit)
    else:
        puppet.free()
    guardian.changing_style = trial.high_guard
    guardian.max_hp = trial.guard_hp
    add_child(guardian)
    guardian.reset()
    player.z_index = 1
    guardian.position = Vector2(trial.boss_x,660)
    guardian.struck.connect(_on_guard_hit)
    guardian.blocked.connect(func():
        if guardian.parrying:
            _notify("看清掌势，等师父收招", 0.5)
        else:
            _notify("灵盾挡住了！点卷轴答题，再出拳"))
    $HUD.add_child(menu)
    menu.chapter.text = trial.chapter
    menu.selected.connect(_action)
    _build_status()
    menu.fit(Rect2(ui.position,ui.size))
    if get_tree().has_meta("replay_trial"):
        get_tree().remove_meta("replay_trial")
        _action("start")
    else:
        _home()

func _apply_layout(view: Vector2, safe: Rect2) -> void:
    super(view, safe)
    if menu.is_inside_tree():
        menu.fit(safe)

func _build_status():
    hint = _label(ui, "", Rect2(-266, 96, 532, 53), 26)
    hint.name = "Objective"
    hint.set_anchors_preset(Control.PRESET_CENTER_TOP, true)
    hint.add_theme_stylebox_override("normal", _style(Color("#113933ed"), 19, 2))
    lives = _label(ui, "", Rect2(28, 90, 174, 46), 24)
    lives.add_theme_stylebox_override("normal", _style(Color("#933517ed"), 12))
    pause_button = Button.new()
    pause_button.accessibility_name = "暂停"
    pause_button.expand_icon = true
    pause_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_button.icon = preload("res://assets/controls/pause.svg")
    pause_button.position = Vector2(-152, 24)
    pause_button.size = Vector2(124,64)
    pause_button.focus_mode = Control.FOCUS_NONE
    for state in ["normal", "pressed", "hover"]:
        var style := _style(Color("#218779d9") if state == "pressed" else Color("#092c2d91"), 32, 2)
        style.border_color = TouchControls.IVORY if state == "pressed" else TouchControls.RIM
        style.shadow_size = 0
        style.set_content_margin_all(11)
        pause_button.add_theme_stylebox_override(state, style)
    ui.add_child(pause_button)
    pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT, true)
    pause_button.pressed.connect(_action.bind("pause"))
    sound_button = pause_button.duplicate(0) as Button
    _update_sound_icon()
    ui.add_child(sound_button)
    sound_button.position = pause_button.position - Vector2(137,0)
    sound_button.pressed.connect(func():
        effects.toggle()
        profile.data.muted = effects.muted
        _checkpoint()
        _update_sound_icon())
    combo_label.position.y = 105
    _update_goal()

func _update_sound_icon():
    sound_button.icon = preload("res://assets/controls/muted.svg") if effects.muted else preload("res://assets/controls/sound.svg")
    sound_button.accessibility_name = "开启音效" if effects.muted else "关闭音效"

func _upgrade_route():
    if record.get("mountain_version", 0) >= 2:
        return
    record.mountain_version = 2
    if record.best > 0:
        record.previous_best = record.best
        record.best = 0
        if get_tree().has_meta(trial.best_key()):
            get_tree().remove_meta(trial.best_key())
    var run: Dictionary = record.run
    if run.get("route") != _original_signature():
        return
    # A player already at the dummy, mentor or gate keeps that milestone.
    run.route = _signature()
    run.lamps = 4 if run.stage in ["PUPPET", "GUARD", "EXIT"] else 0
    run.leaves = 0
    run.legacy = true

func _signature() -> String:
    return _original_signature() + ("/mountain2" if trial.verse_x > 0 else "")

func _original_signature() -> String:
    return "%s/%s/%s/%s" % [trial.seal_text, trial.first_poem, trial.lookout_x > 0, trial.puppet_x > 0]

func _can_continue() -> bool:
    var run: Dictionary = record.run
    if run.get("route") != _signature() or not Step.has(run.get("stage", "")) or run.seals.size() != saved.size():
        return false
    var phase: int = Step[run.stage]
    if phase == Step.PATH and trial.letter.is_empty() or phase == Step.LOOKOUT and not lookout:
        return false
    if phase in [Step.VERSE, Step.CRANE, Step.BADGER] and not walk:
        return false
    if walk and ((phase > Step.VERSE and run.get("lamps", 0) != 4) or (phase == Step.VERSE and run.get("lamps", 0) >= 4)):
        return false
    if phase == Step.PUPPET and trial.puppet_x == 0:
        return false
    if phase > Step.TRAIL and run.seals.has(false):
        return false
    return run.health >= 1 and run.health <= player.max_health

func _write():
    if profile.save():
        if get_tree().has_meta("pending_trial_profile"):
            get_tree().remove_meta("pending_trial_profile")
        profile.warning = ""
    else:
        get_tree().set_meta("pending_trial_profile", profile)
        if not profile.locked:
            profile.warning = "未能保存，退出游戏前请检查可用空间"
        _notify(profile.warning, 3.0)

func _checkpoint():
    if not started:
        return
    var fallen: bool = player.health <= 0
    record.run = {
        "route": _signature(), "stage": Step.keys()[step], "seals": saved.duplicate(),
        "hurt": hurt, "attempts": attempts + int(fallen), "time": elapsed,
        "health": player.max_health if fallen else player.health,
        "charged": player.charged and not fallen, "poem": scroll.VERSES[scroll.verse][0],
        "paper": lookout != null and lookout.page_found,
        "lamps": walk.lit if walk else 0, "leaves": walk.leaves if walk else 0, "legacy": legacy,
    }
    _write()

func _notification(what: int):
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and started and is_node_ready():
        if scroll.visible:
            scroll.interrupt()
        if not menu.visible and what != NOTIFICATION_WM_CLOSE_REQUEST:
            _action("pause")
        else:
            _checkpoint()

func _missed():
    if step == Step.POST and started and absf(player.position.x - trial.post_x) > 110:
        _notify("再靠近木桩一点，拳头才能打到", 1.0)

func _begin_path():
    root_step = preload("res://scripts/trailhead.gd").new()
    root_step.position = Vector2(trial.post_x - 370, floor_y)
    add_child(root_step)
    step = Step.PATH
    player.position = root_step.position - Vector2(284, 0)
    player.get_node("Camera2D").reset_smoothing()
    last_feet = player.position
    _update_goal()

func _remove_post():
    if mentor:
        mentor.hide()
    training_dummy.durability = 0
    training_dummy.get_node("Body").set_deferred("disabled", true)
    training_dummy.hide()
    training_dummy.set_physics_process(false)

func _continue_run():
    var run: Dictionary = record.run
    step = Step[run.stage]
    saved.assign(run.seals)
    legacy = run.get("legacy", false) == true
    if walk:
        walk.lit = int(run.get("lamps",0))
        walk.leaves = int(run.get("leaves",0))
        if step > Step.CRANE:
            crane.retire()
        if step > Step.BADGER:
            badger.retire()
    hurt = int(run.hurt)
    attempts = int(run.attempts)
    elapsed = run.time
    player.health = int(run.health)
    player.charged = run.charged
    _show_charge(player.charged)
    scroll.start_with(run.poem)
    if step > Step.POST:
        _remove_post()
    if lookout:
        lookout.page_found = run.paper
        lookout.read = step > Step.LOOKOUT
    if trial.puppet_x > 0 and step > Step.PUPPET:
        puppet.hp = 0
        puppet.phase = puppet.Phase.DOWN
        puppet.body.set_deferred("disabled", true)
        puppet.hide()
    var x := 640.0
    match step:
        Step.PATH:
            _begin_path()
            x = player.position.x
        Step.TRAIL: x = _trail_spawn()
        Step.LOOKOUT: x = trial.lookout_x - 550
        Step.VERSE: x = trial.verse_x - 350
        Step.CRANE: x = trial.crane_x - 470
        Step.BADGER: x = trial.crane_x + 145
        Step.PUPPET: x = trial.puppet_x - 480
        Step.GUARD: x = trial.guard_start
        Step.EXIT:
            guardian.hp = 0
            guardian.body.set_deferred("disabled", true)
            guardian.hide()
            x = trial.boss_x + 120
    player.position = Vector2(x, floor_y)
    player.get_node("Camera2D").reset_smoothing()
    immune = 1.0
    _update_goal()
    _action("resume")

func _home():
    ui.hide()
    if walk and not get_tree().has_meta("old_trail"):
        menu.chapter.text = "第一关    一苇渡江"
        var route: Dictionary = profile.data.get("river", {})
        var ongoing := route.has("zone")
        var message := "踏云取双铃    赶在墨潮前送信"
        var detail := "左右选路    空中出拳能飞越断岸"
        if ongoing:
            detail = "上回停在%s    诗笺 %d / 3" % [preload("res://scripts/river_map.gd").NAMES[int(route.zone)], int(route.pages)]
        elif route.get("best",0) > 0:
            detail = "渡江最快 %d 秒    最多 %d 枚金印" % [ceili(route.best),int(route.medals)]
        menu.present("start", "功夫学家", message, profile.warning if profile.warning else detail,
            [["继续渡江" if ongoing else "一苇渡江","river"],["竹影三试","classic"],["自由练功","practice"]])
        return
    var line := trial.opening
    var options := [["开始闯关","start"], ["主菜单","title"] if walk else ["自由练功","practice"]]
    if record.medals > 0:
        line = "最快 %02d分%02d秒    最多 %d 枚金印" % [floori(record.best/60.0), int(record.best)%60, record.medals]
        if not record.best:
            line = "山楼新路    金印和收藏已保留"
        options.append(["我的拳谱","book"])
    if _can_continue():
        var names := ["入山","破桩","集印","登高","山楼","纸鹤","花廊","破阵","问武","山门"]
        line = "上次停在%s    字印 %d / %d" % [names[Step[record.run.stage]], record.run.seals.count(true), saved.size()]
        options[0] = ["继续闯关","continue"]
        options.resize(2)
        options.append(["重新开始","restart"])
    elif not record.run.is_empty():
        line = "路线有变，请重新开始本关"
    if not profile.warning.is_empty():
        line = profile.warning
    menu.present("start","功夫学家","破木桩    集字印    战师父",line,options)

func _remember(title: String, correct: bool):
    if not record.poems.has(title):
        record.poems.append(title)
    if not correct:
        record.poems.erase(title)
        record.poems.push_front(title)
    _write()

func _return_to_court(solved: bool):
    super(solved)
    if solved:
        _checkpoint()

func _book():
    chapters.clear()
    if record.medals > 0:
        chapters.append(["竹影拳谱", "蓄力破盾，落地连打三拳", "补全诗句蓄力，靠近对手再出拳"])
    if record.paper:
        chapters.append(["竹影画笺", "风一过，竹影弯下去又弹回来。", "在观景台下拾得"])
    if int(record.get("leaves", 0)) & 1:
        chapters.append(["西檐画笺", "空山不见人，但闻人语响。", "唐    王维《鹿柴》    山楼西檐"])
    if int(record.get("leaves", 0)) & 2:
        chapters.append(["花雨画笺", "夜来风雨声，花落知多少。", "唐    孟浩然《春晓》    鸣涧花廊"])
    for title in record.poems:
        for poem in scroll.VERSES:
            if title == poem[0]:
                chapters.append([title, poem[2] + "，" + poem[3] + "。", "唐    " + poem[1] + "    " + poem[4]])
    if walk and record.get("previous_best",0) > 0:
        var seconds := int(record.previous_best)
        chapters.append(["旧路留影", "旧版最快  %02d分%02d秒" % [seconds / 60,seconds % 60], "山楼修复前的纪念，另计新路成绩"])
    if record.medals > 0 and not trial.letter.is_empty():
        chapters.append(["墨雨残信", trial.letter[0], trial.letter[1]])
    if record.medals > 0 and not trial.farewell.is_empty():
        chapters.append(["山门赠谱", trial.farewell[0], trial.farewell[1]])
    if chapters.is_empty():
        chapters.append(["我的拳谱", "还没有读过的诗", "点卷轴答题，诗句会记录在这里"])
    reading = 0
    _show_chapter()

func _show_chapter():
    var item: Array = chapters[reading]
    var back := ["返回", "pause" if started else "home"]
    var options := [["下一页","next"], back] if chapters.size() > 1 else [back]
    menu.present("book", item[0], item[1], item[2], options)
    menu.chapter.text = "我的拳谱    %d / %d" % [reading + 1, chapters.size()]

func _sound_panel():
    var music := "配乐  开" if effects.music_on else "配乐  关"
    var wind := "风声  开" if effects.wind_on else "风声  关"
    var tip := "当前已静音，闯关时点喇叭恢复" if effects.muted else "闯关时点右上角喇叭可一键静音"
    menu.present("settings", "声音设置", "竹径小调    林间风声", tip,
        [[music, "music"], [wind, "wind"], ["返回", "pause" if started else "cancel"]])

func _action(action: String):
    menu.chapter.text = trial.chapter
    if walk:
        menu.route_stop = [0,0,1,2,3,4,4,5,6,6][step]
        menu.pages = int(lookout.page_found) | (walk.leaves << 1)
    match action:
        "settings":
            _sound_panel()
        "music", "wind":
            effects.mix(not effects.music_on if action == "music" else effects.music_on,
                not effects.wind_on if action == "wind" else effects.wind_on)
            profile.data.music = effects.music_on
            profile.data.wind = effects.wind_on
            _write()
            _sound_panel()
        "book":
            _book()
        "next":
            reading = (reading + 1) % chapters.size()
            _show_chapter()
        "continue":
            _continue_run()
        "restart":
            menu.present("restart", "重新开始", "要放弃本局进度吗？", "拳谱、画笺和最佳成绩会保留", [["取消","cancel"], ["重新开始","start"]])
        "cancel":
            _home()
        "depart":
            _begin_path()
            _action("resume")
            _checkpoint()
            effects.play("seal")
        "results":
            _results()
        "read":
            page += 1
            if page < trial.lookout_lines.size():
                _read_page()
            else:
                _leave_lookout()
        "skip":
            _leave_lookout()
        "river":
            get_tree().change_scene_to_file.call_deferred("res://scenes/main/river.tscn")
        "classic":
            get_tree().set_meta("old_trail", true)
            _home()
        "title":
            get_tree().remove_meta("old_trail")
            _home()
        "practice":
            get_tree().change_scene_to_file.call_deferred("res://scenes/main/main.tscn")
        "home":
            get_tree().reload_current_scene.call_deferred()
        "pause":
            if not started or scroll.visible or menu.visible:
                return
            ui.hide()
            _checkpoint()
            menu.present("pause","小憩片刻",hint.text,profile.warning if profile.warning else "本局用时  " + _time(),[["继续闯关","resume"],MENU,["我的拳谱","book"]])
        "retry":
            attempts += 1
            player.health = player.max_health
            var spawn := _trail_spawn() if step == Step.TRAIL else trial.guard_start
            if step == Step.CRANE:
                crane.reset()
                spawn = trial.crane_x - 470
            if step == Step.BADGER:
                badger.reset()
                walk.reset_rain()
                spawn = trial.rain_x + 615 if player.position.x > trial.rain_x + 530 else trial.crane_x + 145
            if step == Step.PUPPET:
                puppet.reset()
                spawn = trial.puppet_x - 480
            player.position = Vector2(spawn,660)
            player.reset_fight()
            player.velocity = Vector2.ZERO
            player.sprite.flip_h = false
            player.charged = false
            _show_charge(false)
            player.get_node("Camera2D").reset_smoothing()
            guardian.reset()
            guard_combo = 0
            combo_left = 0
            combo_label.hide()
            pulse = -1
            high_pulse = false
            cooldown = trial.first_wave_delay
            immune = 1.0
            _checkpoint()
            _notify("继续挑战，加油！")
            ui.show()
        "replay":
            get_tree().set_meta("replay_trial", true)
            get_tree().reload_current_scene.call_deferred()
        "start", "resume":
            if action == "start" and not trial.letter.is_empty() and record.medals == 0:
                ui.hide()
                menu.present("letter","墨雨残信",trial.letter[0],trial.letter[1],
                    [["追上竹叶","depart"],["跳过","depart"]])
                return
            started = true
            ui.show()
            if action == "start":
                _checkpoint()
                effects.play("seal")

func _time() -> String:
    return "%02d分%02d秒" % [floori(elapsed/60),int(elapsed)%60]

func _notify(text: String, duration := 1.2):
    notice = text
    notice_left = duration

func _trail_spawn() -> float:
    var next := saved.find(false)
    if next <= 0:
        return trial.trail_start
    return maxf(trial.trail_start, trial.seals[next] - 330.0)

func _wave_due() -> bool:
    if guardian.shield:
        return false
    var approaching := pulse > 0
    var dx := (pulse if approaching else trial.boss_x - 80) - player.position.x
    var remaining := 0.0 if approaching else cooldown
    # The wave travels left. The player may be running towards it, or retreating.
    var separation := dx - player.velocity.x * remaining
    remaining += maxf(0.0, separation - WAVE_REACH) / maxf(1.0, WAVE_SPEED + player.velocity.x)
    return dx >= -WAVE_REACH and remaining <= 0.48 and player.position.x >= trial.boss_x - 795

func _update_goal():
    lives.text = "体力   %d / %d" % [player.health, player.max_health]
    var goal := ""
    match step:
        Step.PATH:
            ui.get_node("CourtTitle").text = "入山    竹径"
            if player.position.x < root_step.position.x - 210:
                goal = "向右追上竹叶" if stationary < 2 else "向右推左下圆盘，跟上竹叶"
            elif player.is_on_floor():
                goal = "按住向右，点跳跃越过树根" if stationary < 2 else "点右下方跃起的小人，同时向右推"
            else:
                goal = "保持向右，去找墨师父"
        Step.POST:
            ui.get_node("CourtTitle").text = "一    破桩"
            goal = "靠近木桩，连点红色拳头"
            if OS.has_feature("mobile") and player.position.x < training_dummy.position.x - 125:
                goal = "向右推摇杆，靠近木桩后连点拳头"
            if player.position.x > training_dummy.position.x:
                goal = "向左转身，击破木桩才能前进"
        Step.TRAIL:
            ui.get_node("CourtTitle").text = "二    集印"
            var next := saved.find(false)
            if next >= 0:
                var dx := trial.seals[next] - player.position.x
                var cue := "向右跑，到金色脚印处跳起" if dx >= 0 else "向左折返，到脚印处跳起"
                if not player.is_on_floor():
                    cue = "空中靠近字印"
                elif absf(dx) <= JUMP_MARK + MARK_HALF + 6.0:
                    # Run before the player node. Allow one tick of movement.
                    notice_left = 0
                    if absf(dx) <= 76:
                        cue = "原地起跳，收下字印"
                    elif player.velocity.x * signf(dx) < 290 and absf(dx) > 145:
                        cue = "推远摇杆，向前跳"
                    else:
                        cue = "现在跳！越过滚轮"
                goal = "%s    %d / %d" % [cue, saved.count(true), saved.size()]
        Step.LOOKOUT:
            ui.get_node("CourtTitle").text = "二    登高"
            var dx := player.position.x - trial.lookout_x
            goal = "跑到金色脚印处，向右跳上矮台"
            if player.position.y <= 570:
                goal = "踩上矮台再跳，登上高台"
            elif dx > -345:
                goal = "回到左侧脚印处，向右跑跳"
            elif absf(dx + CLIMB_MARK) <= MARK_HALF + 6:
                goal = "现在跳！落到矮台再跳一次"
                notice_left = 0
        Step.VERSE:
            ui.get_node("CourtTitle").text = "二    山楼"
            goal = walk.clue()
        Step.CRANE:
            ui.get_node("CourtTitle").text = "二    鸣涧"
            goal = crane.hint()
        Step.BADGER:
            ui.get_node("CourtTitle").text = "二    花廊"
            goal = "上檐寻画笺，或贴地跑过落花"
            if player.position.x > trial.rain_x + 515:
                goal = badger.hint()
            elif player.position.x > trial.rain_x - 535:
                goal = "一口气跑过落花，或踩上高台" if player.position.y > 610 else "向右跳过花雨，屋檐上有画笺"
        Step.PUPPET:
            ui.get_node("CourtTitle").text = "二    破阵"
            goal = "靠近木偶，跳过横扫再出拳"
            if puppet.phase == puppet.Phase.OPEN:
                goal = "木偶收招了，快靠近连打！"
        Step.GUARD:
            ui.get_node("CourtTitle").text = "三    问武"
            goal = "向右挑战师父，点卷轴答题破盾" if guardian.shield else "靠近出拳，红光亮起时跳过地波"
            if player.charged:
                goal = "靠近师父，点拳头使出竹影拳"
        Step.EXIT:
            ui.get_node("CourtTitle").text = "试炼完成"
            goal = "向右走进山门"
    hint.text = notice if notice_left > 0 else goal
    var danger := step == Step.GUARD and _wave_due()
    if danger:
        var high := high_pulse if pulse > 0 else guardian.high_next
        hint.text = "高掌！站稳别跳" if high else "快跳！躲开地波"
    elif step == Step.GUARD and guardian.parrying and guardian.high_next:
        hint.text = "二式    掌风掠过头顶，别跳！"
    elif step == Step.GUARD and guardian.parrying:
        hint.text = "地波将至，看准起跳后反击"
    if step in [Step.CRANE, Step.BADGER]:
        var foe := crane if step == Step.CRANE else badger
        if foe.phase == Sentry.Phase.AIM:
            danger = foe.left <= 0.42
            hint.text = foe.hint()
    if step == Step.PUPPET and puppet.phase == puppet.Phase.RAISE:
        danger = puppet.left <= 0.43
        hint.text = "现在跳！" if danger else "看准地面红光，准备起跳"
    if hint.get_meta("danger", false) != danger:
        hint.set_meta("danger", danger)
        hint.add_theme_stylebox_override("normal", _style(Color("#ad3018") if danger else Color("#113933ed"),19,2))

func _control_clearance(center: Vector2) -> float:
    var nearest := super(center)
    if mentor and mentor.visible:
        nearest = minf(nearest, center.distance_to(mentor.get_global_transform_with_canvas() * Vector2(0,-88)))
    if step == Step.TRAIL:
        var to_view := path.get_global_transform_with_canvas()
        for i in trial.seals.size():
            if not saved[i]:
                nearest = minf(nearest, center.distance_to(to_view * Vector2(wheel_x(i), 630)))
    if walk and step >= Step.VERSE:
        var transform := walk.get_global_transform_with_canvas()
        for i in range(1,5):
            nearest = minf(nearest,center.distance_to(transform * (walk.platforms[i]+Vector2(0,50))))
        for x in walk.RAIN:
            nearest = minf(nearest,center.distance_to(transform * Vector2(trial.rain_x+x,612)))
        for foe in [crane,badger]:
            if foe.visible:
                nearest = minf(nearest,center.distance_to(transform * (foe.position-Vector2(0,78))))
    return nearest

func wheel_x(index: int) -> float:
    return trial.seals[index] + trial.wheel_radius(index) * sin(clock * (1.7 + index*0.5) + index * 2)

func _read_page():
    ui.hide()
    var poem: Array = scroll.VERSES[scroll.verse]
    var text: String = poem[2] + "，" + poem[3] + "。"
    var next := "继续" if page + 1 < trial.lookout_lines.size() else "下山试招"
    menu.present("lookout", "登高望远", text, trial.lookout_lines[page], [[next, "read"], ["跳过", "skip"]])

func _leave_lookout():
    lookout.read = true
    if not record.poems.has(trial.first_poem):
        record.poems.append(trial.first_poem)
    step = Step.VERSE if walk else (Step.PUPPET if trial.puppet_x > 0 else Step.GUARD)
    _checkpoint()
    effects.play("charge")
    ui.show()
    _notify("白日依山尽，黄河入海流    踩亮诗灯" if walk else "记住这句诗，点卷轴可为竹影拳蓄力", 1.7)

func _lookout_tick():
    var dx := player.position.x - trial.lookout_x
    if not lookout.page_found and absf(dx) <= 46 and player.position.y > 640:
        lookout.page_found = true
        record.paper = true
        _checkpoint()
        effects.play("seal")
        path.burst(Vector2(trial.lookout_x, floor_y-48), Color("#ffe682"))
        _notify("拾得画笺    竹影", 1.6)
    if step != Step.LOOKOUT:
        return
    player.position.x = minf(player.position.x, trial.lookout_x + 260)
    # Any supported landing on the upper platform counts, even at its edge.
    if player.is_on_floor() and absf(player.position.y - (floor_y + Lookout.UPPER.y)) < 3:
        player.velocity = Vector2.ZERO
        scroll.start_with(trial.first_poem)
        page = 0
        _read_page()

func _add_sentry(x: float, high: bool) -> Sentry:
    var foe := Sentry.new()
    foe.high = high
    foe.position = Vector2(x, floor_y)
    add_child(foe)
    foe.warning.connect(func(): effects.play("warning"))
    foe.release.connect(func():
        effects.play("wave")
        if foe.reaches(player.position):
            _damage())
    foe.blocked.connect(func(): _notify("收招后再出拳",0.4))
    foe.struck.connect(_sentry_hit.bind(foe))
    return foe

func _sentry_hit(_amount: int, foe: Sentry):
    effects.play("hit")
    path.burst(foe.position-Vector2(36,54),Color("#ffe682"))
    if foe.hp > 0:
        return
    step = Step.BADGER if foe.high else Step.PUPPET
    _checkpoint()
    _notify("听见雨声了，前面有两条路" if foe.high else "铜獾停下了，向右挑战木偶",1.1)

func _sweep():
    effects.play("wave")
    if absf(player.position.x - puppet.position.x) <= puppet.REACH and player.position.y > 600:
        _damage()

func _puppet_hit(dealt: int):
    effects.play("hit")
    path.burst(puppet.position + Vector2(-40,-60),Color("#ffd76a"))
    guard_combo = guard_combo + 1 if combo_left > 0 else 1
    combo_left = 1.25
    _on_streak_changed(guard_combo, combo_left)
    _notify("击中木偶    -%d" % dealt, 0.45)
    if puppet.hp == 0:
        step = Step.GUARD
        _checkpoint()
        _notify("木偶停下了，前往擂台挑战师父", 1.6)

func _damage():
    if immune > 0:
        return
    player.health -= 1
    player.recoil(-1.0)
    guard_combo = 0
    combo_label.hide()
    hurt += 1
    _checkpoint()
    effects.play("hurt")
    path.burst(player.position + Vector2(0,-65), Color("#ff6644"))
    immune = 1.5
    var high_hit := step == Step.CRANE or (step == Step.GUARD and high_pulse)
    _notify("高招要贴地避开" if high_hit else "损失一点体力，跳起躲避")
    if player.health <= 0:
        ui.hide()
        var tip := "红色预警出现后，起跳避开地波" if step == Step.GUARD else "按住方向，在滚轮前起跳"
        if step == Step.CRANE:
            tip = "纸鹤扇动翅膀时，站在地上别跳"
        if step == Step.BADGER:
            tip = "走高台避开落花，铜獾扫尾时起跳"
        if step == Step.GUARD and guardian.second_form:
            tip = "高掌站稳，地波起跳，收招再打"
        if step == Step.PUPPET:
            tip = "横扫结束后，贴近木偶连续出拳"
        menu.present("lost", "再试一次", "字印和已通过的试炼会保留", tip,
            [["本段重试","retry"], MENU])

func _on_guard_hit(dealt: int):
    guard_combo = guard_combo + 1 if combo_left > 0 else 1
    combo_left = 1.25
    _on_streak_changed(guard_combo, combo_left)
    effects.play("hit")
    path.burst(guardian.position + Vector2(-48,-68),Color("#ffe682"))
    _notify("击中师父    -%d" % dealt, 0.65)
    if guardian.parrying and guardian.high_next:
        pulse = -1
        cooldown = 1.6
        effects.play("warning")
        _notify("二式    高掌贴地，地波起跳",1.5)
    if guardian.hp == 0:
        step = Step.EXIT
        pulse = -1
        effects.play("bell")
        _checkpoint()
        _notify(trial.closing, 2.4)

func _guard_tick(delta: float):
    if guardian.shield:
        return
    if player.position.x >= trial.boss_x - 580 or cooldown < 1:
        if cooldown > 0.8 and cooldown - delta <= 0.8:
            effects.play("warning")
        cooldown -= delta
    guardian.warning = clampf(1.0-cooldown, 0, 1)
    if cooldown <= 0:
        pulse = trial.boss_x-80
        high_pulse = guardian.high_next
        guardian.parrying = false
        if guardian.second_form:
            guardian.high_next = not high_pulse
        cooldown = trial.wave_interval
        effects.play("wave")
        guardian.warning = 0
    if pulse > 0:
        pulse -= WAVE_SPEED * delta
        var exposed := player.position.y < 612 if high_pulse else player.position.y > 605
        if absf(player.position.x-pulse) < WAVE_REACH and exposed:
            _damage()
        if pulse < trial.boss_x-750:
            pulse = -1

func _physics_process(delta: float):
    if not started or menu.visible:
        return
    clock += delta
    elapsed += delta
    combo_left = maxf(0,combo_left-delta)
    immune = maxf(0,immune-delta)
    notice_left = maxf(0,notice_left-delta)
    player.sprite.modulate = Color("#ffad95") if immune > 0 and int(immune*10)%2 else Color.WHITE
    if walk and step >= Step.VERSE:
        walk.tick(delta)
        if menu.visible:
            return
    if lookout and step >= Step.LOOKOUT:
        _lookout_tick()
        if menu.visible:
            return
    match step:
        Step.PATH:
            if player.position.distance_squared_to(last_feet) < 0.1:
                stationary += delta
            else:
                stationary = 0
            last_feet = player.position
            if player.position.x > root_step.position.x + 82:
                step = Step.POST
                path.burst(root_step.position - Vector2(0,52), Color("#e9ed72"))
                root_step.queue_free()
                effects.play("seal")
                _checkpoint()
        Step.POST:
            player.position.x = minf(player.position.x,trial.post_limit())
            if training_dummy.durability == 0:
                step = Step.TRAIL
                path.bridge_age = 0.0
                _remove_post()
                _checkpoint()
                path.burst(training_dummy.position + Vector2(0,-62),Color("#ffdb68"))
                effects.play("seal")
                combo_label.hide()
                _notify("破桩成功！向右收集字印", 0.85)
        Step.TRAIL:
            player.position.x = minf(player.position.x,trial.trail_limit())
            for i in trial.seals.size():
                if saved[i]:
                    continue
                if absf(player.position.x-trial.seals[i]) < 76 and player.position.y <= 572:
                    saved[i] = true
                    if saved.has(false):
                        _checkpoint()
                    effects.play("seal")
                    path.burst(Vector2(trial.seals[i],447),Color("#ffe682"))
                    _notify("收集字印    %s    %d / %d" % [trial.seal_text[i], saved.count(true), saved.size()],0.55)
                elif absf(player.position.x-wheel_x(i)) < 48 and player.position.y > 601:
                    _damage()
            if not saved.has(false):
                if lookout:
                    step = Step.LOOKOUT
                    _notify("欲穷千里目……登上观景台找下句", 1.35)
                else:
                    step = Step.PUPPET if trial.puppet_x > 0 else Step.GUARD
                    _notify("字印集齐！前方有机关木偶" if step == Step.PUPPET else "字印集齐！点卷轴答题，向右破盾", 1.8)
                _checkpoint()
        Step.VERSE:
            player.position.x = minf(player.position.x,trial.verse_x + 904)
        Step.CRANE, Step.BADGER:
            var foe := crane if step == Step.CRANE else badger
            player.position.x = minf(player.position.x, foe.position.x - 77)
            foe.tick(delta, player.position)
        Step.PUPPET:
            player.position.x = minf(player.position.x, trial.puppet_x - 75)
            puppet.tick(delta, player.position)
        Step.GUARD:
            player.position.x = minf(player.position.x,trial.boss_x-72)
            _guard_tick(delta)
        Step.EXIT:
            if player.position.x >= trial.finish:
                ui.hide()
                var stars := 3 if hurt == 0 else (2 if attempts == 0 else 1)
                var best := int(get_tree().get_meta(trial.best_key(), 0))
                if not legacy and (best == 0 or int(elapsed) < best):
                    get_tree().set_meta(trial.best_key(), int(elapsed))
                started = false
                record.best = int(get_tree().get_meta(trial.best_key()))
                first_clear = record.medals == 0
                record.medals = maxi(record.medals, stars)
                record.run = {}
                _write()
                effects.play("clear")
                menu.medals = stars
                if first_clear and not trial.farewell.is_empty():
                    menu.present("farewell","山门赠谱",trial.farewell[0],trial.farewell[1],
                        [["查看战绩","results"],["跳过","results"]])
                else:
                    _results()
    _update_goal()

func _results():
    var mark := "    画笺已收" if lookout and lookout.page_found else ""
    if walk:
        var count := int(lookout.page_found) + (walk.leaves & 1) + ((walk.leaves >> 1) & 1)
        mark = "  画笺%d/3" % count
    var detail := "集齐%s  受伤%d  重试%d%s" % [trial.seal_text, hurt, attempts, mark]
    menu.present("won", trial.victory,"获得 %d 枚金印    用时 %s" % [menu.medals,_time()],
        profile.warning if profile.warning else detail,
        [["再玩一次","replay"],MENU,["我的拳谱","book"]])
