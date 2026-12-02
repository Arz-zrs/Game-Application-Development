extends TileMapLayer

#@export var stage_one_layout: bool = false
#
#const PARK_SOURCE_ID: int = 11
#const SIDEWALK_SOURCE_ID: int = 12
#const ROAD_GRID_LINES: Array[int] = [-8, 0, 8]
#const CAFE_TEXTURE: Texture2D = preload("res://assets/art/building_1.png")
#const HOSPITAL_TEXTURE: Texture2D = preload("res://assets/art/building_2.png")
#const CAFE_TEXTURE_ORIGIN: Vector2 = Vector2(0, -33)
#const HOSPITAL_TEXTURE_ORIGIN: Vector2 = Vector2(0, -34)

func _ready() -> void:
	pass
	#var viewport_size: Vector2 = get_viewport_rect().size
	#position = viewport_size * 0.5
	#var half_extent: int = ceili(maxf(viewport_size.x / 128.0, viewport_size.y / 64.0)) + 2
	#var base_source_id: int = SIDEWALK_SOURCE_ID if stage_one_layout else 0
	#for y in range(-half_extent, half_extent + 1):
		#for x in range(-half_extent, half_extent + 1):
			#set_cell(Vector2i(x, y), base_source_id, Vector2i.ZERO)
	#if stage_one_layout:
		#_build_stage_one_layout()
#
#func _build_stage_one_layout() -> void:
	#for block_center in [Vector2i(-4, -4), Vector2i(-4, 4), Vector2i(4, -4), Vector2i(4, 4)]:
		#_add_park_patch(block_center)
#
	#_add_building(CAFE_TEXTURE, _cell_from_uv(Vector2i(-6, 4)), CAFE_TEXTURE_ORIGIN)
	#_add_building(HOSPITAL_TEXTURE, _cell_from_uv(Vector2i(6, -4)), HOSPITAL_TEXTURE_ORIGIN)
#
	#for cell in get_used_cells():
		#if _is_road_cell(cell):
			#set_cell(cell, 0, Vector2i.ZERO)
#
#func _add_park_patch(center_uv: Vector2i) -> void:
	#for v_offset in range(-1, 2):
		#for u_offset in range(-1, 2):
			#var uv := center_uv + Vector2i(u_offset, v_offset)
			#var cell := _cell_from_uv(uv)
			#if not _is_road_cell(cell):
				#set_cell(cell, PARK_SOURCE_ID, Vector2i.ZERO)
#
#func _cell_from_uv(uv: Vector2i) -> Vector2i:
	#return Vector2i((uv.x + uv.y) / 2, (uv.y - uv.x) / 2)
#
#func _is_road_cell(cell: Vector2i) -> bool:
	#var u := cell.x - cell.y
	#var v := cell.x + cell.y
	#return _is_road_line(u) or _is_road_line(v)
#
#func _is_road_line(coordinate: int) -> bool:
	#for line in ROAD_GRID_LINES:
		#if absi(coordinate - line) <= 1:
			#return true
	#return false
#
#func _add_building(texture: Texture2D, cell: Vector2i, texture_origin: Vector2) -> void:
	#var building_sprite := Sprite2D.new()
	#building_sprite.texture = texture
	#building_sprite.position = map_to_local(cell)
	#building_sprite.offset = texture_origin
	#building_sprite.z_index = 1
	#add_child(building_sprite)
