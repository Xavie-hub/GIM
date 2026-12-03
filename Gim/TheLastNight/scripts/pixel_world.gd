extends Node2D

## Pixel-art presentation layer. Gameplay remains driven by the existing world,
## while this opaque 2D layer renders the same positions as a top-down horror
## map. This keeps puzzle, AI, checkpoint, and ending conditions unchanged.

var game: Node
var pixels_per_meter := 28.0
var background := Color("080b12")
var floor_color := Color("171c25")
var tile_color := Color("202734")
var wall_color := Color("080a10")
var player_color := Color("d8d5bf")
var crawler_color := Color("8c2530")
var interactable_color := Color("b18b45")

func setup(game_ref: Node) -> void:
	game = game_ref
	set_process(true)
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	# Opaque canvas hides the old 3D presentation without changing its logic.
	draw_rect(Rect2(Vector2.ZERO, viewport_size), background)
	if game == null or game.player == null:
		return
	var player_position: Vector3 = game.player.global_position
	var center := viewport_size * 0.5
	_draw_floor(viewport_size, center, player_position)
	_draw_safe_zone(center, player_position)
	_draw_interactables(center, player_position)
	_draw_entities(center, player_position)
	_draw_player(center)

func _draw_floor(viewport_size: Vector2, center: Vector2, player_position: Vector3) -> void:
	var level_id := str(game.current_level)
	match level_id:
		"level_1_ward":
			background = Color("090e1b")
			floor_color = Color("1a2b35")
			tile_color = Color("29424a")
			wall_color = Color("101827")
		"level_2_underground":
			background = Color("050d12")
			floor_color = Color("101d22")
			tile_color = Color("19383a")
			wall_color = Color("071014")
		"level_3_laboratory":
			background = Color("12091b")
			floor_color = Color("24162d")
			tile_color = Color("422044")
			wall_color = Color("130b20")
	var floor_rect := Rect2(Vector2.ZERO, viewport_size)
	draw_rect(floor_rect, floor_color)
	var grid := 1.0 * pixels_per_meter
	var origin := center - Vector2(player_position.x, player_position.z) * pixels_per_meter
	for x in range(-20, 21):
		var x_pos := origin.x + float(x) * grid
		draw_line(Vector2(x_pos, 0), Vector2(x_pos, viewport_size.y), tile_color, 1.0)
	for z in range(-16, 17):
		var z_pos := origin.y + float(z) * grid
		draw_line(Vector2(0, z_pos), Vector2(viewport_size.x, z_pos), tile_color, 1.0)
	# Pixel-art room boundary and dim corner blocks.
	draw_rect(Rect2(12, 12, viewport_size.x - 24, viewport_size.y - 24), wall_color, false, 8.0)
	draw_rect(Rect2(28, 28, 110, 7), Color(0.35, 0.12, 0.18, 0.65))
	draw_rect(Rect2(viewport_size.x - 138, viewport_size.y - 35, 110, 7), Color(0.12, 0.25, 0.3, 0.5))
	_draw_layout_obstacles(center, player_position, level_id)
	_draw_stationary_level_background(viewport_size, player_position, level_id)

func _draw_stationary_level_background(viewport_size: Vector2, player_position: Vector3, level_id: String) -> void:
	var spawn_position: Vector3 = game.level_spawn
	var scenery_offset := Vector2(spawn_position.x - player_position.x, spawn_position.z - player_position.z) * pixels_per_meter
	draw_set_transform(scenery_offset)
	match level_id:
		"level_1_ward":
			_draw_ward_background(viewport_size)
		"level_2_underground":
			_draw_underground_background(viewport_size)
		"level_3_laboratory":
			_draw_laboratory_background(viewport_size)
	draw_set_transform(Vector2.ZERO)

func _draw_ward_background(size: Vector2) -> void:
	# Abandoned ward: pale tiled walls, numbered doors, framed notices and stains.
	for side in [-1.0, 1.0]:
		var wall_x := 78.0 if side < 0.0 else size.x - 118.0
		for row in range(7):
			for column in range(3):
				var brick := Rect2(wall_x + float(column) * 34.0 * side, 90.0 + float(row) * 31.0, 28.0 * side, 22.0)
				draw_rect(brick, Color(0.42, 0.58, 0.61, 0.34), false, 2.0)
		_draw_pixel_frame(Vector2(260, 104), Color("7a3556"))
		_draw_pixel_frame(Vector2(size.x - 316, 104), Color("2f7080"))
	for i in range(8):
		var stain := Vector2(300.0 + float(i % 4) * 52.0, 480.0 + float(i / 4) * 42.0)
		draw_rect(Rect2(stain, Vector2(20.0 + float(i % 3) * 8.0, 5.0)), Color(0.75, 0.16, 0.25, 0.58))

func _draw_underground_background(size: Vector2) -> void:
	# Underground: red industrial lighting, utility machinery, pipes and grates.
	draw_rect(Rect2(0, 55, size.x, 105), Color(0.18, 0.035, 0.045, 0.72))
	draw_rect(Rect2(0, 58, size.x, 5), Color("71302a"))
	draw_rect(Rect2(0, 485, size.x, 15), Color("321b27"))
	for y in [92.0, 142.0, size.y - 112.0, size.y - 62.0]:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("24555a"), 4.0)
	for x in [92.0, size.x - 92.0]:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("1d6769"), 8.0)
	for i in range(12):
		var stripe_x := 20.0 + float(i) * 72.0
		draw_polygon(PackedVector2Array([Vector2(stripe_x, 64), Vector2(stripe_x + 28, 64), Vector2(stripe_x + 8, 83), Vector2(stripe_x - 20, 83)]), PackedColorArray([Color("b3742e")]))
	for i in range(7):
		var grate := Rect2(170.0 + float(i % 4) * 230.0, 230.0 + float(i / 4) * 190.0, 120.0, 34.0)
		draw_rect(grate, Color("071014"))
		for line in range(6):
			draw_line(grate.position + Vector2(float(line) * 22.0, 0), grate.position + Vector2(float(line) * 22.0, grate.size.y), Color("28575c"), 2.0)
	for i in range(4):
		var machine_x := 150.0 + float(i) * 260.0
		draw_rect(Rect2(machine_x, 280, 128, 150), Color("182b35"))
		draw_rect(Rect2(machine_x + 12, 294, 104, 102), Color("0a1822"), false, 4.0)
		draw_rect(Rect2(machine_x + 24, 310, 72, 8), Color("dc423c"))
		draw_rect(Rect2(machine_x + 30, 335, 26, 30), Color("257080"))
		draw_rect(Rect2(machine_x + 64, 335, 34, 30), Color("71302a"))
		draw_line(Vector2(machine_x + 20, 410), Vector2(machine_x + 110, 410), Color("e3873c"), 5.0)
	for i in range(6):
		draw_circle(Vector2(60.0 + float(i) * 180.0, 215), 8.0, Color(0.95, 0.12, 0.1, 0.68))
	draw_circle(Vector2(size.x * 0.5, size.y * 0.76), 58.0, Color(0.03, 0.3, 0.31, 0.25))
	draw_arc(Vector2(size.x * 0.5, size.y * 0.76), 58.0, 0, TAU, 32, Color("347f7a"), 3.0)

func _draw_laboratory_background(size: Vector2) -> void:
	# Memory laboratory: containment pods, observation glass and cyan floor lights.
	draw_rect(Rect2(0, 70, size.x, 12), Color("111d2d"))
	draw_rect(Rect2(0, size.y - 95, size.x, 16), Color("101b2c"))
	draw_rect(Rect2(44, 82, size.x - 88, 5), Color("ad3f7d"))
	draw_rect(Rect2(44, size.y - 82, size.x - 88, 5), Color("6d3281"))
	for i in range(5):
		var panel_x := 112.0 + float(i) * 255.0
		draw_rect(Rect2(panel_x, 118, 118, 280), Color(0.08, 0.13, 0.18, 0.9))
		draw_rect(Rect2(panel_x + 8, 126, 102, 252), Color(0.18, 0.55, 0.56, 0.5), false, 4.0)
		draw_rect(Rect2(panel_x + 20, 146, 78, 186), Color(0.14, 0.45, 0.54, 0.28))
		draw_line(Vector2(panel_x + 20, 240), Vector2(panel_x + 100, 150), Color(0.35, 0.8, 0.82, 0.5), 3.0)
		draw_circle(Vector2(panel_x + 59, 245), 18.0, Color(0.56, 0.9, 0.78, 0.25))
		draw_rect(Rect2(panel_x + 32, 385, 54, 12), Color("613c8c"))
	for i in range(4):
		var ring_center := Vector2(size.x * 0.5, 370.0)
		draw_arc(ring_center, 48.0 + float(i) * 18.0, 0, TAU, 40, Color(0.7, 0.18, 0.52, 0.5 - float(i) * 0.08), 3.0)
	for i in range(10):
		var console_x := 85.0 + float(i) * 120.0
		draw_rect(Rect2(console_x, size.y - 155, 62, 26), Color("581f45"))
		draw_rect(Rect2(console_x + 8, size.y - 148, 9, 9), Color("e94c70"))
		draw_rect(Rect2(console_x + 24, size.y - 148, 9, 9), Color("67ccd0"))

func _draw_layout_obstacles(center: Vector2, player_position: Vector3, level_id: String) -> void:
	var boundary_size := Vector2(25, 25)
	if level_id == "level_2_underground" or level_id == "level_3_laboratory":
		boundary_size = Vector2(29, 25)
	_draw_world_rect(center, player_position, Vector3.ZERO, boundary_size, Color(0.03, 0.04, 0.06, 0.8), Color(0.35, 0.42, 0.5, 0.82), 7.0)
	if level_id == "level_1_ward":
		_draw_world_rect(center, player_position, Vector3(-4.3, 0, 4), Vector2(0.35, 5), Color("10151d"), Color("70818a"), 4.0)
		_draw_world_rect(center, player_position, Vector3(4.3, 0, 4), Vector2(0.35, 5), Color("10151d"), Color("70818a"), 4.0)
		_draw_world_rect(center, player_position, Vector3(-4.3, 0, -4), Vector2(0.35, 5), Color("10151d"), Color("70818a"), 4.0)
		_draw_world_rect(center, player_position, Vector3(4.3, 0, -4), Vector2(0.35, 5), Color("10151d"), Color("70818a"), 4.0)
		_draw_layout_label(center, player_position, Vector3(-7, 0, 4), "STORAGE")
		_draw_layout_label(center, player_position, Vector3(7, 0, 4), "PATIENT")
		_draw_layout_label(center, player_position, Vector3(-7, 0, -4), "NURSE")
		_draw_layout_label(center, player_position, Vector3(7, 0, -4), "EXAM")
	elif level_id == "level_2_underground":
		_draw_world_rect(center, player_position, Vector3(-4.7, 0, 1), Vector2(0.35, 9), Color("071116"), Color("317278"), 4.0)
		_draw_world_rect(center, player_position, Vector3(4.7, 0, 1), Vector2(0.35, 9), Color("071116"), Color("317278"), 4.0)
		_draw_layout_label(center, player_position, Vector3(-8, 0, 1), "GENERATOR")
		_draw_layout_label(center, player_position, Vector3(8, 0, 1), "WATER")
		_draw_layout_label(center, player_position, Vector3(0, 0, -7), "CONTROL")
	elif level_id == "level_3_laboratory":
		_draw_world_rect(center, player_position, Vector3(-4.7, 0, 1), Vector2(0.35, 9), Color("160c22"), Color("9a3d91"), 4.0)
		_draw_world_rect(center, player_position, Vector3(4.7, 0, 1), Vector2(0.35, 9), Color("160c22"), Color("9a3d91"), 4.0)
		_draw_layout_label(center, player_position, Vector3(-8, 0, 1), "ARCHIVE")
		_draw_layout_label(center, player_position, Vector3(8, 0, 1), "OBSERVATION")
		_draw_layout_label(center, player_position, Vector3(0, 0, -7), "SPECIMEN")

func _draw_world_rect(center: Vector2, player_position: Vector3, world_position: Vector3, world_size: Vector2, fill: Color, outline: Color, outline_width: float) -> void:
	var top_left := _world_to_screen(Vector3(world_position.x - world_size.x * 0.5, 0, world_position.z - world_size.y * 0.5), center, player_position)
	var rect := Rect2(top_left, world_size * pixels_per_meter)
	draw_rect(rect, fill)
	draw_rect(rect, outline, false, outline_width)

func _draw_layout_label(center: Vector2, player_position: Vector3, world_position: Vector3, text_value: String) -> void:
	var point := _world_to_screen(world_position, center, player_position)
	draw_string(ThemeDB.fallback_font, point, text_value, HORIZONTAL_ALIGNMENT_CENTER, 130, 12, Color(0.72, 0.82, 0.84, 0.72))

func _draw_pixel_door(position: Vector2, color: Color, number: String) -> void:
	draw_rect(Rect2(position, Vector2(92, 160)), Color("080d18"))
	draw_rect(Rect2(position + Vector2(8, 8), Vector2(76, 144)), color, false, 4.0)
	draw_rect(Rect2(position + Vector2(68, 80), Vector2(8, 14)), Color("d9ae62"))
	draw_string(ThemeDB.fallback_font, position + Vector2(34, -8), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e4c887"))

func _draw_pixel_frame(position: Vector2, color: Color) -> void:
	draw_rect(Rect2(position, Vector2(74, 100)), Color("0b101d"))
	draw_rect(Rect2(position + Vector2(6, 6), Vector2(62, 88)), color, false, 4.0)
	draw_rect(Rect2(position + Vector2(21, 26), Vector2(30, 12)), Color(0.2, 0.75, 0.7, 0.45))

func _draw_safe_zone(center: Vector2, player_position: Vector3) -> void:
	if str(game.current_level) != "level_2_underground":
		return
	var checkpoint := Vector3(0, 0, 10)
	var point := _world_to_screen(checkpoint, center, player_position)
	draw_circle(point, 3.5 * pixels_per_meter, Color(0.15, 0.9, 0.35, 0.08))
	draw_arc(point, 3.5 * pixels_per_meter, 0, TAU, 48, Color(0.2, 1.0, 0.38, 0.72), 3.0)
	draw_arc(point, 3.2 * pixels_per_meter, 0, TAU, 48, Color(0.1, 0.55, 0.24, 0.3), 1.0)

func _draw_interactables(center: Vector2, player_position: Vector3) -> void:
	if game.interactable_nodes == null:
		return
	for object in game.interactable_nodes.values():
		if object == null or not is_instance_valid(object):
			continue
		var point := _world_to_screen(object.global_position, center, player_position)
		var size := 7.0
		draw_rect(Rect2(point - Vector2(size, size), Vector2(size * 2.0, size * 2.0)), interactable_color)
		draw_rect(Rect2(point - Vector2(size + 2.0, size + 2.0), Vector2((size + 2.0) * 2.0, (size + 2.0) * 2.0)), Color(0.8, 0.55, 0.18, 0.35), false, 2.0)

func _draw_entities(center: Vector2, player_position: Vector3) -> void:
	if game.crawler != null and is_instance_valid(game.crawler):
		_draw_crawler(_world_to_screen(game.crawler.global_position, center, player_position))
	if game.world_root == null:
		return
	for child in game.world_root.get_children():
		if child.name == "Imitator" or child.name == "WatcherEvent" or child.name == "ExperimentEntity":
			_draw_ghost(_world_to_screen(child.global_position, center, player_position), child.name)

func _draw_player(center: Vector2) -> void:
	var points := PackedVector2Array([center + Vector2(0, -15), center + Vector2(-11, 11), center + Vector2(11, 11)])
	draw_colored_polygon(points, player_color)
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[0]]), Color("f4d37f"), 2.0)
	draw_line(center, center + Vector2(0, -23), Color("f4d37f"), 3.0)

func _draw_crawler(point: Vector2) -> void:
	# Tall skeletal pixel silhouette: skull, ribs, long arms and tendrils.
	draw_circle(point + Vector2(0, -31), 9.0, Color("b7b0a0"))
	draw_rect(Rect2(point + Vector2(-8, -22), Vector2(16, 34)), crawler_color)
	for rib in range(3):
		var y := point.y - 16.0 + float(rib) * 7.0
		draw_line(Vector2(point.x - 7, y), Vector2(point.x + 7, y), Color("d0a69a"), 2.0)
	draw_line(point + Vector2(-7, -17), point + Vector2(-25, 27), Color("7d2430"), 5.0)
	draw_line(point + Vector2(7, -17), point + Vector2(25, 27), Color("7d2430"), 5.0)
	for offset in [-17.0, -8.0, 8.0, 17.0]:
		draw_line(point + Vector2(offset, 5), point + Vector2(offset * 1.7, 35), Color("4c1925"), 3.0)
	draw_circle(point + Vector2(-3, -33), 2.0, Color("ef5a4f"))
	draw_circle(point + Vector2(3, -33), 2.0, Color("ef5a4f"))

func _draw_ghost(point: Vector2, entity_name: String) -> void:
	var ghost_color := Color(0.42, 0.5, 0.62, 0.9)
	if entity_name == "Imitator":
		ghost_color = Color(0.55, 0.35, 0.46, 0.9)
	if entity_name == "ExperimentEntity":
		ghost_color = Color(0.32, 0.7, 0.72, 0.88)
	draw_circle(point + Vector2(0, -18), 8.0, ghost_color)
	draw_colored_polygon(PackedVector2Array([point + Vector2(-16, 22), point + Vector2(16, 22), point + Vector2(9, -12), point + Vector2(-9, -12)]), ghost_color)
	draw_line(point + Vector2(-8, -6), point + Vector2(-18, 27), ghost_color, 4.0)
	draw_line(point + Vector2(8, -6), point + Vector2(18, 27), ghost_color, 4.0)
	draw_circle(point + Vector2(-3, -19), 2.0, Color("f2d6a1"))
	draw_circle(point + Vector2(3, -19), 2.0, Color("f2d6a1"))

func _world_to_screen(world_position: Vector3, center: Vector2, player_position: Vector3) -> Vector2:
	return center + Vector2(world_position.x - player_position.x, world_position.z - player_position.z) * pixels_per_meter
