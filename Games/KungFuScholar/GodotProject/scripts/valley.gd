extends Node2D

@export var texture: Texture2D

func get_rect() -> Rect2:
	return Rect2(Vector2.ZERO, texture.get_size())

func _draw() -> void:
	# A single panorama can exceed the iOS renderer's triangle bounds on
	# a long course. Split in source pixels, retaining continuous UVs.
	var size := texture.get_size()
	for y in 2:
		for x in 4:
			var start := (size * Vector2(x, y) / Vector2(4, 2)).floor()
			var end := (size * Vector2(x + 1, y + 1) / Vector2(4, 2)).floor()
			var tile := Rect2(start, end - start)
			draw_texture_rect_region(texture, tile, tile, Color.WHITE, false, false)
