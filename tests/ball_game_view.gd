extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(900,700)
	var env := Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color(0.06,0.08,0.1); env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color(0.8,0.85,0.9); env.ambient_light_energy=0.8
	var we := WorldEnvironment.new(); we.environment=env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-45,30,0); sun.light_energy=1.3; add_child(sun)
	var b := Ball.new(); add_child(b); b.freeze=true; b.global_position=Vector3(0,0.16,0)
	var cam := Camera3D.new(); add_child(cam); cam.current=true
	cam.position=Vector3(0.0,0.28,0.55); cam.look_at(Vector3(0,0.16,0))
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/34_cafusa_game.png"))
	print("BALL GAME VIEW DONE")
	get_tree().quit()
