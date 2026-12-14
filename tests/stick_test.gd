extends Node
## Checks the virtual stick: 360-degree response, dead zone, progressive curve,
## screen-to-world direction and the eased return to centre.

var fails := 0


func _ready() -> void:
	var tc := TouchControls.new()
	add_child(tc)
	tc.size = Vector2(1280, 720)
	await get_tree().process_frame

	var rest: Vector2 = tc._stick_rest_pos()
	var radius: float = tc.stick_radius()

	# Dead zone: a touch dead centre must not move the player.
	tc._handle_touch_down(0, rest)
	tc._handle_drag(0, rest + Vector2(0.02 * radius, 0.0))
	tc._update_stick(0.016)
	_check("dead zone", tc.stick_vec.length() < 0.02, "len=%.3f" % tc.stick_vec.length())

	# Progressive response: further from centre must give strictly more output.
	var mins := [0.35, 0.7, 1.0]
	var last := 0.0
	var rising := true
	for m in mins:
		tc._handle_drag(0, rest + Vector2(0.0, -float(m) * radius))
		tc._update_stick(0.016)
		var out := tc.stick_vec.length()
		if out <= last:
			rising = false
		last = out
	_check("curve cresce com a distancia", rising, "final=%.3f" % last)

	# Full tilt must reach 1.0 without clipping past it.
	tc._handle_drag(0, rest + Vector2(0.0, -radius * 1.4))
	tc._update_stick(0.016)
	_check("fundo do curso = 1.0", absf(tc.stick_vec.length() - 1.0) < 0.02, "len=%.3f" % tc.stick_vec.length())

	# 360 degrees: eight directions, magnitude kept and heading matching the finger.
	var worst := 0.0
	for i in 16:
		var a := TAU * float(i) / 16.0
		var dir := Vector2(cos(a), sin(a))
		tc._handle_touch_up(0)
		tc._handle_touch_down(0, rest)
		tc._handle_drag(0, rest + dir * radius)
		tc._update_stick(0.016)
		var got := tc.stick_vec
		if got.length() < 0.9:
			worst = maxf(worst, 1.0 - got.length())
		var angle_err: float = absf(wrapf(got.angle() - dir.angle(), -PI, PI))
		if angle_err > 0.06:
			worst = maxf(worst, angle_err)
	_check("direcao 360", worst < 0.08, "erro=%.3f" % worst)

	# Diagonal keeps its heading (no 8-way snapping).
	tc._handle_drag(0, rest + Vector2(0.7, -0.7).normalized() * radius)
	tc._update_stick(0.016)
	var diag := tc.stick_vec.angle()
	_check("diagonal preservada", absf(wrapf(diag - (-PI * 0.25), -PI, PI)) < 0.08, "ang=%.3f" % diag)

	# Release: eases back to centre instead of snapping.
	tc._handle_touch_up(0)
	var before := tc.stick_vec.length()
	tc._update_stick(0.016)
	var after := tc.stick_vec.length()
	_check("retorno suave", after < before and after > 0.5, "%.3f -> %.3f" % [before, after])
	for i in 60:
		tc._update_stick(0.016)
	_check("retorno ao centro", tc.stick_vec.length() < 0.01, "len=%.3f" % tc.stick_vec.length())

	# Multitouch: the stick must survive a second finger on a button.
	tc._handle_touch_down(1, Vector2(tc.size.x * 0.85, tc.size.y * 0.8))
	tc._handle_touch_down(2, rest)
	tc._handle_drag(2, rest + Vector2(0.0, -radius))
	tc._update_stick(0.016)
	_check("multitouch", tc.stick_vec.length() > 0.9, "len=%.3f" % tc.stick_vec.length())
	tc._handle_touch_up(1)
	_check("stick sobrevive ao outro dedo", tc.stick_vec.length() > 0.9, "len=%.3f" % tc.stick_vec.length())

	# Screen to world: up on the stick must be forward, not backwards.
	var m := Match.new()
	add_child(m)
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 1})
	await get_tree().process_frame
	var cam: Camera3D = m.camera.cam
	var fwd := -cam.global_transform.basis.z
	var right := cam.global_transform.basis.x
	m.set_stick(Vector2(0.0, -1.0))
	var up_world: Vector3 = m._world_move()
	_check("cima = frente", up_world.dot(fwd.normalized()) > 0.85, "dot=%.2f" % up_world.dot(fwd.normalized()))
	m.set_stick(Vector2(0.0, 1.0))
	_check("baixo = tras", m._world_move().dot(fwd.normalized()) < -0.85, "")
	m.set_stick(Vector2(1.0, 0.0))
	_check("direita = direita", m._world_move().dot(right.normalized()) > 0.85, "")

	print("STICK TEST fails=", fails)
	get_tree().quit()


func _check(what: String, ok: bool, detail: String) -> void:
	if not ok:
		fails += 1
	print(("OK   " if ok else "FAIL ") + what + ("  " + detail if detail != "" else ""))
