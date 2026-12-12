extends Node

func _ready() -> void:
	Settings.quality = 1
	get_window().size = Vector2i(1280, 720)
	var m := Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.8).timeout
	var p: PlayerBody = m.controlled
	p.brain = null
	p.global_position = Vector3(0, 0, 0)
	p.velocity = Vector3.ZERO
	var blocker: PlayerBody = m.teams[1][1]
	blocker.brain = null
	blocker.move_input = Vector3.ZERO
	blocker.global_position = Vector3(0, 0, -2.5)
	blocker.state = PlayerBody.St.NORMAL
	await get_tree().create_timer(1.0).timeout
	await _shot("15_camera_occluder")
	blocker.global_position = Vector3(25, 0, -25)
	await get_tree().create_timer(1.0).timeout
	await _shot("16_camera_clear")
	print("CAMERA SHOTS DONE")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/" + n + ".png"))
	print("shot ", n)
