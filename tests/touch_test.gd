extends Node
## Touch input regression: stick, multitouch holds, drag-off cancel and the
## charged shot hand-off.

var failures: Array[String] = []
var tc: TouchControls
var events: Array[String] = []
var released_charge := -1.0


func _ready() -> void:
	var root := Control.new()
	root.size = Vector2(1280, 720)
	add_child(root)
	tc = TouchControls.new()
	root.add_child(tc)
	tc.size = Vector2(1280, 720)
	await get_tree().process_frame
	tc.pass_pressed.connect(func() -> void: events.append("pass"))
	tc.sprint_changed.connect(func(v: bool) -> void: events.append("sprint:%s" % str(v)))
	tc.tackle_pressed.connect(func() -> void: events.append("tackle"))
	tc.shoot_started.connect(func() -> void: events.append("shoot_start"))
	tc.shoot_released.connect(func(c: float) -> void: released_charge = c)
	tc.switch_pressed.connect(func() -> void: events.append("switch"))

	# --- stick: diagonal full deflection -----------------------------------
	var origin: Vector2 = tc._button_pos("stick")
	_touch(1, origin, true)
	_drag(1, origin + Vector2(90.0, 90.0))
	_check("diagonal magnitude", absf(tc.stick_vec.length() - 1.0) < 0.08, str(tc.stick_vec.length()))
	_check("diagonal direction", tc.stick_vec.x > 0.0 and tc.stick_vec.y > 0.0, str(tc.stick_vec))
	_touch(1, origin, false)
	_check("stick cleared", tc.stick_vec.length() < 0.001, str(tc.stick_vec))

	# --- multitouch: sprint with one finger, pass with another -------------
	events.clear()
	var sprint_pos: Vector2 = tc._button_pos("sprint")
	var pass_pos: Vector2 = tc._button_pos("pass")
	_touch(2, sprint_pos, true)
	_touch(3, pass_pos, true)
	_check("sprint on", events.has("sprint:true"), str(events))
	_check("pass fired", events.has("pass"), str(events))
	_touch(2, sprint_pos, false)
	_check("sprint held by second finger or released once", events.count("sprint:false") <= 1, str(events))

	# --- hold sprint with two fingers, first lifts, sprint stays -----------
	events.clear()
	_touch(4, sprint_pos, true)
	_touch(5, sprint_pos, true)
	_touch(4, sprint_pos, false)
	_check("sprint survives first release", events.count("sprint:false") == 0, str(events))
	_touch(5, sprint_pos, false)
	_check("sprint off after last release", events.count("sprint:false") == 1, str(events))

	# --- drag off a button cancels it ---------------------------------------
	events.clear()
	var tackle_pos: Vector2 = tc._button_pos("tackle")
	_touch(6, tackle_pos, true)
	_drag(6, tackle_pos + Vector2(tc._button_radius("tackle") * 2.4, 0.0))
	_check("drag-off releases touch", not tc._touch_map.has(6), str(tc._touch_map.keys()))

	# --- charged shot --------------------------------------------------------
	released_charge = -1.0
	var shoot_pos: Vector2 = tc._button_pos("shoot")
	_touch(7, shoot_pos, true)
	_check("shoot started", events.has("shoot_start"), str(events))
	for i in 20:
		tc._charge += 0.05
	_touch(7, shoot_pos, false)
	_check("shoot released with charge", released_charge > 0.2, str(released_charge))

	# --- stuck input cleanup -------------------------------------------------
	_touch(8, tc._button_pos("stick"), true)
	tc.release_all()
	_check("release_all clears stick", tc.stick_vec.length() < 0.001 and tc._stick_index == -1, str(tc.stick_vec))

	print("")
	if failures.is_empty():
		print("TOUCH OK")
	else:
		for f in failures:
			print("FAIL: ", f)
		print("TOUCH FAILED ", failures.size())
	get_tree().quit()


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", name, " ", detail)
	else:
		failures.append(name + " " + detail)
		print("  FAIL ", name, " ", detail)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	tc._input(ev)


func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	tc._input(ev)
