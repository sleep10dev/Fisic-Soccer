extends Node
## In-game animation check: idle, walk, run, sprint, kick, keeper dive.

const OUT := "res://shots/anim_game"

var m: Match
var cam: Camera3D
var target: PlayerBody


func _ready() -> void:
	Settings.quality = 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1280, 720)
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 46.0
	cam.current = true
	await get_tree().create_timer(1.4).timeout
	target = m.controlled
	target.brain = null
	m._auto_switch_cd = 999.0

	m.ball.reset_to(target.global_position + Vector3(9.0, 0.16, 9.0))
	m.set_stick(Vector2.ZERO)
	await _hold(1.2)
	await _shot("01_idle", 2.6, 1.35, 3.1)

	m.set_stick(Vector2(0.0, 0.55))
	await _hold(0.9)
	await _shot("02_walk", 2.8, 1.4, 3.2)

	m.set_stick(Vector2(0.0, 1.0))
	await _hold(1.6)
	await _shot("03_run", 3.0, 1.5, 3.4)

	m.set_stick(Vector2(0.0, 1.0))
	target.stamina = 100.0
	for i in 40:
		await get_tree().physics_frame
	await _shot("04_sprint", 3.2, 1.5, 3.6)

	m.set_stick(Vector2.ZERO)
	for i in 8:
		await get_tree().physics_frame
	target.state = PlayerBody.St.KICK
	target.state_timer = 0.34
	print("force kick state, clip=", target.char_current)
	for i in 3:
		await get_tree().physics_frame
		_frame_cam()
	print("kick clip now=", target.char_current, " state=", target.state)
	await _shot("05_kick", 2.9, 1.35, 3.0)
	for i in 5:
		await get_tree().physics_frame
		_frame_cam()
	await _shot("05b_kick_follow", 2.9, 1.35, 3.0)

	var keeper: PlayerBody = null
	for p in m.players:
		if p.is_keeper and p.team == 1:
			keeper = p
			break
	if keeper != null:
		target = keeper
		keeper.brain = null
		m.ball.reset_to(keeper.global_position + Vector3(1.6, 0.5, 2.4))
		keeper.keeper_dive(Vector3(1.0, 0.0, 1.0).normalized())
		for i in 10:
			await get_tree().physics_frame
			_frame_cam()
		await _shot("06_dive", 3.0, 1.35, 3.0)
		for i in 12:
			await get_tree().physics_frame
			_frame_cam()
		await _shot("07_dive_late", 3.0, 1.35, 3.0)

	print("ANIM GAME DONE")
	get_tree().quit()


func _hold(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		_frame_cam()


func _frame_cam() -> void:
	if target == null:
		return
	var look := target.global_position + Vector3(0.0, 0.95, 0.0)
	cam.look_at_from_position(look + Vector3(2.4, 0.5, 3.0), look, Vector3.UP)
	cam.current = true


func _shot(_name: String, _a: float, _b: float, _c: float) -> void:
	_frame_cam()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/" + _name + ".png"))
	print("shot ", _name)
