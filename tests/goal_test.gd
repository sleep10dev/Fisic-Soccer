extends Node

var m: Match

func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.4).timeout
	for p in m.players:
		p.brain = null
		p.move_input = Vector3.ZERO
		p.global_position = Vector3(30.0 if p.team == 0 else -30.0, 0.0, -40.0)
		p.collision_layer = 0
	await get_tree().physics_frame
	m.ball.global_position = Vector3(0.4, 0.25, 46.0)
	m.ball.linear_velocity = Vector3(0.0, 1.2, 20.0)
	m.ball.angular_velocity = Vector3.ZERO
	for i in 120:
		await get_tree().physics_frame
		if m.score[0] + m.score[1] > 0:
			break
	print("score after shot: ", m.score, " state=", m.state, " ball=", m.ball.global_position)
	print("GOAL TEST ", "OK" if m.score[0] + m.score[1] == 1 else "FAIL")
	get_tree().quit(0 if m.score[0] + m.score[1] == 1 else 1)
