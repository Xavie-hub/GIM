extends Node2D

signal finished

var active := true
var elapsed := 0.0

func _ready() -> void:
	set_process_input(true)
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_finish()
	elif event is InputEventMouseButton and event.pressed:
		_finish()

func _finish() -> void:
	if not active:
		return
	active = false
	finished.emit()
	queue_free()

func _draw() -> void:
	var size := get_viewport_rect().size
	var center := size.x * 0.5
	# Deep navy walls and ceiling.
	draw_rect(Rect2(Vector2.ZERO, size), Color("070b1c"))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(center + 210, size.y * 0.68), Vector2(center - 210, size.y * 0.68)]), PackedColorArray([Color("111a37")]))
	# Perspective floor.
	draw_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(center + 210, size.y * 0.68), Vector2(center - 210, size.y * 0.68)]), PackedColorArray([Color("182b3b")]))
	# Floor grid.
	for i in range(1, 13):
		var y := size.y * 0.68 + pow(float(i) / 12.0, 1.7) * size.y * 0.32
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.25, 0.45, 0.48, 0.55), 2.0)
	for i in range(-10, 11):
		var bottom_x := center + float(i) * 100.0
		var top_x := center + float(i) * 18.0
		draw_line(Vector2(top_x, size.y * 0.68), Vector2(bottom_x, size.y), Color(0.1, 0.25, 0.3, 0.55), 2.0)
	# Side wall brick courses.
	for row in range(8):
		var y := 92.0 + float(row) * 54.0
		var left_inner: float = lerp(120.0, center - 210.0, float(row) / 8.0)
		var right_inner: float = lerp(size.x - 120.0, center + 210.0, float(row) / 8.0)
		draw_line(Vector2(0, y), Vector2(left_inner, y), Color("34465b"), 2.0)
		draw_line(Vector2(right_inner, y), Vector2(size.x, y), Color("34465b"), 2.0)
	# Doors and framed pixel paintings.
	_draw_door(Vector2(72, 170), Vector2(112, 235), false)
	_draw_door(Vector2(size.x - 184, 170), Vector2(112, 235), true)
	_draw_door(Vector2(155, 285), Vector2(78, 172), false)
	_draw_door(Vector2(size.x - 233, 285), Vector2(78, 172), true)
	_draw_picture(Vector2(255, 188), Vector2(56, 102), Color("b73568"))
	_draw_picture(Vector2(size.x - 311, 188), Vector2(56, 102), Color("2b8d9b"))
	_draw_picture(Vector2(350, 230), Vector2(42, 78), Color("5d3b91"))
	_draw_picture(Vector2(size.x - 392, 230), Vector2(42, 78), Color("b95a52"))
	# Ceiling lights leading toward the exit.
	for i in range(6):
		var depth := float(i) / 6.0
		var light_y := 34.0 + depth * 220.0
		var light_w := 132.0 - depth * 92.0
		draw_rect(Rect2(center - light_w * 0.5, light_y, light_w, 12), Color("fff3b0"))
		draw_rect(Rect2(center - light_w * 0.5 - 4, light_y + 12, light_w + 8, 4), Color(0.8, 0.8, 0.55, 0.45))
	# Red broken reflections on the floor.
	for i in range(16):
		var x := center + sin(float(i) * 3.1) * (30.0 + i * 8.0)
		var y := size.y * 0.72 + float(i) * 16.0
		draw_rect(Rect2(x, y, 18.0 + (i % 3) * 8.0, 7.0), Color(0.95, 0.26, 0.37, 0.72))
	# End door and title card.
	draw_rect(Rect2(center - 74, 178, 148, 182), Color("101a31"))
	draw_rect(Rect2(center - 64, 188, 128, 172), Color("19243b"), false, 6.0)
	draw_rect(Rect2(center - 23, 205, 46, 8), Color("efb06e"))
	draw_string(ThemeDB.fallback_font, Vector2(center - 26, 201), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("301720"))
	draw_rect(Rect2(center + 38, 276, 10, 18), Color("df5670"))
	# Tutorial overlay.
	draw_rect(Rect2(0, size.y - 112, size.x, 112), Color(0.02, 0.025, 0.06, 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(38, size.y - 70), "BLACKWOOD INSTITUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e6e2cf"))
	draw_string(ThemeDB.fallback_font, Vector2(38, size.y - 38), "The lights are still on. Find out why.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("bd7780"))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 330, size.y - 42), "PRESS ANY KEY TO ENTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f1d89a"))

func _draw_door(position: Vector2, door_size: Vector2, mirrored: bool) -> void:
	draw_rect(Rect2(position, door_size), Color("0b1227"))
	draw_rect(Rect2(position + Vector2(7, 7), door_size - Vector2(14, 14)), Color("18243b"), false, 4.0)
	var handle_x := position.x + door_size.x - 16.0 if mirrored else position.x + 10.0
	draw_rect(Rect2(handle_x, position.y + door_size.y * 0.54, 7, 12), Color("e1b16c"))

func _draw_picture(position: Vector2, picture_size: Vector2, accent: Color) -> void:
	draw_rect(Rect2(position, picture_size), Color("111529"))
	draw_rect(Rect2(position + Vector2(5, 5), picture_size - Vector2(10, 10)), accent, false, 4.0)
	draw_rect(Rect2(position + picture_size * 0.35, Vector2(8, picture_size.y * 0.3)), Color(0.1, 0.8, 0.75, 0.55))
