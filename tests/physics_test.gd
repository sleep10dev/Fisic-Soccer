extends Node

var m: Match
var failures: Array[String] = []


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	# Physics only: the referee has its own suite, keep play uninterrupted here.
	m.rules.fouls = false
	await get_tree().create_timer(1.5).timeout
	_test_characters()
	await _test_movement()
	await _test_ragdolls()
	await _test_walls()
	await _test_drop()
	await _test_cap()
	print("PHYSICS ", "OK" if failures.is_empty() else "FAIL")
	for f in failures:
		print("  FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_characters() -> void:
	var ids := {}
	var speeds := {}
	for p in m.players:
		if p.char_root == null or p.char_anim == null or p.char_skel == null:
			failures.append("player without character rig")
			continue
		ids[str(p.character.get("id", "?"))] = true
		speeds[p.speed_mult] = true
		if p.char_anim.current_animation == "":
			failures.append("character without animation")
	print("characters in match: %d, speed profiles: %d" % [ids.size(), speeds.size()])
	if ids.size() < 8:
		failures.append("only %d of 8 characters on the pitch" % ids.size())
	if speeds.size() < 4:
		failures.append("character stats not varied: %d" % speeds.size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _test_movement() -> void:
	var p: PlayerBody = m.teams[0][3]
	p.brain = null
	p.global_position = Vector3(22, 0, 22)
	p.velocity = Vector3.ZERO
	p.state = PlayerBody.St.NORMAL
	p.state_timer = 0.0
	p.move_input = Vector3(1, 0, 0)
	p.sprinting = true
	p.stamina = 100.0
	await _frames(90)
	var top := Vector2(p.velocity.x, p.velocity.z).length()
	print("walk/run speed after 1.5s: %.2f" % top)
	if top < 6.5 or top > 9.2:
		failures.append("run speed out of range: %.2f" % top)

	p.move_input = Vector3.ZERO
	p.sprinting = false
	var stop_frames := 0
	while Vector2(p.velocity.x, p.velocity.z).length() > 0.4 and stop_frames < 60:
		await get_tree().physics_frame
		stop_frames += 1
	print("stop frames: %d" % stop_frames)
	if stop_frames > 35:
		failures.append("stopping too slow: %d frames" % stop_frames)

	p.move_input = Vector3(-1, 0, 0)
	await _frames(45)
	var reverse := p.velocity.x
	print("reverse speed after 0.75s: %.2f" % reverse)
	if reverse > -1.0:
		failures.append("reverse too slow: %.2f" % reverse)
	p.move_input = Vector3.ZERO


func _test_ragdolls() -> void:
	var base_total := 0.0
	for i in 60:
		await get_tree().physics_frame
		base_total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("baseline physics CPU: %.2f ms" % (base_total / 60.0 * 1000.0))
	var candidates: Array[PlayerBody] = []
	for p in m.players:
		if p.ragdoll == null and not p.is_keeper:
			candidates.append(p)
		if candidates.size() == 4:
			break
	if candidates.size() < 4:
		failures.append("not enough players for ragdoll batch")
		return
	var dirs := [Vector3(1, 0, 0), Vector3(-1, 0, 0.4), Vector3(0.4, 0, 1), Vector3(-0.6, 0, -1)]
	for i in candidates.size():
		candidates[i].receive_push(dirs[i], 6.2)
	await _frames(30)
	var ragdolls: Array[Ragdoll] = []
	for p in candidates:
		if p.ragdoll != null:
			ragdolls.append(p.ragdoll)
	print("active ragdolls: %d (budget %d)" % [ragdolls.size(), m.ragdoll_count])
	if ragdolls.size() != 3 or m.ragdoll_count > 3:
		failures.append("ragdoll budget mismatch: %d active, %d counted" % [ragdolls.size(), m.ragdoll_count])
	for r in ragdolls:
		var low: float = r.lowest_point()
		var spine: float = r.parts.torso.global_position.distance_to(r.parts.pelvis.global_position)
		print("  ragdoll low_y=%.3f spine=%.2f settled=%s" % [low, spine, str(r.is_settled())])
		if low < -0.12:
			failures.append("ragdoll part under pitch: %.3f" % low)
		if spine > 0.75 or spine < 0.15:
			failures.append("spine joint separated: %.2f" % spine)
	await _frames(60)
	var frames := 0
	var phys_total := 0.0
	while frames < 120:
		await get_tree().physics_frame
		phys_total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		frames += 1
	var phys_ms := phys_total / float(frames) * 1000.0
	print("physics CPU with ragdolls: %.2f ms" % phys_ms)
	if phys_ms > 45.0:
		failures.append("physics CPU collapsed: %.2f ms" % phys_ms)
	await get_tree().create_timer(2.5).timeout
	for p in candidates:
		if p.ragdoll != null:
			failures.append("ragdoll did not recover on %d" % p.team)


func _test_drop() -> void:
	var p: PlayerBody = m.teams[0][1]
	p.brain = null
	p.global_position = Vector3(-24, 3.0, -24)
	p.velocity = Vector3.ZERO
	await get_tree().physics_frame
	p._knock_down(Vector3(0.5, 0, 1), 5.5)
	await _frames(90)
	if p.ragdoll == null:
		failures.append("high drop ragdoll disappeared early")
		return
	var low: float = p.ragdoll.lowest_point()
	var spine: float = p.ragdoll.parts.torso.global_position.distance_to(p.ragdoll.parts.pelvis.global_position)
	print("drop low_y=%.3f spine=%.2f" % [low, spine])
	if low < -0.15:
		failures.append("ragdoll tunnelled through pitch: %.3f" % low)
	if spine > 0.75:
		failures.append("spine separated after drop: %.2f" % spine)
	p.clear_ragdoll()


func _test_walls() -> void:
	var p: PlayerBody = m.teams[0][2]
	p.brain = null
	p.global_position = Vector3(35.0, 0, 20.0)
	p.velocity = Vector3(9, 0, 0)
	p.state = PlayerBody.St.NORMAL
	p.move_input = Vector3(1, 0, 0)
	p.sprinting = true
	await _frames(45)
	print("wall x after push: %.2f" % p.global_position.x)
	if p.global_position.x > 38.2:
		failures.append("player crossed boundary: %.2f" % p.global_position.x)
	if p.global_position.y < -0.5:
		failures.append("player fell through ground at boundary")
	p.move_input = Vector3.ZERO


func _test_cap() -> void:
	await get_tree().create_timer(1.0).timeout
	print("ragdoll budget after recovery: %d" % m.ragdoll_count)
	if m.ragdoll_count != 0:
		failures.append("ragdoll budget leaked: %d" % m.ragdoll_count)
