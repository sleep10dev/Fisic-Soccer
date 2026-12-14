class_name PlayerBody
extends CharacterBody3D
## Physics-driven outfield player / keeper with procedural animation.

signal ball_kicked

enum St { NORMAL, KICK, SLIDE, STUMBLE, FALL, GETUP, CELEBRATE, DIVE, BEATEN }

const HUMAN_MESH := preload("res://scripts/entities/human_mesh.gd")

const WALK_SPEED := 5.3
const SPRINT_SPEED := 8.6
const ACCEL := 24.0
const DECEL := 30.0
const BODY_RADIUS := 0.38

var match_ref: Node
var team := 0
var club := 0
var role := "MID"
var is_keeper := false
var is_user := false
var number := 1
var home := Vector3.ZERO
var attack_sign := 1.0
var stamina := 100.0

var state: int = St.NORMAL
var state_timer := 0.0
var move_input := Vector3.ZERO
var sprinting := false
var possession := false
var kick_cooldown := 0.0
var touch_timer := 0.0
var slide_dir := Vector3.ZERO

var visual: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var marker: Node3D
var _stride := 0.0
var _anim := 0.0
var _marker_t := 0.0
var _lean := 0.0
var _turn_lean := 0.0
var _last_move_yaw := 0.0
var _prev_flat := Vector3.ZERO
var _imbalance := 0.0
var _getup_dur := 0.65
var _getup_roll := -1.0
var _ragdoll_active := false

var brain: RefCounted
var ragdoll: Ragdoll
var kit_data: Dictionary = {}
var character: Dictionary = {}
var char_root: Node3D
var char_anim: AnimationPlayer
var char_skel: Skeleton3D
var char_current := ""
var char_materials: Array[StandardMaterial3D] = []
var char_labels: Array[Label3D] = []
var char_label_front: Label3D
var char_label_back: Label3D
var char_mesh: MeshInstance3D
var _camera_fade := 1.0
var _gait := 0.0
var _accel := 0.0
var _along := 0.0
var _yaw_rate := 0.0
var _last_yaw := 0.0
var proc_visual: Node3D
var speed_mult := 1.0
var accel_mult := 1.0
var power_mult := 1.0
var stamina_mult := 1.0
var strength_mult := 1.0
var _collision_cd := 0.0
var _steer_dir := Vector3.ZERO
var idle_motion: IdleMotion
var blob: MeshInstance3D


func setup(p_match: Node, p_team: int, p_club: int, p_role: String, p_index: int, p_home: Vector3) -> void:
	match_ref = p_match
	team = p_team
	club = p_club
	role = p_role
	is_keeper = p_role == "GK"
	number = [1, 2, 3, 8, 10][p_index % 5]
	home = p_home
	collision_layer = 2
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(55)
	floor_snap_length = 0.45

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.86
	add_child(shape)

	kit_data = Teams.kit_for(club, p_index)
	kit_data.number = number
	character = Teams.character_for(club, p_index, p_role)
	speed_mult = float(character.get("speed", 1.0))
	accel_mult = float(character.get("accel", 1.0))
	power_mult = float(character.get("power", 1.0))
	stamina_mult = float(character.get("stamina", 1.0))
	strength_mult = float(character.get("strength", 1.0))
	_build_visual(kit_data)
	_build_marker()
	blob = VisualFX.blob_shadow(Vector2(1.0, 1.35), 0.26)
	blob.position.y = 0.016
	add_child(blob)


func _build_visual(kit: Dictionary) -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var primary := _mat(kit.primary.darkened(0.16), 0.7)
	var secondary := _mat(kit.secondary, 0.7)
	var trim := _mat(kit.trim, 0.55)
	var shorts_mat := _mat(kit.shorts.darkened(0.05), 0.85)
	var socks_mat := _mat(kit.socks.darkened(0.1), 0.85)
	var skin_mat := _mat(kit.skin, 0.72)
	var boot_mat := _mat(Color(0.055, 0.06, 0.07), 0.4)

	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.44, 0.50, 0.30)
	torso.mesh = tm
	torso.material_override = primary
	torso.position.y = 1.19
	visual.add_child(torso)

	var collar := MeshInstance3D.new()
	collar.mesh = LowPoly.prism(0.145, 0.145, 0.055, 8)
	collar.material_override = trim
	collar.position.y = 1.455
	visual.add_child(collar)

	var shorts := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.41, 0.26, 0.31)
	shorts.mesh = sm
	shorts.material_override = shorts_mat
	shorts.position.y = 0.855
	visual.add_child(shorts)

	var neck := MeshInstance3D.new()
	neck.mesh = LowPoly.prism(0.072, 0.078, 0.13, 6)
	neck.material_override = skin_mat
	neck.position.y = 1.515
	visual.add_child(neck)

	var head := MeshInstance3D.new()
	head.mesh = LowPoly.icosahedron(0.165)
	head.material_override = skin_mat
	head.position.y = 1.685
	head.scale = Vector3(1.0, 1.12, 0.94)
	visual.add_child(head)

	var chest_num := Label3D.new()
	chest_num.text = str(number)
	chest_num.font_size = 110
	chest_num.pixel_size = 0.0020
	chest_num.modulate = kit.trim
	chest_num.outline_size = 0
	chest_num.position = Vector3(0, 1.17, 0.156)
	chest_num.double_sided = false
	visual.add_child(chest_num)

	var back_num := Label3D.new()
	back_num.text = str(number)
	back_num.font_size = 120
	back_num.pixel_size = 0.0022
	back_num.modulate = kit.trim
	back_num.outline_size = 0
	back_num.position = Vector3(0, 1.2, -0.158)
	back_num.rotation_degrees = Vector3(0, 180, 0)
	back_num.double_sided = false
	visual.add_child(back_num)

	for side in [-1.0, 1.0]:
		var sleeve := MeshInstance3D.new()
		sleeve.mesh = LowPoly.prism(0.105, 0.082, 0.19, 6)
		sleeve.material_override = primary
		sleeve.position = Vector3(side * 0.265, 1.355, 0)
		sleeve.rotation.z = side * 0.22
		visual.add_child(sleeve)
		var cuff := MeshInstance3D.new()
		cuff.mesh = LowPoly.prism(0.083, 0.078, 0.045, 6)
		cuff.material_override = trim
		cuff.position = Vector3(side * 0.285, 1.255, 0)
		cuff.rotation.z = side * 0.22
		visual.add_child(cuff)

	arm_l = _make_arm(0.285, 1.40, skin_mat, trim)
	arm_r = _make_arm(-0.285, 1.40, skin_mat, trim)
	visual.add_child(arm_l)
	visual.add_child(arm_r)

	leg_l = _make_leg(0.115, skin_mat, socks_mat, boot_mat, shorts_mat, trim)
	leg_r = _make_leg(-0.115, skin_mat, socks_mat, boot_mat, shorts_mat, trim)
	visual.add_child(leg_l)
	visual.add_child(leg_r)
	_attach_character(kit)


func _attach_character(kit: Dictionary) -> void:
	proc_visual = Node3D.new()
	proc_visual.name = "ProcVisual"
	visual.add_child(proc_visual)
	for child in visual.get_children():
		if child != proc_visual:
			child.reparent(proc_visual, false)
	proc_visual.visible = false

	var scene: PackedScene = load(str(character.get("scene", "")))
	if scene == null:
		proc_visual.visible = true
		return
	char_root = scene.instantiate()
	char_root.name = "Character"
	visual.add_child(char_root)
	char_skel = char_root.find_child("Skeleton3D", true, false)
	char_anim = char_root.find_child("AnimationPlayer", true, false)
	_tint_character(char_root, kit)
	_build_generated_body(kit)
	_add_shirt_numbers(char_root, kit)
	if char_skel != null:
		idle_motion = IdleMotion.new()
		idle_motion.phase = float(number) * 0.43
		char_skel.add_child(idle_motion)
	if char_anim != null:
		char_anim.play("idle")
		char_current = "idle"


func _build_generated_body(kit: Dictionary) -> void:
	if char_skel == null or char_mesh == null:
		return
	var variant := _variant_index()
	var mesh: ArrayMesh = Characters.cached_body(variant, kit)
	if mesh == null:
		mesh = HUMAN_MESH.new().build(char_skel, char_mesh.skin, kit, variant)
		if mesh != null:
			Characters.store_body(variant, kit, mesh)
	if mesh == null:
		return
	var body := MeshInstance3D.new()
	body.name = "BodyMesh"
	body.mesh = mesh
	body.skin = char_mesh.skin
	char_mesh.get_parent().add_child(body)
	body.transform = char_mesh.transform
	body.skeleton = body.get_path_to(char_skel)
	char_mesh.visible = false


## Variant of the character pack this player uses, taken from its model path.
func _variant_index() -> int:
	for part in str(character.get("scene", "")).split("/"):
		if part.length() >= 2 and part.substr(0, 2).is_valid_int():
			return clampi(int(part.substr(0, 2)) - 1, 0, Characters.variant_count() - 1)
	return absi(club + number) % Characters.variant_count()


func _tint_character(root: Node3D, kit: Dictionary) -> void:
	var mesh: MeshInstance3D = root.find_child("Mannequin", true, false)
	if mesh == null:
		return
	char_mesh = mesh
	char_materials.clear()
	for i in mesh.mesh.get_surface_count():
		var base := mesh.mesh.surface_get_material(i)
		if base == null:
			continue
		var mat := base.duplicate() as StandardMaterial3D
		if mat == null:
			continue
		var mat_name := base.resource_name.to_lower()
		if "shirt_a" in mat_name:
			mat.albedo_color = kit.secondary if is_keeper else kit.primary
		elif "shirt_b" in mat_name:
			mat.albedo_color = kit.primary if is_keeper else kit.secondary
		elif "shorts" in mat_name:
			mat.albedo_color = kit.shorts
		elif "socks" in mat_name:
			mat.albedo_color = kit.socks
		elif "skin" in mat_name:
			kit.skin = mat.albedo_color
		VisualFX.dress_character(mat, mat_name)
		mesh.set_surface_override_material(i, mat)
		char_materials.append(mat)


func _add_shirt_numbers(root: Node3D, kit: Dictionary) -> void:
	var ink := _number_ink(kit)
	var front := Label3D.new()
	front.text = str(kit.number)
	front.font_size = 112
	front.pixel_size = 0.0017
	front.modulate = ink
	front.outline_size = 12
	front.outline_modulate = Color(0.03, 0.03, 0.04, 0.6) if ink.get_luminance() > 0.5 else Color(0.97, 0.97, 0.95, 0.55)
	front.shaded = true
	front.position = Vector3(0, 1.30, 0.140)
	front.double_sided = false
	root.add_child(front)
	char_labels.append(front)
	char_label_front = front
	var back := Label3D.new()
	back.text = str(kit.number)
	back.font_size = 128
	back.pixel_size = 0.0026
	back.modulate = ink
	back.outline_size = 14
	back.outline_modulate = front.outline_modulate
	back.shaded = true
	back.position = Vector3(0, 1.30, -0.136)
	back.rotation_degrees = Vector3(0, 180, 0)
	back.double_sided = false
	root.add_child(back)
	char_labels.append(back)
	char_label_back = back
	# Shorts number rides the thigh bone, so it follows the leg on its own.
	if char_skel != null:
		var holder := BoneAttachment3D.new()
		holder.bone_name = "thigh_r"
		char_skel.add_child(holder)
		var small := Label3D.new()
		small.text = str(kit.number)
		small.font_size = 64
		small.pixel_size = 0.0011
		small.modulate = ink
		small.outline_size = 6
		small.outline_modulate = front.outline_modulate
		small.shaded = true
		small.double_sided = false
		small.position = Vector3(-0.010, -0.062, 0.098)
		holder.add_child(small)


## Black or white ink, whichever reads better against both shirt tones.
func _number_ink(kit: Dictionary) -> Color:
	var primary: Color = kit.get("primary", Color.WHITE)
	var secondary: Color = kit.get("secondary", Color.BLACK)
	var dark := Color(0.05, 0.06, 0.07)
	var light := Color(0.98, 0.98, 0.95)
	var dark_gap: float = minf(absf(dark.get_luminance() - primary.get_luminance()), absf(dark.get_luminance() - secondary.get_luminance()))
	var light_gap: float = minf(absf(light.get_luminance() - primary.get_luminance()), absf(light.get_luminance() - secondary.get_luminance()))
	return dark if dark_gap >= light_gap else light

func _update_shirt_numbers() -> void:
	if char_skel == null or char_label_front == null:
		return
	var chest := char_skel.find_bone("chest")
	if chest < 0:
		return
	var pose := char_skel.get_bone_global_pose(chest)
	var center := char_skel.global_transform * pose.origin
	var yaw := visual.rotation.y
	var forward := Vector3(sin(yaw), 0.0, cos(yaw))
	char_label_front.global_position = center + forward * 0.140 + Vector3.UP * 0.06
	char_label_back.global_position = center - forward * 0.136 + Vector3.UP * 0.06
	char_label_front.rotation.y = yaw
	char_label_back.rotation.y = yaw + PI


func set_camera_fade(target: float, delta: float) -> void:
	_camera_fade = move_toward(_camera_fade, clampf(target, 0.1, 1.0), delta * 4.5)
	_apply_camera_fade()


func camera_fade() -> float:
	return _camera_fade


func _apply_camera_fade() -> void:
	if char_mesh == null:
		return
	var alpha := _camera_fade
	var transparent := alpha < 0.995
	for mat in char_materials:
		mat.albedo_color.a = alpha
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if transparent else BaseMaterial3D.TRANSPARENCY_DISABLED
	char_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if transparent else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for lbl in char_labels:
		lbl.modulate.a = alpha



## Additive athletic layer over the baked clips: forward drive from the real
## acceleration, shoulder and hip counter-rotation with the stride, lean into
## turns and a slow breath when standing. Angles stay small so the baked gait
## still reads, but the body stops looking robotic.
func _athletic_pose(delta: float, speed: float) -> void:
	if char_skel == null:
		return
	var norm := clampf(speed / SPRINT_SPEED, 0.0, 1.0)
	_gait += delta * (2.6 + speed * 1.55)
	var along: float = velocity.dot(facing())
	_accel = lerpf(_accel, (along - _along) / maxf(delta, 0.0001), delta * 8.0)
	_along = along
	var drive := clampf(_accel * 0.010, -0.10, 0.14)
	var turn := wrapf(visual.rotation.y - _last_yaw, -PI, PI)
	_last_yaw = visual.rotation.y
	_yaw_rate = lerpf(_yaw_rate, turn / maxf(delta, 0.0001), delta * 10.0)
	var roll := clampf(-_yaw_rate * 0.075, -0.15, 0.15)
	var swing := sin(_gait)
	var lean := 0.10 * norm + drive

	_rotate_bone("spine", Vector3(lean * 0.55, swing * 0.05, roll * 0.5))
	_rotate_bone("chest", Vector3(lean * 0.45, -swing * 0.08, roll * 0.5))
	_rotate_bone("hips", Vector3(-lean * 0.20, swing * 0.06, roll * 0.25))
	_rotate_bone("head", Vector3(-lean * 0.30, swing * 0.03, -roll * 0.30))

	var arm := swing * (0.10 + 0.20 * norm)
	_rotate_bone("upper_arm_l", Vector3(-arm, 0.0, 0.05 * norm))
	_rotate_bone("upper_arm_r", Vector3(arm, 0.0, -0.05 * norm))
	_rotate_bone("forearm_l", Vector3(maxf(0.0, -arm) * 0.55, 0.0, 0.0))
	_rotate_bone("forearm_r", Vector3(maxf(0.0, arm) * 0.55, 0.0, 0.0))

	if norm < 0.06:
		var breathe := sin(_anim * 1.7) * 0.012
		_rotate_bone("chest", Vector3(breathe, 0.0, 0.0))
		_rotate_bone("upper_arm_l", Vector3(0.0, 0.0, -0.03))
		_rotate_bone("upper_arm_r", Vector3(0.0, 0.0, 0.03))


func _rotate_bone(bone_name: String, offset: Vector3) -> void:
	var index := char_skel.find_bone(bone_name)
	if index < 0:
		return
	var pose: Quaternion = char_skel.get_bone_pose_rotation(index)
	char_skel.set_bone_pose_rotation(index, pose * Quaternion.from_euler(offset))

func _update_character_anim(delta: float, speed: float) -> void:
	if char_anim == null:
		return
	var want := "idle"
	var rate := 1.0
	match state:
		St.DIVE:
			want = "jump"
			rate = 1.25
		St.GETUP:
			want = "stand_up"
			rate = 1.05
		St.FALL:
			want = "sit_down"
			rate = 1.4
		St.CELEBRATE:
			want = "jump"
			rate = 1.0
		St.KICK:
			want = "run"
			rate = 1.5
		St.SLIDE:
			want = "run"
			rate = 1.7
		St.STUMBLE:
			want = "walk"
			rate = 1.55
		_:
			if speed > 6.2:
				want = "run"
				rate = clampf(speed / 7.4, 0.85, 1.35)
			elif speed > 0.5:
				want = "walk"
				rate = clampf(speed / 3.4, 0.65, 1.45)
	if want != char_current:
		char_current = want
		char_anim.play(want, 0.18)
		char_anim.seek(0.0, true)
	char_anim.speed_scale = lerpf(char_anim.speed_scale, rate, delta * 6.0)


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic_specular = 0.18
	m.metallic = 0.0
	return m


func _make_leg(x: float, skin_mat: Material, socks_mat: Material, boot_mat: Material, shorts_mat: Material, trim_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0.86, 0)
	var short_leg := MeshInstance3D.new()
	short_leg.mesh = LowPoly.prism(0.105, 0.095, 0.20, 6)
	short_leg.material_override = shorts_mat
	short_leg.position.y = -0.07
	pivot.add_child(short_leg)
	var thigh := MeshInstance3D.new()
	thigh.mesh = LowPoly.prism(0.088, 0.078, 0.30, 6)
	thigh.material_override = skin_mat
	thigh.position.y = -0.26
	pivot.add_child(thigh)
	var knee := Node3D.new()
	knee.position = Vector3(0, -0.40, 0)
	pivot.add_child(knee)
	if x > 0.0:
		knee_l = knee
	else:
		knee_r = knee
	var shin := MeshInstance3D.new()
	shin.mesh = LowPoly.prism(0.077, 0.062, 0.32, 6)
	shin.material_override = socks_mat
	shin.position.y = -0.16
	knee.add_child(shin)
	var band := MeshInstance3D.new()
	band.mesh = LowPoly.prism(0.08, 0.08, 0.045, 6)
	band.material_override = trim_mat
	band.position.y = -0.01
	knee.add_child(band)
	var boot := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.10, 0.29)
	boot.mesh = bm
	boot.material_override = boot_mat
	boot.position = Vector3(0, -0.345, 0.062)
	knee.add_child(boot)
	return pivot


func _make_arm(x: float, y: float, skin_mat: Material, trim_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	var upper := MeshInstance3D.new()
	upper.mesh = LowPoly.prism(0.064, 0.056, 0.30, 6)
	upper.material_override = skin_mat
	upper.position.y = -0.15
	pivot.add_child(upper)
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -0.30, 0)
	elbow.rotation.x = -0.2
	pivot.add_child(elbow)
	if x > 0.0:
		elbow_l = elbow
	else:
		elbow_r = elbow
	var forearm := MeshInstance3D.new()
	forearm.mesh = LowPoly.prism(0.056, 0.048, 0.26, 6)
	forearm.material_override = skin_mat
	forearm.position.y = -0.13
	elbow.add_child(forearm)
	var hand := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.09, 0.11, 0.09)
	hand.mesh = hm
	hand.material_override = skin_mat
	hand.position.y = -0.30
	elbow.add_child(hand)
	var wrist := MeshInstance3D.new()
	wrist.mesh = LowPoly.prism(0.06, 0.06, 0.04, 6)
	wrist.material_override = trim_mat
	wrist.position.y = -0.245
	elbow.add_child(wrist)
	pivot.rotation.z = 0.10 * signf(x)
	return pivot


func _build_marker() -> void:
	marker = Node3D.new()
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.17
	cm.height = 0.3
	cm.radial_segments = 4
	cone.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.25)
	cone.material_override = mat
	cone.rotation_degrees = Vector3(180, 0, 0)
	cone.position.y = 2.25
	marker.add_child(cone)
	marker.visible = false
	add_child(marker)


func set_controlled(value: bool) -> void:
	is_user = value
	marker.visible = value


func facing() -> Vector3:
	if visual == null:
		return Vector3.FORWARD
	return Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y))


func ball_distance() -> float:
	if match_ref == null or match_ref.ball == null:
		return 999.0
	var d: Vector3 = match_ref.ball.global_position - global_position
	d.y = 0.0
	return d.length()


func energy_factor() -> float:
	return lerpf(0.72, 1.0, clampf(stamina / 100.0, 0.0, 1.0))


func max_speed_now() -> float:
	var base: float = SPRINT_SPEED if sprinting and stamina > 3.0 else WALK_SPEED
	if state == St.STUMBLE:
		base *= 0.45
	elif state == St.KICK:
		base *= 0.55
	elif state == St.SLIDE or state == St.FALL or state == St.GETUP:
		base = 0.0
	return base * energy_factor() * speed_mult


func _physics_process(delta: float) -> void:
	if match_ref == null:
		return

	var active: bool = match_ref.playing
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	_anim += delta
	_collision_cd = maxf(0.0, _collision_cd - delta)
	if idle_motion != null:
		var still := state == St.NORMAL and ragdoll == null and active and Vector2(velocity.x, velocity.z).length() < 0.35
		idle_motion.weight = move_toward(idle_motion.weight, 1.0 if still else 0.0, delta * 2.6)

	if ragdoll != null:
		_tick_ragdoll(delta)
		return

	if not active:
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		velocity.y -= 22.0 * delta
		move_and_slide()
		_animate(delta, 0.0)
		return

	_tick_state(delta)

	if is_user:
		sprinting = match_ref.user_sprint and stamina > 3.0 and state == St.NORMAL
	else:
		if brain != null:
			brain.think(delta)

	var speed_target := max_speed_now()
	if state == St.SLIDE:
		velocity.x = slide_dir.x * maxf(2.0, velocity.x * 0.0 + 10.5 * clampf(state_timer / 0.5, 0.0, 1.0))
		velocity.z = slide_dir.z * maxf(2.0, 10.5 * clampf(state_timer / 0.5, 0.0, 1.0))
	elif state == St.FALL or state == St.GETUP or state == St.DIVE:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	else:
		var desire := move_input
		desire.y = 0.0
		if desire.length() > 1.0:
			desire = desire.normalized()
		var flat_speed := Vector2(velocity.x, velocity.z).length()
		var target := Vector3.ZERO
		if desire.length() > 0.05:
			# Steering has inertia: the body carves into a new direction instead
			# of snapping the velocity vector to the input.
			var steer_rate := 7.0 + 5.0 * clampf(1.0 - flat_speed / SPRINT_SPEED, 0.0, 1.0)
			_steer_dir = _steer_dir.lerp(desire.normalized(), clampf(delta * steer_rate, 0.0, 1.0))
			if _steer_dir.length() < 0.01:
				_steer_dir = desire.normalized()
			_steer_dir = _steer_dir.normalized()
			target = _steer_dir * speed_target
		else:
			_steer_dir = Vector3.ZERO
		var rate: float = DECEL * accel_mult
		if desire.length() > 0.05:
			# Acceleration fades with speed, and hard direction changes cost momentum.
			rate = ACCEL * accel_mult * lerpf(1.0, 0.42, clampf(flat_speed / SPRINT_SPEED, 0.0, 1.0))
			if flat_speed > 1.0:
				var current_dir := Vector3(velocity.x, 0.0, velocity.z).normalized()
				var turn_dot := current_dir.dot(desire.normalized())
				if turn_dot < 0.25:
					rate *= lerpf(0.45, 0.85, clampf((turn_dot + 1.0) * 0.5, 0.0, 1.0))
		velocity.x = move_toward(velocity.x, target.x, rate * delta)
		velocity.z = move_toward(velocity.z, target.z, rate * delta)

	velocity.y -= 24.0 * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, -RUNOFF_LIMIT_X, RUNOFF_LIMIT_X)
	global_position.z = clampf(global_position.z, -RUNOFF_LIMIT_Z, RUNOFF_LIMIT_Z)

	_separate_from_players(delta)
	if _collision_cd <= 0.0 and state == St.NORMAL and Vector2(velocity.x, velocity.z).length() > 6.0:
		_check_body_collisions()
	_track_balance(delta)

	_update_stamina(delta)
	_interact_ball(delta)
	_animate(delta, Vector2(velocity.x, velocity.z).length())


const RUNOFF_LIMIT_X := 46.0
const RUNOFF_LIMIT_Z := 66.0


func _tick_ragdoll(delta: float) -> void:
	if ragdoll == null:
		return
	var c: Vector3 = ragdoll.center()
	global_position = Vector3(clampf(c.x, -46.0, 46.0), 0.0, clampf(c.z, -66.0, 66.0))
	if blob != null:
		blob.scale = Vector3(1.6, 1.0, 1.9)
	velocity = Vector3.ZERO
	move_input = Vector3.ZERO
	state_timer -= delta
	if state_timer <= 0.0 or (state_timer < 1.35 and ragdoll.is_settled()):
		_get_up()


func _knock_down(dir: Vector3, power: float) -> void:
	if ragdoll != null or match_ref == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01:
		d = -facing()
	d = d.normalized()
	if match_ref.has_method("can_spawn_ragdoll") and not match_ref.can_spawn_ragdoll():
		# Physics budget reached: keep the hit readable with a scripted fall.
		velocity = d * (2.5 + power * 0.25)
		state = St.FALL
		state_timer = 0.85
		stamina = maxf(0.0, stamina - 8.0)
		Sfx.play("tackle", -6.0, randf_range(0.9, 1.1))
		return
	ragdoll = Ragdoll.new()
	match_ref.add_child(ragdoll)
	var pose := {
		"leg_l": leg_l.rotation.x, "knee_l": knee_l.rotation.x if knee_l else 0.0,
		"leg_r": leg_r.rotation.x, "knee_r": knee_r.rotation.x if knee_r else 0.0,
		"arm_l": arm_l.rotation.x, "elbow_l": elbow_l.rotation.x if elbow_l else 0.0,
		"arm_r": arm_r.rotation.x, "elbow_r": elbow_r.rotation.x if elbow_r else 0.0,
		"lean": visual.rotation.x,
	}
	ragdoll.build(kit_data, global_position, visual.rotation.y, velocity, d, power, self, pose)
	_ragdoll_active = true
	set_camera_fade(1.0, 10.0)
	visual.visible = false
	marker.visible = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	state = St.FALL
	state_timer = 2.6
	stamina = maxf(0.0, stamina - 12.0)
	Sfx.play("tackle", -3.0, randf_range(0.85, 1.05))
	Sfx.buzz(45)
	if match_ref.has_method("on_ragdoll"):
		match_ref.on_ragdoll(self)


func _get_up() -> void:
	var settle_yaw := visual.rotation.y
	var face_up := true
	if ragdoll != null:
		settle_yaw = ragdoll.settle_yaw()
		face_up = ragdoll.face_up()
		ragdoll.release_character(self)
		ragdoll.queue_free()
		ragdoll = null
	if _ragdoll_active:
		_ragdoll_active = false
		if match_ref != null and match_ref.has_method("on_ragdoll_end"):
			match_ref.on_ragdoll_end()
	visual.visible = true
	if blob != null:
		blob.scale = Vector3.ONE
	# Start from the lying pose and rise smoothly instead of snapping upright.
	_getup_roll = -1.0 if face_up else 1.0
	visual.rotation = Vector3(_getup_roll, settle_yaw, 0)
	visual.position = Vector3(0, -0.42, 0)
	if knee_l:
		knee_l.rotation.x = 0.9
	if knee_r:
		knee_r.rotation.x = 0.9
	arm_l.rotation.x = -0.9
	arm_r.rotation.x = -0.9
	collision_layer = 2
	collision_mask = 1 | 2
	state = St.GETUP
	state_timer = _getup_dur
	marker.visible = is_user
	possession = false


func clear_ragdoll() -> void:
	if ragdoll != null:
		ragdoll.release_character(self)
		ragdoll.queue_free()
		ragdoll = null
	if _ragdoll_active:
		_ragdoll_active = false
		if match_ref != null and match_ref.has_method("on_ragdoll_end"):
			match_ref.on_ragdoll_end()
	visual.visible = true
	if blob != null:
		blob.scale = Vector3.ONE
	visual.rotation = Vector3(0, visual.rotation.y, 0)
	visual.position = Vector3.ZERO
	collision_layer = 2
	collision_mask = 1 | 2
	state = St.NORMAL
	possession = false


func _tick_state(delta: float) -> void:
	if state_timer > 0.0:
		state_timer -= delta
	if state == St.KICK and state_timer <= 0.0:
		state = St.NORMAL
	elif state == St.SLIDE and state_timer <= 0.0:
		state = St.GETUP
		state_timer = 0.28
	elif state == St.STUMBLE and state_timer <= 0.0:
		if randf() < 0.45:
			state = St.FALL
			state_timer = 0.9
			Sfx.play("tackle", -8.0, 1.1)
		else:
			state = St.NORMAL
	elif state == St.FALL and state_timer <= 0.0:
		state = St.GETUP
		state_timer = 0.45
	elif state == St.GETUP and state_timer <= 0.0:
		state = St.NORMAL
	elif state == St.DIVE and state_timer <= 0.0:
		state = St.GETUP
		state_timer = 0.5
	elif state == St.CELEBRATE and state_timer <= 0.0:
		state = St.NORMAL


func _update_stamina(delta: float) -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 1.0
	if sprinting and moving:
		stamina = maxf(0.0, stamina - 15.0 * delta / stamina_mult)
	elif state == St.SLIDE:
		stamina = maxf(0.0, stamina - 6.0 * delta / stamina_mult)
	else:
		stamina = minf(100.0, stamina + 11.0 * delta * stamina_mult)


func _interact_ball(delta: float) -> void:
	var b = match_ref.ball
	if b == null:
		return
	possession = false
	if state != St.NORMAL:
		return
	var to: Vector3 = b.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 1.55 or b.global_position.y > 1.6:
		return

	var n: Vector3 = to.normalized() if dist > 0.01 else facing()

	if dist < 0.66:
		b.global_position = Vector3(
			global_position.x + n.x * 0.74,
			maxf(b.global_position.y, Ball.RADIUS + 0.01),
			global_position.z + n.z * 0.74
		)
		var push: float = velocity.dot(n)
		if push > 0.0:
			b.linear_velocity += n * (push * 0.45 + 0.5)

	if dist < 1.25:
		possession = true
		b.last_touch_team = team
		b.last_touch = self
		var speed: float = b.linear_velocity.length()
		if speed > 11.0:
			b.linear_velocity *= 0.55
		if speed < 11.0:
			var target := global_position + facing() * 0.80
			var err: Vector3 = target - b.global_position
			err.y = 0.0
			var v: Vector3 = b.linear_velocity
			var k := 0.30
			b.linear_velocity = Vector3(
				lerpf(v.x, err.x * 8.0 + velocity.x * 0.85, k),
				v.y,
				lerpf(v.z, err.z * 8.0 + velocity.z * 0.85, k)
			)
			touch_timer -= delta
			if touch_timer <= 0.0:
				touch_timer = 0.38
				if Vector2(velocity.x, velocity.z).length() > 2.0:
					b.linear_velocity += facing() * 0.3 + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))


func _check_body_collisions() -> void:
	for other in match_ref.players_near(global_position, 0.85):
		if other == self or other.ragdoll != null:
			continue
		var rel: float = (velocity - other.velocity).length()
		if rel > 8.6:
			var dir: Vector3 = other.global_position - global_position
			_collision_cd = 1.2
			receive_push(dir, rel * 0.55)
			if randf() < 0.5 and other.state == St.NORMAL:
				other.receive_push(-dir, rel * 0.4)
			if match_ref.has_method("on_contact_foul"):
				var offender: PlayerBody = self if velocity.length() >= other.velocity.length() else other
				var victim: PlayerBody = other if offender == self else self
				match_ref.on_contact_foul(offender, victim, rel)
			return


func _separate_from_players(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	for item in match_ref.players_near(global_position, 0.95):
		var other: PlayerBody = item
		if other == self or other.ragdoll != null or other.state == St.FALL:
			continue
		var away: Vector3 = global_position - other.global_position
		away.y = 0.0
		var dist := away.length()
		if dist < 0.02 or dist > BODY_RADIUS * 2.0:
			continue
		var n := away / dist
		var overlapping := BODY_RADIUS * 2.0 - dist
		# Shoulder-to-shoulder contact: exchange momentum by mass instead of
		# teleporting, so the stronger player keeps more of the charge.
		var closing := (velocity - other.velocity).dot(n)
		if closing < 0.0:
			var m_a: float = maxf(0.72, strength_mult)
			var m_b: float = maxf(0.72, other.strength_mult)
			var impulse: float = (-closing) / (1.0 / m_a + 1.0 / m_b) * 0.92
			velocity += n * impulse / m_a
			other.velocity -= n * impulse / m_b
		velocity += n * overlapping * 6.0 * delta
		other.velocity -= n * overlapping * 3.0 * delta
		if flat.length() > 6.4 and closing < -3.0 and other.state == St.NORMAL:
			other._imbalance = minf(1.4, other._imbalance + (-closing) * 0.08)


func _track_balance(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	if state != St.NORMAL or speed < 0.6:
		_imbalance = maxf(0.0, _imbalance - delta * 0.9)
		_turn_lean = lerpf(_turn_lean, 0.0, delta * 4.0)
		return
	var yaw := atan2(flat.x, flat.z)
	var yaw_delta := wrapf(yaw - _last_move_yaw, -PI, PI)
	_last_move_yaw = yaw
	var turn_rate := absf(yaw_delta) / maxf(delta, 0.001)
	var stress := clampf((speed - 6.0) / SPRINT_SPEED, 0.0, 1.0) * turn_rate
	_turn_lean = lerpf(_turn_lean, clampf(-yaw_delta * 1.3, -0.22, 0.22), delta * 5.0)
	if stress > 2.4:
		_imbalance += (stress - 2.4) * delta * 0.55
	else:
		_imbalance = maxf(0.0, _imbalance - delta * 0.75)
	if _imbalance > 1.1:
		_imbalance = 0.0
		state = St.STUMBLE
		state_timer = 0.34
		Sfx.buzz(10)


func kick(dir: Vector3, power: float, lift: float, spin: float) -> bool:
	if state != St.NORMAL or kick_cooldown > 0.0:
		return false
	var b = match_ref.ball
	if b == null:
		return false
	var to: Vector3 = b.global_position - global_position
	to.y = 0.0
	if to.length() > 1.95:
		return false
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		return false
	flat = flat.normalized()
	if to.length() > 0.05 and flat.dot(to.normalized()) < -0.25:
		return false
	power = clampf(power * power_mult, 2.0, 34.0)
	b.kick(flat, power, lift, spin, team, self)
	state = St.KICK
	state_timer = 0.3
	kick_cooldown = 0.35
	stamina = maxf(0.0, stamina - power * 0.55 / stamina_mult)
	Sfx.play("kick", clampf(power * 0.35 - 6.0, -12.0, 3.0), randf_range(0.92, 1.06))
	Sfx.buzz(8)
	if match_ref.has_method("register_kick"):
		match_ref.register_kick(self, power)
	ball_kicked.emit()
	return true


func pass_to(target: Vector3, power_bonus: float = 0.0, lofted: bool = false) -> bool:
	var b = match_ref.ball
	if b == null:
		return false
	var d: Vector3 = target - b.global_position
	d.y = 0.0
	var dist := d.length()
	if dist < 0.5:
		return false
	var power: float = clampf(6.5 + dist * 0.52 + power_bonus, 7.0, 26.0)
	var lift: float = 0.42 if lofted else 0.10
	return kick(d.normalized(), power, lift, 3.0)


func shoot_at(target: Vector3, accuracy: float = 1.0) -> bool:
	var b = match_ref.ball
	if b == null:
		return false
	var d: Vector3 = target - b.global_position
	d.y = 0.0
	var dist := d.length()
	var spread := (1.0 - clampf(accuracy, 0.0, 1.0)) * 0.35
	var dir := (d.normalized() + Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))).normalized()
	var power: float = clampf(15.5 + dist * 0.42, 13.0, 30.0)
	return kick(dir, power, 0.16, 9.0)


func start_slide() -> void:
	if state != St.NORMAL or stamina < 18.0 or kick_cooldown > 0.0:
		return
	var dir := move_input
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = facing()
	slide_dir = dir.normalized()
	state = St.SLIDE
	state_timer = 0.52
	stamina = maxf(0.0, stamina - 16.0)
	Sfx.play("tackle", -4.0, randf_range(0.9, 1.1))
	Sfx.buzz(18)
	if match_ref.has_method("register_tackle"):
		match_ref.register_tackle(team)
	velocity = slide_dir * 10.5
	var b = match_ref.ball
	var won_ball := false
	if b != null and ball_distance() < 1.4:
		if b.global_position.y < 1.0:
			b.kick(slide_dir, 11.0, 0.22, -5.0, team, self)
			b.global_position += slide_dir * 0.2
			ball_kicked.emit()
			won_ball = true
	var hit: PlayerBody = null
	for p in match_ref.players_near(global_position, 1.35):
		if p.team != team and p != self:
			p.receive_push(slide_dir, 6.0 * strength_mult)
			if hit == null and p is PlayerBody:
				hit = p
	if hit != null and not won_ball and match_ref.has_method("on_tackle_foul"):
		match_ref.on_tackle_foul(self, hit)


func receive_push(dir: Vector3, power: float) -> void:
	if state == St.SLIDE or ragdoll != null:
		return
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var effective := power / maxf(0.75, strength_mult)
	velocity += d * effective * 0.82
	_imbalance = minf(1.6, _imbalance + effective * 0.09)
	if state == St.NORMAL or state == St.KICK:
		if effective >= 4.4:
			_knock_down(d, effective)
		else:
			state = St.STUMBLE
			state_timer = 0.2 + clampf(power * 0.03, 0.0, 0.18)
			Sfx.buzz(12)


func keeper_dive(dir: Vector3) -> void:
	if state != St.NORMAL:
		return
	state = St.DIVE
	state_timer = 0.7
	velocity = dir.normalized() * 9.5
	Sfx.buzz(18)


func celebrate() -> void:
	if state == St.FALL or state == St.GETUP:
		return
	state = St.CELEBRATE
	state_timer = 2.5
	move_input = Vector3.ZERO


func _animate(delta: float, speed: float) -> void:
	if visual == null:
		return
	var target_yaw := visual.rotation.y
	var move_ref := move_input
	if Vector2(velocity.x, velocity.z).length() > 0.3:
		move_ref = Vector3(velocity.x, 0.0, velocity.z)
	elif is_user and move_input.length() < 0.1 and possession:
		move_ref = facing()
	if move_ref.length() > 0.1:
		target_yaw = atan2(move_ref.x, move_ref.z)
	var diff := wrapf(target_yaw - visual.rotation.y, -PI, PI)
	visual.rotation.y += diff * clampf(delta * 12.0, 0.0, 1.0)

	var target_rot := Vector3.ZERO
	var target_y := 0.0
	var arm_target := 0.0

	if state == St.SLIDE:
		target_rot.z = 1.35
		target_y = -0.32
	elif state == St.FALL:
		target_rot.x = -1.15
		target_y = -0.55
	elif state == St.GETUP:
		var rise: float = clampf(1.0 - state_timer / _getup_dur, 0.0, 1.0)
		target_rot.x = _getup_roll * (1.0 - rise)
		target_y = -0.42 * (1.0 - rise)
		if knee_l:
			knee_l.rotation.x = 0.9 * (1.0 - rise)
		if knee_r:
			knee_r.rotation.x = 0.9 * (1.0 - rise)
		arm_l.rotation.x = -0.9 * (1.0 - rise)
		arm_r.rotation.x = -0.9 * (1.0 - rise)
	elif state == St.STUMBLE:
		target_rot.x = -0.35 + sin(_anim * 30.0) * 0.12
		target_rot.z = sin(_anim * 24.0) * 0.18
	elif state == St.CELEBRATE:
		arm_target = -2.7
		target_y = absf(sin(_anim * 6.0)) * 0.18
	elif state == St.DIVE:
		target_rot.z = 1.2
		target_y = -0.4
	elif state == St.KICK:
		target_rot.x = 0.18
	elif state == St.NORMAL and speed > 0.5:
		var accel := (Vector3(velocity.x, 0.0, velocity.z) - _prev_flat) / maxf(delta, 0.001)
		var accel_lean := clampf(accel.dot(facing()) * 0.012, -0.1, 0.1)
		_lean = lerpf(_lean, clampf(speed / 9.0, 0.0, 1.0) * 0.16 + accel_lean, delta * 6.0)
		target_rot.x = _lean
		target_rot.z = _turn_lean

	if state == St.NORMAL and speed > 0.4:
		_stride += delta * (5.5 + speed * 1.35)
		var amp := clampf(speed / 8.5, 0.25, 1.0) * 0.85
		leg_l.rotation.x = sin(_stride) * amp
		leg_r.rotation.x = -sin(_stride) * amp
		arm_l.rotation.x = -sin(_stride) * amp * 0.75
		arm_r.rotation.x = sin(_stride) * amp * 0.75
		arm_l.rotation.z = 0.12
		arm_r.rotation.z = -0.12
		if knee_l:
			knee_l.rotation.x = maxf(0.0, -sin(_stride)) * 1.05 * amp
		if knee_r:
			knee_r.rotation.x = maxf(0.0, sin(_stride)) * 1.05 * amp
		if elbow_l:
			elbow_l.rotation.x = -0.25 - 0.3 * maxf(0.0, sin(_stride))
		if elbow_r:
			elbow_r.rotation.x = -0.25 - 0.3 * maxf(0.0, -sin(_stride))
		target_y = absf(sin(_stride * 2.0)) * 0.035
	elif state == St.KICK:
		var p: float = 1.0 - clampf(state_timer / 0.3, 0.0, 1.0)
		var swing: float = sin(p * PI)
		leg_r.rotation.x = -1.25 * swing
		leg_l.rotation.x = 0.25 * swing
		if knee_r:
			knee_r.rotation.x = 0.95 * (1.0 - swing)
		if knee_l:
			knee_l.rotation.x = 0.2 * swing
		arm_l.rotation.x = 0.8 * swing
		arm_r.rotation.x = -0.5 * swing
	elif state == St.CELEBRATE:
		leg_l.rotation.x = sin(_anim * 9.0) * 0.3
		leg_r.rotation.x = -sin(_anim * 9.0) * 0.3
	else:
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, delta * 10.0)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, delta * 10.0)
		if knee_l:
			knee_l.rotation.x = lerpf(knee_l.rotation.x, 0.0, delta * 10.0)
		if knee_r:
			knee_r.rotation.x = lerpf(knee_r.rotation.x, 0.0, delta * 10.0)
		if elbow_l:
			elbow_l.rotation.x = lerpf(elbow_l.rotation.x, -0.2, delta * 8.0)
		if elbow_r:
			elbow_r.rotation.x = lerpf(elbow_r.rotation.x, -0.2, delta * 8.0)

	if arm_target != 0.0:
		arm_l.rotation.x = lerpf(arm_l.rotation.x, arm_target, delta * 6.0)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, arm_target, delta * 6.0)

	_prev_flat = Vector3(velocity.x, 0.0, velocity.z)
	var blend := 9.0 if state != St.GETUP else 6.5
	visual.rotation.x = lerpf(visual.rotation.x, target_rot.x, delta * blend)
	visual.rotation.z = lerpf(visual.rotation.z, target_rot.z, delta * blend)
	visual.position.y = lerpf(visual.position.y, target_y, delta * (10.0 if state != St.GETUP else 7.0))
	_update_character_anim(delta, speed)
	_athletic_pose(delta, speed)
	_update_shirt_numbers()

	if marker.visible:
		_marker_t += delta
		marker.position.y = sin(_marker_t * 4.0) * 0.06
		marker.rotation.y += delta * 2.2
