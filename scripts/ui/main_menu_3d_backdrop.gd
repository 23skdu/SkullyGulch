class_name MainMenu3DBackdrop
extends Node3D

## Live 3D shaded desert sunset diorama for the Main Menu.
## Preserves the exact elements and dusty spaghetti-western Gothic style:
## sunset sky shader, shaded wind-rippled sand dunes, red-rock mesas,
## saguaro cacti, a weathered cow skull, and gently rolling 3D tumbleweeds.

const SKY_SHADER := preload("res://shaders/menu_sunset_sky_3d.gdshader")
const SAND_SHADER := preload("res://shaders/menu_desert_sand_3d.gdshader")

var camera: Camera3D = null
var _elapsed: float = 0.0
var _tumbleweeds: Array[Node3D] = []


func _ready() -> void:
	_build_environment()
	_build_camera()
	_build_dunes()
	_build_mesas()
	_build_saguaros()
	_build_cow_skull()
	_build_tumbleweeds()


func _process(delta: float) -> void:
	_elapsed += delta
	if camera != null:
		camera.position.x = sin(_elapsed * 0.22) * 0.55
		camera.position.y = 2.6 + cos(_elapsed * 0.31) * 0.12
		camera.look_at(Vector3(0.0, 1.5, -18.0), Vector3.UP)
	for i: int in range(_tumbleweeds.size()):
		var weed: Node3D = _tumbleweeds[i]
		var speed: float = 1.65 if i == 0 else -1.25
		weed.position.x += speed * delta
		if weed.position.x > 13.0:
			weed.position.x = -13.0
		elif weed.position.x < -13.0:
			weed.position.x = 13.0
		weed.position.y = 0.45 + absf(sin(_elapsed * 3.8 + float(i) * 1.7)) * 0.24
		weed.rotate_z(-speed * delta * 1.4)
		weed.rotate_x(delta * 0.65)


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.46, 0.24)
	env.fog_density = 0.014

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "SunsetLight"
	sun.light_color = Color(1.0, 0.72, 0.42)
	sun.light_energy = 1.85
	sun.rotation_degrees = Vector3(-16.0, -24.0, 0.0)
	add_child(sun)

	var rim_fill := OmniLight3D.new()
	rim_fill.name = "GothicFill"
	rim_fill.position = Vector3(-6.0, 5.0, 4.0)
	rim_fill.light_color = Color(0.54, 0.34, 0.62)
	rim_fill.light_energy = 1.1
	rim_fill.omni_range = 28.0
	add_child(rim_fill)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 52.0
	camera.position = Vector3(0.0, 2.6, 8.5)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.5, -18.0), Vector3.UP)


func _build_dunes() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(96.0, 96.0)
	mesh.subdivide_width = 48
	mesh.subdivide_depth = 48
	var mat := ShaderMaterial.new()
	mat.shader = SAND_SHADER
	mesh.material = mat

	var dunes := MeshInstance3D.new()
	dunes.name = "DesertDunes"
	dunes.mesh = mesh
	dunes.position = Vector3(0.0, -0.4, -22.0)
	add_child(dunes)


func _build_mesas() -> void:
	var mesa_mat := StandardMaterial3D.new()
	mesa_mat.albedo_color = Color(0.32, 0.14, 0.15)
	mesa_mat.roughness = 0.94

	var mesa_specs: Array[Dictionary] = [
		{"pos": Vector3(-16.0, 3.2, -38.0), "size": Vector3(14.0, 8.5, 9.0)},
		{"pos": Vector3(5.0, 4.4, -44.0), "size": Vector3(18.0, 11.0, 10.0)},
		{"pos": Vector3(22.0, 2.6, -34.0), "size": Vector3(12.0, 7.2, 8.0)},
		{"pos": Vector3(-5.0, 2.0, -30.0), "size": Vector3(9.0, 5.2, 6.0)},
	]
	for i: int in range(mesa_specs.size()):
		var spec: Dictionary = mesa_specs[i]
		var box := BoxMesh.new()
		box.size = spec["size"] as Vector3
		box.material = mesa_mat
		var inst := MeshInstance3D.new()
		inst.name = "Mesa%d" % i
		inst.mesh = box
		inst.position = spec["pos"] as Vector3
		add_child(inst)


func _build_saguaros() -> void:
	var cactus_mat := StandardMaterial3D.new()
	cactus_mat.albedo_color = Color(0.18, 0.30, 0.19)
	cactus_mat.roughness = 0.88

	_add_saguaro("SaguaroLeft", Vector3(-6.2, 0.0, -4.5), 4.6, 0.34, true, cactus_mat)
	_add_saguaro("SaguaroRight", Vector3(6.8, 0.0, -6.8), 4.2, 0.30, true, cactus_mat)
	_add_saguaro("SaguaroMid", Vector3(-2.6, 0.0, -12.5), 2.8, 0.22, false, cactus_mat)


func _add_saguaro(
	node_name: String,
	pos: Vector3,
	height: float,
	radius: float,
	arms: bool,
	mat: Material
) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	add_child(root)

	var trunk_mesh := CapsuleMesh.new()
	trunk_mesh.radius = radius
	trunk_mesh.height = height
	trunk_mesh.material = mat
	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(0.0, height * 0.5, 0.0)
	root.add_child(trunk)

	if arms:
		for side: float in [-1.0, 1.0]:
			var arm_h: float = height * (0.36 if side < 0.0 else 0.28)
			var arm_y: float = height * (0.56 if side < 0.0 else 0.44)
			var elbow := MeshInstance3D.new()
			var elbow_mesh := CapsuleMesh.new()
			elbow_mesh.radius = radius * 0.68
			elbow_mesh.height = radius * 3.4
			elbow_mesh.material = mat
			elbow.mesh = elbow_mesh
			elbow.position = Vector3(side * radius * 1.7, arm_y, 0.0)
			elbow.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			root.add_child(elbow)

			var up := MeshInstance3D.new()
			var up_mesh := CapsuleMesh.new()
			up_mesh.radius = radius * 0.66
			up_mesh.height = arm_h
			up_mesh.material = mat
			up.mesh = up_mesh
			up.position = Vector3(side * radius * 2.8, arm_y + arm_h * 0.45, 0.0)
			root.add_child(up)


func _build_cow_skull() -> void:
	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.88, 0.82, 0.70)
	bone_mat.roughness = 0.78

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.10, 0.06, 0.05)
	dark_mat.roughness = 1.0

	var skull := Node3D.new()
	skull.name = "CowSkull"
	skull.position = Vector3(1.1, 0.25, 1.4)
	skull.rotation_degrees = Vector3(-12.0, -22.0, 6.0)
	add_child(skull)

	var cranium := MeshInstance3D.new()
	var cranium_mesh := SphereMesh.new()
	cranium_mesh.radius = 0.42
	cranium_mesh.height = 0.56
	cranium_mesh.material = bone_mat
	cranium.mesh = cranium_mesh
	skull.add_child(cranium)

	var snout := MeshInstance3D.new()
	var snout_mesh := BoxMesh.new()
	snout_mesh.size = Vector3(0.42, 0.28, 0.62)
	snout_mesh.material = bone_mat
	snout.mesh = snout_mesh
	snout.position = Vector3(0.0, -0.14, 0.36)
	skull.add_child(snout)

	for side: float in [-1.0, 1.0]:
		var socket := MeshInstance3D.new()
		var sock_mesh := SphereMesh.new()
		sock_mesh.radius = 0.11
		sock_mesh.height = 0.18
		sock_mesh.material = dark_mat
		socket.mesh = sock_mesh
		socket.position = Vector3(side * 0.22, -0.02, 0.26)
		skull.add_child(socket)

		var horn := MeshInstance3D.new()
		var horn_mesh := CapsuleMesh.new()
		horn_mesh.radius = 0.075
		horn_mesh.height = 0.95
		horn_mesh.material = bone_mat
		horn.mesh = horn_mesh
		horn.position = Vector3(side * 0.66, 0.24, -0.04)
		horn.rotation_degrees = Vector3(0.0, 0.0, side * -64.0)
		skull.add_child(horn)


func _build_tumbleweeds() -> void:
	var twig_mat := StandardMaterial3D.new()
	twig_mat.albedo_color = Color(0.56, 0.38, 0.22)
	twig_mat.roughness = 0.95

	var positions: Array[Vector3] = [
		Vector3(-5.0, 0.45, -2.5),
		Vector3(6.5, 0.45, -7.5),
	]
	for i: int in range(positions.size()):
		var weed := Node3D.new()
		weed.name = "Tumbleweed3D_%d" % i
		weed.position = positions[i]
		for r: int in range(3):
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.24
			torus.outer_radius = 0.36
			torus.material = twig_mat
			ring.mesh = torus
			ring.rotation_degrees = Vector3(float(r) * 58.0, float(r) * 42.0, float(r) * 31.0)
			weed.add_child(ring)
		add_child(weed)
		_tumbleweeds.append(weed)
