extends Node3D

## The Last Light - playable, asset-free vertical slice expanded into the full
## three-level GDD route. Geometry, lighting, interactables and UI are created
## procedurally so the project has no external asset dependencies.

const Player = preload("res://scripts/player.gd")
const InteractableScript = preload("res://scripts/interactable.gd")
const Crawler = preload("res://scripts/crawler.gd")
const Imitator = preload("res://scripts/imitator.gd")
const PixelWorld = preload("res://scripts/pixel_world.gd")
const Level1Cutscene = preload("res://scripts/level1_cutscene.gd")

var world_environment: WorldEnvironment
var world_root: Node3D
var pixel_layer: CanvasLayer
var pixel_world
var level1_cutscene
var transition_layer: CanvasLayer
var transition_panel: ColorRect
var transition_label: Label
var player
var crawler
var interactable_nodes: Dictionary = {}
var level_state: Dictionary = {}
var level_spawn := Vector3.ZERO
var current_level := "menu"
var progress: Dictionary = {}
var paused := false
var transitioning := false
var toast_serial := 0

var menu_layer: CanvasLayer
var menu_root: Control
var continue_button: Button
var hud_layer: CanvasLayer
var objective_label: Label
var level_label: Label
var memory_label: Label
var flashlight_label: Label
var prompt_label: Label
var toast_label: Label
var inventory_panel: Control
var inventory_text: Label
var pause_layer: CanvasLayer
var pause_root: Control
var puzzle_layer: CanvasLayer
var puzzle_root: Control
var puzzle_title: Label
var puzzle_info: Label
var puzzle_display: Label
var puzzle_buttons: Control
var active_puzzle_target
var active_puzzle_type := ""
var entered_code := ""
var active_sequence: Array[int] = []
var ending_layer: CanvasLayer
var ending_root: Control
var ending_heading: Label
var ending_story: Label
var ending_escape_button: Button
var ending_loop_button: Button
var ending_secret_button: Button
var ending_menu_button: Button

func _ready() -> void:
	progress = _default_progress()
	_setup_environment()
	_setup_ui()
	_setup_pixel_world()
	_setup_level_transition()
	_show_menu()

func _setup_pixel_world() -> void:
	pixel_layer = CanvasLayer.new()
	pixel_layer.name = "PixelWorldLayer"
	pixel_layer.layer = 2
	add_child(pixel_layer)
	pixel_world = PixelWorld.new()
	pixel_world.name = "PixelWorld"
	pixel_layer.add_child(pixel_world)
	pixel_world.setup(self)
	pixel_layer.visible = false

func _setup_level_transition() -> void:
	transition_layer = CanvasLayer.new()
	transition_layer.name = "LevelTransitionLayer"
	transition_layer.layer = 40
	add_child(transition_layer)
	transition_panel = ColorRect.new()
	transition_panel.color = Color("030308")
	transition_panel.position = Vector2(-1280, 0)
	transition_panel.size = Vector2(1280, 720)
	transition_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_layer.add_child(transition_panel)
	transition_label = Label.new()
	transition_label.position = Vector2(90, 285)
	transition_label.size = Vector2(1100, 120)
	transition_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	transition_label.add_theme_font_size_override("font_size", 28)
	transition_label.add_theme_color_override("font_color", Color("ded7c5"))
	transition_panel.add_child(transition_label)
	transition_layer.visible = false

func _default_progress() -> Dictionary:
	return {
		"current_level": "level_1_ward",
		"completed_puzzles": [],
		"memory_fragments": [],
		"secret_documents": [],
		"items": [],
		"unlocked_endings": [],
		"final_choice": ""
	}

func _setup_environment() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	# Godot 4.7 uses mode 1 for a custom background color.
	environment.background_mode = 1
	environment.background_color = Color(0.012, 0.016, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.2, 0.3)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.04, 0.05, 0.08)
	environment.fog_density = 0.008
	world_environment.environment = environment
	add_child(world_environment)

	var moon := DirectionalLight3D.new()
	moon.name = "AmbientMoon"
	moon.rotation_degrees = Vector3(-58, -28, 0)
	moon.light_color = Color(0.35, 0.42, 0.62)
	moon.light_energy = 0.18
	moon.shadow_enabled = true
	add_child(moon)

func _setup_ui() -> void:
	_setup_menu_ui()
	_setup_hud_ui()
	_setup_pause_ui()
	_setup_puzzle_ui()
	_setup_ending_ui()

func _new_full_control(parent: Node) -> Control:
	var control := Control.new()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(control)
	return control

func _new_label(parent: Node, text_value: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = position
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _new_button(parent: Node, text_value: String, position: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = position
	button.size = size
	button.add_theme_font_size_override("font_size", 17)
	parent.add_child(button)
	return button

func _add_background(parent: Node, color: Color) -> ColorRect:
	var background := ColorRect.new()
	background.color = color
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(background)
	return background

func _setup_menu_ui() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 20
	add_child(menu_layer)
	menu_root = _new_full_control(menu_layer)
	_add_background(menu_root, Color(0.008, 0.012, 0.022, 0.98))
	var accent := Color(0.84, 0.18, 0.26)
	var title := _new_label(menu_root, "THE LAST LIGHT", Vector2(0, 125), Vector2(1280, 80), 52, Color(0.92, 0.94, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := _new_label(menu_root, "A psychological horror puzzle game", Vector2(0, 205), Vector2(1280, 36), 19, Color(0.52, 0.58, 0.7))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = accent
	line.position = Vector2(535, 258)
	line.size = Vector2(210, 2)
	menu_root.add_child(line)
	var description := _new_label(menu_root, "Explore Blackwood Institute.\nRecover what was taken from your memory.", Vector2(0, 285), Vector2(1280, 60), 18, Color(0.72, 0.76, 0.85))
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var new_game := _new_button(menu_root, "NEW GAME", Vector2(500, 390), Vector2(280, 50))
	new_game.pressed.connect(_on_new_game)
	continue_button = _new_button(menu_root, "CONTINUE", Vector2(500, 450), Vector2(280, 50))
	continue_button.pressed.connect(_on_continue)
	var quit := _new_button(menu_root, "QUIT", Vector2(500, 510), Vector2(280, 50))
	quit.pressed.connect(func() -> void: get_tree().quit())
	var controls := _new_label(menu_root, "WASD move   •   Mouse / arrow keys look   •   E interact   •   F flashlight   •   Shift run   •   Ctrl crouch   •   Esc pause", Vector2(80, 650), Vector2(1120, 30), 14, Color(0.42, 0.47, 0.58))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _setup_hud_ui() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	var root := _new_full_control(hud_layer)
	level_label = _new_label(root, "", Vector2(28, 22), Vector2(500, 30), 17, Color(0.8, 0.84, 0.94))
	objective_label = _new_label(root, "", Vector2(28, 54), Vector2(720, 50), 16, Color(0.88, 0.88, 0.92))
	memory_label = _new_label(root, "", Vector2(960, 24), Vector2(290, 30), 15, Color(0.82, 0.75, 0.66))
	memory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flashlight_label = _new_label(root, "FLASHLIGHT  ON", Vector2(1010, 54), Vector2(240, 28), 14, Color(0.66, 0.78, 0.95))
	flashlight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var crosshair := _new_label(root, "+", Vector2(625, 337), Vector2(30, 30), 20, Color(0.82, 0.88, 1.0, 0.76))
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var controls_hint := _new_label(root, "CONTROLS\nWASD  Move\nMouse (cursor locked)  Look around\nArrow keys  Look around\nQ  Toggle free / locked cursor\nE  Interact\nF  Flashlight\nSHIFT  Run\nCTRL  Crouch\nTAB  Inventory\nESC  Pause", Vector2(28, 500), Vector2(300, 210), 13, Color(0.58, 0.64, 0.76, 0.9))
	controls_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label = _new_label(root, "", Vector2(350, 545), Vector2(580, 42), 18, Color(0.94, 0.94, 1.0))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = _new_label(root, "", Vector2(220, 600), Vector2(840, 45), 17, Color(0.94, 0.72, 0.62))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_panel = Control.new()
	inventory_panel.position = Vector2(820, 110)
	inventory_panel.size = Vector2(390, 370)
	root.add_child(inventory_panel)
	var inventory_background := ColorRect.new()
	inventory_background.color = Color(0.035, 0.045, 0.07, 0.96)
	inventory_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_panel.add_child(inventory_background)
	var inventory_title := _new_label(inventory_panel, "INVENTORY  [TAB]", Vector2(20, 18), Vector2(350, 34), 22, Color(0.9, 0.92, 1.0))
	inventory_text = _new_label(inventory_panel, "", Vector2(20, 68), Vector2(350, 260), 16, Color(0.72, 0.78, 0.9))
	inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_panel.visible = false
	hud_layer.visible = false

func _setup_pause_ui() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 15
	add_child(pause_layer)
	pause_root = _new_full_control(pause_layer)
	_add_background(pause_root, Color(0.005, 0.008, 0.016, 0.9))
	var title := _new_label(pause_root, "PAUSED", Vector2(0, 170), Vector2(1280, 60), 38, Color(0.92, 0.94, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume := _new_button(pause_root, "RESUME", Vector2(500, 290), Vector2(280, 50))
	resume.pressed.connect(_on_resume)
	var save := _new_button(pause_root, "SAVE CHECKPOINT", Vector2(500, 350), Vector2(280, 50))
	save.pressed.connect(_on_pause_save)
	var menu := _new_button(pause_root, "RETURN TO MENU", Vector2(500, 410), Vector2(280, 50))
	menu.pressed.connect(_on_pause_to_menu)
	pause_root.visible = false

func _setup_puzzle_ui() -> void:
	puzzle_layer = CanvasLayer.new()
	puzzle_layer.layer = 18
	add_child(puzzle_layer)
	puzzle_root = _new_full_control(puzzle_layer)
	_add_background(puzzle_root, Color(0.005, 0.008, 0.015, 0.86))
	var panel := ColorRect.new()
	panel.color = Color(0.055, 0.065, 0.095, 0.98)
	panel.position = Vector2(360, 115)
	panel.size = Vector2(560, 490)
	puzzle_root.add_child(panel)
	puzzle_title = _new_label(panel, "PUZZLE", Vector2(24, 22), Vector2(512, 42), 26, Color(0.93, 0.94, 1.0))
	puzzle_info = _new_label(panel, "", Vector2(24, 72), Vector2(512, 72), 16, Color(0.66, 0.72, 0.86))
	puzzle_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	puzzle_display = _new_label(panel, "", Vector2(24, 150), Vector2(512, 48), 28, Color(0.9, 0.64, 0.5))
	puzzle_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	puzzle_buttons = Control.new()
	puzzle_buttons.position = Vector2(24, 210)
	puzzle_buttons.size = Vector2(512, 210)
	panel.add_child(puzzle_buttons)
	var cancel := _new_button(panel, "CANCEL", Vector2(205, 425), Vector2(150, 40))
	cancel.pressed.connect(_close_puzzle)
	puzzle_layer.visible = false

func _setup_ending_ui() -> void:
	ending_layer = CanvasLayer.new()
	ending_layer.layer = 30
	add_child(ending_layer)
	ending_root = _new_full_control(ending_layer)
	_add_background(ending_root, Color(0.008, 0.01, 0.02, 0.98))
	ending_heading = _new_label(ending_root, "THE LAST LIGHT", Vector2(0, 105), Vector2(1280, 70), 42, Color(0.94, 0.94, 1.0))
	ending_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_story = _new_label(ending_root, "", Vector2(265, 220), Vector2(750, 120), 20, Color(0.75, 0.79, 0.9))
	ending_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_escape_button = _new_button(ending_root, "RESTORE MEMORY — ESCAPE", Vector2(430, 390), Vector2(420, 48))
	ending_escape_button.pressed.connect(func() -> void: _finish_ending("restore"))
	ending_loop_button = _new_button(ending_root, "LEAVE IT BEHIND — LOOP", Vector2(430, 450), Vector2(420, 48))
	ending_loop_button.pressed.connect(func() -> void: _finish_ending("loop"))
	ending_secret_button = _new_button(ending_root, "FACE THE TRUTH — SECRET", Vector2(430, 510), Vector2(420, 48))
	ending_secret_button.pressed.connect(func() -> void: _finish_ending("secret"))
	ending_menu_button = _new_button(ending_root, "RETURN TO MENU", Vector2(505, 570), Vector2(270, 45))
	ending_menu_button.pressed.connect(_return_to_menu)
	ending_layer.visible = false

func _show_menu() -> void:
	current_level = "menu" if current_level == "menu" else current_level
	if transition_layer != null:
		transition_layer.visible = false
	if pixel_layer != null:
		pixel_layer.visible = false
	menu_layer.visible = true
	hud_layer.visible = false
	pause_root.visible = false
	puzzle_layer.visible = false
	ending_layer.visible = false
	inventory_panel.visible = false
	continue_button.disabled = not SaveManager.has_save()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player != null and is_instance_valid(player):
		player.set_movement_enabled(false)

func _on_new_game() -> void:
	progress = _default_progress()
	SaveManager.save_progress(progress)
	_start_level("level_1_ward")

func _on_continue() -> void:
	var loaded := SaveManager.load_progress()
	if loaded.is_empty():
		_on_new_game()
		return
	progress = _validated_progress(loaded)
	var saved_level := str(progress.get("current_level", "level_1_ward"))
	if saved_level == "ending":
		_show_menu()
		show_toast("The last journey is complete. Start a new game to play again.")
		return
	_start_level(saved_level)

func _validated_progress(loaded: Dictionary) -> Dictionary:
	var result := _default_progress()
	for key in result.keys():
		if loaded.has(key):
			result[key] = loaded[key]
	for list_key in ["completed_puzzles", "memory_fragments", "secret_documents", "items", "unlocked_endings"]:
		if not result[list_key] is Array:
			result[list_key] = []
	return result

func _start_level(level_id: String) -> void:
	if transitioning:
		return
	transitioning = false
	paused = false
	current_level = level_id
	progress["current_level"] = level_id
	if world_root != null and is_instance_valid(world_root):
		world_root.free()
	world_root = null
	player = null
	crawler = null
	interactable_nodes.clear()
	level_state = {}
	world_root = Node3D.new()
	world_root.name = "CurrentLevel"
	add_child(world_root)
	player = Player.new()
	player.name = "Player"
	world_root.add_child(player)
	player.setup(self)
	player.set_movement_enabled(false)
	match level_id:
		"level_1_ward":
			_build_level_1()
		"level_2_underground":
			_build_level_2()
		"level_3_laboratory":
			_build_level_3()
		_:
			_build_level_1()
	player.global_position = level_spawn
	player.set_movement_enabled(false)
	pixel_layer.visible = true
	if level_id == "level_1_ward":
		_show_level1_cutscene()
	menu_layer.visible = false
	hud_layer.visible = true
	pause_root.visible = false
	_update_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SaveManager.save_progress(progress)
	_play_level_transition(level_id)

func _play_level_transition(level_id: String) -> void:
	transitioning = true
	var title := "THE LAST LIGHT"
	match level_id:
		"level_1_ward": title = "LEVEL 1  ·  THE ABANDONED WARD"
		"level_2_underground": title = "LEVEL 2  ·  THE FORGOTTEN UNDERGROUND"
		"level_3_laboratory": title = "LEVEL 3  ·  THE MEMORY LABORATORY"
	transition_label.text = title + "\n\nTHE LIGHTS REMEMBER"
	transition_panel.position = Vector2(-1280, 0)
	transition_layer.visible = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(transition_panel, "position", Vector2.ZERO, 0.45)
	tween.tween_interval(0.45)
	tween.tween_property(transition_panel, "position", Vector2(1280, 0), 0.65)
	tween.tween_callback(func() -> void:
		transition_layer.visible = false
		transitioning = false
		if player != null and is_instance_valid(player) and not paused and (current_level != "level_1_ward" or level1_cutscene == null or not is_instance_valid(level1_cutscene)):
			player.set_movement_enabled(true)
	)

func _show_level1_cutscene() -> void:
	if level1_cutscene != null and is_instance_valid(level1_cutscene):
		level1_cutscene.queue_free()
	level1_cutscene = Level1Cutscene.new()
	level1_cutscene.name = "Level1TutorialCutscene"
	pixel_layer.add_child(level1_cutscene)
	level1_cutscene.finished.connect(func() -> void:
		if player != null and is_instance_valid(player) and not paused and not transitioning:
			player.set_movement_enabled(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	player.set_movement_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_level_1() -> void:
	level_spawn = Vector3(0, 0.05, 9)
	_set_level_mood(Color(0.025, 0.032, 0.06), Color(0.2, 0.25, 0.4), Color(0.035, 0.045, 0.08))
	_build_shell(Vector2(25, 25), Color(0.16, 0.17, 0.2), Color(0.09, 0.1, 0.13))
	_add_light(Vector3(0, 3.2, 3), Color(0.72, 0.8, 1.0), 1.1, 10)
	_add_light(Vector3(-7, 2.5, -4), Color(0.62, 0.7, 1.0), 0.75, 7)
	_add_light(Vector3(7, 2.5, -4), Color(0.9, 0.72, 0.55), 0.65, 7)
	_add_light(Vector3(0, 2.5, -9), Color(0.7, 0.8, 1.0), 0.7, 7)
	_add_room_sign(Vector3(0, 2.2, 8), "ENTRANCE")
	_add_room_sign(Vector3(-7, 2.2, 4), "STORAGE")
	_add_room_sign(Vector3(7, 2.2, 4), "PATIENT ROOM")
	_add_room_sign(Vector3(-7, 2.2, -4), "NURSE STATION")
	_add_room_sign(Vector3(7, 2.2, -4), "EXAMINATION")
	_add_room_sign(Vector3(0, 2.2, -10), "EXIT ROOM")
	_add_wall_divider(Vector3(-4.3, 1.5, 4), Vector3(0.35, 3, 5))
	_add_wall_divider(Vector3(4.3, 1.5, 4), Vector3(0.35, 3, 5))
	_add_wall_divider(Vector3(-4.3, 1.5, -4), Vector3(0.35, 3, 5))
	_add_wall_divider(Vector3(4.3, 1.5, -4), Vector3(0.35, 3, 5))
	_create_clue("ward_records", "Patient records", Vector3(-7, 0.9, -4), "The records are stamped in date order. The readable sequence is 2 — 4 — 1 — 3.", Color(0.76, 0.72, 0.58))
	if not _has_value("items", "ward_storage_key"):
		_create_interactable("ward_storage_key", "pickup", "Storage key", Vector3(-7, 0.9, 4), {"item": "ward_storage_key"}, Color(0.88, 0.72, 0.24))
	_create_interactable("ward_medical_keypad", "keypad", "medical records terminal", Vector3(-5.9, 0.9, -4), {"code": "2413", "puzzle_id": "ward_medical_records", "hint": "The dates on the patient records form a four-digit code."}, Color(0.24, 0.68, 0.76))
	for number in [2, 1, 3]:
		_create_interactable("ward_switch_%d" % number, "switch", "power switch %d" % number, Vector3(-2.8 + number * 2.7, 0.9, 4), {"number": number}, Color(0.76, 0.46, 0.22))
	if not _has_value("secret_documents", "ward_document_1"):
		_create_interactable("ward_document_1", "document", "Ward incident report", Vector3(8.5, 0.9, -6.5), {"text": "INCIDENT REPORT 01\nThe patient kept asking why the lights were always left on."}, Color(0.58, 0.75, 0.8))
	if not _has_value("secret_documents", "ward_document_2"):
		_create_interactable("ward_document_2", "document", "Unsent letter", Vector3(-9.0, 0.9, -7.5), {"text": "UNSENT LETTER\nIf the radio speaks, follow the light. Do not trust the first face you see."}, Color(0.58, 0.75, 0.8))
	if not _has_value("memory_fragments", "memory_1"):
		_create_interactable("memory_1", "fragment", "Memory Fragment 1 — The Patient", Vector3(7, 0.9, -4), {}, Color(0.3, 0.9, 1.0))
	_create_interactable("ward_exit", "exit", "ward exit", Vector3(0, 0.9, -10.3), {}, Color(0.74, 0.24, 0.25))

func _build_level_2() -> void:
	level_spawn = Vector3(0, 0.05, 10)
	_set_level_mood(Color(0.018, 0.028, 0.04), Color(0.14, 0.22, 0.28), Color(0.025, 0.07, 0.08))
	_build_shell(Vector2(29, 25), Color(0.11, 0.13, 0.15), Color(0.065, 0.075, 0.09))
	_add_light(Vector3(0, 3, 7), Color(0.45, 0.75, 0.82), 0.75, 8)
	_add_light(Vector3(-8, 2.4, 1), Color(0.95, 0.3, 0.12), 0.8, 7)
	_add_light(Vector3(8, 2.4, -2), Color(0.25, 0.55, 0.7), 0.7, 7)
	_add_light(Vector3(0, 2.5, -8), Color(0.95, 0.25, 0.12), 0.75, 7)
	_add_room_sign(Vector3(0, 2.2, 9), "UNDERGROUND ENTRANCE")
	_add_room_sign(Vector3(-8, 2.2, 1), "GENERATOR ROOM")
	_add_room_sign(Vector3(8, 2.2, 1), "WATER ROOM")
	_add_room_sign(Vector3(-8, 2.2, -7), "STORAGE TUNNEL")
	_add_room_sign(Vector3(0, 2.2, -7), "CONTROL ROOM")
	_add_room_sign(Vector3(0, 2.2, -10), "LOCKED ELEVATOR")
	_add_wall_divider(Vector3(-4.7, 1.5, 1), Vector3(0.35, 3, 9))
	_add_wall_divider(Vector3(4.7, 1.5, 1), Vector3(0.35, 3, 9))
	_create_interactable("underground_generator", "sequence", "generator control", Vector3(-8, 0.9, 1), {"sequence": [1, 3, 2], "puzzle_id": "underground_generator", "hint": "The wall diagram shows the order: amber, blue, red."}, Color(0.9, 0.36, 0.16))
	_create_interactable("underground_valve_a", "valve", "valve A", Vector3(7.8, 0.9, 4.5), {"valve": "a"}, Color(0.18, 0.62, 0.68))
	_create_interactable("underground_valve_b", "valve", "valve B", Vector3(7.8, 0.9, 0.0), {"valve": "b"}, Color(0.18, 0.62, 0.68))
	_create_interactable("underground_valve_c", "valve", "valve C", Vector3(7.8, 0.9, -4.5), {"valve": "c"}, Color(0.18, 0.62, 0.68))
	_create_clue("underground_valve_note", "Water diversion diagram", Vector3(10, 0.9, 5.5), "The chalk arrows point to valve settings: A = 2, B = 3, C = 1.", Color(0.58, 0.75, 0.8))
	if not _has_value("items", "fuse_a"):
		_create_interactable("fuse_a", "pickup", "fuse A", Vector3(-8, 0.9, -5), {"item": "fuse_a"}, Color(0.92, 0.75, 0.3))
	if not _has_value("items", "fuse_b"):
		_create_interactable("fuse_b", "pickup", "fuse B", Vector3(-5.5, 0.9, -8), {"item": "fuse_b"}, Color(0.92, 0.75, 0.3))
	_create_interactable("underground_control_panel", "keypad", "control panel", Vector3(0, 0.9, -7), {"code": "8174", "puzzle_id": "underground_control_panel", "hint": "The four digits are painted on the maintenance logs: 8 — 1 — 7 — 4."}, Color(0.3, 0.7, 0.72))
	if not _has_value("secret_documents", "underground_document_1"):
		_create_interactable("underground_document_1", "document", "Maintenance log", Vector3(-10.5, 0.9, 8), {"text": "MAINTENANCE LOG\nThe pumps were never built to run without a subject in the chamber."}, Color(0.54, 0.72, 0.76))
	if not _has_value("secret_documents", "underground_document_2"):
		_create_interactable("underground_document_2", "document", "Audio transcript", Vector3(10.5, 0.9, -7), {"text": "AUDIO TRANSCRIPT\nSubject remembers the sound before remembering the room."}, Color(0.54, 0.72, 0.76))
	if not _has_value("memory_fragments", "memory_2"):
		_create_interactable("memory_2", "fragment", "Memory Fragment 2 — The Experiment", Vector3(8, 0.9, -6), {}, Color(0.3, 0.9, 1.0))
	_create_interactable("underground_exit", "exit", "laboratory elevator", Vector3(0, 0.9, -10.2), {}, Color(0.74, 0.24, 0.25))
	crawler = Crawler.new()
	crawler.name = "Crawler"
	world_root.add_child(crawler)
	crawler.global_position = Vector3(0, 0.05, -1)
	var patrol: Array[Vector3] = [Vector3(-2, 0.05, 7), Vector3(2, 0.05, 1), Vector3(-2, 0.05, -6)]
	# The current level entrance is the active checkpoint. The Crawler must
	# retreat whenever the player reaches this protected radius.
	var checkpoint_points: Array[Vector3] = [level_spawn]
	for checkpoint in checkpoint_points:
		_create_safe_zone_radar(checkpoint, 3.5)
	crawler.setup(self, player, patrol, checkpoint_points)
	crawler.state_changed.connect(func(state_name: String) -> void:
		if state_name == "CHASE":
			show_toast("The Crawler heard you. Crouch and break line of sight.")
	)

func _build_level_3() -> void:
	level_spawn = Vector3(0, 0.05, 10)
	_set_level_mood(Color(0.045, 0.012, 0.025), Color(0.25, 0.08, 0.11), Color(0.08, 0.018, 0.035))
	_build_shell(Vector2(29, 25), Color(0.15, 0.09, 0.12), Color(0.085, 0.045, 0.07))
	_add_light(Vector3(0, 3, 7), Color(0.85, 0.2, 0.18), 0.7, 8)
	_add_light(Vector3(-8, 2.4, 1), Color(0.52, 0.2, 0.82), 0.8, 7)
	_add_light(Vector3(8, 2.4, 1), Color(0.8, 0.12, 0.24), 0.8, 7)
	_add_light(Vector3(0, 2.5, -8), Color(0.9, 0.34, 0.14), 1.0, 7)
	_add_room_sign(Vector3(0, 2.2, 9), "ELEVATOR ENTRANCE")
	_add_room_sign(Vector3(-8, 2.2, 1), "MEMORY ARCHIVE")
	_add_room_sign(Vector3(8, 2.2, 1), "OBSERVATION")
	_add_room_sign(Vector3(-8, 2.2, -7), "SPECIMEN ROOM")
	_add_room_sign(Vector3(8, 2.2, -7), "SECURITY ROOM")
	_add_room_sign(Vector3(0, 2.2, -9), "CENTRAL EXPERIMENT CHAMBER")
	_add_wall_divider(Vector3(-4.7, 1.5, 1), Vector3(0.35, 3, 9))
	_add_wall_divider(Vector3(4.7, 1.5, 1), Vector3(0.35, 3, 9))
	_create_interactable("lab_memory_sequence", "sequence", "memory archive terminal", Vector3(-8, 0.9, 1), {"sequence": [3, 1, 4, 2], "puzzle_id": "lab_memory_sequence", "hint": "The recording reels are labelled: aftermath, arrival, procedure, awakening."}, Color(0.56, 0.3, 0.78))
	_create_interactable("lab_camera_alignment", "keypad", "camera alignment console", Vector3(8, 0.9, 1), {"code": "5312", "puzzle_id": "lab_camera_alignment", "hint": "The observation monitors show room numbers in the same order as the camera tags: 5 — 3 — 1 — 2."}, Color(0.78, 0.18, 0.32))
	_create_interactable("lab_specimen_sequence", "sequence", "specimen identification board", Vector3(-8, 0.9, -7), {"sequence": [2, 4, 1], "puzzle_id": "lab_specimen_identification", "hint": "Match the specimen colors to the archive cards: cyan, red, white."}, Color(0.22, 0.7, 0.72))
	_create_clue("lab_truth_note", "Experiment summary", Vector3(10, 0.9, -6), "Every record points to one central subject. The final machine needs all three memories.", Color(0.76, 0.42, 0.5))
	if not _has_value("secret_documents", "lab_document_1"):
		_create_interactable("lab_document_1", "document", "Subject observation", Vector3(10.2, 0.9, 6.8), {"text": "SUBJECT OBSERVATION\nThe patient is not a witness to the experiment. The patient is its center."}, Color(0.7, 0.36, 0.62))
	if not _has_value("memory_fragments", "memory_3"):
		_create_interactable("memory_3", "fragment", "Memory Fragment 3 — The Truth", Vector3(8, 0.9, -6), {}, Color(0.3, 0.9, 1.0))
	_create_interactable("final_machine", "machine", "final memory machine", Vector3(0, 0.9, -8.8), {"hint": "Insert three fragments, then choose the truth you can live with."}, Color(0.88, 0.24, 0.16))
	var imitator := Imitator.new()
	imitator.name = "Imitator"
	world_root.add_child(imitator)
	imitator.setup([Vector3(7, 0.05, 6), Vector3(-7, 0.05, -2), Vector3(6, 0.05, -5)])
	_spawn_experiment_entity(Vector3(0, 0.05, -5.8))

func _build_shell(size: Vector2, floor_color: Color, wall_color: Color) -> void:
	add_box("Floor", Vector3(0, -0.12, 0), Vector3(size.x, 0.24, size.y), floor_color, true)
	add_box("NorthWall", Vector3(0, 1.6, -size.y / 2.0), Vector3(size.x, 3.2, 0.35), wall_color, true)
	add_box("SouthWall", Vector3(0, 1.6, size.y / 2.0), Vector3(size.x, 3.2, 0.35), wall_color, true)
	add_box("WestWall", Vector3(-size.x / 2.0, 1.6, 0), Vector3(0.35, 3.2, size.y), wall_color, true)
	add_box("EastWall", Vector3(size.x / 2.0, 1.6, 0), Vector3(0.35, 3.2, size.y), wall_color, true)

func _add_wall_divider(position: Vector3, size: Vector3) -> void:
	add_box("Partition", position, size, Color(0.07, 0.075, 0.1), true)

func _add_room_sign(position: Vector3, text_value: String) -> void:
	var sign := Label3D.new()
	sign.text = text_value
	sign.font_size = 30
	sign.modulate = Color(0.62, 0.7, 0.84, 0.82)
	sign.position = position
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = true
	world_root.add_child(sign)

func _add_light(position: Vector3, color: Color, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = position
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = true
	world_root.add_child(light)

func _set_level_mood(background: Color, ambient: Color, fog: Color) -> void:
	var environment := world_environment.environment
	environment.background_color = background
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = 0.5
	environment.fog_light_color = fog
	environment.fog_density = 0.012

func add_box(object_name: String, position: Vector3, size: Vector3, color: Color, with_collision := true, parent: Node3D = null) -> StaticBody3D:
	var host := world_root if parent == null else parent
	var body := StaticBody3D.new()
	body.name = object_name
	body.position = position
	body.collision_layer = 1
	body.collision_mask = 1
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _make_material(color)
	body.add_child(mesh_instance)
	if with_collision:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
	host.add_child(body)
	return body

func _create_clue(stable_id: String, label: String, position: Vector3, text_value: String, color: Color) -> Area3D:
	return _create_interactable(stable_id, "clue", label, position, {"text": text_value}, color)

func _create_interactable(stable_id: String, kind: String, label: String, position: Vector3, data: Dictionary, color: Color) -> Area3D:
	var object := InteractableScript.new()
	object.name = stable_id
	object.configure(self, stable_id, kind, label, data)
	object.position = position
	world_root.add_child(object)
	interactable_nodes[stable_id] = object
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.05
	shape.shape = sphere
	object.add_child(shape)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.55, 0.85, 0.55)
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.05
	mesh_instance.material_override = _make_material(color, color * 0.35)
	object.add_child(mesh_instance)
	var label_3d := Label3D.new()
	label_3d.text = label
	label_3d.font_size = 22
	label_3d.modulate = Color(0.8, 0.86, 0.96, 0.86)
	label_3d.position.y = 0.9
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.no_depth_test = true
	object.add_child(label_3d)
	return object

func _make_material(color: Color, emission: Color = Color(0, 0, 0)) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if emission != Color(0, 0, 0):
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.3
	return material

func _create_safe_zone_radar(center: Vector3, radius: float) -> void:
	var radar := Node3D.new()
	radar.name = "SafeZoneRadar"
	world_root.add_child(radar)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.12, 1.0, 0.32, 0.22)
	material.emission_enabled = true
	material.emission = Color(0.04, 0.65, 0.16)
	material.emission_energy_multiplier = 0.8
	var segment_count := 40
	var arc_length := (TAU * radius / float(segment_count)) * 1.12
	for index in range(segment_count):
		var angle := TAU * float(index) / float(segment_count)
		var marker := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.025, arc_length)
		marker.mesh = mesh
		marker.position = Vector3(cos(angle) * radius, 0.06, sin(angle) * radius)
		marker.rotation.y = -angle
		marker.material_override = material
		radar.add_child(marker)

func _has_value(list_key: String, value: String) -> bool:
	var values = progress.get(list_key, [])
	return values is Array and values.has(value)

func _add_value(list_key: String, value: String) -> void:
	var values = progress.get(list_key, [])
	if not values is Array:
		values = []
	if not values.has(value):
		values.append(value)
	progress[list_key] = values

func _on_interactable_used(target: Area3D, _player: Node) -> void:
	if target == null or not is_instance_valid(target):
		return
	var object := target as Interactable
	if object == null:
		return
	match object.kind:
		"pickup":
			_collect_item(object)
		"document":
			_collect_document(object)
		"clue":
			show_toast(str(object.data.get("text", "The clue is difficult to read.")))
		"fragment":
			_collect_fragment(object)
		"switch":
			_activate_switch(object)
		"valve":
			_turn_valve(object)
		"keypad":
			if not _has_puzzle(str(object.data.get("puzzle_id", object.stable_id))):
				_open_keypad(object)
			else:
				show_toast("The terminal is already solved.")
		"sequence":
			if not _has_puzzle(str(object.data.get("puzzle_id", object.stable_id))):
				_open_sequence(object)
			else:
				show_toast("The mechanism is already aligned.")
		"machine":
			_open_final_machine(object)
		"exit":
			_attempt_exit()

func _collect_item(object: Interactable) -> void:
	var item_id := str(object.data.get("item", object.stable_id))
	_add_value("items", item_id)
	object.mark_collected()
	object.queue_free()
	show_toast("Collected: %s" % object.display_name)
	SaveManager.save_progress(progress)
	_update_hud()

func _collect_document(object: Interactable) -> void:
	_add_value("secret_documents", object.stable_id)
	show_toast(str(object.data.get("text", "The document reveals another piece of the experiment.")))
	object.mark_collected()
	object.queue_free()
	SaveManager.save_progress(progress)
	_update_hud()

func _collect_fragment(object: Interactable) -> void:
	if current_level == "level_1_ward" and not _level_1_ready():
		show_toast("The memory is trapped. Restore power and solve the records first.")
		return
	if current_level == "level_2_underground" and not _level_2_ready():
		show_toast("The fragment is behind the elevator lock. Restore the underground systems first.")
		return
	if current_level == "level_3_laboratory" and not _level_3_ready():
		show_toast("The crystal is unstable. Complete the three laboratory investigations first.")
		return
	_add_value("memory_fragments", object.stable_id)
	object.mark_collected()
	object.queue_free()
	show_toast("Memory recovered: %s" % object.display_name)
	SaveManager.save_progress(progress)
	_update_hud()

func _activate_switch(object: Interactable) -> void:
	if _has_puzzle("ward_power_restore"):
		show_toast("The ward power is already restored.")
		return
	var number := int(object.data.get("number", 0))
	var sequence: Array = level_state.get("switch_sequence", [])
	sequence.append(number)
	level_state["switch_sequence"] = sequence
	show_toast("Switch %d activated (%d/3)" % [number, sequence.size()])
	if sequence.size() >= 3:
		if sequence == [2, 1, 3]:
			_complete_puzzle("ward_power_restore")
			_spawn_watcher_event()
		else:
			level_state["switch_sequence"] = []
			show_toast("The lights click off. The sequence resets.")
	_update_hud()

func _turn_valve(object: Interactable) -> void:
	if _has_puzzle("underground_water_valves"):
		show_toast("The water route is already clear.")
		return
	var valve_values: Dictionary = level_state.get("valves", {})
	var key := str(object.data.get("valve", object.stable_id))
	var next_value := int(valve_values.get(key, 0)) + 1
	if next_value > 3:
		next_value = 1
	valve_values[key] = next_value
	level_state["valves"] = valve_values
	show_toast("Valve %s set to %d" % [key.to_upper(), next_value])
	if int(valve_values.get("a", 0)) == 2 and int(valve_values.get("b", 0)) == 3 and int(valve_values.get("c", 0)) == 1:
		_complete_puzzle("underground_water_valves")
		show_toast("Water redirects. A blocked tunnel opens.")
	_update_hud()

func _has_puzzle(puzzle_id: String) -> bool:
	return _has_value("completed_puzzles", puzzle_id)

func _complete_puzzle(puzzle_id: String) -> void:
	if _has_puzzle(puzzle_id):
		return
	_add_value("completed_puzzles", puzzle_id)
	SaveManager.save_progress(progress)
	if puzzle_id == "underground_generator" and crawler != null and is_instance_valid(crawler):
		crawler.report_sound(Vector3(-8, 0.05, 1), 1.4)
	show_toast("Objective complete: %s" % puzzle_id.replace("_", " "))
	_update_hud()

func _level_1_ready() -> bool:
	return _has_puzzle("ward_medical_records") and _has_puzzle("ward_power_restore") and _has_value("items", "ward_storage_key")

func _level_2_ready() -> bool:
	return _has_puzzle("underground_generator") and _has_puzzle("underground_water_valves") and _has_puzzle("underground_control_panel") and _has_value("items", "fuse_a") and _has_value("items", "fuse_b")

func _level_3_ready() -> bool:
	return _has_puzzle("lab_memory_sequence") and _has_puzzle("lab_camera_alignment") and _has_puzzle("lab_specimen_identification")

func _attempt_exit() -> void:
	if transitioning:
		return
	match current_level:
		"level_1_ward":
			if not _level_1_ready() or not _has_value("memory_fragments", "memory_1"):
				show_toast("The exit needs the storage key, records, power, and the first memory.")
				return
			_complete_level("level_2_underground")
		"level_2_underground":
			if not _level_2_ready() or not _has_value("memory_fragments", "memory_2"):
				show_toast("The elevator needs the restored systems, both fuses, and the second memory.")
				return
			_complete_level("level_3_laboratory")
		"level_3_laboratory":
			show_toast("The laboratory route ends at the central machine.")

func _complete_level(next_level: String) -> void:
	transitioning = true
	player.set_movement_enabled(false)
	SaveManager.save_progress(progress)
	show_toast("Checkpoint saved. Loading %s..." % next_level.replace("_", " "))
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		transitioning = false
		_start_level(next_level)
	)

func player_caught() -> void:
	if transitioning or current_level != "level_2_underground":
		return
	transitioning = true
	show_toast("The Crawler found you. You return to the last safe checkpoint.")
	player.set_movement_enabled(false)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		transitioning = false
		_start_level(current_level)
	)

func _spawn_watcher_event() -> void:
	var watcher := Node3D.new()
	watcher.name = "WatcherEvent"
	watcher.position = Vector3(0, 0, -8.8)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.58
	mesh.height = 1.8
	mesh_instance.mesh = mesh
	mesh_instance.position = Vector3(0, 1.55, 0)
	mesh_instance.scale = Vector3(0.56, 1.5, 0.32)
	mesh_instance.material_override = _make_material(Color(0.01, 0.012, 0.02), Color(0.42, 0.02, 0.08))
	watcher.add_child(mesh_instance)
	var watcher_material := _make_material(Color(0.018, 0.02, 0.025), Color(0.15, 0.005, 0.02))
	_add_entity_limb(watcher, Vector3(-0.28, 1.45, 0), Vector3(-0.62, 0.18, 0.02), 0.1, watcher_material)
	_add_entity_limb(watcher, Vector3(0.28, 1.45, 0), Vector3(0.62, 0.18, 0.02), 0.1, watcher_material)
	_add_entity_limb(watcher, Vector3(-0.18, 0.8, 0), Vector3(-0.3, 0.06, 0), 0.12, watcher_material)
	_add_entity_limb(watcher, Vector3(0.18, 0.8, 0), Vector3(0.3, 0.06, 0), 0.12, watcher_material)
	var eye := MeshInstance3D.new()
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.25
	eye_mesh.height = 0.5
	eye.mesh = eye_mesh
	eye.position = Vector3(0, 1.55, -0.3)
	eye.scale = Vector3(1.0, 1.0, 0.35)
	eye.material_override = _make_material(Color(0.9, 0.08, 0.04), Color(1.0, 0.01, 0.0))
	watcher.add_child(eye)
	var label := Label3D.new()
	label.text = "THE WATCHER"
	label.font_size = 22
	label.modulate = Color(0.76, 0.12, 0.2, 0.7)
	label.position.y = 2.1
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	watcher.add_child(label)
	watcher.visible = false
	world_root.add_child(watcher)
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(watcher):
			watcher.visible = true
	)
	get_tree().create_timer(2.8).timeout.connect(func() -> void:
		if is_instance_valid(watcher):
			watcher.visible = false
	)

func _spawn_experiment_entity(spawn_position: Vector3) -> void:
	var experiment := Node3D.new()
	experiment.name = "ExperimentEntity"
	experiment.position = spawn_position
	var core_material := _make_material(Color(0.08, 0.12, 0.15), Color(0.12, 0.6, 0.8))
	var flesh_material := _make_material(Color(0.12, 0.035, 0.08), Color(0.55, 0.02, 0.28))
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.42
	core_mesh.height = 0.84
	core.mesh = core_mesh
	core.position.y = 1.8
	core.scale = Vector3(0.7, 1.5, 0.55)
	core.material_override = core_material
	experiment.add_child(core)
	_add_entity_limb(experiment, Vector3(-0.28, 2.2, 0), Vector3(-0.85, 0.6, 0.15), 0.07, flesh_material)
	_add_entity_limb(experiment, Vector3(0.28, 2.2, 0), Vector3(0.85, 0.6, 0.15), 0.07, flesh_material)
	_add_entity_limb(experiment, Vector3(-0.2, 1.1, 0), Vector3(-0.55, 0.08, 0.1), 0.09, flesh_material)
	_add_entity_limb(experiment, Vector3(0.2, 1.1, 0), Vector3(0.55, 0.08, 0.1), 0.09, flesh_material)
	var experiment_eye := OmniLight3D.new()
	experiment_eye.light_color = Color(0.7, 0.08, 0.55)
	experiment_eye.light_energy = 3.0
	experiment_eye.omni_range = 4.0
	experiment_eye.position.y = 1.8
	experiment.add_child(experiment_eye)
	world_root.add_child(experiment)

func _add_entity_limb(parent: Node3D, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var limb := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.2
	mesh.height = start.distance_to(finish)
	limb.mesh = mesh
	limb.position = (start + finish) * 0.5
	parent.add_child(limb)
	limb.look_at(finish, Vector3.UP)
	limb.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	limb.material_override = material

func _open_keypad(target) -> void:
	active_puzzle_target = target
	active_puzzle_type = "keypad"
	entered_code = ""
	puzzle_title.text = str(target.display_name).to_upper()
	puzzle_info.text = str(target.data.get("hint", "Find the four-digit clue in the room."))
	puzzle_display.text = "_ _ _ _"
	_clear_puzzle_buttons()
	var digits := [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]
	for index in range(digits.size()):
		var button := _new_button(puzzle_buttons, str(digits[index]), Vector2((index % 5) * 96, (index / 5) * 62), Vector2(78, 48))
		button.pressed.connect(_on_keypad_digit.bind(str(digits[index])))
	puzzle_layer.visible = true
	if player != null:
		player.set_movement_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_keypad_digit(digit: String) -> void:
	if active_puzzle_target == null or not is_instance_valid(active_puzzle_target):
		return
	entered_code += digit
	puzzle_display.text = entered_code
	var correct_code := str(active_puzzle_target.data.get("code", ""))
	if entered_code.length() >= correct_code.length():
		if entered_code == correct_code:
			puzzle_display.text = "ACCESS GRANTED"
			_complete_puzzle(str(active_puzzle_target.data.get("puzzle_id", active_puzzle_target.stable_id)))
			get_tree().create_timer(0.35).timeout.connect(_close_puzzle)
		else:
			puzzle_display.text = "TRY AGAIN"
			entered_code = ""

func _open_sequence(target) -> void:
	active_puzzle_target = target
	active_puzzle_type = "sequence"
	active_sequence = []
	puzzle_title.text = str(target.display_name).to_upper()
	puzzle_info.text = str(target.data.get("hint", "Follow the clue and operate the sequence."))
	puzzle_display.text = "SEQUENCE  —  0 / %d" % Array(target.data.get("sequence", [])).size()
	_clear_puzzle_buttons()
	var is_generator := str(target.data.get("puzzle_id", target.stable_id)) == "underground_generator"
	var color_names: Array[String] = ["AMBER", "RED", "BLUE", "EMERALD"]
	var color_values: Array[Color] = [Color("c78c21"), Color("ad3542"), Color("3273a7"), Color("238257")]
	var button_order: Array[int] = [1, 2, 3, 4]
	if is_generator:
		button_order.shuffle()
	for position_index in range(4):
		var button_id: int = button_order[position_index]
		var button_text := "NODE %d" % button_id
		if is_generator:
			button_text = color_names[button_id - 1]
		var button_position := Vector2((position_index % 2) * 205, (position_index / 2) * 70)
		var button := _new_button(puzzle_buttons, button_text, button_position, Vector2(185, 52))
		if is_generator:
			_style_generator_color_button(button, color_values[button_id - 1])
		button.pressed.connect(_on_sequence_button.bind(button_id))
	puzzle_layer.visible = true
	if player != null:
		player.set_movement_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _style_generator_color_button(button: Button, color: Color) -> void:
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = color
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = color.lightened(0.14)
	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = color.darkened(0.14)
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_color_override("font_color", Color("f6f2e8"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

func _on_sequence_button(number: int) -> void:
	if active_puzzle_target == null or not is_instance_valid(active_puzzle_target):
		return
	var expected: Array = Array(active_puzzle_target.data.get("sequence", []))
	if active_sequence.size() >= expected.size():
		return
	if int(expected[active_sequence.size()]) != number:
		active_sequence = []
		puzzle_display.text = "RESET — follow the clue"
		return
	active_sequence.append(number)
	puzzle_display.text = "SEQUENCE  —  %d / %d" % [active_sequence.size(), expected.size()]
	if active_sequence.size() == expected.size():
		_complete_puzzle(str(active_puzzle_target.data.get("puzzle_id", active_puzzle_target.stable_id)))
		puzzle_display.text = "ALIGNED"
		get_tree().create_timer(0.35).timeout.connect(_close_puzzle)

func _clear_puzzle_buttons() -> void:
	for child in puzzle_buttons.get_children():
		child.free()

func _close_puzzle() -> void:
	puzzle_layer.visible = false
	active_puzzle_target = null
	active_puzzle_type = ""
	if player != null and not paused and ending_layer.visible == false:
		player.set_movement_enabled(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _open_final_machine(_target: Area3D) -> void:
	if not _level_3_ready() or not _has_value("memory_fragments", "memory_1") or not _has_value("memory_fragments", "memory_2") or not _has_value("memory_fragments", "memory_3"):
		show_toast("The machine rejects incomplete memories. Three fragments and three investigations are required.")
		return
	ending_layer.visible = true
	ending_heading.text = "THE LAST LIGHT"
	ending_story.text = "The three fragments slot into place. The institute remembers you now.\nWhat will you do with the truth?"
	ending_escape_button.visible = true
	ending_loop_button.visible = true
	ending_secret_button.visible = _document_count() >= 5
	ending_menu_button.visible = false
	if player != null:
		player.set_movement_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _document_count() -> int:
	var documents = progress.get("secret_documents", [])
	return documents.size() if documents is Array else 0

func _finish_ending(choice: String) -> void:
	var ending_id := "ending_loop"
	if choice == "restore":
		ending_id = "ending_escape"
	elif choice == "secret" and _document_count() >= 5:
		ending_id = "ending_lost_memory"
	_add_value("unlocked_endings", ending_id)
	progress["final_choice"] = choice
	progress["current_level"] = "ending"
	SaveManager.save_progress(progress)
	ending_heading.text = "THE LAST LIGHT  —  %s" % ending_id.replace("ending_", "").replace("_", " ").to_upper()
	match ending_id:
		"ending_escape":
			ending_story.text = "You restore the memory instead of the machine.\nThe doors open. Outside, dawn has a color you recognize."
		"ending_lost_memory":
			ending_story.text = "The hidden records reveal the complete experiment.\nYou choose an ending the institute never designed for you."
		_:
			ending_story.text = "You step through the exit and the corridor becomes the entrance again.\nSome memories refuse to leave with you."
	ending_escape_button.visible = false
	ending_loop_button.visible = false
	ending_secret_button.visible = false
	ending_menu_button.visible = true

func _return_to_menu() -> void:
	if world_root != null and is_instance_valid(world_root):
		world_root.free()
	world_root = null
	player = null
	current_level = "menu"
	_show_menu()

func toggle_pause() -> void:
	if current_level == "menu" or ending_layer.visible or puzzle_layer.visible or inventory_panel.visible:
		return
	paused = not paused
	pause_root.visible = paused
	if player != null:
		player.set_movement_enabled(not paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED

func _on_resume() -> void:
	if paused:
		toggle_pause()

func _on_pause_save() -> void:
	SaveManager.save_progress(progress)
	show_toast("Checkpoint saved.")

func _on_pause_to_menu() -> void:
	SaveManager.save_progress(progress)
	paused = false
	_return_to_menu()

func toggle_inventory() -> void:
	if current_level == "menu" or ending_layer.visible or puzzle_layer.visible or paused:
		return
	inventory_panel.visible = not inventory_panel.visible
	if player != null:
		player.set_movement_enabled(not inventory_panel.visible)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inventory_panel.visible else Input.MOUSE_MODE_CAPTURED

func set_interaction_prompt(text_value: String) -> void:
	if prompt_label != null:
		prompt_label.text = text_value

func show_toast(text_value: String) -> void:
	if toast_label == null:
		return
	toast_serial += 1
	var serial := toast_serial
	toast_label.text = text_value
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if serial == toast_serial and is_instance_valid(toast_label):
			toast_label.text = ""
	)

func _update_hud() -> void:
	if objective_label == null:
		return
	level_label.text = _level_title()
	objective_label.text = "OBJECTIVE  ·  " + _current_objective()
	memory_label.text = "MEMORIES  %d / 3    DOCUMENTS  %d / 5" % [_memory_count(), _document_count()]
	inventory_text.text = _inventory_text()
	if player != null:
		flashlight_label.text = "FLASHLIGHT  %s" % ("ON" if player.flashlight_on else "OFF")

func _level_title() -> String:
	match current_level:
		"level_1_ward": return "LEVEL 1  ·  THE ABANDONED WARD"
		"level_2_underground": return "LEVEL 2  ·  THE FORGOTTEN UNDERGROUND"
		"level_3_laboratory": return "LEVEL 3  ·  THE MEMORY LABORATORY"
	return "THE LAST LIGHT"

func _current_objective() -> String:
	match current_level:
		"level_1_ward":
			if not _has_value("items", "ward_storage_key"): return "Search Storage for the missing key."
			if not _has_puzzle("ward_medical_records"): return "Read the records and solve the medical terminal."
			if not _has_puzzle("ward_power_restore"): return "Restore the ward power: switch sequence 2 — 1 — 3."
			if not _has_value("memory_fragments", "memory_1"): return "Collect the first Memory Fragment."
			return "Use the ward exit."
		"level_2_underground":
			if not _has_puzzle("underground_generator"): return "Connect the generator circuits in the order from the wall diagram."
			if not _has_puzzle("underground_water_valves"): return "Redirect the water: valve A 2, B 3, C 1."
			if not _has_value("items", "fuse_a") or not _has_value("items", "fuse_b"): return "Find both missing fuses in the tunnels."
			if not _has_puzzle("underground_control_panel"): return "Use the control-room code to unlock the elevator."
			if not _has_value("memory_fragments", "memory_2"): return "Collect the second Memory Fragment."
			return "Activate the laboratory elevator."
		"level_3_laboratory":
			if not _has_puzzle("lab_memory_sequence"): return "Reconstruct the memory recordings."
			if not _has_puzzle("lab_camera_alignment"): return "Align the observation cameras."
			if not _has_puzzle("lab_specimen_identification"): return "Identify the specimen from the archive clues."
			if not _has_value("memory_fragments", "memory_3"): return "Collect the final Memory Fragment."
			return "Activate the central memory machine."
	return "Explore Blackwood Institute."

func _memory_count() -> int:
	var memories = progress.get("memory_fragments", [])
	return memories.size() if memories is Array else 0

func _inventory_text() -> String:
	var items = progress.get("items", [])
	var memories = progress.get("memory_fragments", [])
	var lines: Array[String] = ["ITEMS"]
	if items is Array and not items.is_empty():
		for item in items:
			lines.append("• " + str(item).replace("_", " "))
	else:
		lines.append("• Empty")
	lines.append("")
	lines.append("MEMORY FRAGMENTS")
	if memories is Array and not memories.is_empty():
		for memory in memories:
			lines.append("• " + str(memory).replace("memory_", "fragment "))
	else:
		lines.append("• None recovered")
	lines.append("")
	lines.append("SECRET DOCUMENTS  %d / 5" % _document_count())
	return "\n".join(lines)
