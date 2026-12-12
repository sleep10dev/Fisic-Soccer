extends Node
## Camera framing check: near play, long ball and a shot charge.

const OUT := "res://shots/cam"

var m: Match


func _ready() -> void:
	Settings.quality = 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1280, 720)
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.8).timeout
	var p: PlayerBody = m.controlled
	p.brain = null
	m._auto_switch_cd = 999.0
	m.ball.reset_to(p.global_position + Vector3(0.0, 0.16, 2.0))
	await get_tree().create_timer(0.8).timeout
	await _shot("01_near_play")

	# Long ball away from the player.
	m.ball.reset_to(p.global_position + Vector3(-16.0, 0.16, 26.0))
	await get_tree().create_timer(1.6).timeout
	await _shot("02_ball_far")

	# Player running with the ball at his feet.
	m.ball.reset_to(p.global_position + Vector3(0.4, 0.16, 1.2))
	m.set_stick(Vector2(0.0, 1.0))
	for i in 60:
		await get_tree().physics_frame
	await _shot("03_running")

	# Charging a shot.
	m.start_charge()
	for i in 30:
		await get_tree().physics_frame
	await _shot("04_charging")
	m.release_shoot()
	print("CAM SHOTS DONE")
	get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/" + name + ".png"))
	print("shot ", name)
