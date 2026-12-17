# Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_player.gd
extends SceneTree

var failed := false
var player: CharacterBody2D
var sprite: AnimatedSprite2D
var loops := 0

func _initialize() -> void:
    # The headless display defaults to a square, independent of project settings.
    if DisplayServer.get_name() == "headless":
        root.size = Vector2i(1280, 720)
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error(message)

func tick(frames: int) -> void:
    for i in frames:
        await physics_frame

func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func touch(index: int, action: String, pressed: bool) -> void:
    var button: Button = current_scene.get_node("HUD/Controls/" + action)
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = button.get_global_rect().get_center()
    event.pressed = pressed
    root.push_input(event, true)

func check_hud() -> void:
    var controls := current_scene.get_node_or_null("HUD/Controls")
    check(controls != null, "HUD loaded")
    if controls == null:
        return
    var captions: Array[String] = []
    for control in controls.get_children():
        if control is Button or control is Label:
            var font: Font = control.get_theme_font("font")
            check(font.resource_path.begins_with("res://assets/fonts/"), "Bundled font")
            for ch in control.text:
                check(font.has_char(ch.unicode_at(0)), "Missing glyph " + ch)
            captions.append(control.text)
    check("练功场  返回" in captions, "Missing court title")
    var icons := {"jump": "leap", "attack": "fist", "skill": "scroll"}
    for action in icons:
        var key: Button = controls.get_node(action)
        check(key.text.is_empty() and not key.accessibility_name.is_empty(), "Accessible icon " + action)
        check(key.icon != null and key.icon.resource_path.ends_with("/" + icons[action] + ".svg"), "HUD icon " + action)
    var title: Label = controls.get_node("CourtTitle")
    var seal: Label = controls.get_node("Seal")
    check(seal.get_rect().end.x + 8 <= title.position.x, "Seal overlaps court title")
    check(title.get_line_count() == 1, "Court title should fit on one line")

func check_court() -> void:
    var camera: Camera2D = player.get_node("Camera2D")
    var valley: Sprite2D = current_scene.get_node("BambooCourt/Dawn/Valley")
    var bamboo: Sprite2D = current_scene.get_node("BambooCourt/Forest/West")
    var paving: Node2D = current_scene.get_node("BambooCourt/Paving")
    var left_edges: Vector3
    for side in [-1, 1]:
        player.position.x = 130 if side < 0 else 3070
        var code := KEY_LEFT if side < 0 else KEY_RIGHT
        key(code, true)
        await tick(25)
        key(code, false)
        check(player.is_on_wall() and player.is_on_floor(), "Boundary collision")
        var center := camera.get_screen_center_position()
        var view := root.get_visible_rect().size
        var half_width := view.x / (2.0 * camera.zoom.x)
        var limit := camera.limit_left + half_width if side < 0 else camera.limit_right - half_width
        check(absf(center.x - limit) < 1.0, "Horizontal limit")
        var sky := valley.get_global_transform_with_canvas() * valley.get_rect()
        var floor_rect := Rect2()
        for tile: Sprite2D in paving.get_children():
            if not tile.visible:
                continue
            var part := tile.get_global_transform_with_canvas() * tile.get_rect()
            if floor_rect.has_area():
                check(absf(floor_rect.end.x - part.position.x) < 0.01, "Continuous terrace")
                floor_rect = floor_rect.merge(part)
            else:
                floor_rect = part
        var edges := Vector3(sky.position.x, bamboo.get_global_transform_with_canvas().origin.x, floor_rect.position.x)
        if side < 0:
            left_edges = edges
        else:
            var scroll := left_edges - edges
            check(0 < scroll.x and scroll.x < scroll.y and scroll.y < scroll.z, "Parallax order")
        check(sky.encloses(Rect2(0, 0, view.x, floor_rect.position.y)), "Valley fills the view")
        check(floor_rect.position.x <= 0 and floor_rect.end.x >= view.x and floor_rect.end.y >= view.y, "Terrace fills the view")

func check_jump_timing() -> void:
    # A second tap during ascent should neither boost the jump nor survive to landing.
    touch(0, "jump", true)
    await tick(3)
    touch(0, "jump", false)
    var rising := player.velocity.y
    touch(0, "jump", true)
    await tick(3)
    check(player.velocity.y > rising, "No second jump while rising")
    await tick(62)
    check(player.is_on_floor(), "Held jump and expired buffer do not repeat")
    touch(0, "jump", false)
    await tick(2)

    for interrupted in [false, true]:
        touch(0, "jump", true)
        await tick(3)
        touch(0, "jump", false)
        for i in 60:
            if player.velocity.y > 0 and player.position.y > 620:
                break
            await tick(1)
        check(not player.is_on_floor(), "Buffered tap precedes landing")
        touch(0, "jump", true)
        await tick(1)
        touch(0, "jump", false)
        if interrupted:
            paused = true
            await tick(2)
            paused = false
        await tick(9)
        if interrupted:
            check(player.is_on_floor(), "Pause clears the queued jump")
        else:
            check(player.velocity.y < 0 and not player.is_on_floor(), "Tap just before landing jumps")
        await tick(58)

    # The top of the practice post is a real platform with a 120 px drop.
    for delay in [2, 8]:
        player.position = current_scene.training_dummy.position - Vector2(0, 121)
        player.velocity = Vector2.ZERO
        await tick(6)
        check(player.is_on_floor() and player.position.y < 541, "Stand on post")
        touch(0, "move_right", true)
        for i in 24:
            await tick(1)
            if not player.is_on_floor():
                break
        await tick(delay)
        check(not player.is_on_floor(), "Walked off post")
        touch(1, "jump", true)
        await tick(2)
        touch(1, "jump", false)
        touch(0, "move_right", false)
        check((player.velocity.y < 0) == (delay == 2), "Ledge grace has a deadline")
        await tick(75)
    player.position.x = 640

func run() -> void:
    change_scene_to_file("res://scenes/main/main.tscn")
    await scene_changed
    player = current_scene.get_node("Player")
    sprite = player.get_node("AnimatedSprite2D")
    sprite.animation_looped.connect(func(): loops += 1)
    await tick(70)
    check_hud()
    check(player.is_on_floor() and absf(player.position.y - 660) < 0.5, "Floor")
    check(sprite.animation == &"idle" and loops == 1, "Idle loop")
    var frames := sprite.sprite_frames
    check(frames.get_frame_count(&"idle") == 6 and frames.get_animation_speed(&"idle") == 6, "Idle timing")
    for animation in frames.get_animation_names():
        for i in frames.get_frame_count(animation):
            var image := frames.get_frame_texture(animation, i).get_image()
            check(image.get_size() == Vector2i(384, 336), "Frame dimensions")
            check(image.get_pixel(0, 0).a == 0, "Transparent corner")
            if animation == &"idle":
                check(image.get_used_rect().end.y == 320, "Idle foot pivot")
    var start_x := player.position.x
    key(KEY_LEFT, true)
    await tick(6)
    check(player.position.x < start_x and sprite.flip_h and sprite.animation == &"run", "Left")
    key(KEY_LEFT, false)
    key(KEY_RIGHT, true)
    await tick(12)
    check(player.position.x > start_x and not sprite.flip_h and sprite.animation == &"run", "Right")
    key(KEY_RIGHT, false)
    key(KEY_SPACE, true)
    await tick(3)
    key(KEY_SPACE, false)
    check(sprite.animation == &"jump" and player.velocity.y < 0, "Jump")
    await tick(30)
    check(sprite.animation == &"fall" and player.velocity.y > 0, "Fall")
    var camera: Camera2D = player.get_node("Camera2D")
    check(absf(camera.get_screen_center_position().y - 500.0) < 0.1, "Stable horizon")
    await tick(30)
    check(sprite.animation == &"idle" and player.is_on_floor(), "Landing")
    key(KEY_J, true)
    await tick(3)
    key(KEY_J, false)
    check(sprite.animation == &"attack", "Attack")
    await tick(32)
    check(sprite.animation == &"idle", "Attack recovery")
    touch(0, "move_right", true)
    await tick(4)
    touch(1, "jump", true)
    await tick(3)
    check(player.velocity.x > 0 and player.velocity.y < 0, "Two-finger running jump")
    touch(1, "jump", false)
    await tick(2)
    check(player.velocity.x > 0 and not Input.is_action_pressed("jump"), "Independent release")
    touch(0, "move_right", false)
    await tick(60)
    check(sprite.animation == &"idle" and is_zero_approx(player.velocity.x), "Touch release")
    touch(0, "attack", true)
    await tick(3)
    check(sprite.animation == &"attack", "Touch attack")
    touch(0, "attack", false)
    await tick(30)
    await check_jump_timing()
    for interrupted in [false, true]:
        player.recoil(-1.0)
        await tick(7)
        touch(1, "jump", true)
        await tick(2)
        touch(1, "jump", false)
        check(player.is_on_floor(), "No escape during recoil")
        if interrupted:
            paused = true
            await tick(2)
            paused = false
        await tick(6)
        check((player.velocity.y < 0) == (not interrupted), "Late jump after recoil respects pause")
        await tick(60)
    await check_court()
    for scene in ["res://player.tscn", "res://scenes/player/player.tscn"]:
        change_scene_to_file(scene)
        await scene_changed
        await tick(15)
        check(current_scene.position.y == 0 and current_scene.get_node("AnimatedSprite2D").is_playing(), scene)
    print("Player checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)
