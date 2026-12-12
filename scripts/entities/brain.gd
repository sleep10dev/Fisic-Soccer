class_name Brain
extends RefCounted
## Offline team AI: chase, cover, support runs, marking, passing, shooting and
## keeper logic. Only one player presses the ball; the next one covers the gap.

var p: PlayerBody
var m: Node
var timer := 0.0
var action_cd := 0.0
var tackle_cd := 0.0
var pass_cd := 0.0
var rng := RandomNumberGenerator.new()


func _init(player: PlayerBody, match_ref: Node, seed_value: int = 0) -> void:
	p = player
	m = match_ref
	rng.seed = 9871 + seed_value * 7919


func _interval() -> float:
	return [0.30, 0.16, 0.075][clampi(Settings.difficulty, 0, 2)]


func _accuracy() -> float:
	return [0.56, 0.78, 0.93][clampi(Settings.difficulty, 0, 2)]


func _aggression() -> float:
	return [0.28, 0.52, 0.8][clampi(Settings.difficulty, 0, 2)]


func think(delta: float) -> void:
	if m == null or m.ball == null or not m.playing:
		return
	timer -= delta
	action_cd -= delta
	tackle_cd -= delta
	pass_cd -= delta
	if timer > 0.0:
		return
	timer = _interval()

	var ball = m.ball
	var atk: float = m.attack_sign(p.team)
	var own_goal: Vector3 = m.goal_target(1 - p.team)
	var target_goal: Vector3 = m.goal_target(p.team)

	if p.is_keeper:
		_keeper(ball, atk, own_goal)
		return

	var to_ball: Vector3 = ball.global_position - p.global_position
	to_ball.y = 0.0
	var dist_ball := to_ball.length()
	var possessor = m.possession_player

	if p.possession:
		_on_ball(ball, atk, target_goal, dist_ball)
		return

	if possessor != null and possessor.team == p.team:
		_support(ball, atk, target_goal, own_goal)
		return

	if _is_chaser(ball):
		_press(ball, atk, own_goal, dist_ball)
		return

	if _is_cover(ball):
		_cover(ball, own_goal)
		return

	_shape(ball, atk, own_goal, target_goal)


func _on_ball(ball, atk: float, target_goal: Vector3, dist_ball: float) -> void:
	var dist_goal: float = p.global_position.distance_to(target_goal)
	var pressure: float = _nearest_opponent_dist(p.global_position)
	p.sprinting = true

	if pass_cd <= 0.0 and p.kick_cooldown <= 0.0 and dist_ball < 1.6:
		var angle_ok := absf(p.global_position.x) < 24.0 or dist_goal < 16.0
		if dist_goal < 23.0 and angle_ok:
			var shot_chance: float = clampf(1.25 - dist_goal / 22.0, 0.1, 0.95)
			if pressure < 3.0:
				shot_chance += 0.25
			if absf(p.global_position.x) > 17.0:
				shot_chance -= 0.3
			if rng.randf() < shot_chance:
				var aim := target_goal + Vector3(rng.randf_range(-2.4, 2.4), 0, 0)
				if p.shoot_at(aim, _accuracy()):
					pass_cd = 0.7
					return

		if pressure < 5.0 or rng.randf() < 0.25:
			# Through ball: a mate already running in behind gets the pass into
			# space instead of at his feet.
			var runner = _running_mate(atk)
			if runner != null and rng.randf() < 0.45:
				var lead: Vector3 = runner.global_position + Vector3(0, 0, atk * 7.0) + runner.velocity * 0.35
				if p.pass_to(lead, 1.0, true):
					pass_cd = 0.8
					return
			var mate = _best_pass_target(atk)
			if mate != null:
				var lead: Vector3 = mate.global_position + mate.velocity * 0.28
				var dist := p.global_position.distance_to(mate.global_position)
				if p.pass_to(lead, 0.0, dist > 24.0):
					pass_cd = 0.55
					return

		if pressure < 2.6 and dist_goal > 30.0 and rng.randf() < 0.12:
			# Nothing on: clear the danger upfield instead of losing the ball.
			var clear_dir: Vector3 = (target_goal - p.global_position)
			clear_dir.y = 0.0
			if p.kick(clear_dir.normalized(), 20.0, 0.35, 0.0):
				pass_cd = 0.9
				return

	var dir: Vector3 = target_goal - p.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var nearest = _nearest_opponent(p.global_position, 8.0)
	if nearest != null:
		var away: Vector3 = p.global_position - nearest.global_position
		away.y = 0.0
		if away.length() > 0.01:
			dir = (dir * 0.72 + away.normalized() * 0.55).normalized()

	var lateral := 0.0
	if absf(p.global_position.x) > 26.0:
		lateral = -signf(p.global_position.x) * 0.5
	dir.x += lateral
	p.move_input = dir


func _press(ball, atk: float, own_goal: Vector3, dist_ball: float) -> void:
	var predicted: Vector3 = ball.global_position + ball.linear_velocity * clampf(dist_ball / 9.0, 0.0, 0.9)
	predicted.y = 0.0
	p.move_input = (predicted - p.global_position)
	p.sprinting = dist_ball > 2.5 or ball.global_position.y > 1.2

	var possessor = m.possession_player
	if possessor != null and possessor.team != p.team:
		if tackle_cd <= 0.0 and p.ball_distance() < 1.7:
			if rng.randf() < _aggression() * 0.3:
				p.start_slide()
				tackle_cd = 1.4
				return
	elif dist_ball < 1.3 and ball.global_position.y < 1.4:
		if rng.randf() < 0.35:
			p.shoot_at(m.goal_target(p.team), _accuracy() * 0.6)


func _cover(ball, own_goal: Vector3) -> void:
	# Second defender drops goal-side of the ball instead of joining the chase.
	var ball_pos: Vector3 = ball.global_position
	ball_pos.y = 0.0
	var to_goal: Vector3 = own_goal - ball_pos
	to_goal.y = 0.0
	if to_goal.length() < 0.5:
		to_goal = Vector3(0, 0, -1)
	var spot: Vector3 = ball_pos + to_goal.normalized() * 5.5
	spot.x = ball_pos.x * 0.25 + spot.x * 0.75
	_steer_to(spot)
	p.sprinting = p.global_position.distance_to(spot) > 2.0


func _support(ball, atk: float, target_goal: Vector3, own_goal: Vector3) -> void:
	var ball_pos: Vector3 = ball.global_position
	var want: Vector3 = p.home
	var ball_to_goal: float = target_goal.z - ball_pos.z

	if p.role == "ATT":
		# Attackers attack space: near post when the ball is wide, far post when
		# it comes down the middle, and stay onside of the last defender.
		var side: float = signf(ball_pos.x) if absf(ball_pos.x) > 3.0 else 1.0
		if absf(ball_to_goal) < 38.0:
			want = Vector3(side * 7.5, 0, target_goal.z - atk * 9.0)
		else:
			want = Vector3(p.home.x * 0.85 + ball_pos.x * 0.25, 0, ball_pos.z + atk * 9.0)
	elif p.role == "MID":
		want = Vector3(ball_pos.x * 0.45, 0, ball_pos.z - atk * 12.0)
		if absf(ball_to_goal) < 30.0:
			want.z = target_goal.z - atk * 20.0
	elif p.role == "DEF":
		want = Vector3(p.home.x, 0, own_goal.z + atk * (18.0 + clampf(absf(ball_pos.x) * 0.1, 0.0, 4.0)))
	want.x = clampf(want.x, -26.0, 26.0)
	want.z = clampf(want.z, -48.0, 48.0)
	_steer_to(want)
	p.sprinting = p.global_position.distance_to(want) > 7.0


func _shape(ball, atk: float, own_goal: Vector3, target_goal: Vector3) -> void:
	var want := p.home
	var ball_x: float = ball.global_position.x
	var ball_z: float = ball.global_position.z

	if p.role == "DEF":
		want.x = lerpf(p.home.x, ball_x * 0.55, 0.35)
		want.z = own_goal.z + atk * (16.0 + clampf(absf(ball_x) * 0.12, 0.0, 5.0))
		var mark = _marking_target(want)
		if mark != null:
			var goal_side: Vector3 = (own_goal - mark.global_position)
			goal_side.y = 0.0
			want = mark.global_position + goal_side.normalized() * 1.4
			want.y = 0.0
	elif p.role == "MID":
		want.x = lerpf(p.home.x, ball_x * 0.7, 0.55)
		want.z = own_goal.z + atk * 30.0 + clampf((ball_z - own_goal.z * atk) * 0.12, -8.0, 8.0) * atk
		if signf(ball_z - (own_goal.z * -1.0)) != atk:
			want.z = own_goal.z + atk * 20.0
	else:
		var opp_goal_z: float = target_goal.z
		var progress: float = clampf((ball_z - own_goal.z) * atk / 100.0, -0.4, 0.7)
		want.x = lerpf(p.home.x, -ball_x * 0.25, 0.4)
		want.z = own_goal.z + atk * (30.0 + progress * 20.0)

	want.x = clampf(want.x, -29.0, 29.0)
	want.z = clampf(want.z, -49.0, 49.0)
	_steer_to(want)
	p.sprinting = p.global_position.distance_to(want) > 12.0


func _steer_to(want: Vector3) -> void:
	var offset := Vector3(want.x - p.global_position.x, 0.0, want.z - p.global_position.z)
	for mate in m.team_players(p.team):
		if mate == p:
			continue
		var d: Vector3 = p.global_position - mate.global_position
		d.y = 0.0
		if d.length() < 3.2 and d.length() > 0.01:
			offset += d.normalized() * (3.2 - d.length()) * 0.9
	if offset.length() < 0.7:
		p.move_input = Vector3.ZERO
	else:
		p.move_input = offset


func _keeper(ball, atk: float, own_goal: Vector3) -> void:
	var ball_pos: Vector3 = ball.global_position
	var own_z: float = own_goal.z
	var line_z: float = own_z + atk * 1.2
	var target := Vector3(clampf(ball_pos.x * 0.20, -2.3, 2.3), 0.0, line_z)

	var ball_in_box: bool = absf(ball_pos.z - own_z) < 17.0 and absf(ball_pos.x) < 20.5
	var threat: bool = ball_in_box and (ball_pos.z - own_z) * atk < 17.0

	if threat:
		var rush: float = clampf(1.0 - absf(ball_pos.z - own_z) / 17.0, 0.0, 1.0)
		target = Vector3(ball_pos.x, 0.0, lerpf(line_z, ball_pos.z, rush * 0.85))

	var vz: float = ball.linear_velocity.z
	var heading_to_goal: bool = (own_z - ball_pos.z) * vz > 0.0 or absf(vz) < 0.1
	if heading_to_goal and absf(vz) > 5.0:
		var t: float = (own_z - ball_pos.z) / vz
		if t > 0.0 and t < 1.6:
			var predicted_x: float = ball_pos.x + ball.linear_velocity.x * t
			if absf(predicted_x - p.global_position.x) > 0.7 and p.global_position.distance_to(ball_pos) < 16.0:
				var dive_dir := Vector3(predicted_x - p.global_position.x, 0, 0)
				if p.state == PlayerBody.St.NORMAL and rng.randf() < 0.34:
					p.keeper_dive(dive_dir)
					return

	if p.state != PlayerBody.St.NORMAL and p.state != PlayerBody.St.DIVE:
		return

	_steer_to(target)
	p.sprinting = target.distance_to(p.global_position) > 2.0

	# Claim a high ball that drops into his reach, otherwise play out quickly.
	if ball_in_box and p.ball_distance() < 1.4 and p.state == PlayerBody.St.NORMAL:
		if rng.randf() < 0.65:
			p.pass_to(m.best_outlet(p), 4.0, true)


func _is_chaser(ball) -> bool:
	var predicted: Vector3 = ball.global_position + ball.linear_velocity * 0.35
	predicted.y = 0.0
	var best = null
	var best_d := 1e9
	for mate in m.team_players(p.team):
		if mate.is_keeper or mate.is_user:
			continue
		var d: float = mate.global_position.distance_to(predicted)
		if d < best_d:
			best_d = d
			best = mate
	return best == p


func _is_cover(ball) -> bool:
	# Only the second-closest outfield player covers, and only when the chasing
	# team is defending its own half.
	var own_goal: Vector3 = m.goal_target(1 - p.team)
	if (own_goal.z - ball.global_position.z) * m.attack_sign(p.team) > 45.0:
		return false
	var predicted: Vector3 = ball.global_position + ball.linear_velocity * 0.3
	predicted.y = 0.0
	var first = null
	var second = null
	var first_d := 1e9
	var second_d := 1e9
	for mate in m.team_players(p.team):
		if mate.is_keeper or mate.is_user:
			continue
		var d: float = mate.global_position.distance_to(predicted)
		if d < first_d:
			second_d = first_d
			second = first
			first_d = d
			first = mate
		elif d < second_d:
			second_d = d
			second = mate
	return second == p


func _marking_target(want: Vector3):
	var best = null
	var best_d := 14.0
	for opp in m.team_players(1 - p.team):
		if opp.is_keeper:
			continue
		var d: float = opp.global_position.distance_to(want)
		if d < best_d:
			best_d = d
			best = opp
	return best


func _best_pass_target(atk: float):
	var best = null
	var best_score := -1e9
	for mate in m.team_players(p.team):
		if mate == p:
			continue
		var d: float = p.global_position.distance_to(mate.global_position)
		if d < 4.0 or d > 42.0:
			continue
		var open: float = _nearest_opponent_dist(mate.global_position)
		var forward: float = (mate.global_position.z - p.global_position.z) * atk
		var score: float = forward * 0.55 + open * 1.05 - d * 0.18
		if mate.is_keeper:
			score -= 26.0
		if mate.global_position.z * atk > 45.0:
			score -= 8.0
		if score > best_score:
			best_score = score
			best = mate
	return best


func _running_mate(atk: float):
	var best = null
	var best_score := -1e9
	for mate in m.team_players(p.team):
		if mate == p or mate.is_keeper:
			continue
		var ahead: float = (mate.global_position.z - p.global_position.z) * atk
		if ahead < 6.0:
			continue
		var speed: float = Vector2(mate.velocity.x, mate.velocity.z).length()
		if speed < 3.0:
			continue
		var open: float = _nearest_opponent_dist(mate.global_position)
		var score: float = ahead * 0.5 + open * 0.8
		if score > best_score:
			best_score = score
			best = mate
	return best


func _nearest_opponent(pos: Vector3, max_dist: float = 999.0):
	var best = null
	var best_d := max_dist
	for opp in m.team_players(1 - p.team):
		var d: float = opp.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = opp
	return best


func _nearest_opponent_dist(pos: Vector3) -> float:
	var opp = _nearest_opponent(pos)
	if opp == null:
		return 40.0
	return opp.global_position.distance_to(pos)
