extends Node3D
## Contact sheet for the retargeted animation pack: one row of poses per clip.

const OUT := "res://shots/anim"
const CLIPS := [
	["idle_loose", 6], ["walk2", 6], ["run2", 6], ["sprint", 6],
	["jump_off", 5], ["jump_air", 5], ["jump_land", 5], ["stumble", 5],
	["getup", 5], ["fall_back", 5], ["keeper_ready", 5], ["kick", 6],
	["header", 5], ["dive", 6], ["backpedal", 5], ["dribble", 6],
]
const ONLY := []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1400, 640)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.86)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 30, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 20)
	ground.mesh = pm
	add_child(ground)

	var scene: PackedScene = load("res://assets/characters/01_esmeralda/character.glb")
	for entry in CLIPS:
		var clip: String = entry[0]
		if ONLY.size() > 0 and not ONLY.has(clip):
			continue
		var poses: int = entry[1]
		var anim: Animation = load("res://assets/animations/%s.res" % clip)
		var row := Node3D.new()
		add_child(row)
		var span := 1.15
		for i in poses:
			var inst: Node3D = scene.instantiate()
			row.add_child(inst)
			inst.position = Vector3((i - (poses - 1) * 0.5) * span, 0.0, 0.0)
			var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
			var lib := AnimationLibrary.new()
			lib.add_animation("shot", anim)
			ap.add_animation_library("sheet", lib)
			ap.play("sheet/shot")
			ap.seek(anim.length * float(i) / float(poses - 1), true)
			ap.pause()
		var cam := Camera3D.new()
		add_child(cam)
		cam.current = true
		var width := poses * span
		cam.fov = 34.0
		var dist := width / (2.0 * tan(deg_to_rad(17.0)))
		cam.global_position = Vector3(1.1, 1.55, dist * 0.62)
		cam.look_at(Vector3(0.0, 0.92, 0.0))
		await get_tree().create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/" + clip + ".png"))
		print("sheet ", clip)
		row.queue_free()
		cam.queue_free()
	print("ANIM SHEET DONE")
	get_tree().quit()
