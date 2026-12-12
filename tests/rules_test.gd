extends Node
## Referee regression: the same situations are replayed at the three
## difficulties and the resulting match state is asserted.

var failures: Array[String] = []
var m: Match


func _ready() -> void:
	for d in [0, 1, 2]:
		await _run_difficulty(d)
	print("")
	if failures.is_empty():
		print("RULES OK")
	else:
		for f in failures:
			print("FAIL: ", f)
		print("RULES FAILED: ", failures.size())
	get_tree().quit()


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", name, (" " + detail) if detail != "" else "")
	else:
		failures.append(name + (" " + detail) if detail != "" else name)
		print("  FAIL ", name, " ", detail)


func _run_difficulty(d: int) -> void:
	print("--- difficulty ", d, " ", MatchRules.TABLE[d])
	Settings.difficulty = d
	if m != null and is_instance_valid(m):
		m.queue_free()
		await get_tree().process_frame
	m = Match.new()
	add_child(m)
	m.autoplay = true
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": d})
	await get_tree().create_timer(1.5).timeout
	_force_play()

	_check("fouls flag", m.rules.fouls == (d >= 1))
	_check("corners flag", m.rules.corners == (d >= 1))
	_check("throw_ins flag", m.rules.throw_ins == (d == 2))
	_check("penalties flag", m.rules.penalties == (d == 2))

	# --- ball out on the touchline ---------------------------------------
	_force_play()
	m.ball.reset_to(Vector3(33.0, Ball.RADIUS, 8.0))
	m.ball.last_touch_team = 0
	await get_tree().create_timer(0.25).timeout
	if d == 2:
		_check("throw-in awarded", m.state == "throw_in", m.state)
	else:
		_check("no throw-in", m.state == "play", m.state)
		_check("ball kept in play", absf(m.ball.global_position.x) <= 32.0, str(m.ball.global_position.x))
	await _settle(6.0)

	# --- ball over the goal line, defender touched last ------------------
	_force_play()
	m.ball.reset_to(Vector3(6.0, Ball.RADIUS, 50.6))
	m.ball.last_touch_team = 1
	await get_tree().create_timer(0.25).timeout
	if d >= 1:
		_check("corner awarded", m.state == "corner", m.state)
	else:
		_check("no corner", m.state == "play", m.state)
	await _settle(6.0)

	# --- charge inside the penalty area ---------------------------------
	_force_play()
	var offender: PlayerBody = m.teams[1][3]
	var victim: PlayerBody = m.teams[0][4]
	offender.global_position = Vector3(0.0, 0.0, 42.0)
	victim.global_position = Vector3(0.3, 0.0, 41.6)
	await get_tree().physics_frame
	m.on_contact_foul(offender, victim, 12.0)
	await get_tree().create_timer(0.1).timeout
	if d == 0:
		_check("no foul in easy", m.state == "play", m.state)
	else:
		_check("foul whistled", m.state == "foul", m.state)
		await get_tree().create_timer(1.4).timeout
		if d == 1:
			_check("free kick, no penalty", m.state == "free_kick", m.state)
			_check("free kick outside box", absf(m.ball.global_position.z) < 33.5, str(m.ball.global_position.z))
			_check("taker at the ball", _nearest_to_ball() < 1.6, str(_nearest_to_ball()))
			_check("wall of three", _defenders_near_ball(4.2) >= 3, str(_defenders_near_ball(4.2)))
		else:
			_check("penalty awarded", m.state == "penalty", m.state)
			_check("ball on the spot", absf(absf(m.ball.global_position.z) - 39.0) < 0.5, str(m.ball.global_position.z))
			_check("taker at the ball", _nearest_to_ball() < 1.6, str(_nearest_to_ball()))
			var keeper: PlayerBody = m.teams[1][0]
			_check("keeper on the line", keeper.global_position.distance_to(Vector3(0, 0, 49.3)) < 3.5, str(keeper.global_position))
			_check("others outside the box", _others_outside_box() == 7, str(_others_outside_box()))
		await _settle(7.0)
		_check("match resumed", m.playing and m.state == "play", m.state)
		_check("ball is live after restart", m.ball.linear_velocity.length() > 0.4, str(m.ball.linear_velocity.length()))


func _nearest_to_ball() -> float:
	var best := 999.0
	for p in m.players:
		best = minf(best, p.global_position.distance_to(m.ball.global_position))
	return best


func _defenders_near_ball(radius: float) -> int:
	var n := 0
	for p in m.teams[1]:
		if p.global_position.distance_to(m.ball.global_position) < radius:
			n += 1
	return n


func _others_outside_box() -> int:
	var n := 0
	var keeper: PlayerBody = m.teams[1][0]
	for p in m.players:
		if p.is_keeper or p.global_position.distance_to(m.ball.global_position) < 1.6:
			continue
		if not m._in_penalty_area(p.global_position, 1):
			n += 1
	return n


func _force_play() -> void:
	m.state = "play"
	m.playing = true
	m.ball.release()
	m._foul_cd = 0.0


func _settle(timeout: float) -> void:
	var t := 0.0
	while t < timeout:
		if m.state == "play" and m.playing:
			return
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_check("returned to play", m.state == "play", m.state)
