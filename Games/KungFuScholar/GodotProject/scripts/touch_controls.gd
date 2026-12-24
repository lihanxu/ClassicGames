extends Control

# Coordinates are in the 720-high canvas, relative to the safe area.
const PAD_CENTER := Vector2(170, -150)
const PAD_RADIUS := 110.0
const KNOB_RADIUS := 46.0
const TRAVEL := PAD_RADIUS - KNOB_RADIUS - 6.0
const DEAD_ZONE := 22.0
const RUN_ZONE := 48.0
const WALK_STRENGTH := 0.32
const HIT_SLOP := 9.0
const RIM := Color("#f5d18b9c")
const IVORY := Color("#fff2cb")
const INK := Color("#092c2d")

const FIST := preload("res://assets/controls/fist.svg")
const LEAP := preload("res://assets/controls/leap.svg")
const SCROLL := preload("res://assets/controls/scroll.svg")

var _pad_finger := -1
var _direction := 0
var _offset := Vector2.ZERO
var _actions: Array[Button] = []
var _held: Dictionary[int, Button] = {}
var _charged := false
var _can_fly := false
var _can_step := false

func show_air_actions(fly: bool, step: bool) -> void:
	if fly != _can_fly:
		_can_fly = fly
		$attack/Face.queue_redraw()
	if step != _can_step:
		_can_step = step
		$jump/Face.queue_redraw()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var half_size := Vector2(PAD_RADIUS - DEAD_ZONE, PAD_RADIUS * 2)
	var side := Vector2((PAD_RADIUS + DEAD_ZONE) / 2, 0)
	_button("move_left", "向左移动", PAD_CENTER - side, half_size)
	_button("move_right", "向右移动", PAD_CENTER + side, half_size)
	_actions.append(_button("jump", "跳跃", Vector2(-254, -86), Vector2.ONE * 114, LEAP))
	_actions.append(_button("attack", "出拳", Vector2(-106, -98), Vector2.ONE * 136, FIST))
	_actions.append(_button("skill", "打开诗诀卷轴", Vector2(-219, -218), Vector2.ONE * 94, SCROLL))
	for key in _actions:
		var face := Node2D.new()
		face.name = "Face"
		face.show_behind_parent = true
		face.draw.connect(_draw_face.bind(face, key))
		key.add_child(face)
	resized.connect(_reset_touches)

func _button(action: String, description: String, center: Vector2, extent: Vector2, icon: Texture2D = null) -> Button:
	var key := Button.new()
	key.name = action
	key.accessibility_name = description
	key.expand_icon = true
	key.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.icon = icon
	key.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.9))
	key.focus_mode = FOCUS_NONE
	key.mouse_filter = MOUSE_FILTER_IGNORE
	key.toggle_mode = true
	for state in ["normal", "pressed"]:
		var style := StyleBoxEmpty.new()
		if icon:
			style.set_content_margin_all(extent.x * (0.19 if state == "pressed" else 0.16))
		key.add_theme_stylebox_override(state, style)
	key.position = center - extent / 2
	key.size = extent
	add_child(key)
	key.set_anchors_preset(PRESET_BOTTOM_LEFT if center.x > 0 else PRESET_BOTTOM_RIGHT, true)
	return key

func set_charged(value: bool) -> void:
	_charged = value
	$skill.icon = FIST if value else SCROLL
	$skill.accessibility_name = "使出竹影拳" if value else "打开诗诀卷轴"
	$attack.accessibility_name = "使出竹影拳" if value else "出拳"
	$skill/Face.queue_redraw()
	$attack/Face.queue_redraw()

func pad_center() -> Vector2:
	return PAD_CENTER + Vector2(0, size.y)

func fade_pad_near(distance: float) -> void:
	# Only the stick is drawn on this canvas item. Leave other HUD children opaque.
	self_modulate.a = lerpf(0.28, 1.0, smoothstep(PAD_RADIUS, PAD_RADIUS + 80.0, distance))

func fade_skill_near(distance: float) -> void:
	# Keep the hit area stationary while a wheel or the player passes behind it.
	$skill.modulate.a = lerpf(0.25, 1.0, smoothstep(66.0, 128.0, distance))

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_reset_touches()
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE:
			_reset_touches()

func _set_key(key: Button, down: bool, strength := 1.0) -> void:
	key.set_pressed_no_signal(down)
	if down:
		Input.action_press(key.name, strength)
	else:
		Input.action_release(key.name)
	if key in _actions:
		key.get_node("Face").queue_redraw()

func _reset_touches() -> void:
	_pad_finger = -1
	_slide(Vector2.ZERO)
	for key in _held.values():
		_set_key(key, false)
	_held.clear()

func _slide(delta: Vector2) -> void:
	# Follow the thumb around the disc, but let only horizontal intent steer.
	_offset = delta.limit_length(TRAVEL)
	var dx := delta.x
	# A narrower stop threshold prevents flicker at the edge of neutral.
	var next := 0
	if absf(dx) >= DEAD_ZONE or (_direction * dx > 12):
		next = 1 if dx > 0 else -1
	if _direction != next:
		if _direction:
			_set_key($move_left if _direction < 0 else $move_right, false)
		_direction = next
	if _direction:
		# The inner ring gives fine control. Full horizontal deflection still
		# reaches running speed even when the thumb drifts vertically.
		var strength := lerpf(WALK_STRENGTH, 1.0, smoothstep(DEAD_ZONE, RUN_ZONE, absf(dx)))
		# Ease back to neutral without snapping to walking speed on the return.
		strength *= smoothstep(12.0, DEAD_ZONE, absf(dx))
		_set_key($move_left if _direction < 0 else $move_right, true, strength)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var index: int = event.index
	var relative := point - pad_center()
	# A jumping thumb may roll onto the inner fist. Transfer ownership once.
	if event is InputEventScreenDrag:
		if index == _pad_finger:
			_slide(relative)
		elif not _held.has(index):
			return
		elif _can_fly and _held[index] == $jump and not $attack.button_pressed:
			if point.distance_to($attack.get_rect().get_center()) <= $attack.size.x * 0.35:
				_set_key($jump, false)
				_held[index] = $attack
				_set_key($attack, true)
	elif not event.pressed or event.canceled:
		if index == _pad_finger:
			_pad_finger = -1
			_slide(Vector2.ZERO)
		elif _held.has(index):
			_set_key(_held[index], false)
			_held.erase(index)
		else:
			return
	elif relative.length() <= PAD_RADIUS + HIT_SLOP:
		if _pad_finger == -1:
			_pad_finger = index
			_slide(relative)
	else:
		for key in _actions:
			if point.distance_to(key.get_rect().get_center()) <= key.size.x / 2 + HIT_SLOP:
				if not key.button_pressed:
					_held[index] = key
					_set_key(key, true)
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var center := pad_center()
	var knob := center + _offset
	var active := _pad_finger >= 0
	# Keep a single translucent layer over the scenery, without a filled shadow.
	draw_circle(center, PAD_RADIUS, Color(INK, 0.38 if active else 0.28), true, -1, true)
	draw_circle(center, PAD_RADIUS - 1, RIM, false, 2, true)
	if _direction:
		var angle := PI if _direction < 0 else 0.0
		draw_arc(center, PAD_RADIUS - 3, angle - 0.65, angle + 0.65, 36, IVORY, 5, true)
	var tint := Color("#ffcc70d9") if active else Color("#f5d18ba3")
	draw_circle(knob, KNOB_RADIUS, tint, true, -1, true)
	draw_circle(knob, KNOB_RADIUS - 1, IVORY if active else RIM, false, 2, true)
	draw_circle(knob, 12, Color("#78462599"), false, 3, true)
	draw_circle(knob, 5, Color("#78462599"), true, -1, true)

func _draw_face(face: Node2D, key: Button) -> void:
	var pos := key.size / 2
	var radius := key.size.x / 2
	var powered := _charged and key != $jump
	var fill := Color(INK, 0.48)
	if key == $attack:
		fill = Color("#ac311f99")
	elif key == $skill:
		fill = Color("#08544491")
	if (key == $jump and _can_step) or (key == $attack and _can_fly):
		var glow := Color("#6ff6ea") if key == $attack else Color("#ffe291")
		face.draw_arc(pos, radius + 6, -2.56, -0.58, 28, INK, 9, true)
		face.draw_arc(pos, radius + 6, -2.56, -0.58, 28, glow, 5, true)
	if powered:
		face.draw_circle(pos, radius + 5, Color("#ffc54d"), false, 4, true)
	if key.button_pressed:
		radius -= 4
		fill = Color("#d76a22d9") if key == $attack or powered else Color("#218779d9")
	face.draw_circle(pos, radius, fill, true, -1, true)
	face.draw_circle(pos, radius - 1, IVORY if key.button_pressed else RIM, false, 2, true)
