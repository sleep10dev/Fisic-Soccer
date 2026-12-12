class_name Ragdoll
extends Node3D
## Segmented physical ragdoll with anatomical joint limits, realistic mass
## distribution, self-collision and swept collisions for stability.

const LAYER := 8

var parts := {}
var joints: Array[Generic6DOFJoint3D] = []
var life := 3.2
var _rng := RandomNumberGenerator.new()
var _initialised := false
var _owner_player: PlayerBody
var _push_cd := 0.0
var _skel: Skeleton3D
var _char_root: Node3D
var _char_anim: AnimationPlayer
var _bone_offsets: Dictionary = {}
var _bone_bodies: Dictionary = {}

const BONE_MAP := {
	"hips": "pelvis", "chest": "torso", "head": "head",
	"upper_arm_l": "arm_l", "forearm_l": "forearm_l",
	"upper_arm_r": "arm_r", "forearm_r": "forearm_r",
	"thigh_l": "thigh_l", "shin_l": "shin_l",
	"thigh_r": "thigh_r", "shin_r": "shin_r",
}


func build(kit: Dictionary, origin: Vector3, yaw: float, velocity: Vector3, impulse: Vector3, power: float, owner: PlayerBody = null, pose: Dictionary = {}) -> void:
	_owner_player = owner
	_rng.seed = int(origin.x * 131.0 + origin.z * 977.0 + Time.get_ticks_msec())
	global_position = origin
	rotation.y = yaw

	var skin := _mat(kit.skin, 0.78)
	var shirt := _mat(kit.primary.darkened(0.16), 0.7)
	var trim := _mat(kit.trim, 0.55)
	var shorts := _mat(kit.shorts.darkened(0.05), 0.82)
	var socks := _mat(kit.socks.darkened(0.1), 0.85)
	var boots := _mat(Color(0.055, 0.06, 0.07), 0.45)

	# Masses in kg, roughly for a 1.78 m athlete (total ~66 kg).
	_make_part("pelvis", Vector3(0, 0.86, 0), _box(Vector3(0.38, 0.26, 0.30)), shorts, 9.0, _box_shape(Vector3(0.38, 0.26, 0.30)))
	_make_part("torso", Vector3(0, 1.19, 0), _box(Vector3(0.44, 0.50, 0.30)), shirt, 26.0, _box_shape(Vector3(0.44, 0.50, 0.30)))
	_make_part("head", Vector3(0, 1.685, 0), LowPoly.icosahedron(0.165), skin, 5.0, _sphere_shape(0.165))

	_make_part("arm_l", Vector3(0.285, 1.25, 0), LowPoly.prism(0.064, 0.056, 0.30, 6), skin, 2.6, _cyl_shape(0.065, 0.30))
	_make_part("arm_r", Vector3(-0.285, 1.25, 0), LowPoly.prism(0.064, 0.056, 0.30, 6), skin, 2.6, _cyl_shape(0.065, 0.30))
	_make_part("forearm_l", Vector3(0.285, 0.955, 0), LowPoly.prism(0.056, 0.048, 0.26, 6), skin, 1.7, _cyl_shape(0.056, 0.26))
	_make_part("forearm_r", Vector3(-0.285, 0.955, 0), LowPoly.prism(0.056, 0.048, 0.26, 6), skin, 1.7, _cyl_shape(0.056, 0.26))
	_make_part("thigh_l", Vector3(0.115, 0.66, 0), LowPoly.prism(0.088, 0.078, 0.38, 6), skin, 8.0, _cyl_shape(0.088, 0.38))
	_make_part("thigh_r", Vector3(-0.115, 0.66, 0), LowPoly.prism(0.088, 0.078, 0.38, 6), skin, 8.0, _cyl_shape(0.088, 0.38))
	_make_part("shin_l", Vector3(0.115, 0.27, 0), LowPoly.prism(0.077, 0.062, 0.34, 6), socks, 4.2, _cyl_shape(0.077, 0.34))
	_make_part("shin_r", Vector3(-0.115, 0.27, 0), LowPoly.prism(0.077, 0.062, 0.34, 6), socks, 4.2, _cyl_shape(0.077, 0.34))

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

	if not pose.is_empty():
		_apply_pose(pose)

	_joint("torso", "pelvis", Vector3(0, 1.02, 0), Vector3(-0.3, -0.35, -0.25), Vector3(0.3, 0.35, 0.25))
	_joint("head", "torso", Vector3(0, 1.46, 0), Vector3(-0.55, -0.75, -0.45), Vector3(0.55, 0.75, 0.45))
	_joint("arm_l", "torso", Vector3(0.285, 1.40, 0), Vector3(-1.5, -1.15, -1.15), Vector3(1.5, 1.15, 1.15))
	_joint("arm_r", "torso", Vector3(-0.285, 1.40, 0), Vector3(-1.5, -1.15, -1.15), Vector3(1.5, 1.15, 1.15))
	_joint("forearm_l", "arm_l", Vector3(0.285, 1.10, 0), Vector3(-2.05, -0.12, -0.12), Vector3(0.06, 0.12, 0.12))
	_joint("forearm_r", "arm_r", Vector3(-0.285, 1.10, 0), Vector3(-2.05, -0.12, -0.12), Vector3(0.06, 0.12, 0.12))
	_joint("thigh_l", "pelvis", Vector3(0.115, 0.86, 0), Vector3(-1.3, -0.9, -0.9), Vector3(1.3, 0.9, 0.9))
	_joint("thigh_r", "pelvis", Vector3(-0.115, 0.86, 0), Vector3(-1.3, -0.9, -0.9), Vector3(1.3, 0.9, 0.9))
	_joint("shin_l", "thigh_l", Vector3(0.115, 0.47, 0), Vector3(-0.05, -0.12, -0.12), Vector3(2.1, 0.12, 0.12))
	_joint("shin_r", "thigh_r", Vector3(-0.115, 0.47, 0), Vector3(-0.05, -0.12, -0.12), Vector3(2.1, 0.12, 0.12))

	_disable_adjacent_collisions()
	_attach_character(owner)

	var torso: RigidBody3D = parts.torso
	var push_dir := impulse
	push_dir.y = 0.0
	if push_dir.length() < 0.01:
		push_dir = Vector3.FORWARD
	push_dir = push_dir.normalized()
	var strength: float = clampf(power * 0.34, 1.1, 3.2)
	var dv: Vector3 = push_dir * strength + Vector3.UP * (0.55 + strength * 0.12)
	# Rotate the whole body around the axis perpendicular to the push so the
	# fall follows the impact direction instead of every limb spinning at random.
	var fall_axis := Vector3.UP.cross(push_dir)
	if fall_axis.length() < 0.01:
		fall_axis = Vector3.RIGHT
	fall_axis = fall_axis.normalized()
	var fall_spin: Vector3 = fall_axis * clampf(1.8 + power * 0.42, 2.1, 5.2)
	# Apply a consistent velocity change so every segment accelerates together
	# instead of heavier parts lagging behind and tearing the joints apart.
	for key in parts.keys():
		var body: RigidBody3D = parts[key]
		var factor := _rng.randf_range(0.9, 1.1)
		# Assign velocities rather than buffering impulses: joints initialise in
		# the same physics step and un-applied impulses can be amplified.
		body.linear_velocity = dv * factor + velocity * 0.35
		body.angular_velocity = fall_spin * factor + Vector3(
			_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.45, 0.45))
	torso.angular_velocity += fall_spin * 0.22 + Vector3(
		_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.35, 0.35))
	_initialised = true


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic_specular = 0.15
	return m


func _make_part(name: String, offset: Vector3, mesh: Mesh, mat: Material, mass: float, shape: Shape3D) -> void:
	var body := RigidBody3D.new()
	body.name = name
	body.mass = mass
	body.gravity_scale = 1.0
	body.linear_damp = 0.22
	body.angular_damp = 1.8
	body.collision_layer = LAYER
	body.collision_mask = 1 | 2 | 4 | LAYER
	body.continuous_cd = name == "torso" or name.begins_with("shin") or name.begins_with("forearm")
	body.contact_monitor = name == "torso"
	body.max_contacts_reported = 4
	body.position = offset

	var phys := PhysicsMaterial.new()
	phys.friction = 0.92
	phys.bounce = 0.12
	body.physics_material_override = phys

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	body.add_child(visual)

	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	if name == "torso":
		body.body_entered.connect(_on_torso_contact)

	add_child(body)
	parts[name] = body


func _attach_mesh(parent_key: String, mesh: Mesh, mat: Material, offset: Vector3) -> void:
	var body: RigidBody3D = parts[parent_key]
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.position = offset
	body.add_child(visual)


func _joint(a: String, b: String, pivot: Vector3, lower: Vector3, upper: Vector3) -> void:
	var joint := Generic6DOFJoint3D.new()
	joint.position = pivot
	joint.rotation = Vector3.ZERO
	add_child(joint)
	joint.node_a = joint.get_path_to(parts[a])
	joint.node_b = joint.get_path_to(parts[b])

	for axis in 3:
		_set_linear_axis(joint, axis)
		_set_angular_axis(joint, axis, lower[axis], upper[axis])
	joints.append(joint)


func _set_linear_axis(joint: Generic6DOFJoint3D, axis: int) -> void:
	_set_flag(joint, axis, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.004)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, 0.004)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_LINEAR_LIMIT_SOFTNESS, 0.9)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_LINEAR_DAMPING, 1.4)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_LINEAR_RESTITUTION, 0.0)


func _set_angular_axis(joint: Generic6DOFJoint3D, axis: int, lower: float, upper: float) -> void:
	_set_flag(joint, axis, Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, lower)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, upper)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_LIMIT_SOFTNESS, 0.75)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_DAMPING, 1.25)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_RESTITUTION, 0.0)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_ERP, 0.7)
	_set_param(joint, axis, Generic6DOFJoint3D.PARAM_ANGULAR_FORCE_LIMIT, 500.0)


func _set_flag(joint: Generic6DOFJoint3D, axis: int, flag: int, value: bool) -> void:
	match axis:
		0:
			joint.set_flag_x(flag, value)
		1:
			joint.set_flag_y(flag, value)
		2:
			joint.set_flag_z(flag, value)


func _set_param(joint: Generic6DOFJoint3D, axis: int, param: int, value: float) -> void:
	match axis:
		0:
			joint.set_param_x(param, value)
		1:
			joint.set_param_y(param, value)
		2:
			joint.set_param_z(param, value)


func _disable_adjacent_collisions() -> void:
	var pairs := [
		["pelvis", "torso"], ["torso", "head"],
		["torso", "arm_l"], ["torso", "arm_r"],
		["arm_l", "forearm_l"], ["arm_r", "forearm_r"],
		["pelvis", "thigh_l"], ["pelvis", "thigh_r"],
		["thigh_l", "shin_l"], ["thigh_r", "shin_r"],
		["arm_l", "arm_r"], ["forearm_l", "forearm_r"],
		["thigh_l", "thigh_r"], ["shin_l", "shin_r"],
	]
	for pair in pairs:
		var a: RigidBody3D = parts[pair[0]]
		var b: RigidBody3D = parts[pair[1]]
		a.add_collision_exception_with(b)


func _physics_process(delta: float) -> void:
	_push_cd = maxf(0.0, _push_cd - delta)
	_update_skeleton()


func _attach_character(owner: PlayerBody) -> void:
	if owner == null or owner.char_root == null or owner.char_skel == null:
		return
	_owner_player = owner
	_char_root = owner.char_root
	_skel = owner.char_skel
	_char_anim = owner.char_anim
	if _char_anim != null:
		_char_anim.stop()
	_char_root.reparent(self, false)
	_char_root.transform = Transform3D.IDENTITY
	for lbl in owner.char_labels:
		lbl.visible = false
	for key in parts.keys():
		var body: RigidBody3D = parts[key]
		body.visible = false
	_bone_offsets.clear()
	_bone_bodies.clear()
	for bone_name in BONE_MAP.keys():
		var idx := _skel.find_bone(bone_name)
		if idx < 0:
			continue
		var body: RigidBody3D = parts[BONE_MAP[bone_name]]
		var bone_world := _skel.global_transform * _skel.get_bone_global_pose(idx)
		_bone_offsets[idx] = body.global_transform.affine_inverse() * bone_world
		_bone_bodies[idx] = body
	_update_skeleton()


func _update_skeleton() -> void:
	if _skel == null:
		return
	var inv := _skel.global_transform.affine_inverse()
	for idx in _bone_offsets.keys():
		var body: Node3D = _bone_bodies[idx]
		var pose: Transform3D = inv * body.global_transform * _bone_offsets[idx]
		_skel.set_bone_global_pose_override(idx, pose, 1.0, true)


func release_character(owner: PlayerBody) -> void:
	if _char_root == null or owner == null or owner.visual == null:
		return
	if _skel != null:
		_skel.clear_bones_global_pose_override()
		_skel.reset_bone_poses()
	_char_root.reparent(owner.visual, false)
	_char_root.transform = Transform3D.IDENTITY
	for lbl in owner.char_labels:
		lbl.visible = true
	if _char_anim != null:
		_char_anim.play("idle")
	_char_root = null
	_skel = null
	_char_anim = null
	_bone_offsets.clear()
	_bone_bodies.clear()


func _on_torso_contact(body: Node) -> void:
	if _push_cd > 0.0:
		return
	if body is PlayerBody and body != _owner_player:
		_push_cd = 0.35
		var dir: Vector3 = body.global_position - parts.torso.global_position
		body.receive_push(dir, 1.6)


func _apply_pose(pose: Dictionary) -> void:
	_pose_chain("thigh_l", "shin_l", Vector3(0.115, 0.86, 0), -0.39, float(pose.get("leg_l", 0.0)), float(pose.get("knee_l", 0.0)))
	_pose_chain("thigh_r", "shin_r", Vector3(-0.115, 0.86, 0), -0.39, float(pose.get("leg_r", 0.0)), float(pose.get("knee_r", 0.0)))
	_pose_chain("arm_l", "forearm_l", Vector3(0.285, 1.40, 0), -0.30, float(pose.get("arm_l", 0.0)), float(pose.get("elbow_l", 0.0)))
	_pose_chain("arm_r", "forearm_r", Vector3(-0.285, 1.40, 0), -0.30, float(pose.get("arm_r", 0.0)), float(pose.get("elbow_r", 0.0)))
	parts.torso.rotation.x = float(pose.get("lean", 0.0))


func _pose_chain(upper: String, lower: String, pivot: Vector3, joint_drop: float, a: float, b: float) -> void:
	var ub: RigidBody3D = parts[upper]
	var lb: RigidBody3D = parts[lower]
	var rest_upper := ub.position
	var rest_lower := lb.position
	var rest_joint := pivot + Vector3(0, joint_drop, 0)
	var joint := _rot_x(rest_joint, pivot, a)
	ub.position = _rot_x(rest_upper, pivot, a)
	ub.rotation.x = a
	lb.position = joint + _rot_x(rest_lower - rest_joint, Vector3.ZERO, a + b)
	lb.rotation.x = a + b


func _rot_x(p: Vector3, pivot: Vector3, angle: float) -> Vector3:
	var o := p - pivot
	return pivot + Vector3(o.x, o.y * cos(angle) - o.z * sin(angle), o.y * sin(angle) + o.z * cos(angle))


func settle_yaw() -> float:
	if not parts.has("torso"):
		return 0.0
	var forward: Vector3 = parts.torso.global_transform.basis.z
	return atan2(forward.x, forward.z)


func face_up() -> bool:
	if not parts.has("torso"):
		return true
	return parts.torso.global_transform.basis.y.y >= 0.0


func center() -> Vector3:
	if parts.has("pelvis"):
		return parts.pelvis.global_position
	return global_position


func is_settled() -> bool:
	var total := 0.0
	for key in parts.keys():
		var b: RigidBody3D = parts[key]
		total += b.linear_velocity.length()
	return total < 1.1


func lowest_point() -> float:
	var low := 999.0
	for key in parts.keys():
		var b: RigidBody3D = parts[key]
		low = minf(low, b.global_position.y)
	return low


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
