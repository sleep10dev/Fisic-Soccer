extends Node3D

const OUT := "res://shots"
const IDS := ["01_esmeralda", "02_coral", "03_azul", "04_areia", "05_violeta", "06_serra", "07_laranja", "08_neon"]

var holder: Node3D
var cam: Camera3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(760, 1000)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.055, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.8)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 24, 0)
	sun.light_energy = 0.55
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -135, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.55, 0.72, 1.0)
	add_child(fill)

	var front_fill := DirectionalLight3D.new()
	front_fill.rotation_degrees = Vector3(-12, 0, 0)
	front_fill.light_energy = 0.25
	front_fill.light_color = Color(1.0, 0.97, 0.92)
	front_fill.shadow_enabled = false
	add_child(front_fill)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.055, 0.07, 0.08)
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)

	holder = Node3D.new()
	add_child(holder)

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(0.85, 1.35, 4.3)
	cam.look_at(Vector3(0, 0.9, 0))

	for i in IDS.size():
		for c in holder.get_children():
			c.queue_free()
		await get_tree().process_frame
		var packed: PackedScene = load("res://assets/characters/%s/character.glb" % IDS[i])
		var inst := packed.instantiate()
		holder.add_child(inst)
		inst.rotation.y = 0.25
		var anim := _find_anim(inst)
		if anim != null and anim.has_animation("idle"):
			anim.play("idle")
			anim.seek(0.6, true)
		await get_tree().create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(OUT + "/character_%s.png" % IDS[i]))
		print("rendered ", IDS[i])
	get_tree().quit()


func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null
