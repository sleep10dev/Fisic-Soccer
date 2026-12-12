extends Node3D

func _ready() -> void:
	get_window().size = Vector2i(900, 700)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.07, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	ground.mesh = pm
	add_child(ground)
	var inst: Node3D = load("res://assets/characters/01_esmeralda/character.glb").instantiate()
	add_child(inst)
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	ap.play("idle")
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(0.0, 1.2, 3.0)
	cam.look_at(Vector3(0, 1.0, 0))
	await get_tree().create_timer(0.4).timeout
	await _shot("20_char_front")
	cam.global_position = Vector3(0.0, 1.2, -3.0)
	cam.look_at(Vector3(0, 1.0, 0))
	await _shot("21_char_back")
	cam.global_position = Vector3(3.0, 1.2, 0.0)
	cam.look_at(Vector3(0, 1.0, 0))
	ap.play("run")
	await get_tree().create_timer(0.25).timeout
	await _shot("22_char_side_run")
	print("CHAR VIEW DONE")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/" + n + ".png"))
	print("shot ", n)
