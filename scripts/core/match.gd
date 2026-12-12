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


func setup(cfg: Dictionary) -> void:
	config = cfg
	ragdoll_count = 0
	half_length = float(cfg.get("minutes", 3)) * 60.0
	user_side = 0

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


func scoring_state() -> bool:
	return state == "goal" or state == "halftime" or state == "restart" or state == "kickoff_hold"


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
	var move := right * _stick.x + fwd * _stick.y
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

	if absf(pos.x) > 32.35 or absf(pos.z) > 50.35:
		_ball_out(pos)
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


func _ball_out(pos: Vector3) -> void:
	playing = false
	charge = 0.0
	charging = false
	ball.hold()

	if absf(pos.x) > 32.35:
		var side_x: float = signf(pos.x)
		var team: int = 1 - ball.last_touch_team if ball.last_touch_team >= 0 else 0
		var point := Vector3(side_x * 31.6, Ball.RADIUS, clampf(pos.z, -49.0, 49.0))
		_restart_at(point, team, "LATERAL")
		return

	var line_sign: float = signf(pos.z)
	var attacking: int = 0 if attack_signs[0] == line_sign else 1
	var defending: int = 1 - attacking
	if ball.last_touch_team == defending:
		var corner_x: float = 31.4 * (1.0 if pos.x >= 0.0 else -1.0)
		_restart_at(Vector3(corner_x, Ball.RADIUS, line_sign * 49.2), attacking, "ESCANTEIO")
	else:
		var goal_kick_z: float = line_sign * 44.5
		_restart_at(Vector3(0, Ball.RADIUS, goal_kick_z), defending, "TIRO DE META")


func _restart_at(point: Vector3, team: int, label: String) -> void:
	state = "restart"
	state_timer = 1.5
	ball.reset_to(point)
	ball.last_touch_team = team
	toast.emit(label, false)
	var taker: PlayerBody = null
	var best := 999.0
	for p in teams[team]:
		if p.is_keeper:
			continue
		var d: float = p.global_position.distance_to(point)
		if d < best:
			best = d
			taker = p
	if taker != null:
		var dir: Vector3 = Vector3(0, 0, 0) - point
		dir.y = 0.0
		if dir.length() < 0.1:
			dir = Vector3(0, 0, attack_signs[team])
		taker.global_position = point + dir.normalized() * 1.0
		taker.velocity = Vector3.ZERO
		taker.state = PlayerBody.St.NORMAL
		if team == user_side:
			_set_controlled(taker)
	state_timer = 1.35


func _resume_from_restart() -> void:
	state = "play"
	playing = true
	ball.release()
	Sfx.play("whistle", -10.0)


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
