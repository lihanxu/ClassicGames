extends SceneTree

# The runner invokes each pass in a separate process sharing only this test file.
func _initialize():
    run.call_deferred()

func run():
    var args := OS.get_cmdline_user_args()
    if args.size() != 2 or not args[0].is_valid_identifier() or not args[1] in ["write", "read"]:
        quit(2)
        return
    var path := "user://restart_" + args[0] + ".json"
    set_meta("test_profile", path)
    set_meta("old_trail", true)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await scene_changed
    var level = current_scene
    var ok := false
    if args[1] == "write":
        level.menu._select(0)
        if level.menu.mode == "letter":
            level.menu._select(0)
        level.step = level.Step.GUARD
        level.saved.fill(true)
        level.walk.lit = 4
        level.walk.leaves = 2
        level.lookout.page_found = true
        level.record.paper = true
        level.elapsed = 83
        level.hurt = 1
        level.player.health = 2
        level.player.charge_punch()
        level._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
        ok = paused and level.menu.mode == "pause" and FileAccess.file_exists(path)
    else:
        var offered: bool = level.menu.buttons[0].text == "继续闯关"
        level.menu._select(0)
        await physics_frame
        ok = offered and level.step == level.Step.GUARD and level.lookout.read and level.lookout.page_found \
            and level.player.health == 2 and level.player.charged and level.elapsed >= 83 and level.hurt == 1 \
            and level.walk.leaves == 2 and not level.badger.visible and not level.crane.visible \
            and not level.puppet.visible and not level.training_dummy.visible and level.guardian.shield \
            and absf(level.player.position.x - level.trial.guard_start) < 2
        for suffix in ["", ".bak", ".tmp"]:
            if FileAccess.file_exists(path + suffix):
                DirAccess.remove_absolute(path + suffix)
    print("Restart ", args[1], ": ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
