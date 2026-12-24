extends Node
# Staged as a temporary autoload, never attached to the playable source project.
const RUN := "@RUN@"
const SUITE := "@SUITE@"
var folder: String
var log_file: FileAccess
var errors := 0
var scene: Node
var player: CharacterBody2D
var post: Node
var rendered := false

# Used only in the temporary automated build. Never sample an actual player's session.
const SOAK_SECONDS := @SECONDS@
var started_ms := 0
var sample_ms := 0
var previous_ms := 0
var longest_ms := 0
var frames := 0
var segment := "start"

func _process(_delta):
    if not rendered or started_ms == 0:
        return
    var now := Time.get_ticks_msec()
    frames += 1
    longest_ms = maxi(longest_ms, now - previous_ms)
    previous_ms = now
    if now - sample_ms >= 1000:
        record("SAMPLE %d %d %d %d %s" % [now - started_ms, now - sample_ms, frames, longest_ms, segment])
        frames = 0
        longest_ms = 0
        sample_ms = now

func _notification(what):
    if started_ms and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
        check(false, "Endurance interrupted")

func endurance():
    var tree := get_tree()
    var rounds := 0
    started_ms = Time.get_ticks_msec()
    previous_ms = started_ms
    sample_ms = started_ms
    while errors == 0:
        await trial()
        rounds += 1
        var elapsed := Time.get_ticks_msec() - started_ms
        var complete := elapsed >= SOAK_SECONDS * 1000 if rendered else rounds >= 2
        if rendered and complete and not errors:
            # The last physics frame can precede delivery of the matching frame sample.
            while sample_ms - started_ms < elapsed and not errors:
                await tree.process_frame
            elapsed = sample_ms - started_ms
        record("LAP %d %d" % [rounds, elapsed])
        if errors or complete:
            break
        # Clear only the scratch save owned by this test, before loading a new first run.
        var temp: String = tree.get_meta("test_profile")
        if not temp.begins_with("user://test_"):
            check(false, "Expected isolated profile")
            break
        tree.paused = false
        var game := tree.current_scene
        tree.remove_meta(game.trial.best_key())
        tree.change_scene_to_file("res://scenes/main/adventure.tscn")
        preload("res://scripts/trial_progress.gd")._clean_test(temp)
        await tree.scene_changed
        await tick(30)
    started_ms = 0

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    rendered = DisplayServer.get_name() != "headless"
    if OS.get_name() == "iOS":
        folder = OS.get_environment("HOME").path_join("Documents").path_join(RUN)
    else:
        folder = OS.get_environment("KFS_OUTPUT")
    if folder.is_empty() or DirAccess.dir_exists_absolute(folder):
        queue_free()
        return
    if DirAccess.make_dir_recursive_absolute(folder) != OK:
        push_error("Cannot create test directory")
        return
    log_file = FileAccess.open(folder.path_join("report.txt"), FileAccess.WRITE)
    if log_file:
        run.call_deferred()

func record(line: String):
    print(line)
    log_file.store_line(line)
    log_file.flush()

func check(ok: bool, label: String):
    if not ok:
        errors += 1
    record(("PASS " if ok else "FAIL ") + label)

func tick(count: int):
    for i in count:
        await get_tree().physics_frame

func touch(index: int, button: Button, down: bool):
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = button.get_global_rect().get_center()
    event.pressed = down
    get_tree().root.push_input(event, true)

func finger(index: int, action: String, down: bool):
    touch(index, scene.ui.get_node(action), down)

func shot(id: String):
    record("%s position=%s durability=%d combo=%d" % [id, player.position, post.durability, post.combo])
    segment = id
    if not rendered or SOAK_SECONDS:
        return
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    if image == null or image.is_empty():
        check(false, "Empty capture " + id)
        return
    check(image.get_size() == DisplayServer.window_get_size(), "Framebuffer " + str(image.get_size()))
    if id in ["trailhead", "lookout", "pavilion", "sun", "crane", "blossom", "badger", "guardian", "gate"]:
        var clear: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
        var uncovered := 0
        for x in range(0, image.get_width(), 12):
            for y in range(0, int(image.get_height() * 0.65), 12):
                var pixel := image.get_pixel(x, y)
                if absf(pixel.r - clear.r) < 0.006 and absf(pixel.g - clear.g) < 0.006 and absf(pixel.b - clear.b) < 0.006:
                    uncovered += 1
        check(uncovered < 20, "Valley covers " + id)
    if id.begins_with("edge"):
        var covered := true
        for x in range(0, image.get_width(), 5):
            var pixel := image.get_pixel(x, image.get_height() - 14)
            if pixel.b > 0.8 and pixel.r > 0.6:
                covered = false
        check(covered, "Paving covers bottom " + id)
    check(image.save_png(folder.path_join(id + ".png")) == OK, "Screenshot " + id)

func reset_court():
    if scene:
        get_tree().paused = false
        get_tree().reload_current_scene()
        await get_tree().scene_changed
    await tick(36)
    scene = get_tree().current_scene
    player = scene.get_node("Player")
    post = scene.get_node("TrainingDummy")
    check(player.is_on_floor() and is_equal_approx(player.position.x, 640.0) and not player.charged
        and post.durability == 50 and post.combo == 0 and scene.ui.visible and not scene.scroll.visible
        and not get_tree().paused, "Court ready")

func safe_area() -> Rect2:
    if OS.has_feature("mobile"):
        return Rect2(DisplayServer.get_display_safe_area())
    return Rect2(Vector2.ZERO, DisplayServer.window_get_size())

func layout():
    var view := get_viewport()
    var stretch := view.get_stretch_transform()
    var window := Vector2(DisplayServer.window_get_size())
    var safe := safe_area()
    record("Window %s viewport %s safe %s" % [window, view.get_visible_rect(), safe])
    check(window.x > window.y, "Landscape")
    check(stretch.origin.is_zero_approx() and (stretch * view.get_visible_rect()).size.is_equal_approx(window), "Full window")
    for item in scene.ui.get_children():
        if item is Control:
            var area: Rect2 = stretch * item.get_global_rect()
            check(safe.grow(-10).encloses(area), "Safe " + item.name + " " + str(area))

func approach():
    finger(0, "move_left", true)
    await tick(3)
    check(player.velocity.x < 0, "Hold left")
    var slide := InputEventScreenDrag.new()
    slide.index = 0
    slide.position = scene.ui.get_node("move_right").get_global_rect().get_center()
    get_tree().root.push_input(slide, true)
    check(Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"), "Slide to reverse")
    await tick(20)
    check(player.velocity.x > 0 and player.sprite.animation == &"run", "Run")
    await tick(28)
    finger(0, "move_right", false)
    await tick(6)
    check(absf(player.position.x - 873) < 1, "Post collision")

func strike(expected: int, count: int, picture := ""):
    finger(1, "attack", true)
    await tick(3)
    finger(1, "attack", false)
    for i in 45:
        if post.durability == expected:
            break
        await tick(1)
    check(post.durability == expected and post.combo == count, "Hit %d to %d" % [count, expected])
    if picture != "":
        await tick(4)
        await shot(picture)
    for i in 45:
        if player.sprite.animation != &"attack":
            break
        await tick(1)

func skill():
    var scroll = scene.scroll
    finger(1, "skill", true)
    await tick(4)
    finger(1, "skill", false)
    await tick(4)
    check(scroll.visible and get_tree().paused, "Paused for poem")
    if rendered:
        var rect: Rect2 = get_viewport().get_stretch_transform() * scroll.paper.get_global_rect().grow(24)
        check(safe_area().encloses(rect), "Scroll safety")
    await shot("poem")
    var poem: Array = scroll.VERSES[scroll.verse]
    var answer: Button
    for choice in scroll.choices:
        if choice.text.ends_with(poem[3]):
            answer = choice
    check(answer != null, "Continuation available")
    if not answer:
        return
    touch(2, answer, true)
    await tick(3)
    touch(2, answer, false)
    await tick(4)
    check(scroll.line.text == poem[2] + "，" + poem[3] + "。", "Complete poem")
    await shot("correct")
    await tick(88)
    check(not get_tree().paused and player.charged and scene.charge_label.visible, "Charge ready")
    if get_tree().paused:
        return
    await shot("ready")
    await strike(20, 1, "power")
    check(not player.charged, "Charge spent")

func jump_assist():
    # Start on the far right, well away from the post. Tap again just before contact.
    finger(1, "jump", true)
    await tick(3)
    finger(1, "jump", false)
    for i in 60:
        if player.velocity.y > 0 and player.position.y > 620:
            break
        await tick(1)
    check(not player.is_on_floor() and player.velocity.y > 0, "Tap before landing")
    finger(1, "jump", true)
    await tick(1)
    finger(1, "jump", false)
    await tick(12)
    check(player.velocity.y < 0 and not player.is_on_floor(), "Buffered jump")
    await shot("buffered")
    await tick(60)
    check(player.is_on_floor(), "Single buffered jump")
    player.position = post.position - Vector2(0,121)
    player.velocity = Vector2.ZERO
    await tick(10)
    check(player.is_on_floor() and player.position.y < 541, "On post")
    finger(0, "move_right", true)
    for i in 24:
        await tick(1)
        if not player.is_on_floor():
            break
    await tick(2)
    check(not player.is_on_floor() and player.velocity.y > 0, "Off post")
    finger(1, "jump", true)
    await tick(3)
    finger(1, "jump", false)
    check(player.velocity.y < 0, "Ledge jump")
    finger(0, "move_right", false)

func training():
    for i in range(1, 6):
        await strike(50 - i * 10, i, "combo" if i == 5 else "")
    await tick(102)
    check(post.durability == 50 and post.combo == 0, "Round reset")
    finger(0, "move_right", true)
    finger(1, "jump", true)
    await tick(4)
    finger(1, "jump", false)
    await tick(23)
    check(not player.is_on_floor() and player.velocity.x > 0 and not post.get_node("Plate").visible, "Two-finger jump")
    await shot("jump")
    await tick(18)
    finger(0, "move_right", false)
    await tick(34)
    check(player.position.x > post.position.x and player.is_on_floor(), "Cleared post")
    finger(0, "move_left", true)
    await tick(20)
    finger(0, "move_left", false)
    check(player.sprite.flip_h, "Facing left")
    await strike(40, 1, "reverse")
    for side in ["left", "right"]:
        player.position.x = 145 if side == "left" else 3055
        finger(0, "move_" + side, true)
        await tick(39)
        check(player.is_on_wall(), "Wall " + side)
        finger(0, "move_" + side, false)
        await tick(30)
        await shot("edge_" + side)

func button_tap(button: Button):
    touch(3, button, true)
    await tick(3)
    touch(3, button, false)
    await tick(5)

func walk_to(x: float):
    finger(0, "move_right", true)
    for i in 500:
        if player.position.x >= x or get_tree().paused:
            break
        await tick(1)
    finger(0, "move_right", false)
    await tick(4)

func jab():
    finger(1, "attack", true)
    await tick(3)
    finger(1, "attack", false)
    for i in 60:
        if player.sprite.animation != &"attack":
            break
        await tick(1)
    await tick(3)

func hop_to(x: float):
    var right: bool = player.position.x < x
    var move := "move_right" if right else "move_left"
    finger(0,move,true)
    finger(1,"jump",true)
    await tick(4)
    finger(1,"jump",false)
    for i in 50:
        if (player.position.x >= x if right else player.position.x <= x):
            break
        await tick(1)
    finger(0,move,false)
    await tick(36)
    check(player.is_on_floor() and player.position.y < 600,"Land on ledge")

func mountain():
    var x: float = scene.trial.verse_x
    await walk_to(x - 230)
    await shot("pavilion")
    await hop_to(x)
    if SUITE == "all":
        await hop_to(x-230)
        check(scene.walk.leaves == 1 and scene.walk.lit == 0, "West page before lamps")
        await shot("west")
        await hop_to(x)
    await hop_to(x+230)
    check(scene.walk.lit == 1,"Sun first")
    await shot("sun")
    await button_tap(scene.pause_button)
    check(scene.menu.route_stop == 3 and scene.menu.mode == "pause", "Mountain map")
    await shot("map")
    await button_tap(scene.menu.buttons[0])
    for offset in [0,230,460,690]:
        await hop_to(x+offset)
    check(scene.walk.lit == 4 and scene.step == scene.Step.CRANE,"Poetry lamps")
    await walk_to(scene.trial.crane_x-80)
    check(scene.crane.phase == scene.Sentry.Phase.AIM, "Crane warns")
    await shot("crane")
    await tick(58)
    check(scene.crane.phase == scene.Sentry.Phase.OPEN and player.health == 3, "Crane grounded")
    for i in 2:
        await jab()
    check(scene.step == scene.Step.BADGER, "Crane defeated")
    x = scene.trial.rain_x
    await walk_to(x-690)
    for offset in [-460,-230,0,230,460]:
        await hop_to(x+offset)
        if offset == -230:
            await shot("blossom")
    check(scene.walk.leaves == (3 if SUITE == "all" else 2) and player.health == 3, "Roof path")
    await walk_to(scene.trial.badger_x-80)
    for i in 90:
        if scene.badger.left < 0.35:
            break
        await tick(1)
    await shot("badger")
    finger(1,"jump",true)
    await tick(4)
    finger(1,"jump",false)
    await tick(56)
    check(scene.badger.phase == scene.Sentry.Phase.OPEN and player.health == 3,"Tail dodged")
    for i in 2:
        await jab()
    check(scene.step == scene.Step.PUPPET and not scene.badger.visible, "Badger defeated")

func trial():
    scene = get_tree().current_scene
    player = scene.player
    post = scene.training_dummy
    check(scene.menu.mode == "start", "Entry")
    if rendered:
        var board: Rect2 = get_viewport().get_stretch_transform() * scene.menu.card.get_global_rect().grow(26)
        check(safe_area().encloses(board), "Menu safety")
    await shot("title")
    await button_tap(scene.menu.info)
    var guide = scene.menu.guide
    check(guide.visible and guide.copy.text.contains("本机"), "Privacy access")
    await shot("privacy")
    await button_tap(guide.tabs[2])
    check(guide.copy.text.contains("SIL OPEN FONT LICENSE"), "Embedded licenses")
    await shot("licenses")
    await button_tap(guide.tabs[3])
    check(not guide.visible and scene.menu.mode == "start", "Guide closed")
    await button_tap(scene.menu.buttons[0])
    check(scene.menu.mode == "letter" and get_tree().paused, "Wet letter")
    await shot("letter")
    await button_tap(scene.menu.buttons[0])
    # A menu selection can run several physics ticks before the first HUD
    # frame, especially on the software renderer. Wait for an actual view.
    if rendered:
        await RenderingServer.frame_post_draw
    check(scene.ui.is_visible_in_tree() and not get_tree().paused, "Visible movement HUD")
    await walk_to(400)
    record("First run x=%.2f viewport=%s" % [player.position.x,scene.ui.size])
    check(absf(player.position.x - 400) <= 7, "Reach root takeoff")
    await shot("trailhead")
    finger(0, "move_right", true)
    finger(1, "jump", true)
    await tick(4)
    finger(1, "jump", false)
    await tick(55)
    finger(0, "move_right", false)
    check(scene.step == scene.Step.POST and player.health == 3, "Clear root")
    await tick(30)
    if rendered:
        layout()
    await button_tap(scene.pause_button)
    check(get_tree().paused and scene.menu.mode == "pause", "Paused")
    if scene.menu.mode == "pause":
        await button_tap(scene.menu.settings)
        await button_tap(scene.menu.buttons[0])
        check(scene.menu.mode == "settings" and not scene.effects.music_on and scene.effects.wind_on, "Music toggle")
        await shot("sound_panel")
        await button_tap(scene.menu.buttons[2])
        await button_tap(scene.menu.buttons[0])
    check(not get_tree().paused, "Resumed")
    finger(0, "move_right", true)
    var fine := InputEventScreenDrag.new()
    fine.index = 0
    fine.position = scene.ui.get_node("move_right").get_global_rect().get_center() - Vector2(42, 0)
    get_tree().root.push_input(fine, true)
    await tick(4)
    check(player.velocity.x > 100 and player.velocity.x < 180, "Fine approach")
    finger(0, "move_right", false)
    await tick(2)
    check(is_zero_approx(player.velocity.x), "Immediate stop")
    await approach()
    await shot("lesson")
    for i in 3:
        finger(1, "attack", true)
        await tick(2)
        finger(1, "attack", false)
        await tick(12)
    check(post.durability == 20 and player.chain == 3, "Three rapid taps")
    await tick(12)
    for i in 2:
        await jab()
    check(scene.step == scene.Step.TRAIL, "Post cleared")
    var skill_key: Button = scene.ui.get_node("skill")
    var original := skill_key.get_global_rect()
    finger(0, "move_right", true)
    for i in 100:
        if skill_key.modulate.a < 0.35 or player.position.x >= 1450:
            break
        await tick(1)
    finger(0, "move_right", false)
    check(skill_key.get_global_rect() == original, "Stationary skill target")
    if get_viewport().get_visible_rect().size.y <= 720:
        check(skill_key.modulate.a < 0.35, "Wheel visible behind skill")
    await shot("wheel")
    await walk_to(3480)
    check(scene.menu.mode == "lost", "Failure screen")
    await shot("lost")
    if scene.menu.mode != "lost":
        return
    await button_tap(scene.menu.buttons[0])
    check(scene.attempts == 1 and player.health == 3, "Retry")
    var trail_begin: float = scene.elapsed
    finger(0, "move_right", true)
    for i in 3:
        var x: float = scene.trial.seals[i]
        for frame in 160:
            if player.position.x >= x - (220 if i == 0 else 186):
                break
            await tick(1)
        check(scene.hint.text.contains("现在跳"), "Takeoff cue " + str(i))
        if i == 0:
            await shot("takeoff")
        finger(1, "jump", true)
        await tick(4)
        finger(1, "jump", false)
        await tick(21)
        if i == 0:
            await shot("seals")
        await tick(33)
    finger(0, "move_right", false)
    await tick(3)
    record("Continuous trail %.2fs" % (scene.elapsed - trail_begin))
    check(player.health == 3 and scene.elapsed - trail_begin < 6.2, "Continuous trail")
    check(scene.saved.count(true) == 3, "Three seals")
    await button_tap(scene.pause_button)
    await button_tap(scene.menu.buttons[1])
    await tick(12)
    scene = get_tree().current_scene
    player = scene.player
    post = scene.training_dummy
    skill_key = scene.ui.get_node("skill")
    check(not scene.effects.music_on and scene.effects.wind_on, "Sound persisted")
    check(scene.menu.buttons[0].text == "继续闯关", "Continue offered")
    await shot("continue_game")
    await button_tap(scene.menu.buttons[0])
    check(scene.step == scene.Step.LOOKOUT and scene.attempts == 1 and scene.saved.count(true) == 3, "Resume progress")
    await shot("lookout")
    finger(0, "move_right", true)
    for i in 24:
        if player.position.x >= scene.trial.lookout_x - 510:
            break
        await tick(1)
    check(scene.hint.text.contains("现在跳"), "Lookout cue")
    finger(1, "jump", true)
    await tick(3)
    finger(1, "jump", false)
    # Press just before the lower landing, without lifting the movement finger.
    await tick(39)
    finger(1, "jump", true)
    await tick(3)
    finger(1, "jump", false)
    await tick(12)
    check(player.velocity.y < 0 and player.position.y < 550, "Climb without stopping")
    await tick(46)
    finger(0, "move_right", false)
    check(scene.menu.mode == "lookout" and scene.menu.message.text.contains("更上一层楼"), "Poem on summit")
    await shot("story")
    if scene.menu.mode != "lookout":
        return
    var paused_time: float = scene.elapsed
    await button_tap(scene.menu.buttons[0])
    check(scene.elapsed == paused_time and scene.page == 1, "Story paused")
    for i in 2:
        await button_tap(scene.menu.buttons[0])
    check(scene.step == scene.Step.VERSE and scene.lookout.read and not scene.lookout.page_found, "Optional page")
    if SUITE == "all":
        # Walk off the east side and double back beneath the lookout.
        await walk_to(scene.trial.lookout_x + 390)
        finger(0,"move_left",true)
        for i in 90:
            if player.position.x <= scene.trial.lookout_x:
                break
            await tick(1)
        finger(0,"move_left",false)
        await tick(4)
        check(scene.lookout.page_found and scene.record.paper, "Lookout page on return")
        await shot("return_page")
    await mountain()
    var foe = scene.puppet
    await walk_to(scene.trial.puppet_x - 80)
    check(foe.phase == foe.Phase.RAISE, "Puppet warning")
    await shot("puppet")
    for i in 90:
        if foe.left < 0.35:
            break
        await tick(1)
    finger(1,"jump",true)
    await tick(4)
    finger(1,"jump",false)
    await tick(20)
    await shot("sweep")
    await tick(37)
    check(foe.phase == foe.Phase.OPEN and player.health == 3, "Sweep dodged")
    for i in 3:
        await jab()
    check(foe.hp == 0 and player.chain == 3 and scene.step == scene.Step.GUARD, "Three punch finish")
    await walk_to(scene.trial.boss_x - 80)
    await jab()
    check(scene.guardian.shield and scene.guardian.hp == 90, "Shield blocked")
    check(is_equal_approx(skill_key.modulate.a, 1.0), "Skill contrast restored")
    await shot("guardian")
    finger(1,"skill",true)
    await tick(4)
    finger(1,"skill",false)
    await tick(5)
    var scroll = scene.scroll
    for choice in scroll.choices:
        if choice.text.ends_with(scroll.VERSES[scroll.verse][3]):
            await button_tap(choice)
            break
    await tick(95)
    await jab()
    check(not scene.guardian.shield and scene.guardian.hp == 60, "Shield down")
    for i in 140:
        if scene.guardian.warning >= 0.56:
            break
        await tick(1)
    check(scene.hint.text.contains("快跳"), "Wave jump cue")
    await shot("warning")
    finger(1,"jump",true)
    await tick(4)
    finger(1,"jump",false)
    await tick(54)
    check(player.health == 3, "Dodged wave")
    for round_index in 3:
        await jab()
        await jab()
        if round_index == 0:
            check(scene.guardian.second_form and scene.guardian.parrying, "Second form")
            for frame in 150:
                if scene._wave_due():
                    break
                await tick(1)
            check(scene.hint.text.contains("站稳"), "High warning")
            await shot("high_palm")
            await tick(45)
            check(scene.high_pulse and player.health == 3, "Ducked high wave")
        elif round_index == 1:
            for i in 140:
                if scene.guardian.warning >= 0.6:
                    break
                await tick(1)
            finger(1, "jump", true)
            await tick(4)
            finger(1, "jump", false)
            await tick(56)
    await jab()
    check(player.health == 3, "Dodge repeated waves")
    check(scene.guardian.hp == 0, "Guardian defeated")
    await button_tap(scene.pause_button)
    await button_tap(scene.menu.buttons[2])
    if SUITE == "all":
        for title in ["竹影画笺","西檐画笺"]:
            check(scene.menu.mode == "book" and scene.menu.headline.text == title, "Book " + title)
            await button_tap(scene.menu.buttons[0])
    check(scene.menu.mode == "book" and scene.menu.headline.text == "花雨画笺", "Collected page")
    await button_tap(scene.menu.buttons[0])
    check(scene.menu.mode == "book" and scene.menu.headline.text == "登鹳雀楼", "Review poem")
    await shot("review")
    await button_tap(scene.menu.buttons[scene.menu.actions.size() - 1])
    await button_tap(scene.menu.buttons[0])
    await walk_to(scene.trial.finish - 325)
    await shot("gate")
    await walk_to(scene.trial.finish + 5)
    check(scene.menu.mode == "farewell" and scene.record.run.is_empty() and scene.record.medals > 0, "Farewell reward")
    await shot("farewell")
    await button_tap(scene.menu.buttons[0])
    check(scene.menu.mode == "won", "Trial won")
    var pages := 3 if SUITE == "all" else 1
    check(scene.menu.detail.text.contains("画笺%d/3" % pages), "Victory pages %d" % pages)
    record("Net gameplay %.2fs" % scene.elapsed)
    await shot("victory")
    if scene.menu.mode == "won":
        await button_tap(scene.menu.buttons[0])
        await tick(25)
        var fresh = get_tree().current_scene
        check(fresh.started and fresh.player.health == 3 and not fresh.saved.has(true)
            and fresh.step == fresh.Step.POST and not get_tree().paused, "Fresh replay")

func ferry_demo():
    # An inherited scene swaps only its data resource. Use touch input throughout.
    var tree := get_tree()
    var first_key: StringName = tree.current_scene.trial.best_key()
    var first_score: int = tree.get_meta(first_key, 0)
    tree.paused = false
    tree.change_scene_to_file("res://scenes/prototypes/ferry_demo.tscn")
    await tree.scene_changed
    scene = tree.current_scene
    player = scene.player
    post = scene.training_dummy
    var route = scene.trial
    check(scene.menu.chapter.text.contains("听雨渡") and scene.saved.size() == 2
        and scene.guardian.hp == 50 and not tree.has_meta(route.best_key()), "Ferry data")
    await button_tap(scene.menu.buttons[0])
    await walk_to(route.post_x - 70)
    for i in 5:
        await jab()
    check(scene.step == scene.Step.TRAIL, "Ferry post")
    for x in route.seals:
        await walk_to(x - 155)
        finger(0, "move_right", true)
        finger(1, "jump", true)
        await tick(4)
        finger(1, "jump", false)
        await tick(22)
        if x == route.seals[0]:
            await shot("ferry")
        await tick(29)
        finger(0, "move_right", false)
        await tick(5)
    check(scene.saved.count(true) == 2 and scene.step == scene.Step.GUARD, "Ferry seals")
    await walk_to(route.boss_x - 80)
    finger(1, "skill", true)
    await tick(4)
    finger(1, "skill", false)
    var scroll = scene.scroll
    check(scroll.visible and scroll.heading.text == "春晓", "Ferry poem")
    await shot("spring")
    for choice in scroll.choices:
        if choice.text.ends_with("花落知多少"):
            await button_tap(choice)
            break
    await tick(85)
    for i in 3:
        await jab()
    await walk_to(route.finish + 5)
    check(scene.menu.mode == "won" and scene.menu.headline.text == "听雨通关", "Ferry won")
    check(tree.get_meta(route.best_key(), 0) > 0 and first_score > 0 and
        tree.get_meta(first_key, 0) == first_score and first_key != route.best_key(), "Separate best times")
    await shot("ferry_won")

func practice():
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/main/main.tscn")
    await get_tree().scene_changed
    scene = null
    await reset_court()

func run():
    await tick(30)
    record("RUN %s %s" % [RUN, SUITE])
    record("Godot %s | %s %s | %s | %s" % [Engine.get_version_info().string, OS.get_name(), OS.get_version(), OS.get_model_name(), RenderingServer.get_video_adapter_name()])
    if SUITE in ["river","river_wave"]:
        await river_run()
    if SUITE in ["trial", "all"]:
        if not get_tree().has_meta("old_trail"):
            await button_tap(get_tree().current_scene.menu.buttons[1])
        if SOAK_SECONDS:
            await endurance()
        else:
            await trial()
        await ferry_demo()
    await practice()
    if rendered:
        layout()
    if SUITE in ["skill", "all"]:
        await approach()
        await skill()
        await reset_court()
    if SUITE in ["training", "all"]:
        await approach()
        await training()
        await jump_assist()
        await reset_court()
    await shot("court")
    record("DONE failures=%d" % errors)
    log_file.close()
    if OS.get_name() != "iOS":
        get_tree().quit(0 if errors == 0 else 1)
    queue_free()

func river_run_to(target: float, strike:=true):
    var from: int = scene.zone
    var sign_x := 1 if player.position.x<target else -1
    var button := "move_right" if sign_x>0 else "move_left"
    finger(0,button,true)
    var before: int = scene.falls
    for i in 360:
        if (target-player.position.x)*sign_x<3 or scene.zone!=from or scene.finished or scene.falls!=before:
            break
        if strike and i%17==0 and player.is_on_floor():
            finger(1,"attack",true)
        if i%17==2:
            finger(1,"attack",false)
        await tick(1)
    finger(0,button,false)
    finger(1,"attack",false)
    await tick(4)
    record("run %d @%d %s hp%d falls%d"%[target,scene.zone,player.position,player.health,scene.falls])

func slide_to_fist():
    var event := InputEventScreenDrag.new()
    event.index = 1
    event.position = scene.ui.get_node("attack").get_global_rect().get_center()
    get_tree().root.push_input(event,true)

func leap(x: int, extra:=-1, thrust:=-1, boost:=-1, photo:=""):
    var roll: bool = photo=="flight" and SUITE=="river"
    var swing_before: int = scene.swing
    var direction := 1 if player.position.x<x else -1
    var key := "move_right" if direction==1 else "move_left"
    var prev: int = scene.falls
    finger(0,key,true)
    for i in 175:
        if scene.falls>prev or scene.finished:
            break
        if i==0 or i==extra:
            finger(1,"jump",true)
        if (i==16 and not roll) or (extra>=0 and i==extra+16):
            finger(1,"jump",false)
        if photo=="cloud_ready" and i==18:
            check(scene.ui._can_step and scene.ui._can_fly,"Cloud and fly ready")
            shot(photo)
        if photo=="flight" and i==18:
            check(scene.ui._can_fly and scene.ui.get_node("attack").modulate.a>=0.61,"Fly ready")
            shot("air_ready")
        if roll and i==thrust:
            slide_to_fist()
        elif roll and i==thrust+3:
            finger(1,"attack",false)
        elif i==thrust or i==boost:
            finger(2,"attack",true)
        if photo=="flight" and i==thrust+5:
            check(scene.dash>0 and scene.swing==swing_before+1 and not scene.ui._can_fly,"Slide fly" if roll else "Tap fly")
        if (thrust>=0 and i==thrust+3) or (boost>=0 and i==boost+3):
            finger(2,"attack",false)
        if i==(60 if photo=="tide" else 29) and not photo.is_empty() and photo!="cloud_ready":
            shot(photo)
        if direction*(x-player.position.x)<4:
            finger(0,key,false)
        if i>8 and player.is_on_floor() and player.velocity.y>=0 and scene.land_index>=0:
            break
        await tick(1)
    finger(1,"jump",false)
    finger(2,"attack",false)
    finger(0,key,false)
    await tick(2)
    if photo=="flight":
        check(scene.landing>0 and not scene.ui._can_fly,"Landing feedback")
        await shot("landing")
    record("jump %d @%d %s hp%d falls%d"%[x,scene.zone,player.position,player.health,scene.falls])

func duel():
    var left_hand := ""
    var portrait := false
    var second := false
    var wave_seen := false
    var impact_seen := false
    var guard_seen := false
    var punched := false
    var jumped_rush := false
    var stopped := false
    var boss: bool = scene.zone==5
    for i in 1700:
        if not scene.fight.guarded():
            break
        var foe: Dictionary = scene.fight.enemies[-1]
        var dx: float = foe.at.x-player.position.x
        var key := "move_right" if dx>0 else "move_left"
        var range_x := 390 if boss else 103
        if absf(dx)<range_x and scene.facing*dx>0:
            key = ""
        if left_hand!=key:
            if left_hand!="":
                finger(0,left_hand,false)
            if key!="":
                finger(0,key,true)
            left_hand = key
        finger(1,"attack",false)
        if player.velocity.y >= -480:
            finger(2,"jump",false)
        if boss and not impact_seen and not scene.hit_marks.is_empty() and scene.hit_marks[-1].big:
            impact_seen = true
            shot("impact")
        if foe.phase=="surge" and not wave_seen:
            if scene.fight.wave_radius(foe)>150:
                shot("surge")
                wave_seen = true
        var jump_wave: bool = foe.phase=="surge" and absf(dx)-scene.fight.wave_radius(foe)<210 and absf(dx)>scene.fight.wave_radius(foe)
        if foe.phase=="roar" and foe.left<0.20 and absf(dx)<400:
            jump_wave = true
        var intercept: bool = boss and SUITE=="river_wave" and scene.fight.phase_two and not stopped
        if boss and foe.phase=="rush" and absf(dx)<95 and player.position.y<foe.at.y-108:
            jumped_rush = true
        if intercept and scene.fight.parries>0:
            stopped = true
            shot("parry")
        if intercept and foe.phase in ["rest","aim","rush"]:
            if scene.fight.in_reach(foe) and not guard_seen:
                shot("guard")
                guard_seen = true
            if guard_seen and not punched and scene.fight.in_reach(foe) and absf(dx)<258:
                punched = true
                finger(1,"attack",true)
        elif (jump_wave or (foe.phase=="aim" and foe.left<0.26)) and player.is_on_floor():
            finger(2,"jump",true)
        elif player.is_on_floor() and i%13==0:
            finger(1,"attack",true)
        if (not boss or foe.phase=="draw") and not portrait:
            shot("lion" if boss else "elite")
            portrait = true
        if boss and scene.fight.phase_two and not second and foe.phase=="aim":
            shot("lion_rush")
            second = true
        await tick(1)
    if left_hand!="":
        finger(0,left_hand,false)
    finger(1,"attack",false)
    finger(2,"jump",false)
    await tick(9)
    record("duel @%d %s hp%d falls%d reflected%d"%[scene.zone,player.position,player.health,scene.falls,scene.fight.counters])
    if boss:
        if SUITE=="river_wave":
            check(guard_seen and stopped,"Stop lion rush")
        else:
            check(jumped_rush and scene.fight.parries==0,"Evade lion rush")
        check(impact_seen,"Heavy hit feedback")
        check(wave_seen and not scene.fight.surge_hit,"Clear ground wave")
    check(not scene.fight.guarded(),"Defeat lion" if boss else "Defeat elite")

func sky_route():
    await river_run_to(154)
    check(scene.zone==2,"Cloud gate")
    if errors:
        return
    await river_run_to(532)
    await leap(1250,-1,-1,-1,"drum")
    await river_run_to(1510)
    await leap(1910)
    await river_run_to(2180)
    await leap(2970)
    await shot("cloud")
    if SUITE=="river_wave":
        await leap(2670)
        await leap(2340)
        await shot("verse")
        await leap(2010)
        check(scene.verse_step==3,"Complete missing line")
        finger(1,"attack",true)
        await tick(3)
        finger(1,"attack",false)
        await tick(37)
        check(scene.sailing,"Ride paper cranes")
        await shot("cranes")
        for i in 155:
            if not scene.sailing and player.is_on_floor():
                break
            await tick(1)
        check(player.position.x>3900 and player.is_on_floor(),"Land by bell")
    else:
        check(scene.verse_step==0,"Skip verse path")
        await river_run_to(3050)
        await leap(3470,-1,24)
        await river_run_to(3540)
        await leap(3860)
    await river_run_to(4040)
    check(scene.zone==1 and (scene.arts&1)!=0,"Cloud step")

func cave_route():
    await river_run_to(1570)
    check(scene.zone==3,"Cave gate")
    if errors:
        return
    await river_run_to(580,false)
    await shot("cave")
    if SUITE=="river_wave":
        await leap(794)
        await leap(1095)
        await pocket(1)
        check(scene.page_count()==2,"Cave scroll")
        await shot("moon")
        await leap(1470)
        await leap(1750)
        await shot("high_path")
        await leap(2090)
        check("cave_light" in scene.taken and scene.flag==1 and player.health==5,"Upper cave lantern")
        await shot("lantern")
    else:
        await river_run_to(1290)
        await leap(1710,-1,20)
        check(not "cave_light" in scene.taken and player.position.y>500,"Lower cave bypass")
    await river_run_to(2160)
    await leap(2520)
    await river_run_to(2640)
    await leap(3030)
    await duel()
    await river_run_to(3760)
    check(scene.zone==1 and (scene.arts&2)!=0,"Wave fist")

func fly_kites():
    finger(0,"move_right",true)
    for frame in 235:
        if frame in [0,25]:
            finger(1,"jump",true)
        if frame in [17,41]:
            finger(1,"jump",false)
        if frame in [45,81,117,153]:
            record("kite %d %s %d"%[frame,player.position,scene.kite_step])
            finger(2,"attack",true)
        if frame in [48,84,120,156]:
            finger(2,"attack",false)
        if frame==76:
            shot("kites")
        await tick(1)
        if frame>10 and player.is_on_floor():
            break
    finger(0,"move_right",false)
    finger(1,"jump",false)
    finger(2,"attack",false)
    await tick(3)
    record("kite landing %s"%player.position)
    check("sky_kites" in scene.taken and player.is_on_floor() and player.position.x>6650,"Three kites without landing")

func river_run():
    scene = get_tree().current_scene
    player = scene.player
    post = scene.training_dummy
    await shot("river_title")
    await button_tap(scene.menu.buttons[0])
    await tick(18)
    scene = get_tree().current_scene
    player = scene.player
    post = scene.training_dummy
    check(scene.letter.visible and scene.letter.page=="start" and scene.elapsed==0,"Opening dispatch")
    await shot("dispatch")
    await button_tap(scene.letter.button)
    await tick(12)
    if rendered:
        await RenderingServer.frame_post_draw
        layout()
    check(scene.zone==0 and player.is_on_floor(),"River entry")
    await shot("bank")
    if SUITE=="river":
        await button_tap(scene.pause_button)
        await button_tap(scene.menu.buttons[2])
        check(scene.menu.mode=="bag","Open satchel")
        await button_tap(scene.menu.buttons[0])
        check(scene.letter.visible and scene.letter.page=="album","Preview album")
        await button_tap(scene.letter.button)
        await button_tap(scene.menu.buttons[0])
    await river_run_to(575)
    await leap(930)
    if SUITE=="river_wave":
        await river_run_to(1120)
        await leap(1290)
        await leap(1620)
        await pocket(0)
        check(scene.page_count()==1,"Reed scroll")
        await shot("reed")
        await leap(2090,-1,24,-1,"flight")
    else:
        await river_run_to(1425)
        await leap(2010,-1,24,-1,"flight")
    check(player.position.x>1910 and scene.falls==0,"Clear long gap")
    if errors:
        return
    await river_run_to(2480)
    await leap(2770)
    await river_run_to(2910)
    await leap(3250)
    await river_run_to(3450)
    check(scene.zone==1,"Fork reached")
    if errors:
        return
    await shot("fork")
    if SUITE=="river_wave":
        await cave_route()
        if not errors:
            await sky_route()
    else:
        await sky_route()
        if not errors:
            await cave_route()
    if errors:
        return
    await leap(875,26)
    check(scene.zone==4,"Double jump gate")
    if errors:
        return
    await river_run_to(585)
    await leap(924,26,-1,-1,"cloud_ready")
    await river_run_to(1240)
    await leap(1550)
    await leap(1980)
    await leap(2350)
    await river_run_to(2660)
    await leap(3650,46,25,60,"relay")
    check(scene.flag>=1 and player.position.x>=3460,"Wind relay")
    if errors:
        return
    await river_run_to(3840)
    await leap(4480)
    if SUITE=="river_wave":
        await river_run_to(4540)
        await pocket(2)
        check(scene.page_count()==3, "Poem complete")
    await river_run_to(4610)
    await leap(5010)
    await river_run_to(5160)
    check(scene.flag==3,"Kite lamp")
    await shot("fork_bridge")
    if SUITE=="river_wave":
        await fly_kites()
    else:
        await leap(5550)
        await leap(5980,21,-1,-1,"bridge")
        await leap(6400,22)
        await leap(6780)
        check(player.position.x>6650 and not "sky_kites" in scene.taken,"Cross stone bridge")
    if errors:
        return
    await river_run_to(7220)
    check(scene.kite_guard==(SUITE=="river_wave"),"Kite reward matches route")
    check(scene.zone==5,"Guardian stage")
    if scene.kite_guard:
        await shot("kite_guard")
    if errors:
        return
    if SUITE=="river":
        await leap(548,18)
        check(scene.bells.size()==1,"First bell terrace")
        await leap(1075,25,44)
        check(scene.bells.size()==2 and scene.shield>3,"Twin bell shield")
        await shot("bells")
        await river_run_to(849,false)
    await duel()
    check(scene.fight.phase_two,"Second style")
    await river_run_to(1490)
    check(scene.zone==6,"Flood stage")
    if errors:
        return
    await river_run_to(610)
    check(scene.chase_stage==1,"Broken shore")
    await leap(971,-1,-1,-1,"flood")
    await leap(1390,23)
    await leap(1850,27)
    await river_run_to(2120)
    await leap(2960)
    check(scene.chase_stage==2 and scene.drum_wind,"Drum repels tide")
    await shot("tailwind")
    await river_run_to(3130)
    if SUITE=="river_wave":
        await leap(3785,-1,57,-1,"tide")
        check(scene.tide_braked,"Freeze ink tide")
    else:
        await leap(3785,27,51,-1,"tide")
        check(not scene.tide_braked,"Jump above tide pearl")
    check(scene.chase_stage==3,"Last sprint")
    await leap(4250,25)
    await river_run_to(4500)
    var saved_time: float = scene.elapsed
    check(scene.finished and not scene.letter.visible,"Board boat")
    await tick(32)
    await shot("handover")
    await tick(87)
    await shot("harbour")
    await tick(45)
    check(scene.elapsed==saved_time,"Arrival untimed")
    check(scene.finished and scene.letter.visible and scene.letter.page=="end","Landing lights")
    await tick(100)
    await shot("lights")
    await button_tap(scene.letter.button)
    check(scene.finished and scene.menu.mode=="won","Delivered letter")
    if not errors:
        await shot("delivered")
        await button_tap(scene.menu.buttons[2])
        check(scene.letter.visible and scene.letter.page=="album" and scene.album==(15 if SUITE=="river_wave" else 0),"Album matches route")
        await tick(92)
        await shot("album")
        await button_tap(scene.letter.button)
        check(scene.menu.visible and scene.menu.mode=="won","Return to results")
        record("Crossing %.2f s, hits %s, falls %s, pages %s"%[scene.elapsed,scene.hits,scene.falls,scene.page_count()])

func pocket(index: int):
    var origin: int = scene.zone
    await tick(5)
    finger(1,"skill",true)
    await tick(3)
    finger(1,"skill",false)
    await tick(8)
    check(scene.zone==8+index,"Poem entry %d"%index)
    if errors:
        return
    match index:
        0:
            await river_run_to(493)
            await leap(760)
            await leap(1040)
            await shot("cloud_scroll")
            await leap(811)
            await leap(469)
            if scene.zone==8:
                await river_run_to(420,false)
        1:
            await shot("echo")
            for i in 1250:
                if not scene.fight.guarded():
                    break
                for orb in scene.fight.shots:
                    if orb.team<0 and absf(orb.pos.x-player.position.x)<124:
                        finger(1,"attack",true)
                        await tick(2)
                        finger(1,"attack",false)
                        break
                await tick(1)
            check(scene.fight.counters>=3,"Three echoes")
            await river_run_to(1420,false)
        2:
            await river_run_to(501,false)
            finger(0,"move_right",true)
            finger(1,"jump",true)
            await tick(16)
            finger(1,"jump",false)
            await tick(8)
            var uses := 0
            for i in 165:
                if scene.dash_ready and scene.dash<=0 and not player.is_on_floor():
                    finger(2,"attack",true)
                    await tick(2)
                    finger(2,"attack",false)
                    uses += 1
                    if uses==3:
                        shot("sail")
                if player.position.x>1940:
                    break
                await tick(1)
            finger(0,"move_right",false)
            record("relay uses %d at %s"%[uses,player.position])
            await tick(18)
            check(uses>=4 and player.position.x>1880,"Crystal chain")
            if not errors:
                await river_run_to(2300)
    await tick(6)
    check(scene.zone==origin and scene.bookmark.is_empty(),"Return from poem %d"%index)
