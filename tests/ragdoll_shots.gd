extends Node

var m: Match

func _ready() -> void:
	Settings.quality = 1
	get_window().size = Vector2i(1280, 720)
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.6).timeout
	var p: PlayerBody = m.teams[0][4]
	p.global_position = Vector3(0, 0, 0)
	p.velocity = Vector3.ZERO
	await get_tree().physics_frame
	p.receive_push(Vector3(1, 0, 0.35), 7.0)
	await get_tree().create_timer(0.22).timeout
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(4.2, 2.1, 3.8)
	cam.look_at(Vector3(1.0, 0.5, 0.3))
	cam.fov = 55
	cam.make_current()
	await _shot("11_ragdoll_impact")
	await get_tree().create_timer(0.7).timeout
	await _shot("12_ragdoll_settled")
	while p.ragdoll != null:
		await get_tree().physics_frame
	await get_tree().create_timer(0.22).timeout
	cam.position = Vector3(2.8, 1.8, 2.8)
	cam.look_at(Vector3(0.5, 0.7, 0.2))
	await _shot("13_getup")
	print("RAGDOLL SHOTS DONE")
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://shots/" + name + ".png"))
	print("shot ", name)
