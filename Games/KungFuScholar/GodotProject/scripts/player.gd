extends CharacterBody2D

signal punch_missed
signal skill_requested
signal charge_changed(ready: bool)

const POWER_FACTOR := 3
const JUMP_BUFFER := 0.12
const LEDGE_GRACE := 0.09
const ATTACK_BUFFER := 0.20
const PUNCH_SPEED := [1.45, 1.55, 1.25]
const LINK_FRAME := 4.0

@export var move_speed: float = 360.0
@export var jump_velocity: float = -650.0
@export var max_health: int = 3
@export var punch_damage: int = 10

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var punch: ShapeCast2D = $Punch

var health: int
var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
var _hit_this_punch := false
var _connected := false
var _attack_buffer := 0.0
var _jump_buffer := 0.0
var _ledge_left := 0.0
var charged := false
var chain := 0
var _chain_left := 0.0
var _stun := 0.0
var _push := 0.0
var _swing := 0
var _punch_frame := -1.0
var _trail := 0.0

func reset_fight() -> void:
    _punch_frame = -1.0
    _connected = false
    _stun = 0
    _push = 0
    _attack_buffer = 0
    _ledge_left = 0
    _jump_buffer = 0
    chain = 0
    _chain_left = 0
    _trail = 0
    sprite.rotation = 0
    sprite.speed_scale = 1
    sprite.play(&"idle")
    queue_redraw()

func recoil(direction: float) -> void:
    reset_fight()
    _stun = 0.18
    _push = direction * 260
    sprite.play(&"fall")
    sprite.rotation = direction * 0.24

func _draw() -> void:
    if _trail <= 0:
        return
    var facing := -1 if sprite.flip_h else 1
    draw_set_transform(Vector2(26 * facing, -64), 0, Vector2(facing, 1))
    var color := Color("#ffde83") if _swing == 3 else Color("#fff6cf")
    color.a = _trail / 0.16
    var start := [-0.75, -0.25, -1.22][_swing - 1] as float
    draw_arc(Vector2.ZERO, 58, start, start+1.15, 18, color, 4 if _swing < 3 else 8, true)
    if _swing == 3:
        draw_arc(Vector2.ZERO, 69, start+0.22, start+1.32, 18, color, 3, true)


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
    if _trail > 0:
        _trail = maxf(0, _trail - delta)
        queue_redraw()
    _chain_left = maxf(0, _chain_left - delta)
    if _chain_left <= 0:
        chain = 0
    if _stun > 0:
        # A late tap can take effect after recovery, never during knockback.
        if _stun < JUMP_BUFFER and Input.is_action_just_pressed("jump"):
            _jump_buffer = JUMP_BUFFER
        _jump_buffer = maxf(0, _jump_buffer - delta)
        _stun = maxf(0, _stun - delta)
        sprite.rotation = signf(_push) * _stun * 1.33
        velocity.x = _push * _stun / 0.18
        velocity.y += gravity * delta
        move_and_slide()
        return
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
        _attack_buffer = ATTACK_BUFFER
    _update_animation(delta)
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
        if target.take_hit(amount, facing, charged):
            _connected = true
            chain = _swing
            _chain_left = 0.86
            _trail = 0.16
            queue_redraw()
            if charged:
                charged = false
                charge_changed.emit(false)

func _update_animation(delta: float) -> void:
    # Step punch poses on the physics clock. Skipped renders cannot skip active hits.
    if _punch_frame >= 0:
        _punch_frame += delta * sprite.sprite_frames.get_animation_speed(&"attack") * sprite.speed_scale
        # Only a confirmed hit may link out of recovery. Whiffs and blocks
        # finish the full motion. One press queues at most one punch.
        var link := _connected and _attack_buffer > 0 and _punch_frame + 0.0001 >= LINK_FRAME
        if not link and _punch_frame + 0.0001 < sprite.sprite_frames.get_frame_count(&"attack"):
            sprite.frame = floori(_punch_frame + 0.0001)
            return
        if not _hit_this_punch:
            punch_missed.emit()
        _punch_frame = -1
    sprite.speed_scale = 1.0
    if _attack_buffer > 0.0:
        _attack_buffer = 0.0
        _hit_this_punch = false
        _connected = false
        _swing = chain % 3 + 1
        sprite.speed_scale = PUNCH_SPEED[_swing - 1]
        sprite.stop()
        sprite.play(&"attack")
        sprite.pause()
        _punch_frame = 0.0
    elif not is_on_floor():
        # Non-looping poses hold their last frame until the next phase.
        var phase := &"jump" if velocity.y < 0.0 else &"fall"
        if sprite.animation != phase:
            sprite.play(phase)
    elif not is_zero_approx(velocity.x):
        sprite.speed_scale = maxf(0.55, absf(velocity.x) / move_speed)
        sprite.play(&"run")
    else:
        sprite.play(&"idle")
