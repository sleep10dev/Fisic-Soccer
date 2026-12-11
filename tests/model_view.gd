extends Node3D

const OUT := "res://shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.055, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, -140, 0)
	fill.light_energy = 0.5
	fill.light_color = Color(0.55, 0.75, 1.0)
	add_child(fill)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.07, 0.09, 0.10)
	ground.material_override = gm
	add_child(ground)

	var player := PlayerBody.new()
	add_child(player)
	player.setup(null, 0, 0, "ATT", 9, Vector3.ZERO)
	player.global_position = Vector3.ZERO
	player.visual.rotation.y = 0.35

	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(1.9, 1.55, 3.3)
	cam.look_at(Vector3(0, 0.95, 0))

	await _wait(0.6)
	await _shot("11_player_front")

	player.visual.rotation.y = 2.6
	await _wait(0.2)
	await _shot("12_player_back")

	player.visual.rotation.y = 1.55
	cam.global_position = Vector3(3.6, 1.3, 0.6)
	cam.look_at(Vector3(0, 0.95, 0))
	await _wait(0.2)
	await _shot("13_player_side")

	player.visual.rotation.y = 0.0
	var rd := Ragdoll.new()
	add_child(rd)
	rd.build(Teams.kit_for(0, 9), Vector3(2.4, 0.05, 0), -0.6, Vector3(-1.0, 0, -0.4), Vector3(-1.0, 0, 0.0), 7.0)
	cam.global_position = Vector3(5.9, 1.6, 3.2)
	cam.look_at(Vector3(2.2, 0.5, 0))
	await _wait(1.3)
	await _shot("14_ragdoll_rig")

	print("MODEL SHOTS DONE")
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "/" + name + ".png"))
	print("shot ", name)
