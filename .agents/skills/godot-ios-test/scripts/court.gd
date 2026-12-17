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
    if SUITE in ["trial", "all"]:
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
