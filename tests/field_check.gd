extends Node

func _ready() -> void:
	get_window().size = Vector2i(1200, 800)
	var m := Match.new(); add_child(m); m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.8).timeout
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 120.0
	cam.position = Vector3(0, 120, 0); cam.rotation_degrees = Vector3(-90, 0, 0)
	await _shot("35_field_top")
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 55
	cam.position = Vector3(0, 1.8, 40.0); cam.look_at(Vector3(0, 1.2, 50.0))
	await _shot("36_goal_close")
	cam.position = Vector3(33, 2.0, 0); cam.look_at(Vector3(0, 1.0, 0))
	await _shot("37_touchline")
	print("FIELD CHECK DONE")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/" + n + ".png"))
	print("shot ", n)
