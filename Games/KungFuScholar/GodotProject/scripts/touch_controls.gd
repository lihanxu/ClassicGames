extends Control

# Coordinates are in the 720-high canvas, relative to the safe area.
const PAD_CENTER := Vector2(170, -150)
const PAD_RADIUS := 110.0
const KNOB_RADIUS := 46.0
const TRAVEL := PAD_RADIUS - KNOB_RADIUS - 6.0
const DEAD_ZONE := 22.0
const HIT_SLOP := 9.0
const GOLD := Color("#f5d18b")
const IVORY := Color("#fff2cb")
const INK := Color("#092c2de8")

var _pad_finger := -1
var _direction := 0
var _offset := Vector2.ZERO
var _actions: Array[Button] = []
var _held: Dictionary[int, Button] = {}
var _charged := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var half_size := Vector2(PAD_RADIUS - DEAD_ZONE, PAD_RADIUS * 2)
	var side := Vector2((PAD_RADIUS + DEAD_ZONE) / 2, 0)
	_button("move_left", "", PAD_CENTER - side, half_size)
	_button("move_right", "", PAD_CENTER + side, half_size)
	_actions.append(_button("jump", "跳", Vector2(-254, -86), Vector2.ONE * 114))
	_actions.append(_button("attack", "攻", Vector2(-106, -98), Vector2.ONE * 136))
	_actions.append(_button("skill", "技", Vector2(-219, -218), Vector2.ONE * 94))
	for key in _actions:
		var face := Node2D.new()
		face.name = "Face"
		face.show_behind_parent = true
		face.draw.connect(_draw_face.bind(face, key))
		key.add_child(face)
	resized.connect(_reset_touches)

func _button(action: String, caption: String, center: Vector2, extent: Vector2) -> Button:
	var key := Button.new()
	key.name = action
	key.text = caption
	key.focus_mode = FOCUS_NONE
	key.mouse_filter = MOUSE_FILTER_IGNORE
	key.toggle_mode = true
	for state in ["normal", "pressed"]:
		key.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	key.add_theme_color_override("font_color", IVORY)
	key.add_theme_color_override("font_pressed_color", Color.WHITE)
	key.add_theme_font_size_override("font_size", roundi(extent.x * 0.46))
	key.position = center - extent / 2
	key.size = extent
	add_child(key)
	key.set_anchors_preset(PRESET_BOTTOM_LEFT if center.x > 0 else PRESET_BOTTOM_RIGHT, true)
	return key

func set_charged(value: bool) -> void:
	_charged = value
	$skill.text = "拳" if value else "技"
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

func _set_key(key: Button, down: bool) -> void:
	key.set_pressed_no_signal(down)
	if down:
		Input.action_press(key.name)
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
			_set_key($move_left if _direction < 0 else $move_right, true)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var index: int = event.index
	var relative := point - pad_center()
	# Keep the original finger even when it drifts outside the pad. Only a
	# fresh press may trigger an action, never a swipe across another button.
	if event is InputEventScreenDrag:
		if index == _pad_finger:
			_slide(relative)
		elif not _held.has(index):
			return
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
	draw_circle(center, PAD_RADIUS, Color("#082e30ab"), true, -1, true)
	draw_circle(center, PAD_RADIUS - 1.5, GOLD, false, 3, true)
	draw_circle(center, PAD_RADIUS - 9, Color("#ffdf997e"), false, 1.5, true)
	draw_circle(center, TRAVEL, Color("#081e2740"), true, -1, true)
	for side in [-1, 1]:
		if side == _direction:
			var angle := PI if side < 0 else 0.0
			draw_arc(center, PAD_RADIUS - 3, angle - 0.65, angle + 0.65, 36, IVORY, 6, true)
		else:
			_arrow(center + Vector2(side * 87, 0), side, IVORY)
	draw_circle(knob + Vector2(0, 3), KNOB_RADIUS + 2, Color("#071d2399"), true, -1, true)
	draw_circle(knob, KNOB_RADIUS, Color("#ffcc70") if _pad_finger >= 0 else GOLD, true, -1, true)
	draw_circle(knob, KNOB_RADIUS - 6, Color("#956132"), false, 2, true)
	if _direction:
		_arrow(knob + Vector2(_direction * 9, 0), _direction, INK)
	else:
		draw_circle(knob, 13, Color("#aa7135"), false, 3, true)
		draw_circle(knob, 6, Color("#aa7135"), true, -1, true)

func _draw_face(face: Node2D, key: Button) -> void:
	var pos := key.size / 2
	var radius := key.size.x / 2
	var powered := _charged and key != $jump
	var fill := INK
	if key == $attack:
		fill = Color("#ac311ff2")
	elif key == $skill:
		fill = Color("#116652ed")
	if powered:
		face.draw_circle(pos, radius + 5, Color("#ffc54d"), false, 4, true)
	if key.button_pressed:
		radius -= 4
		fill = Color("#d76a22") if key == $attack or powered else Color("#218779")
	face.draw_circle(pos + Vector2(0, 4), radius + 2, Color("#071d2399"), true, -1, true)
	face.draw_circle(pos, radius, fill, true, -1, true)
	face.draw_circle(pos, radius - 1.5, IVORY if key.button_pressed else GOLD, false, 3, true)
	face.draw_circle(pos, radius - 8, Color("#ffdf997e"), false, 1.5, true)

func _arrow(tip: Vector2, side: int, color: Color) -> void:
	var arrow := PackedVector2Array([tip + Vector2(-side * 18, -19), tip, tip + Vector2(-side * 18, 19)])
	draw_polyline(arrow, color, 9, true)
