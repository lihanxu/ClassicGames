extends "check_player.gd"

var scroll
var dummy
var badge: Label

func tap(button: Button) -> void:
    for down in [true, false]:
        var event := InputEventScreenTouch.new()
        event.position = button.get_global_rect().get_center()
        event.index = 2
        event.pressed = down
        root.push_input(event, true)
        await tick(2)

func press(code: Key) -> void:
    key(code, true)
    await tick(2)
    key(code, false)
    await tick(2)

func check_font(text: String) -> void:
    var font: Font = scroll.heading.get_theme_font("font")
    for ch in text:
        check(font.has_char(ch.unicode_at(0)), "Missing glyph " + ch)

func answer_index() -> int:
    for i in 3:
        if scroll.choices[i].text.ends_with(scroll.VERSES[scroll.verse][3]):
            return i
    return -1

func answer(by_touch: bool) -> void:
    var index := answer_index()
    check(index >= 0, "Correct continuation is available")
    var poem: Array = scroll.VERSES[scroll.verse]
    var options := {}
    for option in scroll.choices:
        var words: String = option.text.substr(1).strip_edges()
        check(words.length() == 5 and not options.has(words), "Distinct five-character choices")
        options[words] = true
    check(options.size() == 3 and options.has(poem[3]), "Exactly one matching answer")
    if by_touch:
        await tap(scroll.choices[index])
    else:
        await press(KEY_1 + index)
    check(scroll.line.text == poem[2] + "，" + poem[3] + "。", "Completed verse")
    check_font(scroll.feedback.text)
    await press(KEY_ESCAPE)
    check(paused and not player.charged, "Cannot skip reward")
    await tick(73)
    check(player.charged and badge.visible and not paused and not scroll.visible, "Charge granted once")
    var skill: Button = current_scene.ui.get_node("skill")
    check(skill.icon == preload("res://assets/controls/fist.svg") and skill.text.is_empty(), "Charged fist")

func run() -> void:
    change_scene_to_file("res://scenes/main/main.tscn")
    await scene_changed
    player = current_scene.get_node("Player")
    dummy = current_scene.get_node("TrainingDummy")
    scroll = current_scene.scroll
    badge = current_scene.ui.get_node("Charge")
    await tick(5)
    check_font("诗补全诗句返回技拳唐123")
    var titles := {}
    for poem in scroll.VERSES:
        check(not titles.has(poem[0]), "Unambiguous title for saved review")
        titles[poem[0]] = true
        for text in poem:
            check_font(text)
    touch(0, "move_right", true)
    await tick(3)
    touch(1, "skill", true)
    await tick(3)
    check(paused and scroll.visible and not current_scene.ui.visible, "Touch opens scroll")
    var frozen := player.position
    touch(1, "skill", false)
    touch(0, "move_right", false)
    await tick(90)
    check(player.position == frozen, "Player paused")
    await tap(scroll.back)
    check(not paused and not player.charged and scroll.verse == 0, "Cancel")
    check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("skill"), "Touch release while paused")
    await press(KEY_K)
    check(paused and scroll.visible, "Keyboard opens scroll")
    check_font(scroll.line.text + scroll.feedback.text)
    var wrong := (answer_index() + 1) % 3
    await tap(scroll.choices[wrong])
    check(scroll.choices[wrong].disabled and scroll.feedback.text == scroll.VERSES[0][4] and not player.charged, "Wrong answer shows clue")
    await answer(true)
    await press(KEY_J)
    await tick(34)
    check(player.charged and dummy.durability == 50, "Miss keeps charge")
    player.position.x = 873
    await tick(3)
    touch(1, "skill", true)
    await tick(3)
    touch(1, "skill", false)
    await tick(12)
    check(not player.charged and not badge.visible and dummy.durability == 20 and dummy.combo == 1, "Powered punch")
    check(current_scene.ui.get_node("skill").icon == preload("res://assets/controls/scroll.svg"), "Scroll returns after hit")
    check(dummy.get_node("Impact")._powered and dummy.damage.text == "-30", "Powered impact")
    await tick(20)
    await press(KEY_J)
    await tick(32)
    check(dummy.durability == 10 and dummy.combo == 2 and not dummy.get_node("Impact")._powered, "Normal follow-up")
    await press(KEY_K)
    await tick(95)
    check(dummy.combo == 2 and paused, "Combo timeout paused")
    await answer(false)
    await press(KEY_K)
    await tick(12)
    check(dummy.durability == 0 and dummy.damage.text == "-10" and not player.charged, "Overkill limited")
    await tick(20)
    await press(KEY_K)
    await answer(true)
    await press(KEY_J)
    await tick(32)
    check(player.charged and dummy.durability == 0, "Resetting post rejects hit without using charge")
    await tick(47)
    check(dummy.durability == 50, "Post recovered")
    await press(KEY_J)
    await tick(31)
    check(dummy.durability == 20 and not player.charged, "Charge applied after reset")
    for i in range(3, scroll.VERSES.size()):
        await press(KEY_K)
        check(scroll.verse == i and paused, "Next poem")
        await answer(true)
        await tick(103)
        await press(KEY_J)
        await tick(36)
    check(scroll.verse == 0, "Poetry cycle")
    await press(KEY_K)
    await press(KEY_ESCAPE)
    check(not paused and not player.charged, "Escape resumes")
    print("Skill checks: ", "FAILED" if failed else "PASS")
    quit(1 if failed else 0)
