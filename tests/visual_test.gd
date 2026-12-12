extends Node

var m: Match

func _ready() -> void:
	Settings.quality = 3
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.8).timeout
	m.stadium.weather.set_weather(GameWeather.Kind.CLEAR, true)
	m.camera.set_physics_process(false)
	m.camera.set_process(false)
	var p: PlayerBody = m.controlled
	if p == null:
		p = m.teams[0][0]
	p.brain = null
	p.move_input = Vector3.ZERO
	var cam: Camera3D = m.camera.cam
	cam.global_position = p.global_position + Vector3(2.0, 1.35, 3.0)
	cam.look_at(p.global_position + Vector3.UP * 1.05)
	await get_tree().create_timer(1.5).timeout
	var b0 := p.char_skel.get_bone_pose_rotation(p.char_skel.find_bone("chest"))
	cam.global_position = p.global_position + Vector3(2.0, 1.35, 3.0)
	cam.look_at(p.global_position + Vector3.UP * 1.05)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://shots/60_visual_idle_a.png")
	await get_tree().create_timer(1.2).timeout
	var b1 := p.char_skel.get_bone_pose_rotation(p.char_skel.find_bone("chest"))
	cam.global_position = p.global_position + Vector3(2.0, 1.35, 3.0)
	cam.look_at(p.global_position + Vector3.UP * 1.05)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://shots/61_visual_idle_b.png")
	print("IDLE MOTION weight=", snappedf(p.idle_motion.weight, 0.01), " delta=", snappedf(b0.angle_to(b1), 0.0001))

	p.move_input = Vector3(1, 0, 0)
	p.sprinting = true
	for i in 50:
		await get_tree().physics_frame
	cam.global_position = p.global_position + Vector3(2.3, 1.5, 3.4)
	cam.look_at(p.global_position + Vector3.UP * 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://shots/62_visual_run.png")
	print("VISUAL TEST DONE")
	get_tree().quit()
