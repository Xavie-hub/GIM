extends CharacterBody3D

## Sound-aware Crawler state machine. NavigationAgent3D is included in the
## scene graph for the production path; this asset-free prototype uses authored
## direct movement so it remains playable without a baked navigation mesh.

signal state_changed(state_name: String)

enum State { IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, RETURN }
var state: State = State.PATROL
var world: Node
var player: Node3D
var patrol_points: Array[Vector3] = []
var safe_points: Array[Vector3] = []
var safe_zone_radius := 3.5
var patrol_index := 0
var target_position := Vector3.ZERO
var last_known_player_position := Vector3.ZERO
var hearing_range := 10.0
var detection_range := 7.0
var move_speed := 1.55
var search_timer := 0.0
var catch_cooldown := 0.0
var roam_rng := RandomNumberGenerator.new()
var steering_strength := 7.0
var animation_time := 0.0
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var collision_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.8, 2.15, 0.8)
	collision_shape.shape = box_shape
	collision_shape.position.y = 1.08
	add_child(collision_shape)
	_build_crawler_visual()
	var eye := OmniLight3D.new()
	eye.light_color = Color(0.8, 0.05, 0.02)
	eye.light_energy = 1.6
	eye.omni_range = 3.0
	eye.position = Vector3(0, 1.15, -0.35)
	add_child(eye)
	var nav_agent := NavigationAgent3D.new()
	nav_agent.name = "NavigationAgent3D"
	add_child(nav_agent)
	roam_rng.randomize()
	set_process(true)

func _process(delta: float) -> void:
	animation_time += delta
	var movement_speed := Vector2(velocity.x, velocity.z).length()
	var stride: float = sin(animation_time * 5.0) * clamp(movement_speed / move_speed, 0.0, 1.0)
	if left_arm != null:
		left_arm.rotation.z = 0.12 + stride * 0.28
		right_arm.rotation.z = -0.12 - stride * 0.28
		left_leg.rotation.z = stride * 0.18
		right_leg.rotation.z = -stride * 0.18

func setup(world_ref: Node, player_ref: Node3D, points: Array[Vector3], protected_points: Array[Vector3] = []) -> void:
	world = world_ref
	player = player_ref
	patrol_points = points
	safe_points = protected_points
	if patrol_points.size() > 0:
		target_position = patrol_points[roam_rng.randi_range(0, patrol_points.size() - 1)]

func _physics_process(delta: float) -> void:
	if player == null:
		return
	if catch_cooldown > 0.0:
		catch_cooldown -= delta
	# Checkpoints are sanctuary areas. The Crawler cannot detect, chase, or
	# catch the player there, and it is forced to leave if it reaches the edge.
	if _is_safe_position(player.global_position):
		if state != State.RETURN:
			change_state(State.RETURN)
		_move_toward(_nearest_patrol_point(), move_speed * 1.35, delta)
		move_and_slide()
		return
	if _is_safe_position(global_position):
		_move_toward(_nearest_patrol_point(), move_speed * 1.6, delta)
		move_and_slide()
		return
	var distance := global_position.distance_to(player.global_position)
	var can_detect := distance <= detection_range and not bool(player.get("is_crouching"))
	if can_detect and state != State.CHASE:
		last_known_player_position = player.global_position
		change_state(State.CHASE)
	if state == State.CHASE and distance > detection_range * 1.45:
		last_known_player_position = player.global_position
		change_state(State.SEARCH)

	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, delta * 4.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 4.0)
			if patrol_points.size() > 0:
				change_state(State.PATROL)
		State.PATROL:
			_move_toward(target_position, move_speed, delta)
			if global_position.distance_to(target_position) < 0.8 and patrol_points.size() > 0:
				target_position = _choose_roam_target()
		State.INVESTIGATE:
			_move_toward(target_position, move_speed * 1.25, delta)
			if global_position.distance_to(target_position) < 0.8:
				search_timer = 2.5
				change_state(State.SEARCH)
		State.CHASE:
			target_position = player.global_position
			_move_toward(target_position, move_speed * 1.75, delta)
			if distance < 1.25 and catch_cooldown <= 0.0:
				catch_cooldown = 3.0
				if world != null and world.has_method("player_caught"):
					world.player_caught()
		State.SEARCH:
			search_timer -= delta
			_move_toward(last_known_player_position, move_speed, delta)
			if search_timer <= 0.0:
				change_state(State.RETURN)
		State.RETURN:
			if patrol_points.size() > 0:
				_move_toward(patrol_points[patrol_index], move_speed, delta)
				if global_position.distance_to(patrol_points[patrol_index]) < 0.8:
					target_position = _choose_roam_target()
					change_state(State.PATROL)
	move_and_slide()

func _move_toward(destination: Vector3, speed: float, delta: float) -> void:
	var direction := destination - global_position
	direction.y = 0.0
	if direction.length() > 0.05:
		direction = direction.normalized()
		var desired_velocity := direction * speed
		velocity.x = move_toward(velocity.x, desired_velocity.x, steering_strength * delta)
		velocity.z = move_toward(velocity.z, desired_velocity.z, steering_strength * delta)
		var target_angle := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, clamp(delta * steering_strength, 0.0, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * steering_strength)
		velocity.z = move_toward(velocity.z, 0.0, delta * steering_strength)

func _choose_roam_target() -> Vector3:
	if patrol_points.is_empty():
		return global_position
	if patrol_points.size() == 1:
		return patrol_points[0]
	var next_index := roam_rng.randi_range(0, patrol_points.size() - 1)
	if next_index == patrol_index:
		next_index = (next_index + 1) % patrol_points.size()
	patrol_index = next_index
	return patrol_points[patrol_index]

func _is_safe_position(position: Vector3) -> bool:
	for safe_point in safe_points:
		var flat_distance := Vector2(position.x, position.z).distance_to(Vector2(safe_point.x, safe_point.z))
		if flat_distance <= safe_zone_radius:
			return true
	return false

func _nearest_patrol_point() -> Vector3:
	if patrol_points.is_empty():
		return global_position
	var nearest := patrol_points[0]
	var nearest_distance := global_position.distance_squared_to(nearest)
	for point in patrol_points:
		var point_distance := global_position.distance_squared_to(point)
		if point_distance < nearest_distance:
			nearest = point
			nearest_distance = point_distance
	return nearest

func report_sound(sound_position: Vector3, intensity: float) -> void:
	if state == State.CHASE:
		return
	if global_position.distance_to(sound_position) <= hearing_range * clamp(intensity, 0.2, 2.0):
		target_position = sound_position
		change_state(State.INVESTIGATE)

func change_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(State.keys()[state])

func _make_material(color: Color, emission: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = 1.4
	return material

func _build_crawler_visual() -> void:
	# Procedural gaunt humanoid inspired by the supplied Shadow Walker and
	# Screaming Wraith references. It uses native Godot meshes so no external
	# model dependency is required.
	var skin := _make_material(Color(0.055, 0.065, 0.075), Color(0.22, 0.012, 0.008))
	var wound := _make_material(Color(0.16, 0.025, 0.02), Color(0.55, 0.025, 0.01))
	var cloth := _make_material(Color(0.018, 0.022, 0.028), Color(0.08, 0.005, 0.008))
	# Tall skeletal humanoid silhouette with elongated arms and hanging
	# tentacles, matching the supplied body-cam reference.
	_add_visual_capsule("Torso", Vector3(0, 1.2, 0), Vector3(0.36, 0.95, 0.22), skin)
	_add_visual_capsule("Pelvis", Vector3(0, 0.58, 0), Vector3(0.32, 0.34, 0.24), skin)
	_add_visual_capsule("Skull", Vector3(0, 2.18, -0.02), Vector3(0.28, 0.38, 0.25), skin)
	_add_visual_sphere("Jaw", Vector3(0, 2.0, -0.2), Vector3(0.23, 0.16, 0.2), wound)
	# Raised rib cage and sternum.
	_add_visual_box("Sternum", Vector3(0, 1.2, -0.28), Vector3(0.055, 0.72, 0.045), wound)
	for rib_index in range(4):
		var rib_y := 0.92 + float(rib_index) * 0.17
		_add_visual_limb("RibL%d" % rib_index, Vector3(-0.03, rib_y, -0.25), Vector3(-0.3, rib_y - 0.04, -0.2), 0.035, wound)
		_add_visual_limb("RibR%d" % rib_index, Vector3(0.03, rib_y, -0.25), Vector3(0.3, rib_y - 0.04, -0.2), 0.035, wound)
	left_arm = _add_visual_limb("LeftArm", Vector3(-0.3, 1.75, 0), Vector3(-0.72, 0.7, -0.03), 0.11, skin)
	right_arm = _add_visual_limb("RightArm", Vector3(0.3, 1.75, 0), Vector3(0.72, 0.7, -0.03), 0.11, skin)
	left_leg = _add_visual_limb("LeftLeg", Vector3(-0.18, 0.52, 0), Vector3(-0.25, 0.06, -0.04), 0.13, skin)
	right_leg = _add_visual_limb("RightLeg", Vector3(0.18, 0.52, 0), Vector3(0.25, 0.06, -0.04), 0.13, skin)
	_add_visual_limb("LeftClaw", Vector3(-0.72, 0.7, -0.03), Vector3(-0.86, 0.08, -0.28), 0.045, wound)
	_add_visual_limb("RightClaw", Vector3(0.72, 0.7, -0.03), Vector3(0.86, 0.08, -0.28), 0.045, wound)
	# Long organic tendrils define the silhouette and trail near the floor.
	# Curved segmented tendrils replace the straight placeholder limbs and
	# create the distinctive many-legged silhouette from the reference.
	_add_curved_tentacle([Vector3(-0.42, 1.55, 0.18), Vector3(-0.7, 1.18, 0.3), Vector3(-0.88, 0.65, 0.42), Vector3(-1.0, 0.08, 0.25)], 0.04, cloth)
	_add_curved_tentacle([Vector3(0.42, 1.55, 0.18), Vector3(0.7, 1.18, 0.3), Vector3(0.88, 0.65, 0.42), Vector3(1.0, 0.08, 0.25)], 0.04, cloth)
	_add_curved_tentacle([Vector3(-0.28, 1.1, 0.2), Vector3(-0.5, 0.75, 0.55), Vector3(-0.58, 0.3, 0.78), Vector3(-0.66, 0.04, 0.68)], 0.032, cloth)
	_add_curved_tentacle([Vector3(0.28, 1.1, 0.2), Vector3(0.5, 0.75, 0.55), Vector3(0.58, 0.3, 0.78), Vector3(0.66, 0.04, 0.68)], 0.032, cloth)
	_add_visual_sphere("LeftEye", Vector3(-0.1, 2.22, -0.25), Vector3(0.045, 0.045, 0.03), wound)
	_add_visual_sphere("RightEye", Vector3(0.1, 2.22, -0.25), Vector3(0.045, 0.045, 0.03), wound)
	var socket := _make_material(Color(0.002, 0.002, 0.003), Color(0, 0, 0))
	_add_visual_sphere("LeftSocket", Vector3(-0.1, 2.22, -0.235), Vector3(0.08, 0.08, 0.018), socket)
	_add_visual_sphere("RightSocket", Vector3(0.1, 2.22, -0.235), Vector3(0.08, 0.08, 0.018), socket)

func _add_visual_cloak(node_name: String, local_position: Vector3, scale: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.24
	mesh.bottom_radius = 0.7
	mesh.height = 1.45
	visual.mesh = mesh
	visual.position = local_position
	visual.scale = scale
	visual.material_override = material
	add_child(visual)

func _add_visual_box(node_name: String, local_position: Vector3, size: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = local_position
	visual.material_override = material
	add_child(visual)

func _add_visual_sphere(node_name: String, local_position: Vector3, scale: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	visual.mesh = mesh
	visual.position = local_position
	visual.scale = scale
	visual.material_override = material
	add_child(visual)

func _add_visual_capsule(node_name: String, local_position: Vector3, scale: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	visual.mesh = mesh
	visual.position = local_position
	visual.scale = scale
	visual.material_override = material
	add_child(visual)

func _add_visual_limb(node_name: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.15
	mesh.height = start.distance_to(finish)
	visual.mesh = mesh
	visual.position = (start + finish) * 0.5
	visual.look_at(finish, Vector3.UP)
	visual.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	visual.material_override = material
	add_child(visual)
	return visual

func _add_curved_tentacle(points: Array[Vector3], radius: float, material: Material) -> void:
	for index in range(points.size() - 1):
		var segment_radius: float = radius * (1.0 - float(index) * 0.16)
		_add_visual_limb("TentacleSegment", points[index], points[index + 1], segment_radius, material)
