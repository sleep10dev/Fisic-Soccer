extends Node
## Regression: the real character model must follow the physical ragdoll.

var m: Match
var failures: Array[String] = []


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 1})
	await get_tree().create_timer(1.5).timeout
	await _test_falls()
	print("FALL ", "OK" if failures.is_empty() else "FAIL")
	for f in failures:
		print("  FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_falls() -> void:
	var p: PlayerBody = m.teams[1][4]
	p.brain = null
	for i in 3:
		p.receive_push(Vector3(1, 0, 0.35), 7.2)
		await get_tree().create_timer(0.25).timeout
		if p.ragdoll == null:
			failures.append("fall %d did not create ragdoll" % i)
			return
		if p.char_root == null or p.char_root.get_parent() != p.ragdoll:
			failures.append("fall %d model not attached to ragdoll" % i)
		if p.visual.scale != Vector3.ONE:
			failures.append("fall %d visual scale changed: %s" % [i, str(p.visual.scale)])
		if p.ragdoll.parts.torso.visible:
			failures.append("fall %d box torso still visible" % i)
		await get_tree().create_timer(0.55).timeout
		var head := p.char_skel.find_bone("head")
		var head_pos: Vector3 = (p.char_skel.global_transform * p.char_skel.get_bone_global_pose(head)).origin
		var pelvis: Vector3 = p.ragdoll.parts.pelvis.global_position
		print("fall %d head_y=%.2f pelvis_y=%.2f" % [i, head_pos.y, pelvis.y])
		if head_pos.y > 1.55:
			failures.append("fall %d skeleton stayed upright" % i)
		p.clear_ragdoll()
		await get_tree().create_timer(0.35).timeout
		if p.char_root.get_parent() != p.visual:
			failures.append("fall %d model was not returned to player" % i)
		if p.char_label_front == null or not p.char_label_front.visible:
			failures.append("fall %d shirt number stayed hidden" % i)
		if p.visual.scale != Vector3.ONE:
			failures.append("fall %d recovered scale changed" % i)
