extends Node

var m: Match
var failures: Array[String] = []


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.8).timeout
	var p: PlayerBody = m.controlled
	p.brain = null
	m.set_stick(Vector2(0.0, 1.0))
	var last := m.camera.cam.global_position
	var max_step := 0.0
	for i in 90:
		await get_tree().physics_frame
		var now := m.camera.cam.global_position
		max_step = maxf(max_step, now.distance_to(last))
		last = now
	print("player y=%.2f smooth=%.2f focus=%s" % [p.global_position.y, m.camera._smooth_pos.y, str(m.camera.focus_player.global_position)])
	await _check("run", p)
	print("max camera step: %.2f m" % max_step)
	if max_step > 0.9:
		failures.append("camera jump: %.2f m" % max_step)

	m.set_stick(Vector2(1.0, 0.0))
	for i in 90:
		await get_tree().physics_frame
	await _check("turn", p)

	var focus: PlayerBody = m.camera.focus_player
	var blocker: PlayerBody = m.teams[1][1]
	blocker.brain = null
	blocker.move_input = Vector3.ZERO
	blocker.velocity = Vector3.ZERO
	for i in 40:
		var cam_mid: Vector3 = (m.camera.cam.global_position + focus.global_position) * 0.5
		blocker.global_position = Vector3(cam_mid.x, 0.0, cam_mid.z)
		blocker.velocity = Vector3.ZERO
		await get_tree().physics_frame
	var closest: Vector3 = Geometry3D.get_closest_point_to_segment(blocker.global_position + Vector3.UP * 1.1, m.camera.cam.global_position, focus.global_position + Vector3.UP * 1.1)
	print("occluder fade: %.2f dist=%.2f" % [blocker.camera_fade(), (blocker.global_position + Vector3.UP * 1.1).distance_to(closest)])
	if blocker.camera_fade() > 0.55:
		failures.append("occluder not faded: %.2f" % blocker.camera_fade())
	blocker.global_position = Vector3(28, 0, -28)
	await get_tree().create_timer(1.0).timeout
	print("occluder restored: %.2f" % blocker.camera_fade())
	if blocker.camera_fade() < 0.9:
		failures.append("occluder did not restore: %.2f" % blocker.camera_fade())

	m.set_stick(Vector2.ZERO)
	for i in 20:
		await get_tree().physics_frame
	var cam := m.camera.cam.global_position
	var flat := Vector3(cam.x - p.global_position.x, 0, cam.z - p.global_position.z).length()
	print("camera height=%.2f horizontal=%.2f" % [cam.y, flat])
	if cam.y < 1.2 or cam.y > 2.4:
		failures.append("camera height %.2f outside shoulder range" % cam.y)
	if flat < 4.0 or flat > 8.0:
		failures.append("camera distance %.2f outside range" % flat)
	print("CAMERA ", "OK" if failures.is_empty() else "FAIL")
	for f in failures:
		print("  FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(label: String, _p: PlayerBody) -> void:
	var p: PlayerBody = m.controlled
	var cam := m.camera.cam.global_position
	var to_cam := Vector3(cam.x - p.global_position.x, 0, cam.z - p.global_position.z).normalized()
	var facing := Vector3(sin(p.visual.rotation.y), 0, cos(p.visual.rotation.y))
	var behind: float = facing.dot(-to_cam)
	print("%s: behind_dot=%.2f cam=(%.1f,%.1f,%.1f)" % [label, behind, cam.x, cam.y, cam.z])
	if behind < 0.55:
		failures.append("%s camera not behind player: %.2f" % [label, behind])
