extends Node3D
## Renders the new hair styles and facial expressions on the existing model.

const OUT := "res://shots/look"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1200, 900)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.15, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.9)
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 26, 0)
	sun.light_energy = 1.25
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8, -140, 0)
	fill.light_energy = 0.35
	add_child(fill)

	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30.0

	# Row 1: hair styles, front and back.
	var styles := CharacterLook.STYLES
	for s in styles.size():
		var inst := _spawn(Vector3((s - (styles.size() - 1) * 0.5) * 0.42, 0.0, 0.0), styles[s])
		if inst == null:
			continue
	var head := Vector3(0.0, 1.665, 0.0)
	cam.look_at_from_position(head + Vector3(0.0, 0.14, 2.75), head, Vector3.UP)
	await _shot("01_hair_front")
	cam.look_at_from_position(head + Vector3(0.0, 0.16, -2.75), head, Vector3.UP)
	await _shot("02_hair_back")

	for c in get_children():
		if c is Node3D and c.name.begins_with("Char"):
			c.queue_free()

	# Row 2: expressions on a single character, three-quarter view.
	var looks := ["neutral", "smile", "effort", "surprise", "impact"]
	for i in looks.size():
		var inst := _spawn(Vector3((i - 2) * 0.42, 0.0, 0.0), "short")
		if inst == null:
			continue
		var face: FaceController = inst.get_node_or_null("LookAnchor/HeadSpace/Face")
		if face != null:
			face.set_expression(looks[i])
			face._cur = face._target.duplicate()
			face._apply()
	cam.look_at_from_position(head + Vector3(0.85, 0.16, 3.2), head, Vector3.UP)
	await _shot("03_expressions")
	cam.look_at_from_position(head + Vector3(0.0, 0.08, 3.35), head, Vector3.UP)
	await _shot("04_expressions_front")

	# Close-ups, one per expression.
	var idx := 0
	for c in get_children():
		if c is Node3D and c.name.begins_with("Char"):
			c.queue_free()
	var closeups := []
	for look in looks:
		var inst2 := _spawn(Vector3.ZERO, "short")
		var face2: FaceController = inst2.get_node_or_null("LookAnchor/HeadSpace/Face")
		if face2 != null:
			face2.set_expression(look)
			face2._cur = face2._target.duplicate()
			face2._apply()
		cam.look_at_from_position(head + Vector3(0.20, 0.06, 0.52), head + Vector3(0.0, 0.02, 0.0), Vector3.UP)
		await _shot("05_face_" + look)
		inst2.queue_free()
	print("LOOK SHEET DONE")
	get_tree().quit()


func _spawn(pos: Vector3, style: String) -> Node3D:
	var scene: PackedScene = load("res://assets/characters/01_esmeralda/character.glb")
	var inst: Node3D = scene.instantiate()
	inst.name = "Char%d" % get_child_count()
	add_child(inst)
	inst.position = pos
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	ap.play("idle")
	ap.seek(0.3, true)
	ap.pause()
	var kit := {"skin": Color(0.85, 0.66, 0.5), "hair_style": style}
	CharacterLook.attach(inst, kit, "01_esmeralda")
	return inst


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/" + n + ".png"))
	print("shot ", n)
