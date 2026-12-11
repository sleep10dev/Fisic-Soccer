extends Node

var m: Match


func _ready() -> void:
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 1})
	_run()


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	var p: PlayerBody = m.teams[1][4]
	var origin := p.global_position
	p.receive_push(Vector3(1, 0, 0.2), 7.5)
	await get_tree().create_timer(0.9).timeout
	if p.ragdoll == null:
		print("NO RAGDOLL")
		get_tree().quit(1)
		return
	var min_y := 99.0
	var max_d := 0.0
	for key in p.ragdoll.parts.keys():
		var b: RigidBody3D = p.ragdoll.parts[key]
		min_y = minf(min_y, b.global_position.y)
		max_d = maxf(max_d, b.global_position.distance_to(origin))
		print("  %-7s pos=%s" % [key, str(b.global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
	print("min_y=%.2f max_dist=%.2f joints=%d" % [min_y, max_d, p.ragdoll.joints.size()])
	await get_tree().create_timer(2.5).timeout
	print("recovered ragdoll=", p.ragdoll, " state=", p.state)
	print("RAGDOLL OK" if p.ragdoll == null and min_y > -0.6 and max_d < 4.5 else "RAGDOLL CHECK")
	get_tree().quit()
