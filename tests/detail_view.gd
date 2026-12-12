extends Node

var m: Match

func _ready() -> void:
	Settings.quality = 3
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.5).timeout
	m.stadium.weather.set_weather(GameWeather.Kind.CLEAR, true)
	m.camera.set_physics_process(false)
	m.camera.set_process(false)
	var p: PlayerBody = m.controlled
	p.brain = null
	p.move_input = Vector3.ZERO
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	var ball = m.ball
	ball.global_position = Vector3(p.global_position.x, 0.16, p.global_position.z + 1.0)
	await get_tree().create_timer(0.4).timeout
	cam.global_position = ball.global_position + Vector3(0.8, 0.55, 1.0)
	cam.look_at(ball.global_position)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://shots/65_ball_detail.png")
	cam.global_position = p.global_position + Vector3(0.9, 1.45, 1.5)
	cam.look_at(p.global_position + Vector3.UP * 1.15)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://shots/66_player_detail.png")
	print("DETAIL DONE")
	get_tree().quit()
