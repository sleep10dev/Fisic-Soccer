extends Node3D

func _ready() -> void:
	get_window().size = Vector2i(900, 900)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.14, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var inst: Node3D = load("res://assets/characters/01_esmeralda/character.glb").instantiate()
	add_child(inst)
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	ap.play("idle")
	ap.seek(0.4, true)
	ap.pause()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 32.0
	var head := Vector3(0.0, 1.66, 0.0)
	cam.look_at_from_position(head + Vector3(0.0, 0.02, 0.62), head, Vector3.UP)
	await _shot("head_front")
	cam.look_at_from_position(head + Vector3(0.42, 0.06, 0.42), head, Vector3.UP)
	await _shot("head_three_quarter")
	cam.look_at_from_position(head + Vector3(0.62, 0.02, 0.0), head, Vector3.UP)
	await _shot("head_side")
	print("HEAD VIEW DONE")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/" + n + ".png"))
	print("shot ", n)
