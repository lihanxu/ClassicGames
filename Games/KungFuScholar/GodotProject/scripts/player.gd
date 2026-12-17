extends CharacterBody2D

signal skill_requested
signal charge_changed(ready: bool)

const POWER_FACTOR := 3
const JUMP_BUFFER := 0.12
const LEDGE_GRACE := 0.09

@export var move_speed: float = 360.0
@export var jump_velocity: float = -650.0
@export var max_health: int = 3
@export var punch_damage: int = 10

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var punch: ShapeCast2D = $Punch

var health: int
var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
var _hit_this_punch := false
var _attack_buffer := 0.0
var _jump_buffer := 0.0
var _ledge_left := 0.0
var charged := false

func charge_punch() -> void:
    charged = true
    charge_changed.emit(true)

func _ready() -> void:
    health = max_health
    # F6 on player.tscn previews idle without requiring a floor.
    if get_tree().current_scene == self:
        set_physics_process(false)
        $Camera2D.position.y = -75

func _notification(what: int) -> void:
    if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
        _jump_buffer = 0
        _ledge_left = 0
        _attack_buffer = 0

func _physics_process(delta: float) -> void:
    var skill := Input.is_action_just_pressed("skill")
    if skill and not charged:
        skill_requested.emit()
        return
    var grounded := is_on_floor()
    if not grounded:
        velocity.y += gravity * delta

    var direction := Input.get_axis("move_left", "move_right")
    velocity.x = direction * move_speed
    if direction != 0.0:
        sprite.flip_h = direction < 0.0
    if Input.is_action_just_pressed("jump"):
        _jump_buffer = JUMP_BUFFER
    var jumping := _jump_buffer > 0 and (grounded or _ledge_left > 0)
    if jumping:
        velocity.y = jump_velocity
        _jump_buffer = 0
        _ledge_left = 0
    move_and_slide()
    _jump_buffer = maxf(0, _jump_buffer - delta)
    # Only walking off an edge grants grace. A normal jump cannot grant another.
    if grounded and not is_on_floor() and not jumping:
        _ledge_left = LEDGE_GRACE
    else:
        _ledge_left = maxf(0, _ledge_left - delta)
    _attack_buffer = maxf(0.0, _attack_buffer - delta)
    if Input.is_action_just_pressed("attack") or skill:
        _attack_buffer = 0.18
    _update_animation()
    if sprite.animation == &"attack" and not _hit_this_punch and sprite.frame in [2, 3]:
        _check_punch()

func _check_punch() -> void:
    var facing := -1 if sprite.flip_h else 1
    punch.position = Vector2(56 * facing, -53)
    punch.force_shapecast_update()
    if not punch.is_colliding():
        return
    var target := punch.get_collider(0)
    if target.has_method("take_hit"):
        _hit_this_punch = true
        var amount := punch_damage * POWER_FACTOR if charged else punch_damage
        if target.take_hit(amount, facing, charged) and charged:
            charged = false
            charge_changed.emit(false)

func _update_animation() -> void:
    if sprite.animation == &"attack" and sprite.is_playing():
        return
    sprite.speed_scale = 1.0
    if _attack_buffer > 0.0:
        _attack_buffer = 0.0
        _hit_this_punch = false
        sprite.stop()
        sprite.play(&"attack")
    elif not is_on_floor():
        # Non-looping poses hold their last frame until the next phase.
        var phase := &"jump" if velocity.y < 0.0 else &"fall"
        if sprite.animation != phase:
            sprite.play(phase)
    elif not is_zero_approx(velocity.x):
        sprite.speed_scale = absf(velocity.x) / 360.0
        sprite.play(&"run")
    else:
        sprite.play(&"idle")
