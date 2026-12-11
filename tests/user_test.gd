extends Node

var m: Match


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 1})
	Engine.time_scale = 2.0
	_script()


func _script() -> void:
	await get_tree().create_timer(2.5).timeout
	print("controlled=", m.controlled.role, " state=", m.state, " playing=", m.playing)
	m.set_stick(Vector2(0.2, 1.0))
	await get_tree().create_timer(1.0).timeout
	m.user_sprint = true
	await get_tree().create_timer(0.8).timeout
	m.start_charge()
	await get_tree().create_timer(0.7).timeout
	print("charge=", m.charge)
	m.release_shoot()
	await get_tree().create_timer(0.5).timeout
	m.user_pass()
	await get_tree().create_timer(0.5).timeout
	m.user_tackle()
	await get_tree().create_timer(0.5).timeout
	m.user_switch()
	await get_tree().create_timer(0.5).timeout
	m.set_stick(Vector2(-1.0, 0.3))
	await get_tree().create_timer(1.5).timeout
	print("possession=", m.possession_team(), " ball=", m.ball.global_position, " controlled=", m.controlled.role,
		" stamina=", m.controlled.stamina, " stats=", m.stats)
	print("USER OK")
	get_tree().quit()
