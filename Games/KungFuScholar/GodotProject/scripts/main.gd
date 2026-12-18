extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var shadow: Sprite2D = $Shadow
@onready var training_dummy := $TrainingDummy
@onready var floor_y := shadow.position.y
var court_width := 3200
const TouchControls := preload("res://scripts/touch_controls.gd")
var ui: TouchControls
var combo_label: Label
var combo_tween: Tween
var charge_label: Label
@onready var scroll := preload("res://scripts/poetry_scroll.gd").new()
var _safe_pixels := Rect2i()

func _ready() -> void:
	_create_touch_hud()
	$HUD.add_child(scroll)
	player.skill_requested.connect(_open_scroll)
	player.charge_changed.connect(_show_charge)
	scroll.closed.connect(_return_to_court)
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	training_dummy.streak_changed.connect(_on_streak_changed)

static func safe_rect(view: Vector2, pixels: Vector2, safe: Rect2) -> Rect2:
	# With expand, the entire window maps to the visible logical viewport.
	var full := Rect2(Vector2.ZERO, view)
	if pixels.x <= 0 or pixels.y <= 0 or not safe.has_area():
		return full
	var scale_factor := view / pixels
	var clipped := full.intersection(Rect2(safe.position * scale_factor, safe.size * scale_factor))
	return clipped if clipped.has_area() else full

func _update_layout() -> void:
	var view := get_viewport_rect().size
	if view.x <= 0 or view.y <= 0:
		return
	if OS.has_feature("mobile"):
		_safe_pixels = DisplayServer.get_display_safe_area()
	_apply_layout(view, safe_rect(view, DisplayServer.window_get_size(), _safe_pixels))

func _apply_layout(view: Vector2, safe: Rect2) -> void:
	ui.position = safe.position
	ui.size = safe.size
	scroll.fit(safe)
	# Keep the ground and collision geometry fixed. Extend the scenery past both walls.
	var camera: Camera2D = $Player/Camera2D
	var zoom_factor := maxf(view.y / 720.0, view.x / 3200.0)
	var width := view.x / zoom_factor
	var inset := maxf(safe.position.x, view.x - safe.end.x) / zoom_factor
	var margin := ceili(maxf(inset, (width - 1280.0) * 0.5))
	camera.zoom = Vector2.ONE * zoom_factor
	camera.limit_left = -margin
	camera.limit_right = court_width + margin
	camera.limit_top = 140
	camera.limit_bottom = 860
	camera.reset_smoothing()
	$BambooCourt.fit_view(width, margin, court_width)

func _process(_delta: float) -> void:
	# iOS may report its insets after the first layout or when resuming.
	if OS.has_feature("mobile") and _safe_pixels != DisplayServer.get_display_safe_area():
		_update_layout()
	shadow.position.x = player.position.x
	var height := clampf((floor_y - player.position.y) / 160.0, 0.0, 1.0)
	shadow.scale = Vector2.ONE * (1.0 - height * 0.5)
	shadow.modulate.a = 1.0 - height * 0.55
	training_dummy.update_plate(player.global_position)
	if ui.visible:
		ui.fade_pad_near(_control_clearance(ui.position + ui.pad_center()))
		ui.fade_skill_near(_control_clearance(ui.get_node("skill").get_global_rect().get_center()))

func _control_clearance(center: Vector2) -> float:
	var torso := player.get_global_transform_with_canvas() * Vector2(0, -65)
	return center.distance_to(torso)

func _create_touch_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)
	ui = TouchControls.new()
	ui.name = "Controls"
	hud_layer.add_child(ui)

	var plaque := Panel.new()
	plaque.position = Vector2(28, 24)
	plaque.size = Vector2(228, 56)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", _style(Color("#102f2dec"), 10))
	ui.add_child(plaque)
	var title := _label(ui, "竹林练功场", Rect2(84, 24, 162, 56), 31)
	title.name = "CourtTitle"
	if court_width == 3200:
		title.mouse_filter = Control.MOUSE_FILTER_STOP
		title.gui_input.connect(_leave_practice)
		title.text = "练功场  返回"
	var seal := _label(ui, "武", Rect2(40, 34, 36, 36), 26)
	seal.name = "Seal"
	seal.add_theme_stylebox_override("normal", _style(Color("#b73521"), 5))
	combo_label = _label(ui, "", Rect2(-188, 24, 160, 56), 32)
	combo_label.set_anchors_preset(Control.PRESET_TOP_RIGHT, true)
	combo_label.name = "Combo"
	combo_label.add_theme_stylebox_override("normal", _style(Color("#942e1df2"), 12, 2))
	combo_label.pivot_offset = combo_label.size * 0.5
	combo_label.hide()
	charge_label = _label(ui, "竹影拳已蓄力，点拳头", Rect2(-164, 24, 328, 56), 25)
	charge_label.name = "Charge"
	charge_label.set_anchors_preset(Control.PRESET_CENTER_TOP, true)
	charge_label.add_theme_stylebox_override("normal", _style(Color("#105547f5"), 12, 2))
	charge_label.hide()
	if not OS.has_feature("mobile"):
		var hints := _label(ui, "方向键移动    空格跳跃    J 出拳    K 诗诀", Rect2(-220, -78, 440, 42), 21)
		hints.set_anchors_preset(Control.PRESET_CENTER_BOTTOM, true)
		hints.add_theme_stylebox_override("normal", _style(Color("#102c2cc9"), 21))

func _leave_practice(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if get_tree().has_meta("old_trail"):
			get_tree().remove_meta("old_trail")
		get_tree().change_scene_to_file.call_deferred("res://scenes/main/adventure.tscn")

func _open_scroll() -> void:
	ui.hide()
	scroll.open()

func _return_to_court(solved: bool) -> void:
	if solved:
		player.charge_punch()
	ui.show()

func _show_charge(ready: bool) -> void:
	charge_label.visible = ready
	ui.set_charged(ready)

func _on_streak_changed(count: int, duration: float) -> void:
	if combo_tween:
		combo_tween.kill()
	combo_label.visible = count > 0
	if count == 0:
		return
	combo_label.text = "%d 连击" % count
	combo_label.scale = Vector2(1.15, 1.15)
	combo_label.modulate = Color.WHITE
	combo_tween = create_tween()
	combo_tween.tween_property(combo_label, "scale", Vector2.ONE, 0.16)
	combo_tween.parallel().tween_property(combo_label, "modulate:a", 0.0, 0.25).set_delay(duration - 0.25)

func _label(parent: Control, caption: String, rect: Rect2, size_px: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", Color("#fff0c8"))
	label.position = rect.position
	label.size = rect.size
	parent.add_child(label)
	return label

func _style(color: Color, radius: int, border: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border)
	style.border_color = Color("#f6d38e")
	style.shadow_size = 4
	style.shadow_color = Color("#07171ca0")
	style.shadow_offset = Vector2(0, 2)
	return style
