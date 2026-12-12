class_name Stadium
extends Node3D
## Procedural low-poly stadium: pitch shader, goals with nets, stands, crowd, boards.

const PITCH_W := 64.0
const PITCH_L := 100.0
const GOAL_W := 7.32
const GOAL_H := 2.44
const GOAL_DEPTH := 2.4
const RUNOFF_X := 40.0
const RUNOFF_Z := 60.0

var _rng := RandomNumberGenerator.new()
var _shadow := true


const MODEL_SCALE := 50.0 / 52.5

func build(quality: int = 1) -> void:
	_rng.seed = 424242
	_build_environment(quality)
	_build_supplied_stadium()
	_build_ground()
	_build_goal_colliders()
	_build_boundaries()


func _build_supplied_stadium() -> void:
	var scene: PackedScene = load("res://assets/stadium/football_stadium.glb")
	if scene == null:
		_build_pitch(1)
		_build_goals()
		_build_boards()
		_build_stands()
		_build_floodlights()
		return
	var model: Node3D = scene.instantiate()
	model.name = "FootballStadium"
	model.scale = Vector3.ONE * MODEL_SCALE
	model.rotation.y = -PI / 2.0
	model.position = Vector3(0, -0.01, 0)
	add_child(model)


func _build_goal_colliders() -> void:
	for side in [-1.0, 1.0]:
		var root := Node3D.new()
		root.name = "GoalColliders_%s" % ("South" if side > 0 else "North")
		root.position = Vector3(0, 0, side * PITCH_L * 0.5)
		add_child(root)
		for s in [-1.0, 1.0]:
			_add_post_collider(root, Vector3(s * GOAL_W * 0.5, GOAL_H * 0.5, 0), Vector3(0.15, GOAL_H, 0.15))
		_add_post_collider(root, Vector3(0, GOAL_H, 0), Vector3(GOAL_W + 0.15, 0.15, 0.15))
		_add_post_collider(root, Vector3(0, GOAL_H * 0.5, side * 1.9), Vector3(GOAL_W + 0.3, GOAL_H, 0.12))


func _build_environment(quality: int) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.10, 0.20)
	sky_mat.sky_horizon_color = Color(0.75, 0.40, 0.24)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.02, 0.05, 0.06)
	sky_mat.ground_horizon_color = Color(0.28, 0.19, 0.16)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.30, 0.30)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.2
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.2
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_bias = 0.04
	add_child(sun)
	_shadow = quality > 0

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-24, -140, 0)
	fill.light_color = Color(0.55, 0.72, 1.0)
	fill.light_energy = 0.3
	fill.shadow_enabled = false
	add_child(fill)


func _build_ground() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.055, 0.09, 0.10)
	mat.roughness = 1.0
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 300)
	ground.mesh = plane
	ground.material_override = mat
	ground.position.y = -0.06
	add_child(ground)

	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(PITCH_W + 30.0, 0.4, PITCH_L + 36.0)
	col.shape = shape
	col.position.y = -0.2
	body.add_child(col)
	add_child(body)


func _build_pitch(quality: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/pitch.gdshader")
	mat.set_shader_parameter("half_w", PITCH_W * 0.5)
	mat.set_shader_parameter("half_l", PITCH_L * 0.5)

	var pitch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(PITCH_W, PITCH_L)
	plane.subdivide_width = 2
	plane.subdivide_depth = 2
	pitch.mesh = plane
	pitch.material_override = mat
	pitch.name = "Pitch"
	add_child(pitch)

	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(PITCH_W + 30.0, 0.4, PITCH_L + 36.0)
	col.shape = shape
	col.position.y = -0.2
	body.add_child(col)
	add_child(body)


func _build_goals() -> void:
	_goal(1.0)
	_goal(-1.0)


func _goal(side: float) -> void:
	var root := Node3D.new()
	root.name = "Goal_%s" % ("South" if side > 0 else "North")
	root.position = Vector3(0, 0, side * PITCH_L * 0.5)
	add_child(root)

	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.96, 0.97, 0.96)
	white.roughness = 0.35
	white.metallic = 0.15

	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.075
	post_mesh.bottom_radius = 0.075
	post_mesh.height = GOAL_H
	post_mesh.radial_segments = 10

	for s in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = white
		post.position = Vector3(s * GOAL_W * 0.5, GOAL_H * 0.5, 0)
		root.add_child(post)
		_add_post_collider(root, Vector3(s * GOAL_W * 0.5, GOAL_H * 0.5, 0), Vector3(0.15, GOAL_H, 0.15))

	var bar := MeshInstance3D.new()
	var bar_mesh := CylinderMesh.new()
	bar_mesh.top_radius = 0.075
	bar_mesh.bottom_radius = 0.075
	bar_mesh.height = GOAL_W + 0.15
	bar_mesh.radial_segments = 10
	bar.mesh = bar_mesh
	bar.material_override = white
	bar.rotation_degrees = Vector3(0, 0, 90)
	bar.position = Vector3(0, GOAL_H, 0)
	root.add_child(bar)
	_add_post_collider(root, Vector3(0, GOAL_H, 0), Vector3(GOAL_W + 0.15, 0.15, 0.15))

	var back_z: float = side * GOAL_DEPTH
	for s in [-1.0, 1.0]:
		var spine := MeshInstance3D.new()
		var spine_mesh := CylinderMesh.new()
		spine_mesh.top_radius = 0.045
		spine_mesh.bottom_radius = 0.045
		spine_mesh.height = GOAL_H
		spine_mesh.radial_segments = 8
		spine.mesh = spine_mesh
		spine.material_override = white
		spine.position = Vector3(s * GOAL_W * 0.5, GOAL_H * 0.5, back_z)
		root.add_child(spine)
		var top := MeshInstance3D.new()
		var top_mesh := CylinderMesh.new()
		top_mesh.top_radius = 0.045
		top_mesh.bottom_radius = 0.045
		top_mesh.height = GOAL_DEPTH
		top_mesh.radial_segments = 8
		top.mesh = top_mesh
		top.material_override = white
		top.rotation_degrees = Vector3(90, 0, 0)
		top.position = Vector3(s * GOAL_W * 0.5, GOAL_H, back_z * 0.5)
		root.add_child(top)

	var back_bar := MeshInstance3D.new()
	var bb := CylinderMesh.new()
	bb.top_radius = 0.045
	bb.bottom_radius = 0.045
	bb.height = GOAL_W
	bb.radial_segments = 8
	back_bar.mesh = bb
	back_bar.material_override = white
	back_bar.rotation_degrees = Vector3(0, 0, 90)
	back_bar.position = Vector3(0, GOAL_H - 0.2, back_z)
	root.add_child(back_bar)

	_build_net(root, side)
	_add_post_collider(root, Vector3(0, GOAL_H * 0.5, back_z), Vector3(GOAL_W + 0.4, GOAL_H, 0.12))


func _add_post_collider(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)


func _build_net(root: Node3D, side: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.92, 0.97, 0.95, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)

	var back_z: float = side * GOAL_DEPTH
	var half := GOAL_W * 0.5
	var net_h := GOAL_H - 0.05
	var step := 0.36
	var x: float = -half
	while x <= half + 0.001:
		im.surface_add_vertex(Vector3(x, 0, back_z))
		im.surface_add_vertex(Vector3(x, net_h, back_z))
		im.surface_add_vertex(Vector3(x, net_h, back_z))
		im.surface_add_vertex(Vector3(x, net_h, back_z * 0.38))
		x += step
	var y := 0.0
	while y <= net_h + 0.001:
		im.surface_add_vertex(Vector3(-half, y, back_z))
		im.surface_add_vertex(Vector3(half, y, back_z))
		for s in [-1.0, 1.0]:
			im.surface_add_vertex(Vector3(s * half, y, 0))
			im.surface_add_vertex(Vector3(s * half, y, back_z))
			im.surface_add_vertex(Vector3(s * half, minf(y, net_h), 0))
			im.surface_add_vertex(Vector3(s * half, minf(y, net_h), back_z))
		y += step
	var z: float = 0.0
	while z <= absf(back_z) + 0.001:
		im.surface_add_vertex(Vector3(-half, net_h, -side * z))
		im.surface_add_vertex(Vector3(half, net_h, -side * z))
		z += step
	im.surface_end()

	var net := MeshInstance3D.new()
	net.mesh = im
	net.name = "Net"
	root.add_child(net)


func _build_boards() -> void:
	var slogans := ["FISIC SOCCER", "JOGUE BONITO", "CHUTEIRA 3D", "OFFLINE E SEM LIMITES", "CHAPE", "FEITO NO BRASIL"]
	var colors := [Color(0.05, 0.85, 0.65), Color(0.96, 0.36, 0.22), Color(0.98, 0.83, 0.35)]
	var index := 0
	for side in [-1.0, 1.0]:
		for i in 6:
			var z := -42.0 + i * 17.0
			var mat := StandardMaterial3D.new()
			var accent: Color = colors[index % colors.size()]
			mat.albedo_color = Color(0.03, 0.06, 0.07)
			mat.emission_enabled = true
			mat.emission = accent
			mat.emission_energy_multiplier = 0.28
			mat.roughness = 0.45

			var board := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.28, 1.05, 14.0)
			board.mesh = box
			board.material_override = mat
			board.position = Vector3(side * (PITCH_W * 0.5 + 3.6), 0.52, z)
			add_child(board)

			var label := Label3D.new()
			label.text = slogans[index % slogans.size()]
			label.font_size = 64
			label.pixel_size = 0.0052
			label.outline_size = 12
			label.modulate = accent.lightened(0.25)
			label.outline_modulate = Color(0.02, 0.04, 0.04)
			label.position = Vector3(side * (PITCH_W * 0.5 + 3.44), 0.58, z)
			label.rotation_degrees = Vector3(0, -90.0 * side, 0)
			label.no_depth_test = false
			label.double_sided = false
			add_child(label)
			index += 1

	for side in [-1.0, 1.0]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.035, 0.07, 0.08)
		mat.roughness = 0.6
		var board := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(26.0, 1.05, 0.28)
		board.mesh = box
		board.material_override = mat
		board.position = Vector3(0, 0.52, side * (PITCH_L * 0.5 + 4.2))
		add_child(board)

		var label := Label3D.new()
		label.text = "FISIC SOCCER"
		label.font_size = 96
		label.pixel_size = 0.0052
		label.outline_size = 14
		label.modulate = Color(0.10, 0.92, 0.70)
		label.outline_modulate = Color(0.02, 0.05, 0.05)
		label.position = Vector3(0, 0.6, side * (PITCH_L * 0.5 + 4.03))
		label.rotation_degrees = Vector3(0, 180.0 if side > 0 else 0.0, 0)
		add_child(label)


func _build_boundaries() -> void:
	# Invisible collision boards keep players and ragdolls inside the runoff
	# instead of sliding off the ground collider.
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.05, 0.08, 0.09)
	wall_mat.roughness = 1.0
	for side in [-1.0, 1.0]:
		_add_boundary(Vector3(side * 37.5, 1.2, 0), Vector3(0.5, 2.4, 112.0))
		_add_boundary(Vector3(0, 1.2, side * 55.5), Vector3(76.0, 2.4, 0.5))


func _add_boundary(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child(body)


func _build_stands() -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.12, 0.15, 0.16)
	concrete.roughness = 0.9
	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color(0.06, 0.09, 0.10)
	seat_mat.roughness = 0.85

	var rows := 9
	var crowd_transforms: Array[Transform3D] = []
	var crowd_colors: Array[Color] = []
	var palette := [
		Color(0.10, 0.80, 0.64), Color(0.96, 0.36, 0.22), Color(0.96, 0.82, 0.32),
		Color(0.30, 0.55, 0.95), Color(0.92, 0.92, 0.90), Color(0.55, 0.32, 0.90),
		Color(0.22, 0.55, 0.34), Color(0.95, 0.55, 0.20),
	]

	for side in [-1.0, 1.0]:
		for r in rows:
			var depth := 2.1
			var h: float = 0.55 + r * 0.68
			var z: float = side * (RUNOFF_Z + 1.5 + r * depth)
			var step := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(86.0, h, depth + 0.12)
			step.mesh = box
			step.material_override = concrete
			step.position = Vector3(0, h * 0.5, z)
			add_child(step)

			var seats := MeshInstance3D.new()
			var slab := BoxMesh.new()
			slab.size = Vector3(86.0, 0.12, depth)
			seats.mesh = slab
			seats.material_override = seat_mat
			seats.position = Vector3(0, h + 0.06, z)
			add_child(seats)

			for c in 34:
				var x := -41.0 + c * 2.45 + _rng.randf_range(-0.3, 0.3)
				if _rng.randf() < 0.12:
					continue
				var pos := Vector3(x, h + 0.55, z + _rng.randf_range(-0.5, 0.5))
				var basis := Basis(Vector3.UP, _rng.randf_range(-0.35, 0.35))
				basis = basis.scaled(Vector3(1.0, _rng.randf_range(0.85, 1.2), 1.0))
				crowd_transforms.append(Transform3D(basis, pos))
				crowd_colors.append(palette[_rng.randi() % palette.size()])

	for side in [-1.0, 1.0]:
		for r in rows:
			var h: float = 0.55 + r * 0.68
			var x: float = side * (RUNOFF_X + 1.5 + r * 2.1)
			var step := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(2.22, h, 96.0)
			step.mesh = box
			step.material_override = concrete
			step.position = Vector3(x, h * 0.5, 0)
			add_child(step)

			for c in 38:
				var z := -45.0 + c * 2.45 + _rng.randf_range(-0.3, 0.3)
				if _rng.randf() < 0.12:
					continue
				var pos := Vector3(x + _rng.randf_range(-0.35, 0.35), h + 0.55, z)
				var basis := Basis(Vector3.UP, _rng.randf_range(-0.35, 0.35))
				basis = basis.scaled(Vector3(1.0, _rng.randf_range(0.85, 1.2), 1.0))
				crowd_transforms.append(Transform3D(basis, pos))
				crowd_colors.append(palette[_rng.randi() % palette.size()])

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.48, 0.95, 0.34)
	multimesh.mesh = mesh
	multimesh.instance_count = crowd_transforms.size()
	for i in crowd_transforms.size():
		multimesh.set_instance_transform(i, crowd_transforms[i])
		multimesh.set_instance_color(i, crowd_colors[i])

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = multimesh
	crowd.material_override = mat
	crowd.name = "Crowd"
	add_child(crowd)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.05, 0.075, 0.085)
	wall_mat.roughness = 0.95
	var back := MeshInstance3D.new()
	var back_box := BoxMesh.new()
	back_box.size = Vector3(100.0, 14.0, 1.2)
	back.mesh = back_box
	back.material_override = wall_mat
	back.position = Vector3(0, 7.0, -RUNOFF_Z - 20.0)
	add_child(back)
	var back2 := MeshInstance3D.new()
	back2.mesh = back_box
	back2.material_override = wall_mat
	back2.position = Vector3(0, 7.0, RUNOFF_Z + 20.0)
	add_child(back2)


func _build_floodlights() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.16, 0.19, 0.20)
	pole_mat.metallic = 0.5
	pole_mat.roughness = 0.5
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.97, 0.88)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.94, 0.8)
	lamp_mat.emission_energy_multiplier = 1.6

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var root := Node3D.new()
			root.position = Vector3(sx * 50.0, 0, sz * 66.0)
			add_child(root)
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.22
			pm.bottom_radius = 0.32
			pm.height = 19.0
			pm.radial_segments = 8
			pole.mesh = pm
			pole.material_override = pole_mat
			pole.position.y = 9.5
			root.add_child(pole)

			var head := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(4.6, 1.7, 0.45)
			head.mesh = hm
			head.material_override = lamp_mat
			head.position.y = 19.4
			head.rotation_degrees = Vector3(0, 0, 0)
			root.add_child(head)

			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.94, 0.82)
			glow.light_energy = 1.6
			glow.omni_range = 42.0
			glow.shadow_enabled = false
			glow.position = Vector3(0, 17.5, 0)
			root.add_child(glow)


func goal_center(side: float) -> Vector3:
	return Vector3(0, 0, side * PITCH_L * 0.5)


func set_crowd_energy(_value: float) -> void:
	pass
