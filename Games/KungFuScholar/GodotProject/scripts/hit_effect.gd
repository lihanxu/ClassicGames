extends Node2D

const DURATION := 0.28
var _elapsed := 0.0
var _powered := false

func _ready() -> void:
    set_process(false)

func play(powered := false) -> void:
    _powered = powered
    _elapsed = 0.0
    show()
    set_process(true)
    queue_redraw()

func _process(delta: float) -> void:
    _elapsed += delta
    if _elapsed >= DURATION:
        hide()
        set_process(false)
    else:
        queue_redraw()

func _draw() -> void:
    var t := _elapsed / DURATION
    var radius := 9 + 30 * (1 - pow(1 - t, 2))
    var glow := Color(1.0, 0.68, 0.11, 1 - t)
    var light := Color(1, 1, 0.86, 1 - t)
    if _powered:
        glow = Color(0.35, 1, 0.80, 1 - t)
        for i in 7:
            var angle := i * TAU / 7 + t * 1.4
            var leaf := Vector2.from_angle(angle) * (radius + t * 48)
            var axis := Vector2.from_angle(angle + 0.84) * 17
            var edge := axis.orthogonal() * 0.25
            draw_colored_polygon(PackedVector2Array([leaf - axis, leaf + edge, leaf + axis, leaf - edge]), glow)
            draw_line(leaf - axis, leaf + axis, light, 1.5, true)
        draw_arc(Vector2.ZERO, radius * 1.65, t * 5, t * 5 + 5.5, 56, glow, 6 * (1 - t), true)
    draw_circle(Vector2.ZERO, 19 * (1 - t), light)
    draw_arc(Vector2.ZERO, radius, 0, TAU, 44, glow, 4 * (1 - t), true)
    for i in 12:
        var ray := Vector2.from_angle(i * TAU / 12 + 0.24)
        var spread := ray.orthogonal() * 5 * (1 - t)
        var base := ray * radius * 0.77
        var tip := ray * (radius + (18 if i % 2 else 8))
        var points := PackedVector2Array([base - spread, tip, base + spread, ray * radius * t * 0.45])
        draw_colored_polygon(points, light if i % 2 else glow)
