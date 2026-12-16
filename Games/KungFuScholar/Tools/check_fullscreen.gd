extends "check_player.gd"

# Physical window sizes with synthetic insets, plus the measured iPhone 17 values.
const CASES := [
    [Vector2i(1334, 750), Rect2i(0, 0, 1334, 750)],
    [Vector2i(2622, 1206), Rect2i(186, 0, 2250, 1146)],
    [Vector2i(2868, 1320), Rect2i(192, 0, 2484, 1257)],
    [Vector2i(2436, 1125), Rect2i(132, 0, 2304, 1062)],
    [Vector2i(2048, 1536), Rect2i(0, 0, 2048, 1496)],
    [Vector2i(1280, 720), Rect2i(0, 0, 1280, 720)],
]

func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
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
        touch(0, "move_left", true)
        touch(1, "jump", true)
        await tick(3)
        check(player.velocity.x < 0 and player.velocity.y < 0, "Dual input after resize")
        touch(1, "jump", false)
        touch(0, "move_left", false)
        await tick(60)
        await check_court()
        player.position.x = 640
    print("Fullscreen checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)
