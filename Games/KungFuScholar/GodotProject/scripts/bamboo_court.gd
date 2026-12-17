extends Node2D

func fit_view(view_width: float, margin: int, length: int) -> void:
	_fit_paving(margin, length)
	var valley: Sprite2D = $Dawn/Valley
	var dawn: Parallax2D = $Dawn

	# The distant layer only travels a fraction of the camera's range.
	var travel := length + 2 * margin - view_width
	var required := view_width + travel * dawn.scroll_scale.x + 12.0
	valley.scale = Vector2.ONE * maxf(0.74, required / valley.texture.get_width())
	# Parallax2D uses the viewport centre. A zoomed tablet camera sees a
	# narrower world span, so compensate for the offset of its left edge.
	var inset := (get_viewport_rect().size.x - view_width) * 0.5
	valley.position.x = inset * (1.0 - dawn.scroll_scale.x) - 6.0 - margin * dawn.scroll_scale.x

func _fit_paving(margin: int, length: int) -> void:
	# The iOS simulator clips a single oversized quad at the east wall.
	# Mirror separate tiles around world x = 0 so resizing never shifts seams.
	var paving: Node2D = $Paving
	var tile: Sprite2D = $Paving/Tile
	var width := tile.texture.get_width()
	var step := width * paving.scale.x
	var first := floori(-margin / step)
	var end := ceili((length + margin) / step)
	while paving.get_child_count() < end - first:
		paving.add_child(tile.duplicate())
	for i in paving.get_child_count():
		var part: Sprite2D = paving.get_child(i)
		part.visible = i < end - first
		part.position.x = (i + first) * width
		part.flip_h = (i + first) % 2 != 0
