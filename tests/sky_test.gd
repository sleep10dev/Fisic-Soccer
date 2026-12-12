extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(1000,700)
	var sky := Sky3D.new()
	add_child(sky)
	await get_tree().process_frame
	print("sky=", sky, " env=", sky.environment, " sun=", sky.sun, " moon=", sky.moon, " dome=", sky.sky, " tod=", sky.tod)
	print("time=", sky.current_time, " clouds=", sky.sky.cumulus_coverage if sky.sky else "-")
	sky.current_time = 13.0
	sky.sky.cumulus_coverage = 0.3
	sky.sky.cirrus_coverage = 0.3
	sky.sky3d_enabled = true
	var stadium: Node3D = load("res://assets/stadium/football_stadium.glb").instantiate()
	add_child(stadium)
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	cam.position = Vector3(0,12,-38); cam.look_at(Vector3(0,1.5,0))
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/40_sky_test.png"))
	print("SKY TEST DONE")
	get_tree().quit()
