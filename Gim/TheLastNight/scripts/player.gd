extends CharacterBody3D

## First-person PC controller from the GDD: WASD, mouse look, run, crouch,
## flashlight, and a forward interaction ray.

var game: Node
var head: Node3D
var camera: Camera3D
var interaction_ray: RayCast3D
var flashlight: SpotLight3D
var view_model: Node3D
var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var walk_cycle := 0.0
var can_move := false
var flashlight_on := true
var is_crouching := false
var mouse_sensitivity := 0.0022
var keyboard_look_speed := 1.8
var camera_pitch_min := -1.45
var camera_pitch_max := 1.45
var walk_speed := 3.6
var run_speed := 5.4
var gravity := 18.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	_build_body()
	set_physics_process(true)
	set_process_input(true)

func _build_body() -> void:
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.35
	capsule_shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.shape = capsule_shape
	collision.position.y = 0.9
	add_child(collision)

	head = Node3D.new()
	head.name = "Head"
	head.position.y = 1.52
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 72.0
	head.add_child(camera)

	interaction_ray = RayCast3D.new()
	interaction_ray.name = "InteractionRay"
	interaction_ray.target_position = Vector3(0, 0, -3.2)
	interaction_ray.collision_mask = 3
	interaction_ray.collide_with_areas = true
	interaction_ray.collide_with_bodies = true
	camera.add_child(interaction_ray)

	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(0.82, 0.9, 1.0)
	flashlight.light_energy = 4.2
	flashlight.spot_range = 18.0
	flashlight.spot_angle = 28.0
	flashlight.shadow_enabled = true
	camera.add_child(flashlight)
	_build_first_person_character()

func _build_first_person_character() -> void:
	# A rendered first-person character model: sleeves, forearms, and hands
	# remain visible while the camera moves, giving the player a real body cue.
	view_model = Node3D.new()
	view_model.name = "FirstPersonCharacter"
	camera.add_child(view_model)
	var sleeve_material := StandardMaterial3D.new()
	sleeve_material.albedo_color = Color(0.035, 0.045, 0.06)
	sleeve_material.roughness = 0.92
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.36, 0.24, 0.2)
	skin_material.roughness = 0.78
	left_hand = _create_view_limb("LeftArm", Vector3(-0.3, -0.33, -0.58), Vector3(0.16, 0.62, 0.16), sleeve_material)
	right_hand = _create_view_limb("RightArm", Vector3(0.3, -0.33, -0.58), Vector3(0.16, 0.62, 0.16), sleeve_material)
	view_model.add_child(left_hand)
	view_model.add_child(right_hand)
	var left_fist := _create_view_sphere("LeftHand", Vector3(-0.3, -0.68, -0.58), Vector3(0.13, 0.14, 0.13), skin_material)
	var right_fist := _create_view_sphere("RightHand", Vector3(0.3, -0.68, -0.58), Vector3(0.13, 0.14, 0.13), skin_material)
	view_model.add_child(left_fist)
	view_model.add_child(right_fist)

func _create_view_limb(node_name: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var limb := MeshInstance3D.new()
	limb.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	limb.mesh = mesh
	limb.position = position
	limb.rotation.z = 0.12 if position.x < 0.0 else -0.12
	limb.material_override = material
	return limb

func _create_view_sphere(node_name: String, position: Vector3, scale: Vector3, material: Material) -> MeshInstance3D:
	var hand := MeshInstance3D.new()
	hand.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	hand.mesh = mesh
	hand.position = position
	hand.scale = scale
	hand.material_override = material
	return hand

func setup(game_ref: Node) -> void:
	game = game_ref
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_movement_enabled(enabled: bool) -> void:
	can_move = enabled
	if not enabled:
		velocity = Vector3.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Handle mouse-look directly from input, independently of physics/movement.
		# This keeps the camera responsive while WASD, run, or crouch is active.
		_apply_camera_look(event.relative * mouse_sensitivity)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E and can_move:
			request_interaction()
		elif event.physical_keycode == KEY_F and can_move:
			toggle_flashlight()
		elif event.physical_keycode == KEY_ESCAPE and game != null:
			game.toggle_pause()
		elif event.physical_keycode == KEY_TAB and game != null:
			game.toggle_inventory()
		elif event.physical_keycode == KEY_Q:
			toggle_cursor_mode()

func toggle_cursor_mode() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not can_move:
		return
	var crouch_now := Input.is_action_pressed("crouch")
	if crouch_now != is_crouching:
		is_crouching = crouch_now
	var target_head_height := 1.08 if is_crouching else 1.52
	head.position.y = lerp(head.position.y, target_head_height, delta * 12.0)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2

	var horizontal := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		horizontal.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		horizontal.x += 1.0
	if Input.is_key_pressed(KEY_W):
		horizontal.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		horizontal.y += 1.0
	if horizontal.length() > 1.0:
		horizontal = horizontal.normalized()
	var speed := walk_speed
	if Input.is_action_pressed("run") and not is_crouching:
		speed = run_speed
	if is_crouching:
		speed *= 0.52
	# Arrow keys provide a keyboard fallback when mouse capture is unavailable.
	var keyboard_look := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT):
		keyboard_look.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		keyboard_look.x += 1.0
	if Input.is_key_pressed(KEY_UP):
		keyboard_look.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		keyboard_look.y += 1.0
	if keyboard_look.length() > 0.0:
		_apply_camera_look(keyboard_look.normalized() * keyboard_look_speed * delta)
	var direction := (transform.basis * Vector3(horizontal.x, 0, horizontal.y)).normalized()
	if direction.length() > 0.0:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	move_and_slide()
	_animate_first_person_character(delta, direction.length(), speed)

	_update_prompt()

func _animate_first_person_character(delta: float, movement_amount: float, speed: float) -> void:
	if view_model == null:
		return
	if movement_amount > 0.0:
		walk_cycle += delta * (7.0 if speed <= walk_speed else 10.0)
	else:
		walk_cycle = lerp(walk_cycle, 0.0, delta * 5.0)
	var sway: float = sin(walk_cycle) * 0.018 * clamp(movement_amount, 0.0, 1.0)
	var bob: float = abs(cos(walk_cycle)) * 0.025 * clamp(movement_amount, 0.0, 1.0)
	view_model.position = Vector3(sway, bob, 0)

func _apply_camera_look(look_delta: Vector2) -> void:
	rotate_y(-look_delta.x)
	head.rotate_x(-look_delta.y)
	head.rotation.x = clamp(head.rotation.x, camera_pitch_min, camera_pitch_max)

func _update_prompt() -> void:
	if game == null or interaction_ray == null:
		return
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target := interaction_ray.get_collider()
		if target != null and target.has_method("get_prompt"):
			game.set_interaction_prompt(target.get_prompt())
			return
	game.set_interaction_prompt("")

func request_interaction() -> void:
	if interaction_ray == null:
		return
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target := interaction_ray.get_collider()
		if target != null and target.has_method("interact"):
			target.interact(self)

func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	if game != null:
		game.show_toast("Flashlight %s" % ("ON" if flashlight_on else "OFF"))
