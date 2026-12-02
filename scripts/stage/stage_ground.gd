extends TileMapLayer

func _ready() -> void:
	pass
	#var viewport_size: Vector2 = get_viewport_rect().size
	#position = viewport_size * 0.5
	#var half_extent: int = ceili(maxf(viewport_size.x / 128.0, viewport_size.y / 64.0)) + 2
	#for y in range(-half_extent, half_extent + 1):
		#for x in range(-half_extent, half_extent + 1):
			#set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
