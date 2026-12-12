extends Node
## Full-match simulation at each difficulty. Checks that the match reaches the
## final whistle and that no disabled rule ever interrupts play.

var m: Match
var counts := {}
var _state_time := 0.0
var _last_state := ""
var stuck := false


func _ready() -> void:
	for d in [0, 1, 2]:
		await _run(d)
	print("SIM DONE")
	get_tree().quit()


func _run(d: int) -> void:
	counts = {"FALTA": 0, "PÊNALTI": 0, "ESCANTEIO": 0, "LATERAL": 0, "TIRO DE META": 0, "GOL": 0}
	stuck = false
	_state_time = 0.0
	_last_state = ""
	Settings.difficulty = d
	if m != null and is_instance_valid(m):
		m.queue_free()
		await get_tree().process_frame
	m = Match.new()
	add_child(m)
	m.toast.connect(_on_toast)
	var finished := [false]
	m.match_finished.connect(func(_r: Dictionary) -> void: finished[0] = true)
	m.autoplay = true
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": d})
	Engine.time_scale = 4.0

	var start := Time.get_ticks_msec()
	while not finished[0] and Time.get_ticks_msec() - start < 150000:
		await get_tree().physics_frame
		if m.state != _last_state:
			_last_state = m.state
			_state_time = 0.0
		if m.state == "foul" or m.in_set_piece():
			_state_time += get_physics_process_delta_time()
			if _state_time > 12.0:
				stuck = true
	Engine.time_scale = 1.0

	var ok_state: bool = finished[0] and not stuck
	print("difficulty %d finished=%s stuck=%s score=%s events=%s" % [d, str(finished[0]), str(stuck), str(m.score), str(counts)])
	if d == 0:
		if counts["FALTA"] + counts["PÊNALTI"] + counts["ESCANTEIO"] + counts["LATERAL"] > 0:
			print("FAIL: easy whistled a disabled rule")
		elif not ok_state:
			print("FAIL: easy match did not finish cleanly")
		else:
			print("EASY OK")
	elif d == 1:
		if counts["PÊNALTI"] + counts["LATERAL"] > 0:
			print("FAIL: normal used a disabled rule")
		elif not ok_state:
			print("FAIL: normal match did not finish cleanly")
		else:
			print("NORMAL OK")
	else:
		if not ok_state:
			print("FAIL: hard match did not finish cleanly")
		else:
			print("HARD OK")


func _on_toast(text: String, _big: bool) -> void:
	for key in counts.keys():
		if key in text:
			counts[key] += 1
