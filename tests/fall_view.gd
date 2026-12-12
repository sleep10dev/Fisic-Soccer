extends Node
## Visual fall and recovery capture.

var m: Match


func _ready() -> void:
	Settings.quality = 1
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.5).timeout
	m.camera.set_physics_process(false)
	m.camera.set_process(false)

	var p: PlayerBody = m.teams[1][4]
	p.brain = null
	var cam: Camera3D = m.camera.cam
	cam.global_position = p.global_position + Vector3(2.8, 1.9, 3.6)
	cam.look_at(p.global_position + Vector3.UP * 0.85)

	await _shot("50_fall_idle")
	p.receive_push(Vector3(1, 0, 0.2), 7.5)
	await get_tree().create_timer(0.18).timeout
	await _shot("51_fall_hit")
	await get_tree().create_timer(0.35).timeout
	await _shot("52_fall_mid")
	await get_tree().create_timer(0.55).timeout
	await _shot("53_fall_ground")
	await get_tree().create_timer(0.8).timeout
	await _shot("54_fall_late")
	await get_tree().create_timer(1.6).timeout
	await _shot("55_fall_getup")
	await get_tree().create_timer(0.8).timeout
	await _shot("56_fall_recovered")

	for i in 3:
		p.receive_push(Vector3(-1, 0, 0.35), 7.0)
		await get_tree().create_timer(0.45).timeout
		if p.ragdoll == null:
			print("MULTI FALL ", i, " no ragdoll")
			break
		await get_tree().create_timer(0.9).timeout
		p.clear_ragdoll()
		await get_tree().create_timer(0.5).timeout
		print("MULTI FALL ", i, " state=", p.state, " visual=", p.visual.visible,
			" parent=", p.char_root.get_parent().name if p.char_root else "none",
			" labels=", p.char_label_front.visible if p.char_label_front else "none")
	await _shot("57_fall_second")
	print("FALL VIEW DONE state=", p.state, " ragdoll=", p.ragdoll != null)
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var p: PlayerBody = m.teams[1][4]
	print(name, " state=", p.state, " vis=", p.visual.visible,
		" scale=", p.visual.scale, " rot=", p.visual.rotation,
		" char_scale=", p.char_root.scale if p.char_root else "none",
		" ragdoll=", p.ragdoll != null)
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % name)
