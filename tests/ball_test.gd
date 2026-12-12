extends Node3D

var failures: Array[String] = []


func _ready() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(60, 0.4, 60)
	cs.shape = shape
	cs.position.y = -0.2
	ground.add_child(cs)
	add_child(ground)

	var ball := Ball.new()
	add_child(ball)
	ball.global_position = Vector3(0, 2.0, 0)
	await get_tree().create_timer(0.1).timeout

	var cafusa := ball.get_node_or_null("Cafusa")
	if cafusa == null:
		failures.append("Cafusa visual missing")
	else:
		var mi: MeshInstance3D = cafusa.find_child("*", true, false)
		var diameter: float = mi.get_aabb().size.y * cafusa.scale.y
		print("ball visual diameter: %.3f" % diameter)
		if absf(diameter - Ball.RADIUS * 2.0) > 0.02:
			failures.append("ball visual diameter %.3f" % diameter)

	var bounced := false
	var min_y := 99.0
	for i in 100:
		await get_tree().physics_frame
		min_y = minf(min_y, ball.global_position.y)
		if ball.global_position.y > Ball.RADIUS + 0.12 and i > 40:
			bounced = true
	print("ball min_y=%.3f bounced=%s" % [min_y, str(bounced)])
	if min_y < Ball.RADIUS - 0.05:
		failures.append("ball sank through floor: %.3f" % min_y)
	if not bounced:
		failures.append("ball did not bounce")

	ball.global_position = Vector3(0, Ball.RADIUS + 0.02, 0)
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.kick(Vector3(0, 0, 1), 18.0, 0.08, 6.0)
	await get_tree().create_timer(1.0).timeout
	var travelled: float = ball.global_position.z
	var speed: float = ball.linear_velocity.length()
	print("kick travel=%.2f speed=%.2f spin=%.2f" % [travelled, speed, ball.angular_velocity.length()])
	if travelled < 5.0:
		failures.append("kick did not travel: %.2f" % travelled)
	if speed <= 0.0 or speed > 24.0:
		failures.append("kick speed invalid: %.2f" % speed)

	await get_tree().create_timer(2.5).timeout
	var rolled: float = ball.linear_velocity.length()
	print("after roll speed=%.2f" % rolled)
	if rolled > speed:
		failures.append("rolling friction did not slow the ball")

	print("BALL ", "OK" if failures.is_empty() else "FAIL")
	for f in failures:
		print("  FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)
