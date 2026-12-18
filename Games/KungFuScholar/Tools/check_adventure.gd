extends "check_player.gd"

var game

func press(code: Key) -> void:
    key(code, true)
    await tick(3)
    key(code, false)
    await tick(2)

func option(button: Button) -> void:
    for down in [true,false]:
        var e := InputEventScreenTouch.new()
        e.index = 3
        e.position = button.get_global_rect().get_center()
        e.pressed = down
        root.push_input(e,true)
        await tick(3)

func walk(x: float) -> void:
    touch(0,"move_right",true)
    for i in 500:
        if player.position.x >= x or paused:
            break
        await tick(1)
    touch(0,"move_right",false)
    await tick(3)

func punch() -> void:
    touch(1,"attack",true)
    await tick(3)
    touch(1,"attack",false)
    await tick(31)

func check_definitions() -> void:
    var first = preload("res://data/trials/bamboo.tres")
    var other = preload("res://data/trials/ferry_demo.tres")
    check(first.validate().is_empty() and other.validate().is_empty(), "Valid routes")
    check(first.best_key() != other.best_key(), "Independent route IDs")
    var broken = first.duplicate()
    broken.seals = PackedFloat32Array([1680])
    check(not broken.validate().is_empty(), "Reject missing seal")
    broken.seals = PackedFloat32Array([1680, 1670, 3150])
    check(not broken.validate().is_empty(), "Reject reversed positions")
    broken.seals = first.seals.duplicate()
    broken.wheel_scales = PackedFloat32Array([0, 1])
    check(not broken.validate().is_empty(), "Reject missing wheel scale")
    broken.wheel_scales = first.wheel_scales.duplicate()
    check(first.wheel_radius(0) == 0 and first.wheel_radius(1) == 27 and first.wheel_radius(2) == 54, "Progressive hazards")
    check(other.wheel_radius(0) == 24 and other.first_wave_delay == 2.5, "Prototype defaults")
    broken.verse_x = broken.lookout_x
    check(not broken.validate().is_empty(), "Disallow overlapping poetry tower")
    broken = first.duplicate()
    broken.badger_x = broken.rain_x+200
    check(not broken.validate().is_empty(), "Badger needs safe approach")
    broken = first.duplicate()
    broken.finish = broken.boss_x
    check(not broken.validate().is_empty(), "Reject inaccessible gate")
    check(first.validate().is_empty(), "Validation leaves shared resource intact")

const Progress := preload("res://scripts/trial_progress.gd")

func check_storage():
    var path := "user://probe_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]
    var initial := Progress.new()
    initial.read(path)
    initial.route(&"bamboo").best = 80
    check(initial.save(), "First write")
    initial.route(&"bamboo").best = 60
    check(initial.save(), "Rotate backup")
    var fresh := Progress.new()
    fresh.read(path)
    check(fresh.route(&"bamboo").best == 60 and fresh.route(&"ferry_demo").best == 0, "Isolated records")
    var dir := DirAccess.open(path.get_base_dir())
    check(dir.rename(path.get_file(), path.get_file() + ".tmp") == OK, "Simulate interrupted rename")
    var interrupted := Progress.new()
    interrupted.read(path)
    check(interrupted.route(&"bamboo").best == 60 and interrupted.save(), "Recover verified temp")
    var broken := FileAccess.open(path, FileAccess.WRITE)
    broken.store_string("{")
    broken.close()
    var restored := Progress.new()
    restored.read(path)
    check(restored.route(&"bamboo").best == 80 and restored.save(), "Recover backup")
    var original := FileAccess.get_file_as_string(path)
    var unwritable := Progress.new()
    unwritable.read(path)
    unwritable.file = path + "/missing/child.json"
    check(not unwritable.save() and FileAccess.get_file_as_string(path) == original, "Write failure protects prior save")
    var future := FileAccess.open(path, FileAccess.WRITE)
    future.store_string('{"version":42}')
    future.close()
    var older := Progress.new()
    older.read(path)
    check(older.locked and not older.save() and FileAccess.get_file_as_string(path) == '{"version":42}', "Preserve newer version")
    for suffix in ["", ".bak"]:
        DirAccess.remove_absolute(path + suffix)

func run() -> void:
    check_storage()
    check_definitions()
    root.size = Vector2i(2622, 1206)
    set_meta("old_trail", true)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await scene_changed
    game = current_scene
    player = game.player
    await tick(4)
    check(game.menu.mode == "start" and paused,"Start menu")
    check(is_equal_approx(game.effects.score.stream.get_length(), 24.0) and game.effects.score.stream.loop_end == 529200, "Complete music loop")
    check(is_equal_approx(game.effects.breeze.stream.get_length(), 11.0) and game.effects.breeze.stream.loop_end == 242550, "Complete wind loop")
    await option(game.menu.info)
    var guide = game.menu.guide
    check(guide.visible and guide.copy.text.contains("本机") and paused, "Offline privacy notice")
    await option(guide.tabs[2])
    check(guide.copy.text.contains("MIT") and guide.copy.text.contains("SIL OPEN FONT LICENSE") and guide.copy.text.length() > 10000, "Runtime notices")
    await option(guide.tabs[3])
    check(not guide.visible and game.menu.mode == "start" and paused, "Guide cannot start game")
    await option(game.menu.settings)
    check(game.menu.mode == "settings", "Open sound settings")
    await option(game.menu.buttons[0])
    check(not game.effects.music_on and game.effects.wind_on, "Independent music")
    await option(game.menu.buttons[1])
    check(not game.effects.wind_on and not game.effects.score.playing, "Independent wind")
    await option(game.menu.buttons[2])
    check(game.menu.mode == "start", "Back to start")
    await option(game.menu.buttons[0])
    check(game.menu.mode == "letter" and paused and not game.started, "Intro does not cost time")
    await option(game.menu.buttons[1])
    await tick(10)
    check(game.step == game.Step.PATH and game.elapsed < 0.5, "Skip still teaches jump")
    touch(0,"move_right",true)
    await tick(48)
    touch(0,"move_right",false)
    check(player.is_on_wall() and player.health == 3, "Harmless root")
    touch(0,"move_right",true)
    await press(KEY_SPACE)
    await tick(55)
    touch(0,"move_right",false)
    check(game.step == game.Step.POST and game.record.run.stage == "POST", "Reached mentor")
    check(not paused and game.started,"Start")
    check(not game.sound_button.get_global_rect().intersects(game.pause_button.get_global_rect()),"HUD button spacing")
    check(game.pause_button.text.is_empty() and game.pause_button.icon == preload("res://assets/controls/pause.svg"), "Pause icon")
    check(game.sound_button.text.is_empty() and game.sound_button.icon == preload("res://assets/controls/sound.svg"), "Sound icon")
    await option(game.sound_button)
    check(game.effects.muted and game.sound_button.icon == preload("res://assets/controls/muted.svg"), "Mute icon")
    await option(game.pause_button)
    var elapsed: float = game.elapsed
    await tick(70)
    check(paused and game.menu.mode == "pause" and game.elapsed == elapsed,"Pause freezes timer")
    if game.menu.visible:
        await option(game.menu.buttons[0])
    await walk(872)
    for i in 5:
        await punch()
    check(game.step == game.Step.TRAIL and not game.training_dummy.visible,"Broken post")
    var skill_key: Button = game.ui.get_node("skill")
    var target := skill_key.get_global_rect()
    touch(0, "move_right", true)
    for i in 98:
        if skill_key.modulate.a < 0.35:
            break
        await tick(1)
    touch(0, "move_right", false)
    check(skill_key.modulate.a < 0.35 and skill_key.get_global_rect() == target, "See wheel through stationary skill key")
    await walk(3480)
    await tick(10)
    print("Lost: ",player.position," hp=",player.health," state=",game.menu.mode)
    check(paused and game.menu.mode == "lost","Failure")
    await option(game.menu.buttons[0])
    check(not paused and player.health==3 and game.attempts==1,"Checkpoint retry")
    # Keep the stick held all the way through. Jump early, on cue, and late.
    touch(0, "move_right", true)
    for i in 3:
        var x: float = game.trial.seals[i]
        for frame in 170:
            if player.position.x >= x - [220, 187, 155][i]:
                break
            await tick(1)
        check(game.hint.text.contains("现在跳"), "Takeoff cue " + str(i))
        touch(1, "jump", true)
        await tick(4)
        touch(1, "jump", false)
        await tick(55)
        if i < 2:
            check(is_equal_approx(game._trail_spawn(), game.trial.seals[i+1] - 330), "Resume before missed seal")
    touch(0, "move_right", false)
    await tick(5)
    check(player.health == 3, "No damage at the edges of the takeoff zone")
    print("Collected: ",game.saved," hp=",player.health)
    check(game.step == game.Step.LOOKOUT and game.saved.count(true) == 3, "All seals")
    await option(game.pause_button)
    var checkpoint_time: float = game.elapsed
    await option(game.menu.buttons[1])
    await tick(10)
    game = current_scene
    player = game.player
    skill_key = game.ui.get_node("skill")
    check(not game.effects.music_on and not game.effects.wind_on, "Sound preferences persisted")
    check(game.menu.buttons[0].text == "继续闯关" and game.effects.muted, "Saved game and sound setting")
    await option(game.menu.buttons[2])
    check(game.menu.mode == "restart", "Restart confirmation")
    await option(game.menu.buttons[0])
    await option(game.menu.buttons[0])
    check(game.elapsed >= checkpoint_time and game.attempts == 1 and game.hurt == 3, "Resume statistics")
    check(game.step == game.Step.LOOKOUT and game.saved.count(true) == 3 and not game.training_dummy.visible, "Resume lookout")
    await walk(game.trial.lookout_x + 240)
    check(game.lookout.page_found and game.step == game.Step.LOOKOUT, "Underpass collectible")
    touch(0, "move_left", true)
    for i in 170:
        if player.position.x <= game.trial.lookout_x - 430:
            break
        await tick(1)
    touch(0, "move_left", false)
    await tick(4)
    for frames in [34, 39]:
        touch(0, "move_right", true)
        touch(1, "jump", true)
        await tick(4)
        touch(1, "jump", false)
        await tick(frames - 4)
        touch(0, "move_right", false)
        await tick(25)
    check(paused and game.menu.mode == "lookout" and game.menu.message.text.contains("更上一层楼"), "Poem above the trail")
    if game.menu.mode == "lookout":
        await option(game.menu.buttons[1])
    check(game.step == game.Step.VERSE and game.lookout.read and not paused, "Skip keeps progress")
    await check_mountain()
    skill_key = game.ui.get_node("skill")
    await walk(game.trial.puppet_x - 80)
    var foe = game.puppet
    var before := player.position.x
    check(foe.phase == foe.Phase.RAISE and player.health == 3, "Approach gives warning")
    await punch()
    check(foe.hp == 30, "Protected until recovery")
    await tick(13)
    check(player.health == 2 and player.position.x < before - 10, "Sweep knocks back once")
    game._damage()
    check(player.health == 2, "No damage during protection")
    await tick(110)
    game._damage()
    await tick(96)
    game._damage()
    check(paused and game.menu.mode == "lost", "Puppet loss")
    await option(game.menu.buttons[0])
    check(player.health == 3 and game.saved.count(true) == 3 and foe.phase == foe.Phase.WAIT, "Safe arena retry")
    await walk(game.trial.puppet_x - 80)
    for i in 80:
        if foe.phase == foe.Phase.RAISE and foe.left < 0.35:
            break
        await tick(1)
    await press(KEY_SPACE)
    await tick(58)
    check(player.health == 3 and foe.phase == foe.Phase.OPEN, "Dodge sweep")
    for i in 3:
        await punch()
        check(player.chain == i+1, "Chain stage " + str(i+1))
    check(game.step == game.Step.GUARD and foe.hp == 0 and not foe.visible, "Puppet defeated")
    await walk(game.trial.boss_x - 80)
    check(is_equal_approx(skill_key.modulate.a, 1.0), "Restore skill contrast")
    await punch()
    check(game.guardian.shield and game.guardian.hp == 90,"Shield blocks jab")
    await press(KEY_K)
    game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(paused and game.menu.mode == "pause" and not player.charged, "Unanswered scroll pauses without granting power")
    await option(game.menu.buttons[0])
    await press(KEY_K)
    for button in game.scroll.choices:
        if button.text.ends_with("更上一层楼"):
            await option(button)
            break
    var before_interrupt: float = game.elapsed
    game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    await tick(80)
    check(paused and game.menu.mode == "pause" and game.elapsed == before_interrupt, "Reveal cannot resume play in background")
    check(player.charged and game.record.run.charged and not game.scroll.visible, "Solved reward survives interruption")
    await option(game.menu.buttons[0])
    await punch()
    check(not game.guardian.shield and game.guardian.hp == 60,"Poem breaks shield")
    for i in 55:
        if game._wave_due():
            break
        await tick(1)
    check(game.guardian.warning > 0.5 and game.hint.text.contains("快跳"), "Cue before first wave")
    check(not game.guardian.take_hit(30,1,true) and game.guardian.hp == 60, "Cannot skip first wave with charged attacks")
    var at_guard := player.position.x
    player.position.x -= 300
    check(not game._wave_due(), "Wave cue waits for travel time")
    player.position.x = at_guard
    await press(KEY_SPACE)
    await tick(58)
    check(player.health==3,"Dodged ground wave")
    for round_index in 3:
        await punch()
        await punch()
        if round_index == 0:
            check(game.guardian.second_form and game.guardian.parrying and game.guardian.hp == 45, "Phase change is mandatory")
            await punch()
            check(game.guardian.hp == 45, "Guard blocks mashing")
            for frame in 160:
                if game._wave_due():
                    break
                await tick(1)
            check(game.hint.text.contains("站稳"), "High strike cue")
            await tick(45)
            check(game.high_pulse and player.health == 3 and not game.guardian.parrying, "Stand under high wave")
        elif round_index == 1:
            for i in 140:
                if game.guardian.warning >= 0.6:
                    break
                await tick(1)
            await press(KEY_SPACE)
            await tick(56)
    await punch()
    check(player.health == 3, "Dodge repeated waves")
    print("Guardian: ",game.guardian.hp," hp=",player.health)
    check(game.step == game.Step.EXIT,"Guardian defeated")
    await walk(game.trial.finish+5)
    check(paused and game.menu.mode == "farewell" and game.record.run.is_empty(), "Rewards before farewell")
    game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    check(paused and game.menu.mode == "farewell" and game.record.run.is_empty(), "Keep farewell on interruption")
    await option(game.menu.buttons[1])
    check(paused and game.menu.mode == "won","Completion")
    game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(paused and game.menu.mode == "won" and game.record.run.is_empty(), "Results stay complete on focus loss")
    check(game.menu.medals == 1 and get_meta(game.trial.best_key(),0)>0,"Results")
    var cleared := Progress.new()
    cleared.read(game.profile.file)
    var archive := cleared.route(game.trial.id)
    check(archive.run.is_empty() and archive.medals == 1 and archive.paper and archive.poems.count("登鹳雀楼") == 1, "Permanent rewards")
    await option(game.menu.buttons[0])
    await tick(16)
    game = current_scene
    check(game.started and not paused and game.step == game.Step.POST and game.player.health == 3 and not game.saved.has(true),"Fresh replay")
    check_route_upgrade()
    await check_edge_cases()
    await check_combat_retries()
    await press(KEY_ESCAPE)
    await option(game.menu.buttons[2])
    check(game.menu.mode == "book" and game.menu.headline.text == "竹影拳谱", "Learned skill")
    await option(game.menu.buttons[0])
    check(game.menu.headline.text == "竹影画笺", "Collected paper")
    await option(game.menu.buttons[0])
    check(game.menu.headline.text == "西檐画笺", "West collectible")
    await option(game.menu.buttons[0])
    check(game.menu.headline.text == "登鹳雀楼", "Poem review")
    await option(game.menu.buttons[1])
    check(game.menu.mode == "pause", "Return to pause")
    await option(game.menu.buttons[1])
    await tick(6)
    check(current_scene.menu.mode == "start","Home")
    await option(current_scene.menu.buttons[1])
    await tick(3)
    await option(current_scene.menu.buttons[2])
    await tick(10)
    check(not paused and current_scene.scene_file_path.ends_with("/main.tscn"),"Practice")
    print("Adventure checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)

func check_edge_cases():
    player = game.player
    # Leave a gap in the seal sequence and lose the last heart at that wheel.
    game.step = game.Step.TRAIL
    game._remove_post()
    game.saved.assign([true, false, true])
    player.health = 1
    player.position.x = game.wheel_x(1)
    await tick(5)
    check(game.menu.mode == "lost", "Can lose midway with a missed seal")
    if game.menu.mode != "lost":
        return
    await option(game.menu.buttons[0])
    check(absf(player.position.x - (game.trial.seals[1] - 330)) < 1 and game.saved.count(true) == 2, "Retry at first missing seal")
    await option(game.pause_button)
    await option(game.menu.buttons[1])
    await tick(8)
    game = current_scene
    player = game.player
    await option(game.menu.buttons[0])
    check(game.step == game.Step.TRAIL and game.saved == [true, false, true] and absf(player.position.x - (game.trial.seals[1] - 330)) < 1, "Continue at first missing seal")
    # Two running jumps from slightly beyond the marker land on the far lip.
    game.saved.fill(true)
    await tick(3)
    player.position.x = game.trial.lookout_x - 446
    touch(0, "move_right", true)
    for i in 2:
        touch(1, "jump", true)
        await tick(3)
        touch(1, "jump", false)
        await tick(39 if i == 0 else 56)
    touch(0, "move_right", false)
    var offset: float = player.position.x - game.trial.lookout_x
    print("Upper landing dx: ", offset)
    check(offset > 92 and game.menu.mode == "lookout", "Upper edge triggers dialogue")
    if game.menu.mode == "lookout":
        await option(game.menu.buttons[1])

func hop_to(x: float):
    var right := player.position.x < x
    var move := "move_right" if right else "move_left"
    touch(0, move, true)
    touch(1, "jump", true)
    await tick(4)
    touch(1, "jump", false)
    for frame in 50:
        if (player.position.x >= x if right else player.position.x <= x):
            break
        await tick(1)
    touch(0, move, false)
    await tick(37)
    check(player.is_on_floor() and player.position.y < 600, "Supported landing")

func check_mountain():
    var x: float = game.trial.verse_x
    await walk(x-230)
    for offset in [0,-230,0,230]:
        await hop_to(x+offset)
    check(game.walk.lit == 1 and game.walk.leaves == 1, "West ledge and sun")
    await hop_to(x+460)
    check(game.walk.lit == 1 and game.walk.searching >= 6, "Wrong order keeps first lamp and reveals a hint")
    var original: Dictionary = game.record.run.duplicate(true)
    await option(game.pause_button)
    check(game.menu.pages == 3 and game.menu.route_stop == 3 and not game.menu.portrait.visible, "Map marks both found scrolls")
    await option(game.menu.buttons[1])
    await tick(9)
    game = current_scene
    player = game.player
    await option(game.menu.buttons[0])
    check(game.step == game.Step.VERSE and game.walk.lit == 1 and game.walk.leaves == 1 and game.lookout.page_found, "Continue midway through lamp sequence")
    check(game.record.run.lamps == original.lamps, "Reloaded lamp progress")
    await walk(x-230)
    await hop_to(x)
    for offset in [230,0,230,460,690]:
        await hop_to(x+offset)
    check(game.step == game.Step.CRANE and game.record.run.lamps == 4, "Open terrace")
    await walk(game.trial.crane_x-80)
    check(game.crane.phase == game.Sentry.Phase.AIM, "Crane warns")
    check(game.crane.reaches(player.position - Vector2(0,100)) and not game.crane.reaches(player.position), "High wind has a grounded safe lane")
    await punch()
    check(game.crane.hp == 20, "Folded wings block")
    await tick(36)
    check(game.crane.phase == game.Sentry.Phase.OPEN and player.health == 3, "Stand under wings")
    for i in 2:
        await punch()
    check(game.step == game.Step.BADGER and not game.crane.visible, "Clear crane")
    await walk(game.trial.badger_x-80)
    check(player.health == 3 and game.walk.leaves == 1, "Ground path clears shower")
    for i in 90:
        if game.badger.left <= 0.35:
            break
        await tick(1)
    await press(KEY_SPACE)
    await tick(58)
    check(game.badger.phase == game.Sentry.Phase.OPEN and player.health == 3,"Leap over tail")
    check(game.badger.reaches(player.position) and not game.badger.reaches(player.position - Vector2(0,100)), "Low tail must be jumped")
    for i in 2:
        await punch()
    check(game.step == game.Step.PUPPET and game.badger.hp == 0, "Defeat badger")

func check_route_upgrade():
    var live: Dictionary = game.record
    var old_run: Dictionary = live.run.duplicate(true)
    old_run.stage = "PUPPET"
    old_run.seals = [true,true,true]
    old_run.route = game._original_signature()
    old_run.erase("leaves")
    old_run.erase("lamps")
    var best = get_meta(game.trial.best_key())
    game.record = {"best": 22.0, "medals": 2, "paper": true, "run": old_run}
    game._upgrade_route()
    check(game._can_continue() and game.record.run.lamps == 4 and game.record.run.legacy, "Old post-tower milestone kept")
    check(game.record.best == 0 and game.record.previous_best == 22 and game.record.medals == 2, "Old best archived separately")
    game._upgrade_route()
    check(game.record.previous_best == 22, "Migration idempotent")
    game.record.run.stage = "VERSE"
    check(not game._can_continue(), "Reject completed lamps in incomplete stage")
    game.record = live
    set_meta(game.trial.best_key(), best)

func check_combat_retries():
    # Exercise each damage boundary on a fresh copy after the traversal tests.
    game.step = game.Step.CRANE
    game.walk.lit = 4
    game.player.health = 1
    game.immune = 0
    game.player.position = game.crane.position - Vector2(82,115)
    game.crane.phase = game.Sentry.Phase.AIM
    game.crane.left = 0.01
    await tick(3)
    check(paused and game.menu.mode == "lost", "Jumping into high wind loses a heart")
    await option(game.menu.buttons[0])
    check(game.step == game.Step.CRANE and game.walk.lit == 4 and game.crane.phase == game.Sentry.Phase.IDLE, "Restart at crane after lamps")
    game.step = game.Step.BADGER
    game.crane.retire()
    game.player.position = Vector2(game.trial.rain_x,660)
    game.immune = 0
    game.player.health = 1
    game.walk.raining = true
    game.walk.rain_clock = game.walk.DROP + 0.64
    await tick(3)
    check(paused and game.menu.mode == "lost", "Standing in the marked shower hurts")
    await option(game.menu.buttons[0])
    check(not game.walk.raining and player.position.x < game.trial.rain_x-600, "Restart before rain")
    game.player.position = game.badger.position - Vector2(82,0)
    game.badger.phase = game.Sentry.Phase.AIM
    game.badger.left = 0.01
    game.immune = 0
    game.player.health = 1
    await tick(3)
    check(paused and game.menu.mode == "lost", "Grounded in tail sweep hurts")
    await option(game.menu.buttons[0])
    check(not game.crane.visible and game.player.position.x > game.trial.rain_x+570 and game.badger.hp == 20, "Retry after flower crossing")
    game.step = game.Step.GUARD
    game.player.position = game.guardian.position - Vector2(87,102)
    game.guardian.shield = false
    game.guardian.second_form = true
    game.guardian.high_next = true
    game.immune = 0
    game.player.health = 1
    game.cooldown = 0.01
    await tick(3)
    check(paused and game.menu.mode == "lost", "High palm hits airborne target")
    await option(game.menu.buttons[0])
    check(game.guardian.shield and not game.guardian.second_form and not game.high_pulse and game.pulse < 0, "Retry clears second form")
