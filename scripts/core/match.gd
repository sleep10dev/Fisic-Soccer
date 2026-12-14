class_name Match
extends Node3D
## Full match: rules, kickoffs, goals, out of bounds, halves, stats, user control.

signal toast(text: String, big: bool)
signal match_finished(result: Dictionary)
signal pause_requested

const HALF_TIMEOUT := 4.0

var config: Dictionary = {}
var stadium: Stadium
var ball: Ball
var players: Array[PlayerBody] = []
var teams: Array = [[], []]
var camera: CameraRig
var controlled: PlayerBody
var possession_player: PlayerBody

var playing := false
var autoplay := false
var finished := false
var state := "kickoff"
var state_timer := 0.0
var clock := 0.0
var half := 1
var half_length := 180.0
var score := [0, 0]
var stats := {
	"possession": [0.0, 0.0],
	"shots": [0, 0],
	"passes": [0, 0],
	"tackles": [0, 0],
}

var attack_signs := [1.0, -1.0]
var user_side := 0
var user_sprint := false
var charging := false
var charge := 0.0
var _stick := Vector2.ZERO
var _stick_basis := Basis.IDENTITY
var _stick_held := false
var _switch_cd := 0.0
var _auto_switch_cd := 0.0
var _goal_lock := 0.0
var _last_shot_team := -1
var _shot_cd := 0.0
var _bounds_grace := 0.0
var _celebrate_t := 0.0

var rules: MatchRules
var _foul_cd := 0.0
var _pending_piece := ""
var _pending_team := 0
var _pending_point := Vector3.ZERO


func setup(cfg: Dictionary) -> void:
	config = cfg
	ragdoll_count = 0
	half_length = float(cfg.get("minutes", 3)) * 60.0
	user_side = 0
	rules = MatchRules.for_difficulty(int(cfg.get("difficulty", Settings.difficulty)))

	stadium = Stadium.new()
	stadium.build(int(Settings.quality))
	add_child(stadium)
	if stadium.weather != null:
		stadium.weather.start_match()

	camera = CameraRig.new()
	add_child(camera)
	camera.setup(attack_signs[0])

	ball = Ball.new()
	add_child(ball)
	ball.global_position = Vector3(0, Ball.RADIUS, 0)

	_spawn_teams(cfg.get("team", 0), cfg.get("opponent", 1))
	_place_formation(0)

	controlled = teams[0][3]
	_set_controlled(controlled)
	camera.tick(0.016, controlled, ball, attack_signs[0])
	Sfx.play("whistle", -4.0)
	toast.emit("COMEÇA O JOGO", false)
	state = "kickoff_hold"
	state_timer = 1.15


func _spawn_teams(club_a: int, club_b: int) -> void:
	var clubs := [club_a, club_b]
	for side in 2:
		for i in Teams.FORMATION.size():
			var f: Dictionary = Teams.FORMATION[i]
			var role: String = f.role
			var local: Vector2 = f.pos
			var p := PlayerBody.new()
			add_child(p)
			p.setup(self, side, clubs[side], role, i, Vector3(local.x, 0, local.y * attack_signs[side]))
			var idx: int = players.size()
			p.brain = Brain.new(p, self, idx)
			players.append(p)
			teams[side].append(p)
			if role == "GK":
				p.set_controlled(false)


func attack_sign(side: int) -> float:
	return attack_signs[side]


func goal_target(side: int) -> Vector3:
	return Vector3(0, 0, 50.0 * attack_signs[side])


func team_players(side: int) -> Array:
	return teams[side]


func players_near(pos: Vector3, radius: float) -> Array:
	var out: Array = []
	for p in players:
		if p.global_position.distance_to(pos) <= radius:
			out.append(p)
	return out


func best_outlet(keeper: PlayerBody) -> Vector3:
	var best: PlayerBody = null
	var best_score := -999.0
	for mate in teams[keeper.team]:
		if mate == keeper:
			continue
		var d: float = keeper.global_position.distance_to(mate.global_position)
		if d > 34.0:
			continue
		var open := 40.0
		for opp in teams[1 - keeper.team]:
			open = minf(open, opp.global_position.distance_to(mate.global_position))
		var score: float = open * 1.2 - absf(mate.global_position.x) * 0.2 - d * 0.1
		if score > best_score:
			best_score = score
			best = mate
	return best.global_position if best != null else Vector3(0, 0, -25.0 * attack_signs[keeper.team])


func _set_controlled(p: PlayerBody) -> void:
	if controlled != null and is_instance_valid(controlled):
		controlled.set_controlled(false)
		controlled.move_input = Vector3.ZERO
	controlled = p
	if controlled != null:
		controlled.set_controlled(not autoplay)
		charging = false
		charge = 0.0


func _physics_process(delta: float) -> void:
	if finished:
		if camera != null:
			camera.tick(delta, controlled, ball, attack_signs[user_side])
		return

	if scoring_state():
		state_timer -= delta
		_celebrate_t += delta
		if camera != null:
			camera.tick(delta, controlled, ball, attack_signs[user_side])
		if state == "kickoff_hold" and state_timer <= 0.0:
			state = "play"
			playing = true
			ball.release()
			Sfx.play("whistle", -8.0)
		elif state == "foul" and state_timer <= 0.0:
			_begin_set_piece(_pending_piece, _pending_team, _pending_point)
		elif in_set_piece() and state_timer <= 0.0:
			_take_set_piece()
		elif state == "goal" and state_timer <= 0.0:
			_kickoff(1 - _goal_team)
		elif state == "halftime" and state_timer <= 0.0:
			_start_second_half()
		elif state == "restart" and state_timer <= 0.0:
			_resume_from_restart()
		return

	if playing:
		clock += delta
		stats.possession[0] += delta if (possession_player != null and possession_player.team == 0) else 0.0
		stats.possession[1] += delta if (possession_player != null and possession_player.team == 1) else 0.0
		if clock >= half_length:
			_end_half()
			return

	_update_possession()
	if controlled != null and controlled.is_user and not autoplay:
		controlled.move_input = _world_move()
	_auto_switch(delta)
	_handle_keyboard(delta)

	if charging and controlled != null:
		charge = minf(1.0, charge + delta * 1.05)

	camera.tick(delta, controlled, ball, attack_signs[user_side])
	_check_bounds(delta)
	_shot_cd = maxf(0.0, _shot_cd - delta)
	_goal_lock = maxf(0.0, _goal_lock - delta)
	_bounds_grace = maxf(0.0, _bounds_grace - delta)
	_foul_cd = maxf(0.0, _foul_cd - delta)


func scoring_state() -> bool:
	return state == "goal" or state == "halftime" or state == "restart" or state == "kickoff_hold" or state == "foul" or in_set_piece()


func in_set_piece() -> bool:
	return state == "free_kick" or state == "penalty" or state == "corner" or state == "throw_in" or state == "goal_kick"


func _handle_keyboard(delta: float) -> void:
	if not (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
			or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)
			or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_L) or Input.is_key_pressed(KEY_X) or Input.is_key_pressed(KEY_TAB)):
		return
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y -= 1.0
	if v.length() > 0.0:
		set_stick(v.normalized())
	user_sprint = Input.is_key_pressed(KEY_SHIFT)
	if Input.is_key_pressed(KEY_K):
		if not charging:
			start_charge()
	elif charging:
		release_shoot()
	if Input.is_action_just_pressed("ui_accept"):
		user_pass()
	if Input.is_action_just_pressed("ui_cancel"):
		pause_requested.emit()


func set_stick(v: Vector2) -> void:
	_stick = v


func _world_move() -> Vector3:
	if camera == null or camera.cam == null:
		return Vector3.ZERO
	if _stick.length() < 0.06:
		_stick_held = false
		return Vector3.ZERO
	# Lock the reference frame when the stick is touched. The camera swings
	# behind the player while running, so reading its basis every frame would
	# feed back into the input and make the character spin in circles.
	if not _stick_held:
		_stick_held = true
		_stick_basis = camera.cam.global_transform.basis
	var b: Basis = _stick_basis
	var right := Vector3(b.x.x, 0.0, b.x.z).normalized()
	var fwd := Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	# Screen space grows downwards, so a stick pushed up is negative on Y.
	var move := right * _stick.x + fwd * (-_stick.y)
	if move.length() > 1.0:
		move = move.normalized()
	return move


func start_charge() -> void:
	if controlled == null:
		return
	charging = true
	charge = 0.0


func release_shoot() -> void:
	if not charging:
		return
	charging = false
	if controlled == null:
		return
	var goal := goal_target(user_side)
	var aim := goal - controlled.global_position
	aim.y = 0.0
	aim.x += _stick.x * 5.0 * absf(goal.z - controlled.global_position.z) / 30.0
	var power: float = 15.0 + charge * 14.0
	var lift: float = 0.07 + charge * 0.20
	if controlled.kick(aim.normalized(), power, lift, 7.0):
		_last_shot_team = user_side
		camera.add_shake(0.08)
	charge = 0.0


func user_pass() -> void:
	if controlled == null:
		return
	if controlled.state != PlayerBody.St.NORMAL:
		return
	var aim := _world_move()
	if aim.length() < 0.2:
		aim = controlled.facing()
	var target := _best_user_pass_target(aim)
	if target != null:
		var dist: float = controlled.global_position.distance_to(target.global_position)
		controlled.pass_to(target.global_position + target.velocity * 0.25, 0.0, dist > 26.0)
		_auto_switch_cd = 0.45
	else:
		controlled.kick(aim, 11.0, 0.10, 2.0)


func _best_user_pass_target(aim: Vector3) -> PlayerBody:
	var best: PlayerBody = null
	var best_score := -999.0
	for mate in teams[user_side]:
		if mate == controlled or mate.is_keeper:
			continue
		var d: Vector3 = mate.global_position - controlled.global_position
		d.y = 0.0
		var dist := d.length()
		if dist < 1.5 or dist > 42.0:
			continue
		var align: float = aim.normalized().dot(d.normalized())
		if align < -0.15:
			continue
		var open := 40.0
		for opp in teams[1 - user_side]:
			open = minf(open, opp.global_position.distance_to(mate.global_position))
		var score: float = align * 12.0 + open * 0.5 - dist * 0.08
		if mate.global_position.z * attack_signs[user_side] > 48.0:
			score -= 20.0
		if score > best_score:
			best_score = score
			best = mate
	return best


func user_tackle() -> void:
	if controlled != null:
		controlled.start_slide()


func user_switch() -> void:
	if _switch_cd > 0.0:
		return
	_switch_cd = 0.25
	var pool: Array = []
	for p in teams[user_side]:
		if not p.is_keeper:
			pool.append(p)
	pool.sort_custom(func(a, b): return a.ball_distance() < b.ball_distance())
	if controlled == null:
		_set_controlled(pool[0])
		return
	var idx := pool.find(controlled)
	_set_controlled(pool[(idx + 1) % pool.size()])
	Sfx.play("ui", -12.0, 1.2)


func _auto_switch(delta: float) -> void:
	_switch_cd = maxf(0.0, _switch_cd - delta)
	_auto_switch_cd = maxf(0.0, _auto_switch_cd - delta)
	if controlled == null or _auto_switch_cd > 0.0:
		return
	var best: PlayerBody = null
	var best_d := 999.0
	for p in teams[user_side]:
		if p.is_keeper:
			continue
		var d: float = p.ball_distance()
		if d < best_d:
			best_d = d
			best = p
	if best == null or best == controlled:
		return

	var opponent_has_ball: bool = possession_player != null and possession_player.team != user_side
	if opponent_has_ball or possession_player == null:
		if controlled.ball_distance() > best_d + 4.5 and controlled.ball_distance() > 7.0:
			_set_controlled(best)
			_auto_switch_cd = 0.4
	elif possession_player.team == user_side and possession_player != controlled:
		if controlled.ball_distance() > 5.0:
			_set_controlled(possession_player)
			_auto_switch_cd = 0.35


func _update_possession() -> void:
	var best: PlayerBody = null
	var best_d := 1.6
	for p in players:
		if p.possession and p.ball_distance() < best_d:
			best_d = p.ball_distance()
			best = p
	possession_player = best


func _check_bounds(delta: float) -> void:
	if not playing or _goal_lock > 0.0:
		return
	var pos: Vector3 = ball.global_position

	if pos.y < -2.0:
		ball.reset_to(Vector3(0, Ball.RADIUS, 0))
		return

	if absf(pos.z) > 50.25 and absf(pos.x) < 3.72 and pos.y < 2.55:
		var line_sign: float = signf(pos.z)
		var scoring_side := 0 if attack_signs[0] == line_sign else 1
		_goal(scoring_side)
		return

	if absf(pos.x) > 32.35:
		_sideline_out(pos)
		return
	if absf(pos.z) > 50.35:
		_goal_line_out(pos)
		return


func _goal(side: int) -> void:
	score[side] += 1
	_goal_team = side
	playing = false
	state = "goal"
	state_timer = 3.4
	charge = 0.0
	charging = false
	ball.hold()
	ball.global_position = Vector3(clampf(ball.global_position.x, -3.0, 3.0), 0.4, signf(ball.global_position.z) * 51.0)
	Sfx.play("goal", 2.0)
	Sfx.buzz(120)
	camera.add_shake(0.35)
	toast.emit("GOL!", true)
	for p in teams[side]:
		p.celebrate()
	for p in teams[1 - side]:
		p.move_input = Vector3.ZERO
		p.sprinting = false
	_celebrate_t = 0.0


var _goal_team := 0


func _sideline_out(pos: Vector3) -> void:
	var side_x: float = signf(pos.x)
	if side_x == 0.0:
		side_x = 1.0
	var last: int = ball.last_touch_team
	if rules != null and rules.throw_ins:
		var team: int = 1 - last if last >= 0 else user_side
		_begin_set_piece("throw_in", team, Vector3(side_x * 31.7, Ball.RADIUS, clampf(pos.z, -49.0, 49.0)))
		return
	_keep_ball_in(true)


func _goal_line_out(pos: Vector3) -> void:
	var line_sign: float = signf(pos.z)
	if line_sign == 0.0:
		line_sign = 1.0
	var attacking: int = 0 if attack_signs[0] == line_sign else 1
	var defending: int = 1 - attacking
	var last: int = ball.last_touch_team
	if last == defending:
		if rules != null and rules.corners:
			var corner_x: float = 31.45 * (1.0 if pos.x >= 0.0 else -1.0)
			_begin_set_piece("corner", attacking, Vector3(corner_x, Ball.RADIUS, line_sign * 49.25))
		else:
			_keep_ball_in(false)
		return
	if rules != null:
		_begin_set_piece("goal_kick", defending, Vector3(0.0, Ball.RADIUS, line_sign * 44.4))
	else:
		_keep_ball_in(false)


func _keep_ball_in(reflect_x: bool) -> void:
	var pos: Vector3 = ball.global_position
	var v: Vector3 = ball.linear_velocity
	if reflect_x:
		ball.global_position = Vector3(clampf(pos.x, -31.85, 31.85), pos.y, pos.z)
		v.x = -v.x * 0.55
	else:
		ball.global_position = Vector3(pos.x, pos.y, clampf(pos.z, -49.85, 49.85))
		v.z = -v.z * 0.55
	ball.linear_velocity = v
	ball.angular_velocity *= 0.8
	ball.sleeping = false
	_bounds_grace = 0.35
	if Vector2(v.x, v.z).length() > 2.0:
		Sfx.play("bounce", -11.0, 1.05)


# --- Referee and set pieces ----------------------------------------------

func team_short(side: int) -> String:
	var club: int = int(config.get("team", 0)) if side == 0 else int(config.get("opponent", 1))
	return Teams.TEAMS[clampi(club, 0, Teams.TEAMS.size() - 1)].short


func piece_name(kind: String) -> String:
	match kind:
		"penalty":
			return "PÊNALTI!"
		"corner":
			return "ESCANTEIO"
		"throw_in":
			return "LATERAL"
		"goal_kick":
			return "TIRO DE META"
		"free_kick":
			return "FALTA"
	return "BOLA PARADA"


func on_tackle_foul(offender: PlayerBody, victim: PlayerBody) -> void:
	if rules == null or not rules.slide_is_foul:
		return
	_whistle_foul(offender, victim, victim.global_position)


func on_contact_foul(offender: PlayerBody, victim: PlayerBody, rel_speed: float) -> void:
	if rules == null or not rules.fouls or rel_speed < rules.contact_threshold:
		return
	_whistle_foul(offender, victim, victim.global_position)


func _whistle_foul(offender: PlayerBody, victim: PlayerBody, at: Vector3) -> void:
	if not playing or state != "play" or _foul_cd > 0.0 or rules == null or not rules.fouls:
		return
	if offender == null or victim == null:
		return
	_foul_cd = 3.0
	playing = false
	charge = 0.0
	charging = false
	var spot := Vector3(clampf(at.x, -31.0, 31.0), Ball.RADIUS, clampf(at.z, -49.0, 49.0))
	var in_box: bool = _in_penalty_area(spot, offender.team)
	_pending_team = 1 - offender.team
	_pending_piece = "free_kick"
	if in_box:
		if rules.penalties:
			_pending_piece = "penalty"
		else:
			spot = _outside_box_point(spot, offender.team)
	_pending_point = spot
	ball.hold()
	ball.reset_to(spot)
	state = "foul"
	state_timer = 1.25
	for p in players:
		p.move_input = Vector3.ZERO
		p.sprinting = false
	toast.emit("FALTA PARA %s" % team_short(_pending_team), false)
	Sfx.play("whistle", -4.0)
	camera.add_shake(0.12)


func _in_penalty_area(pos: Vector3, defending_team: int) -> bool:
	var d: float = attack_signs[defending_team]
	var depth: float = (pos.z - (-d * 50.0)) * d
	return absf(pos.x) <= 20.16 and depth >= 0.0 and depth <= 16.5


func _outside_box_point(pos: Vector3, defending_team: int) -> Vector3:
	var d: float = attack_signs[defending_team]
	return Vector3(clampf(pos.x, -19.0, 19.0), Ball.RADIUS, -d * (50.0 - 17.4))


func _begin_set_piece(kind: String, team: int, point: Vector3) -> void:
	if kind == "":
		_resume_play()
		return
	playing = false
	charge = 0.0
	charging = false
	_pending_piece = ""
	var duration := 2.1
	match kind:
		"penalty":
			point = Vector3(0.0, Ball.RADIUS, attack_signs[team] * 39.0)
			duration = 2.8
		"corner":
			duration = 2.4
		"throw_in":
			duration = 1.8
		"goal_kick":
			duration = 1.9
		_:
			duration = 2.0
	state = kind
	state_timer = duration
	ball.hold()
	ball.reset_to(point)
	ball.last_touch_team = team
	_layout_set_piece(kind, team, point)
	toast.emit("%s — %s" % [piece_name(kind), team_short(team)], kind == "penalty")
	Sfx.play("whistle", -7.0)


func _resume_play() -> void:
	state = "play"
	playing = true
	ball.release()
	Sfx.play("whistle", -10.0)


func _formation_home(team: int, idx: int) -> Vector3:
	var f: Dictionary = Teams.FORMATION[idx % Teams.FORMATION.size()]
	return Vector3(f.pos.x, 0.0, f.pos.y * attack_signs[team])


func _pick_taker(kind: String, team: int, point: Vector3) -> PlayerBody:
	var roster: Array = teams[team]
	if roster.is_empty():
		return null
	if kind == "goal_kick":
		return roster[0]
	if kind == "penalty":
		return roster[mini(4, roster.size() - 1)]
	var best: PlayerBody = roster[1] if roster.size() > 1 else roster[0]
	var best_d := 1e9
	for i in range(1, roster.size()):
		var p: PlayerBody = roster[i]
		if p.is_keeper:
			continue
		var d: float = p.global_position.distance_to(point)
		if d < best_d:
			best_d = d
			best = p
	return best


func _layout_set_piece(kind: String, team: int, point: Vector3) -> void:
	var atk: float = attack_signs[team]
	var inward := Vector3(0.0, 0.0, -atk)
	var taker := _pick_taker(kind, team, point)
	var taker_pos: Vector3 = point + inward * 1.15
	if kind == "throw_in":
		taker_pos = point + Vector3(signf(point.x) * 0.9, 0.0, 0.0)
	elif kind == "corner":
		taker_pos = point + Vector3(-signf(point.x) * 0.85, 0.0, -signf(point.z) * 0.85)
	elif kind == "penalty":
		taker_pos = point + inward * 1.1
	elif kind == "goal_kick":
		taker_pos = point + inward * 0.9

	for p in players:
		var idx: int = teams[p.team].find(p)
		var slot: Vector3 = _set_piece_slot(kind, p, idx, team, atk, point)
		p.global_position = Vector3(clampf(slot.x, -31.0, 31.0), 0.0, clampf(slot.z, -49.0, 49.0))
		p.home = _formation_home(p.team, idx)
		p.velocity = Vector3.ZERO
		p.move_input = Vector3.ZERO
		p.sprinting = false
		p.clear_ragdoll()
		p.state = PlayerBody.St.NORMAL
		p.state_timer = 0.0

	if taker != null:
		taker.global_position = Vector3(clampf(taker_pos.x, -31.2, 31.2), 0.0, clampf(taker_pos.z, -49.6, 49.6))
		taker.home = taker_pos
		taker.velocity = Vector3.ZERO
		taker.move_input = Vector3.ZERO
		if taker.team == user_side and not autoplay and not taker.is_keeper:
			_set_controlled(taker)


func _set_piece_slot(kind: String, p: PlayerBody, idx: int, taking_team: int, atk: float, point: Vector3) -> Vector3:
	var taking: bool = p.team == taking_team
	var goal_z: float = atk * 50.0
	var own_dir: float = attack_signs[p.team]
	if p.is_keeper:
		if not taking and kind != "goal_kick" and kind != "throw_in":
			if kind == "corner":
				return Vector3(-signf(point.x) * 1.5, 0.0, goal_z - atk * 1.0)
			return Vector3(0.0, 0.0, goal_z - atk * 0.7)
		return _formation_home(p.team, idx)

	match kind:
		"penalty":
			var xs: Array[float] = [-22.0, -11.0, 11.0, 22.0]
			return Vector3(xs[idx % 4], 0.0, goal_z - atk * 22.0)
		"corner":
			if taking:
				match idx:
					1:
						return Vector3(-5.5, 0.0, goal_z - atk * 8.5)
					2:
						return Vector3(4.5, 0.0, goal_z - atk * 6.5)
					3:
						return Vector3(0.5, 0.0, goal_z - atk * 3.2)
					_:
						return Vector3(-1.0, 0.0, goal_z - atk * 19.0)
			match idx:
				1:
					return Vector3(-4.0, 0.0, goal_z - atk * 5.2)
				2:
					return Vector3(3.5, 0.0, goal_z - atk * 7.5)
				3:
					return Vector3(-1.2, 0.0, goal_z - atk * 2.4)
				_:
					return Vector3(14.0, 0.0, goal_z - atk * 20.0)
		"throw_in":
			if taking:
				match idx:
					1:
						return Vector3(point.x - signf(point.x) * 5.0, 0.0, point.z + own_dir * 5.0)
					2:
						return Vector3(point.x - signf(point.x) * 2.0, 0.0, point.z - own_dir * 6.0)
					3:
						return Vector3(point.x - signf(point.x) * 9.0, 0.0, point.z + own_dir * 9.0)
					_:
						return Vector3(point.x - signf(point.x) * 13.0, 0.0, point.z + own_dir * 2.0)
			return Vector3(point.x - signf(point.x) * 6.0, 0.0, point.z + own_dir * (2.0 + idx))
		"free_kick":
			if not taking and idx <= 3:
				var to_goal: Vector3 = Vector3(0.0, 0.0, goal_z) - point
				to_goal.y = 0.0
				if to_goal.length() < 0.5:
					to_goal = Vector3(0.0, 0.0, atk)
				var wdir: Vector3 = to_goal.normalized()
				var side := Vector3(-wdir.z, 0.0, wdir.x)
				return point + wdir * 2.9 + side * float(idx - 2) * 0.85
			if taking and idx <= 2 and absf(point.z) > 18.0:
				return Vector3(point.x * 0.5, 0.0, goal_z - atk * (9.0 + idx * 4.0))
			return _formation_home(p.team, idx)
		"goal_kick":
			if taking:
				var lane: float = [-18.0, -6.0, 6.0, 18.0][idx % 4]
				return Vector3(lane, 0.0, own_dir * 16.0)
			var back: float = [-14.0, 0.0, 14.0, 24.0][idx % 4]
			return Vector3(back, 0.0, -own_dir * 8.0)
	return _formation_home(p.team, idx)


func _nearest_teammate_to_ball(team: int) -> PlayerBody:
	var best: PlayerBody = null
	var best_d := 1e9
	for p in teams[team]:
		var d: float = p.global_position.distance_to(ball.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _best_outlet_player(team: int) -> PlayerBody:
	var best: PlayerBody = null
	var best_score := -1e9
	var atk: float = attack_signs[team]
	for mate in teams[team]:
		if mate.is_keeper:
			continue
		var open := 40.0
		for opp in teams[1 - team]:
			open = minf(open, opp.global_position.distance_to(mate.global_position))
		var score: float = open * 1.1 + mate.global_position.z * atk * 0.25
		if score > best_score:
			best_score = score
			best = mate
	return best


func _launch(taker: PlayerBody, target: Vector3, power: float, lift: float) -> void:
	var team: int = taker.team if taker != null else user_side
	var dir: Vector3 = target - ball.global_position
	dir.y = 0.0
	if dir.length() < 0.4:
		dir = Vector3(0.0, 0.0, attack_signs[team])
	ball.release()
	ball.kick(dir.normalized(), power, lift, 1.5, team, taker)
	if taker != null:
		taker.state = PlayerBody.St.KICK
		taker.state_timer = 0.28
		taker.kick_cooldown = 0.4
		taker.ball_kicked.emit()
		if taker == controlled:
			charging = false
			charge = 0.0
	Sfx.play("kick", -2.0, 1.0)
	camera.add_shake(0.05)


func _take_set_piece() -> void:
	var kind := state
	var team: int = clampi(ball.last_touch_team, 0, 1)
	var taker := _nearest_teammate_to_ball(team)
	state = "play"
	playing = true
	match kind:
		"penalty":
			var aim := Vector3(randf_range(1.9, 3.1) * (1.0 if randf() < 0.5 else -1.0), 0.6, attack_signs[team] * 50.0)
			_launch(taker, aim, 24.0, 0.07)
		"corner":
			var box_point := Vector3(randf_range(-5.5, 5.5), 0.0, attack_signs[team] * 41.5)
			_launch(taker, box_point, 17.5, 0.52)
		"throw_in":
			var mate := _best_outlet_player(team)
			var target: Vector3 = mate.global_position if mate != null else Vector3(0.0, 0.0, attack_signs[team] * 10.0)
			_launch(taker, target, 10.5, 0.30)
		"goal_kick":
			_launch(taker, Vector3(randf_range(-16.0, 16.0), 0.0, attack_signs[team] * 6.0), 22.0, 0.42)
		_:
			var goal := Vector3(0.0, 0.8, attack_signs[team] * 50.0)
			var dist: float = ball.global_position.distance_to(goal)
			if dist < 31.0:
				_launch(taker, Vector3(randf_range(-2.4, 2.4), 0.7, attack_signs[team] * 50.0), 23.0, 0.18)
			else:
				var mate := _best_outlet_player(team)
				var target: Vector3 = mate.global_position if mate != null else Vector3(0.0, 0.0, attack_signs[team] * 25.0)
				_launch(taker, target, 15.0, 0.34)
	ball.last_touch_team = team
	Sfx.play("whistle", -10.0)


func _resume_from_restart() -> void:
	_resume_play()


func _end_half() -> void:
	playing = false
	state = "halftime"
	state_timer = 3.2
	ball.hold()
	Sfx.play("whistle_long", 0.0)
	if half == 1:
		toast.emit("INTERVALO", true)
	else:
		_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	playing = false
	state = "fulltime"
	ball.hold()
	Sfx.play("whistle_long", 0.0)
	var total: float = maxf(0.001, stats.possession[0] + stats.possession[1])
	var result := {
		"score": [score[0], score[1]],
		"possession": [stats.possession[0] / total, stats.possession[1] / total],
		"shots": stats.shots.duplicate(),
		"passes": stats.passes.duplicate(),
		"club_a": config.get("team", 0),
		"club_b": config.get("opponent", 1),
	}
	match_finished.emit(result)


func _start_second_half() -> void:
	half = 2
	clock = 0.0
	attack_signs = [-attack_signs[0], -attack_signs[1]]
	toast.emit("SEGUNDO TEMPO", false)
	_kickoff(1)


func _kickoff(kick_team: int) -> void:
	state = "kickoff_hold"
	state_timer = 1.15
	playing = false
	charge = 0.0
	charging = false
	ball.hold()
	_place_formation(kick_team)


var _kick_team := 0


func _place_formation(kick_team: int) -> void:
	_kick_team = kick_team
	ball.reset_to(Vector3.ZERO)
	ball.last_touch_team = kick_team
	var i := 0
	for p in players:
		var f: Dictionary = Teams.FORMATION[i % Teams.FORMATION.size()]
		var local: Vector2 = f.pos
		var atk: float = attack_signs[p.team]
		var pos := Vector3(local.x, 0.0, local.y * atk)
		if i % 5 == 4 and p.team == kick_team:
			pos = Vector3(0.9, 0, -1.0 * atk)
		p.global_position = pos
		p.home = Vector3(local.x, 0, local.y * atk)
		p.velocity = Vector3.ZERO
		p.move_input = Vector3.ZERO
		p.sprinting = false
		p.clear_ragdoll()
		p.state = PlayerBody.St.NORMAL
		p.state_timer = 0.0
		p.stamina = maxf(p.stamina, 35.0)
		if p.is_user:
			p.stamina = 100.0
		i += 1

	var candidate: PlayerBody = null
	for p in teams[kick_team]:
		if p.role == "ATT":
			candidate = p
	if candidate == null:
		candidate = teams[kick_team][3]
	if kick_team == user_side:
		_set_controlled(candidate)
	camera.snap()

	state = "kickoff_hold"
	state_timer = 1.15


func register_kick(player: PlayerBody, power: float) -> void:
	if power >= 14.0:
		stats.shots[player.team] += 1
	else:
		stats.passes[player.team] += 1


func register_tackle(team: int) -> void:
	stats.tackles[team] += 1


var ragdoll_count := 0
const MAX_RAGDOLLS := 3


func can_spawn_ragdoll() -> bool:
	return ragdoll_count < MAX_RAGDOLLS


func on_ragdoll(player: PlayerBody) -> void:
	ragdoll_count += 1
	camera.add_shake(0.18)
	if player == controlled:
		charge = 0.0
		charging = false


func on_ragdoll_end() -> void:
	ragdoll_count = maxi(0, ragdoll_count - 1)


func clock_text() -> String:
	var remaining: float = maxf(0.0, half_length - clock)
	var m := int(remaining) / 60
	var s := int(remaining) % 60
	return "%02d:%02d" % [m, s]


func possession_team() -> int:
	if possession_player == null:
		return -1
	return possession_player.team
