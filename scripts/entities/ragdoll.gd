class_name Ragdoll
extends Node3D
## Segmented physical ragdoll: 11 rigid bodies joined at neck, shoulders,
## elbows, hips and knees. Same low-poly kit as the standing character.

const LAYER := 8

var parts := {}
var joints: Array[PinJoint3D] = []
var life := 2.6
var _rng := RandomNumberGenerator.new()
var _initialised := false


func build(kit: Dictionary, origin: Vector3, yaw: float, velocity: Vector3, impulse: Vector3, power: float) -> void:
	_rng.seed = int(origin.x * 131.0 + origin.z * 977.0 + Time.get_ticks_msec())
	global_position = origin
	rotation.y = yaw

	var skin := _mat(kit.skin, 0.72)
	var shirt := _mat(kit.primary.darkened(0.16), 0.7)
	var trim := _mat(kit.trim, 0.55)
	var shorts := _mat(kit.shorts, 0.8)
	var socks := _mat(kit.socks.darkened(0.1), 0.85)
	var boots := _mat(Color(0.055, 0.06, 0.07), 0.4)

	_make_part("pelvis", Vector3(0, 0.86, 0), _box(Vector3(0.38, 0.26, 0.30)), shorts, 7.0, _box_shape(Vector3(0.38, 0.26, 0.30)))
	_make_part("torso", Vector3(0, 1.19, 0), _box(Vector3(0.44, 0.50, 0.30)), shirt, 9.0, _box_shape(Vector3(0.44, 0.50, 0.30)))
	_make_part("head", Vector3(0, 1.685, 0), LowPoly.icosahedron(0.165), skin, 3.0, _sphere_shape(0.165))

	_make_part("arm_l", Vector3(0.285, 1.25, 0), LowPoly.prism(0.064, 0.056, 0.30, 6), skin, 2.2, _cyl_shape(0.065, 0.30))
	_make_part("arm_r", Vector3(-0.285, 1.25, 0), LowPoly.prism(0.064, 0.056, 0.30, 6), skin, 2.2, _cyl_shape(0.065, 0.30))
	_make_part("forearm_l", Vector3(0.285, 0.955, 0), LowPoly.prism(0.056, 0.048, 0.26, 6), skin, 1.5, _cyl_shape(0.056, 0.26))
	_make_part("forearm_r", Vector3(-0.285, 0.955, 0), LowPoly.prism(0.056, 0.048, 0.26, 6), skin, 1.5, _cyl_shape(0.056, 0.26))
	_make_part("thigh_l", Vector3(0.115, 0.66, 0), LowPoly.prism(0.088, 0.078, 0.38, 6), skin, 4.2, _cyl_shape(0.088, 0.38))
	_make_part("thigh_r", Vector3(-0.115, 0.66, 0), LowPoly.prism(0.088, 0.078, 0.38, 6), skin, 4.2, _cyl_shape(0.088, 0.38))
	_make_part("shin_l", Vector3(0.115, 0.27, 0), LowPoly.prism(0.077, 0.062, 0.34, 6), socks, 3.0, _cyl_shape(0.077, 0.34))
	_make_part("shin_r", Vector3(-0.115, 0.27, 0), LowPoly.prism(0.077, 0.062, 0.34, 6), socks, 3.0, _cyl_shape(0.077, 0.34))

	_attach_mesh("shin_l", _box(Vector3(0.15, 0.10, 0.29)), boots, Vector3(0, -0.20, 0.062))
	_attach_mesh("shin_r", _box(Vector3(0.15, 0.10, 0.29)), boots, Vector3(0, -0.20, 0.062))
	_attach_mesh("shin_l", LowPoly.prism(0.081, 0.081, 0.045, 6), trim, Vector3(0, 0.14, 0))
	_attach_mesh("shin_r", LowPoly.prism(0.081, 0.081, 0.045, 6), trim, Vector3(0, 0.14, 0))
	_attach_mesh("forearm_l", LowPoly.prism(0.061, 0.061, 0.04, 6), trim, Vector3(0, 0.10, 0))
	_attach_mesh("forearm_r", LowPoly.prism(0.061, 0.061, 0.04, 6), trim, Vector3(0, 0.10, 0))

	var chest_num := Label3D.new()
	chest_num.text = str(kit.number)
	chest_num.font_size = 120
	chest_num.pixel_size = 0.0022
	chest_num.modulate = kit.trim
	chest_num.outline_size = 0
	chest_num.position = Vector3(0, 0.02, -0.158)
	chest_num.rotation_degrees = Vector3(0, 180, 0)
	parts.torso.add_child(chest_num)

	_joint("head", "torso", Vector3(0, 1.46, 0))
	_joint("arm_l", "torso", Vector3(0.285, 1.40, 0))
	_joint("arm_r", "torso", Vector3(-0.285, 1.40, 0))
	_joint("forearm_l", "arm_l", Vector3(0.285, 1.10, 0))
	_joint("forearm_r", "arm_r", Vector3(-0.285, 1.10, 0))
	_joint("thigh_l", "pelvis", Vector3(0.115, 0.86, 0))
	_joint("thigh_r", "pelvis", Vector3(-0.115, 0.86, 0))
	_joint("shin_l", "thigh_l", Vector3(0.115, 0.47, 0))
	_joint("shin_r", "thigh_r", Vector3(-0.115, 0.47, 0))

	var torso: RigidBody3D = parts.torso
	var push := impulse.normalized() * minf(power * 0.38 + 0.7, 4.6)
	push.y = maxf(push.y, 1.2)
	torso.apply_central_impulse(push)
	torso.apply_torque_impulse(Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.4, 1.4)))
	for key in ["arm_l", "arm_r", "forearm_l", "forearm_r", "leg_l", "leg_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "head"]:
		if not parts.has(key):
			continue
		var body: RigidBody3D = parts[key]
		body.linear_velocity = velocity * 0.35 + push * 0.35
		body.apply_torque_impulse(Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.9, 0.9)))
	parts.pelvis.linear_velocity = velocity * 0.45 + push * 0.5
	_initialised = true


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _make_part(name: String, offset: Vector3, mesh: Mesh, mat: Material, mass: float, shape: Shape3D) -> void:
	var body := RigidBody3D.new()
	body.name = name
	body.mass = mass
	body.gravity_scale = 1.35
	body.linear_damp = 0.35
	body.angular_damp = 2.4
	body.collision_layer = LAYER
	body.collision_mask = 1 | 4
	body.continuous_cd = false
	body.position = offset

	var phys := PhysicsMaterial.new()
	phys.friction = 0.9
	phys.bounce = 0.16
	body.physics_material_override = phys

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	body.add_child(visual)

	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	add_child(body)
	parts[name] = body


func _attach_mesh(parent_key: String, mesh: Mesh, mat: Material, offset: Vector3) -> void:
	var body: RigidBody3D = parts[parent_key]
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.position = offset
	body.add_child(visual)


func _joint(a: String, b: String, pivot: Vector3) -> void:
	var joint := PinJoint3D.new()
	joint.position = pivot
	add_child(joint)
	joint.node_a = joint.get_path_to(parts[a])
	joint.node_b = joint.get_path_to(parts[b])
	joint.set_param(PinJoint3D.PARAM_BIAS, 0.4)
	joint.set_param(PinJoint3D.PARAM_DAMPING, 1.6)
	joint.set_param(PinJoint3D.PARAM_IMPULSE_CLAMP, 10.0)
	joints.append(joint)


func center() -> Vector3:
	if parts.has("pelvis"):
		return parts.pelvis.global_position
	return global_position


func is_settled() -> bool:
	var total := 0.0
	for key in parts.keys():
		var b: RigidBody3D = parts[key]
		total += b.linear_velocity.length()
	return total < 1.4


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _box_shape(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


func _sphere_shape(radius: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = radius
	return s


func _cyl_shape(radius: float, height: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	return s
