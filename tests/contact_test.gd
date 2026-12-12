extends Node
## Contact regression: player capsules must not overlap or tunnel; the ball
## must react physically to a running player.

var m: Match
var failures: Array[String] = []


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 1})
	# Physics only: the referee has its own suite, keep play uninterrupted here.
	m.rules.fouls = false
	await get_tree().create_timer(1.5).timeout
	await _test_player_contact()
	await _test_ball_contact()
	print("CONTACT ", "OK" if failures.is_empty() else "FAIL")
	for f in failures:
		print("  FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_player_contact() -> void:
	var a: PlayerBody = m.teams[0][0]
	var b: PlayerBody = m.teams[1][0]
	a.brain = null
	b.brain = null
	for other in m.players:
		if other != a and other != b:
			other.brain = null
			other.collision_layer = 0
	m.ball.hold()
	a.global_position = Vector3(-20, 0, 30)
	b.global_position = Vector3(-16.8, 0, 30)
	a.velocity = Vector3(8.0, 0, 0)
	b.velocity = Vector3.ZERO
	a.move_input = Vector3(1, 0, 0)
	a.state = PlayerBody.St.NORMAL
	b.state = PlayerBody.St.NORMAL
	var min_dist := 99.0
	for i in 60:
		await get_tree().physics_frame
		min_dist = minf(min_dist, a.global_position.distance_to(b.global_position))
	a.move_input = Vector3.ZERO
	print("contact min_dist=%.2f a=%s b=%s states=%d/%d" % [min_dist, str(a.global_position.snapped(Vector3.ONE * 0.1)), str(b.global_position.snapped(Vector3.ONE * 0.1)), a.state, b.state])
	if min_dist < 0.52:
		failures.append("players overlapped: %.2f m" % min_dist)
	if b.global_position.distance_to(Vector3(-16.8, 0, 30)) < 0.3:
		failures.append("impact did not move the other player")


func _test_ball_contact() -> void:
	var p: PlayerBody = m.teams[0][0]
	p.brain = null
	p.global_position = Vector3(-28, 0, 22)
	p.velocity = Vector3(6.0, 0, 0)
	p.move_input = Vector3(1, 0, 0)
	p.state = PlayerBody.St.NORMAL
	var ball := m.ball
	ball.release()
	ball.reset_to(Vector3(-26.8, 0, 22))
	ball.linear_velocity = Vector3.ZERO
	for i in 45:
		await get_tree().physics_frame
		if ball.linear_velocity.length() > 1.2:
			break
	p.move_input = Vector3.ZERO
	print("ball contact speed=%.2f ball=%s" % [ball.linear_velocity.length(), str(ball.global_position.snapped(Vector3.ONE * 0.1))])
	if ball.linear_velocity.length() < 0.8:
		failures.append("running player did not move the ball")
