extends Node3D

## Authored visual misdirection event for Level 3. The positions are fixed so
## the threat is unsettling but never unfairly random.

var appearances: Array[Vector3] = []
var elapsed := 0.0
var appearance_index := 0
var body: MeshInstance3D
var visual_root: Node3D

func _ready() -> void:
	visual_root = Node3D.new()
	visual_root.name = "DollVisual"
	add_child(visual_root)
	body = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.48
	mesh.height = 1.05
	body.mesh = mesh
	body.position.y = 0.78
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.11, 0.09)
	material.emission_enabled = true
	material.emission = Color(0.18, 0.01, 0.08)
	material.emission_energy_multiplier = 1.7
	body.material_override = material
	visual_root.add_child(body)
	_add_doll_sphere(Vector3(0, 1.5, 0), Vector3(0.3, 0.34, 0.3), material)
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = Color(0.015, 0.01, 0.012)
	hair_material.roughness = 0.95
	_add_doll_sphere(Vector3(0, 1.58, 0.08), Vector3(0.34, 0.42, 0.34), hair_material)
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.72, 0.72, 0.58)
	eye_material.emission_enabled = true
	eye_material.emission = Color(0.65, 0.08, 0.12)
	eye_material.emission_energy_multiplier = 1.5
	_add_doll_sphere(Vector3(-0.1, 1.53, -0.28), Vector3(0.035, 0.045, 0.02), eye_material)
	_add_doll_sphere(Vector3(0.1, 1.53, -0.28), Vector3(0.035, 0.045, 0.02), eye_material)
	_add_doll_limb(Vector3(-0.27, 1.05, 0), Vector3(-0.48, 0.42, -0.02), 0.07, material)
	_add_doll_limb(Vector3(0.27, 1.05, 0), Vector3(0.48, 0.42, -0.02), 0.07, material)
	_add_doll_limb(Vector3(-0.15, 0.3, 0), Vector3(-0.18, 0.02, -0.02), 0.08, material)
	_add_doll_limb(Vector3(0.15, 0.3, 0), Vector3(0.18, 0.02, -0.02), 0.08, material)
	var label := Label3D.new()
	label.text = "IMITATOR"
	label.font_size = 28
	label.modulate = Color(0.9, 0.25, 0.42, 0.72)
	label.position.y = 2.2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	visual_root.add_child(label)

func setup(points: Array[Vector3]) -> void:
	appearances = points
	if appearances.size() > 0:
		global_position = appearances[0]

func _process(delta: float) -> void:
	if appearances.is_empty():
		return
	elapsed += delta
	visual_root.visible = fmod(elapsed, 4.0) > 0.25
	if visual_root.visible:
		visual_root.rotation.z = sin(elapsed * 2.2) * 0.045
		visual_root.position.y = sin(elapsed * 1.7) * 0.035
	if int(elapsed / 4.0) != appearance_index:
		appearance_index = int(elapsed / 4.0)
		global_position = appearances[appearance_index % appearances.size()]

func _add_doll_sphere(local_position: Vector3, scale: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	visual.mesh = mesh
	visual.position = local_position
	visual.scale = scale
	visual.material_override = material
	visual_root.add_child(visual)

func _add_doll_limb(start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
	var visual := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.1
	mesh.height = start.distance_to(finish)
	visual.mesh = mesh
	visual.position = (start + finish) * 0.5
	visual.look_at(finish, Vector3.UP)
	visual.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	visual.material_override = material
	visual_root.add_child(visual)
