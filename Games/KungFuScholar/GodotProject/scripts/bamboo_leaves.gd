extends Node2D

# World-space drift. A leaf fades out before reaching the terrace.
const WIDTH := 3200.0
const TOP := 108.0
const HEIGHT := 526.0
const TINTS := [Color("#98b435"), Color("#4d873e"), Color("#247358"), Color("#d5b544")]
const LEAF := [Vector2(-12, -3), Vector2(-5, -3), Vector2(3, -1),
    Vector2(12, 4), Vector2(3, 3), Vector2(-4, 2)]
var _wind_time := 0.0
var _blade := PackedVector2Array(LEAF)

func _process(delta: float) -> void:
    _wind_time += delta
    queue_redraw()

func _draw() -> void:
    for i in 48:
        var phase := i * 2.4 + _wind_time * (1.3 + (i % 5) * 0.2)
        var drop := fposmod(i * 173.0 + _wind_time * (32 + i % 7 * 5), HEIGHT)
        var x := fposmod(i * 977.0 + _wind_time * 45 + sin(phase) * 20, WIDTH)
        var size := 0.52 + i % 6 * 0.1
        var color: Color = TINTS[i % TINTS.size()]
        color.a = smoothstep(0.0, 45.0, drop) * smoothstep(0.0, 60.0, HEIGHT - drop) * 0.85
        draw_set_transform(Vector2(x, TOP + drop), sin(phase) * 0.95,
            Vector2(size, size * (0.65 + 0.35 * cos(phase * 1.7))))
        draw_colored_polygon(_blade, color)
        draw_line(Vector2(-11, -2), Vector2(6, 1), Color(1, 0.94, 0.45, color.a * 0.65), 1.0)
