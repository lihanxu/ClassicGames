extends "check_player.gd"

# Physical window sizes with synthetic insets, plus the measured iPhone 17 values.
const CASES := [
    [Vector2i(1334, 750), Rect2i(0, 0, 1334, 750)],
    [Vector2i(2622, 1206), Rect2i(186, 0, 2250, 1146)],
    [Vector2i(2868, 1320), Rect2i(192, 0, 2484, 1257)],
    [Vector2i(2436, 1125), Rect2i(132, 0, 2304, 1062)],
    [Vector2i(2436, 1125), Rect2i(0, 0, 2304, 1062)],
    [Vector2i(2048, 1536), Rect2i(0, 0, 2048, 1496)],
    [Vector2i(1280, 720), Rect2i(0, 0, 1280, 720)],
]

func drag(index: int, point: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = index
    event.position = root.get_stretch_transform() * point
    root.push_input(event)

func check_pad() -> void:
    var ui: Control = current_scene.ui
    var left: Vector2 = ui.get_node("move_left").get_global_rect().get_center()
    var right: Vector2 = ui.get_node("move_right").get_global_rect().get_center()
    var center := (left + right) / 2
    var press := InputEventScreenTouch.new()
    press.index = 0
    press.pressed = true
    # A circle accepts diagonal pushes, but its bounding box corners are outside.
    press.position = center + Vector2(96, 96)
    root.push_input(press, true)
    drag(0, right)
    check(not Input.is_action_pressed("move_right"), "Ignore drag starting outside disc")
    touch(0, "move_right", false)
    press.position = center + Vector2(65, -80)
    root.push_input(press, true)
    check(Input.is_action_pressed("move_right") and ui._offset.y < 0, "Upper diagonal starts running")
    check(ui._offset.length() <= ui.TRAVEL + 0.01, "Knob stays inside ring")
    drag(0, center + Vector2(0, -142))
    check(is_zero_approx(Input.get_axis("move_left", "move_right")) and not Input.is_action_pressed("jump"), "Vertical motion stays neutral")
    drag(0, center + Vector2(-160, 120))
    check(Input.is_action_pressed("move_left") and ui._offset.y > 0, "Diagonal reversal beyond disc")
    touch(0, "move_left", false)
    check(ui._offset.is_zero_approx(), "Joystick recenters on release")
    press.position = center
    root.push_input(press, true)
    check(is_zero_approx(Input.get_axis("move_left", "move_right")), "Start on neutral")
    drag(0, center + Vector2(23, 0))
    var fine := Input.get_axis("move_left", "move_right")
    drag(0, center + Vector2(35, 0))
    var middle := Input.get_axis("move_left", "move_right")
    drag(0, right)
    check(fine >= 0.3 and fine < middle and middle < 1.0, "Progressive stick")
    check(is_equal_approx(Input.get_axis("move_left", "move_right"), 1.0), "Full run")
    drag(0, center + Vector2(-23, 0))
    check(is_equal_approx(Input.get_axis("move_left", "move_right"), -fine), "Symmetric fine movement")
    drag(0, left)
    touch(1, "move_right", true)
    touch(1, "move_right", false)
    touch(1, "jump", true)
    await tick(3)
    check(player.velocity.x < 0 and player.velocity.y < 0, "Second finger jumps without stealing direction")
    drag(0, center)
    await tick(2)
    check(is_zero_approx(player.velocity.x) and Input.is_action_pressed("jump"), "Neutral during jump")
    drag(0, center + Vector2(16, 0))
    check(not Input.is_action_pressed("move_right"), "Ignore drift near neutral")
    drag(0, right + Vector2(0, -128))
    await tick(2)
    check(player.velocity.x > 0 and not Input.is_action_pressed("move_left"), "Slide across with vertical drift")
    drag(0, center + Vector2(16, 0))
    check(Input.is_action_pressed("move_right"), "Hold at neutral boundary")
    check(Input.get_action_strength("move_right") < fine, "Feather speed on return")
    drag(1, ui.get_node("skill").get_global_rect().get_center())
    check(not Input.is_action_pressed("skill"), "Drags cannot open scroll")
    touch(1, "jump", false)
    drag(0, left)
    check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "Reverse directly")
    touch(0, "attack", false)
    check(not Input.is_action_pressed("move_left"), "Release outside pad")
    touch(0, "move_right", true)
    var cancel := InputEventScreenTouch.new()
    cancel.index = 0
    cancel.canceled = true
    root.push_input(cancel, true)
    check(not Input.is_action_pressed("move_right"), "Cancelled movement")
    touch(0, "move_right", true)
    var attack: Rect2 = ui.get_node("attack").get_global_rect()
    press.index = 1
    press.position = attack.get_center() + Vector2(attack.size.x / 2 + 6, 0)
    root.push_input(press, true)
    check(Input.is_action_pressed("attack"), "Attack accepts thumb just outside ring")
    ui.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("attack"), "Focus loss")
    drag(0, left)
    check(not Input.is_action_pressed("move_left"), "Ignore orphan drag")
    await tick(60)

func run() -> void:
    check(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "Both landscape orientations enabled")
    change_scene_to_file("res://scenes/main/main.tscn")
    await scene_changed
    player = current_scene.get_node("Player")
    for c in CASES:
        root.size = c[0]
        await tick(2)
        var view := root.get_visible_rect().size
        var pixels := Vector2(root.size)
        var safe := Rect2(c[1])
        var rect: Rect2 = current_scene.safe_rect(view, pixels, safe)
        current_scene._apply_layout(view, rect)
        await tick(3)
        var transform := root.get_stretch_transform()
        var visible := transform * Rect2(Vector2.ZERO, view)
        print(root.size, " view=", view, " safe=", rect)
        check(visible.position.is_zero_approx() and visible.size.is_equal_approx(pixels), "Full window")
        check(absf(transform.x.x - transform.y.y) < 0.003, "Uniform scaling")
        var buttons: Array[Rect2] = []
        for item in current_scene.ui.get_children():
            var area: Rect2 = transform * item.get_global_rect()
            check(safe.grow(-10).encloses(area), item.name + " safe area " + str(area))
            if item is Button:
                for other in buttons:
                    check(not other.intersects(area), "Overlapping buttons")
                buttons.append(area)
        check(buttons.size() == 5, "Touch controls")
        var scroll = current_scene.scroll
        touch(0, "skill", true)
        await tick(3)
        touch(0, "skill", false)
        check(paused and scroll.visible, "Scroll opens after resize")
        var paper: Rect2 = transform * scroll.paper.get_global_rect().grow(24)
        check(safe.encloses(paper), "Scroll inside safe area")
        for option in scroll.choices:
            check(paper.encloses(transform * option.get_global_rect()), "Answer inside scroll")
        # Supply physical pixels here to exercise Godot's window-to-viewport mapping.
        var finger := InputEventScreenTouch.new()
        finger.index = 1
        finger.position = transform * scroll.back.get_global_rect().get_center()
        finger.pressed = true
        root.push_input(finger)
        await tick(2)
        finger.pressed = false
        root.push_input(finger)
        await tick(2)
        check(not paused, "Return after resize")
        await check_pad()
        await check_court()
        # Sweep the longer adventure camera range as well as the training court.
        var trial = preload("res://data/trials/bamboo.tres")
        var valley = current_scene.get_node("BambooCourt/Dawn/Valley")
        var camera: Camera2D = player.get_node("Camera2D")
        var previous: int = current_scene.court_width
        current_scene.court_width = trial.length
        current_scene._apply_layout(view, rect)
        for point in [trial.finish - 325, trial.finish, trial.length - 30]:
            player.position = Vector2(point, 660)
            camera.reset_smoothing()
            camera.force_update_scroll()
            await tick(2)
            var sky: Rect2 = valley.get_global_transform_with_canvas() * valley.get_rect()
            check(sky.position.x <= 0 and sky.end.x >= view.x, "Gate background %s at %s on %s" % [sky, point, pixels])
        current_scene.court_width = previous
        player.position = Vector2(640, 660)
        player.velocity = Vector2.ZERO
        current_scene._apply_layout(view, rect)
    print("Fullscreen checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)
