extends StaticBody2D

signal streak_changed(count: int, duration: float)

const COMBO_WINDOW := 1.25
const RESET_DELAY := 1.6
const MAX_DURABILITY := 50

@onready var post: Sprite2D = $Post
@onready var plate: Panel = $Plate
@onready var bar: ProgressBar = $Plate/Durability
@onready var caption: Label = $Plate/Caption
@onready var damage: Label = $Damage

var durability := MAX_DURABILITY
var combo := 0
var _combo_left := 0.0
var _reset_left := 0.0

func _ready() -> void:
    bar.max_value = MAX_DURABILITY
    bar.value = durability
    for part in ["background", "fill"]:
        var style := StyleBoxFlat.new()
        style.set_corner_radius_all(3)
        style.bg_color = Color("#55382e") if part == "background" else Color("#ffc658")
        bar.add_theme_stylebox_override(part, style)

func update_plate(player_feet: Vector2) -> void:
    var silhouette := Rect2(to_local(player_feet) - Vector2(76, 151), Vector2(152, 151))
    plate.visible = not plate.get_rect().intersects(silhouette)

func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.21))
    draw_circle(Vector2.ZERO, 40, Color("#341e1366"), true, -1, true)

func _physics_process(delta: float) -> void:
    if _combo_left > 0.0:
        _combo_left -= delta
        if _combo_left <= 0.0:
            combo = 0
            streak_changed.emit(0, 0.0)
    if _reset_left > 0.0:
        _reset_left -= delta
        if _reset_left <= 0.0:
            durability = MAX_DURABILITY
            bar.value = durability
            caption.text = "练功木桩"
            post.modulate = Color.WHITE

func take_hit(amount: int, facing: int, powered := false) -> bool:
    if durability <= 0 or amount <= 0:
        return false
    var dealt := mini(amount, durability)
    durability -= dealt
    bar.value = durability
    combo += 1
    _combo_left = COMBO_WINDOW
    streak_changed.emit(combo, COMBO_WINDOW)
    if durability == 0:
        _reset_left = RESET_DELAY
        caption.text = "练习完成"
    _show_impact(dealt, facing, powered)
    return true

func _show_impact(dealt: int, facing: int, powered: bool) -> void:
    # Pivot the artwork around the foot. The physics body stays in place.
    post.modulate = Color(2.2, 1.8, 1.2)
    var recoil := create_tween()
    recoil.tween_property(post, "rotation", facing * 0.105, 0.06)
    recoil.tween_property(post, "rotation", -facing * 0.045, 0.10)
    recoil.tween_property(post, "rotation", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
    var tint := Color.WHITE if durability > 0 else Color("#aba394")
    create_tween().tween_property(post, "modulate", tint, 0.18)
    $Impact.position = Vector2(-facing * 11, -53)
    $Impact.play(powered)
    damage.add_theme_color_override("font_color", Color("#a3ffde") if powered else Color("#fff083"))
    damage.text = "-%d" % dealt
    damage.position = Vector2(facing * 51 - 40, -99)
    damage.scale = Vector2(0.6, 0.6)
    damage.modulate = Color.WHITE
    damage.show()
    var rise := create_tween()
    rise.tween_property(damage, "position", damage.position + Vector2(28 * facing, -55), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    rise.parallel().tween_property(damage, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    rise.parallel().tween_property(damage, "modulate:a", 0.0, 0.15).set_delay(0.30)
    rise.tween_callback(damage.hide)
