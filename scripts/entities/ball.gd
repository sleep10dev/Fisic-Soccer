class_name Ball
extends RigidBody3D
## Free physics ball: rolling friction, spin curve, bounces. Never parented to players.

const RADIUS := 0.16

var in_play := true
var last_touch_team := -1
var last_touch: Node = null
var _spin_curve := 1.0
var _last_bounce := 0.0
var blob: MeshInstance3D


func _ready() -> void:
	mass = 0.44
	gravity_scale = 1.25
	linear_damp = 0.10
	angular_damp = 0.55
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = 4
	collision_mask = 1 | 2 | 8

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)

	var phys := PhysicsMaterial.new()
	phys.bounce = 0.56
	phys.friction = 0.42
	physics_material_override = phys

	var scene: PackedScene = load("res://assets/ball/cafusa.glb")
	if scene != null:
		var model: Node3D = scene.instantiate()
		model.name = "Cafusa"
		# Source mesh radius is ~0.1111 m; scale it to the physics radius.
		model.scale = Vector3.ONE * (RADIUS / 0.111122)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/entities/cafusa.gdshader")
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(model)
	else:
		var visual := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = RADIUS
		mesh.height = RADIUS * 2.0
		visual.mesh = mesh
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(visual)

	blob = VisualFX.blob_shadow(Vector2(0.62, 0.62), 0.3)
	blob.top_level = true
	add_child(blob)

	var listener := AudioStreamPlayer3D.new()
	listener.name = "Bounce"
	add_child(listener)


func kick(direction: Vector3, power: float, lift: float, spin: float, team: int = -1, by: Node = null) -> void:
	var dir := direction
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var run_bonus := 0.0
	if by is PlayerBody:
		# A running strike carries the player's forward momentum into the ball.
		run_bonus = clampf(by.velocity.dot(dir) * 0.16, 0.0, 2.6)
	linear_velocity = dir * (power + run_bonus) + Vector3.UP * (power * lift)
	if spin != 0.0:
		angular_velocity = Vector3.UP.cross(dir).normalized() * spin + Vector3(dir.z, 0, -dir.x) * spin * 0.15
	last_touch_team = team
	last_touch = by
	sleeping = false


func reset_to(pos: Vector3) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = Vector3(pos.x, RADIUS + 0.02, pos.z)
	sleeping = false


func hold() -> void:
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func release() -> void:
	freeze = false
	sleeping = false


func _physics_process(delta: float) -> void:
	if blob == null:
		return
	blob.global_position = Vector3(global_position.x, 0.018, global_position.z)
	var height := maxf(0.0, global_position.y - RADIUS)
	var k := clampf(1.0 - height / 2.2, 0.0, 1.0)
	blob.visible = k > 0.05
	blob.scale = Vector3.ONE * (0.65 + k * 0.55)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var v := state.linear_velocity
	var grounded: bool = global_position.y < RADIUS + 0.07 and absf(v.y) < 2.0

	if grounded:
		var hv := Vector3(v.x, 0.0, v.z)
		var speed := hv.length()
		if speed > 0.02:
			var decel := 1.15 + speed * 0.05
			hv = hv.move_toward(Vector3.ZERO, decel * state.step)
			v.x = hv.x
			v.z = hv.z
		var spin := state.angular_velocity
		if spin.length() > 0.4:
			var curve := Vector3.UP.cross(hv).normalized() * spin.y * hv.length() * 0.012
			v += curve * state.step
	else:
		var spin := state.angular_velocity
		if spin.length() > 1.0:
			var curve := spin.cross(v) * 0.0016
			v += curve * state.step * 60.0

	var max_speed := 38.0
	if v.length() > max_speed:
		v = v.normalized() * max_speed
	state.linear_velocity = v

	if state.get_contact_count() > 0 and absf(v.y) < 1.0 and v.length() > 4.0:
		var now := Time.get_ticks_msec()
		if now - _last_bounce > 140:
			_last_bounce = now
			Sfx.play("bounce", -14.0 + clampf(v.length(), 0.0, 10.0) * 0.8, randf_range(0.9, 1.1))
