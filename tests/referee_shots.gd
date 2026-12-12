extends Node
## Visual check for the referee set pieces: one screenshot per event, taken
## while the players are lined up during the preparation phase.

const OUT := "res://shots/ref"

var m: Match
var cam: Camera3D


func _ready() -> void:
	Settings.quality = 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1280, 720)
	m = Match.new()
	add_child(m)
	m.autoplay = true
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 2})
	await get_tree().create_timer(1.6).timeout
	m.camera.set_process(false)
	m.camera.set_physics_process(false)

	cam = Camera3D.new()
	add_child(cam)
	cam.current = true

	# Throw-in on the right touchline.
	_force_play()
	m.ball.reset_to(Vector3(33.0, Ball.RADIUS, 6.0))
	m.ball.last_touch_team = 1
	await _shoot_when("throw_in", "01_throw_in", Vector3(18.0, 7.0, -4.0), Vector3(31.0, 0.5, 8.0))

	# Free kick with a defensive wall, ~24 m from goal.
	await _settle()
	_force_play()
	var wall_offender: PlayerBody = m.teams[1][3]
	var wall_victim: PlayerBody = m.teams[0][4]
	wall_offender.global_position = Vector3(2.0, 0.0, 26.0)
	wall_victim.global_position = Vector3(2.3, 0.0, 25.6)
	await get_tree().physics_frame
	m._whistle_foul(wall_offender, wall_victim, Vector3(2.0, 0.0, 26.0))
	await _shoot_when("free_kick", "02_free_kick_wall", Vector3(16.0, 7.5, 10.0), Vector3(0.0, 0.6, 32.0))

	# Penalty.
	await _settle()
	_force_play()
	var offender: PlayerBody = m.teams[1][3]
	var victim: PlayerBody = m.teams[0][4]
	offender.global_position = Vector3(0.0, 0.0, 43.0)
	victim.global_position = Vector3(0.5, 0.0, 42.6)
	await get_tree().physics_frame
	m._whistle_foul(offender, victim, Vector3(0.0, 0.0, 43.0))
	await _shoot_when("penalty", "03_penalty", Vector3(0.0, 4.2, 29.5), Vector3(0.0, 0.8, 46.0))

	# Corner.
	await _settle()
	_force_play()
	m.ball.reset_to(Vector3(6.0, Ball.RADIUS, 50.6))
	m.ball.last_touch_team = 1
	await _shoot_when("corner", "04_corner", Vector3(-18.0, 9.0, 34.0), Vector3(12.0, 0.6, 47.0))

	print("REF SHOTS DONE")
	get_tree().quit()


func _force_play() -> void:
	m.state = "play"
	m.playing = true
	m.ball.release()
	m._foul_cd = 0.0


func _settle() -> void:
	for i in 900:
		if m.state == "play" and m.playing:
			return
		await get_tree().physics_frame


func _shoot_when(kind: String, name: String, cam_pos: Vector3, look: Vector3) -> void:
	for i in 600:
		if m.state == kind:
			break
		await get_tree().physics_frame
	cam.global_position = cam_pos
	cam.look_at(look)
	await _shot(name)


func _shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/" + name + ".png"))
	print("shot ", name, " state=", m.state)
