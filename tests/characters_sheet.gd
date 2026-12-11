extends Node3D

const OUT := "res://shots"
const IDS := ["01_esmeralda", "02_coral", "03_azul", "04_areia", "05_violeta", "06_serra", "07_laranja", "08_neon"]
const NAMES := ["Esmeralda", "Coral", "Azul", "Areia", "Violeta", "Serra", "Laranja", "Neon"]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.045, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 24, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -135, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.55, 0.72, 1.0)
	add_child(fill)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(24, 16)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.055, 0.07, 0.08)
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)

	var verified := 0
	for i in IDS.size():
		var path := "res://assets/characters/%s/character.glb" % IDS[i]
		var packed: PackedScene = load(path)
		var inst := packed.instantiate()
		inst.position = Vector3((i - 3.5) * 0.72, 0, 0)
		add_child(inst)

		var skel := _find_skeleton(inst)
		var anim := _find_anim(inst)
		if skel != null and skel.get_bone_count() == 24:
			verified += 1
		if anim != null and anim.has_animation("idle"):
			anim.play("idle")
			anim.seek(0.6, true)
		print(IDS[i], " skeleton=", skel.get_bone_count() if skel else -1,
			" anims=", anim.get_animation_list().size() if anim else 0)

		var label := Label3D.new()
		label.text = NAMES[i]
		label.font_size = 96
		label.pixel_size = 0.0022
		label.position = Vector3((i - 3.5) * 0.72, 2.02, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.92, 0.97, 0.96)
		add_child(label)

	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(0, 1.35, 7.2)
	cam.look_at(Vector3(0, 0.92, 0))

	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "/characters_sheet.png"))
	print("verified=", verified, "/8 sheet saved")
	get_tree().quit()


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null


func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null
