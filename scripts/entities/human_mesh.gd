class_name HumanMesh
extends RefCounted
## Builds a footballer body mesh bound to the pack's existing 24-bone skeleton.
##
## The GLB pack ships a faceless mannequin. Instead of replacing the rig, which
## would discard the ten baked animations and the bone ragdoll, this class models
## a new body around the very same joint positions and skins it with the pack's
## own Skin resource: every animation and every ragdoll pose keeps working.
##
## Geometry is authored in skeleton space (+Z forward, +Y up) and split into one
## surface per uniform part, which is what lets each kit keep its stripes, halves
## or sash pattern.

const SIDES := 20
const SKIN := 0
const SHIRT_A := 1
const SHIRT_B := 2
const SHORTS := 3
const SOCKS := 4
const BOOTS := 5
const HAIR := 6
const TRIM := 7
const EYE := 8
const SOLE := 9
const LIP := 10
const BROW := 11
const SURFACE_COUNT := 12

var joints := {}
var st: Array[SurfaceTool] = []
var bones := {}
var look := {}
var pattern := "solid"
var sleeve_long := false


func build(skeleton: Skeleton3D, skin_res: Skin, kit: Dictionary, variant: int) -> ArrayMesh:
	if skin_res == null:
		return null
	bones.clear()
	for i in skeleton.get_bone_count():
		bones[skeleton.get_bone_name(i)] = i
	for bone in Characters.BONES:
		if bones.has(bone):
			joints[bone] = skeleton.get_bone_global_rest(int(bones[bone])).origin
	look = Characters.look(variant)
	pattern = String(kit.get("pattern", "solid"))
	sleeve_long = String(look.get("sleeve", "short")) == "long"
	st.clear()
	for _i in SURFACE_COUNT:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append(tool)
	_build_torso()
	_build_arms()
	_build_hands()
	_build_legs()
	_build_boots()
	_build_head()
	return _commit(kit, variant)


# ---------------------------------------------------------------- geometry ----

func _joint(bone: String, side: String = "") -> Vector3:
	if side == "":
		return joints.get(bone, Vector3.ZERO)
	var key := bone + "_" + side
	var v: Vector3 = joints.get(key, joints.get(bone, Vector3.ZERO))
	return v


## One slice of a limb or torso: an ellipse around `center`, perpendicular to
## the local direction, with a weight set shared by its vertices.
func _ring(center: Vector3, axis: Vector3, rx: float, rz: float, w: Dictionary) -> Dictionary:
	var t := axis.normalized()
	if t.length() < 0.001:
		t = Vector3.UP
	var right := t.cross(Vector3.BACK)
	if right.length() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized()
	var fwd := t.cross(right).normalized()
	var pts := PackedVector3Array()
	pts.resize(SIDES)
	for i in SIDES:
		var a := TAU * float(i) / float(SIDES)
		pts[i] = center + right * (cos(a) * rx) + fwd * (sin(a) * rz)
	return {"pts": pts, "w": w, "c": center}


func _blend(a: String, b: String, t: float) -> Dictionary:
	if b == "" or t <= 0.0:
		return {a: 1.0}
	if t >= 1.0:
		return {b: 1.0}
	return {a: 1.0 - t, b: t}


## Chooses the shirt surface for one quad from where that quad actually sits on
## the body, so stripes run vertically and the sash is a clean diagonal instead
## of a staircase driven by ring indices.
func _pattern_surface(a: int, b: int, center: Vector3) -> int:
	if a == b:
		return a
	var angle := atan2(center.x, center.z)
	if angle < 0.0:
		angle += TAU
	match pattern:
		"stripes":
			var stripe := int(floor(angle / (TAU / 10.0)))
			return a if (stripe % 2) == 0 else b
		"halves":
			return a if center.x >= 0.0 else b
		"sash":
			var band: float = absf(center.x * 0.72 + (center.y - 1.06) * 1.05)
			return b if band < 0.052 else a
		_:
			return a

func _push(si: int, pos: Vector3, w: Dictionary) -> void:
	var tool := st[si]
	var ids := PackedInt32Array([0, 0, 0, 0])
	var wts := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var slot := 0
	for bone in w.keys():
		if slot >= 4:
			break
		if not bones.has(bone):
			continue
		ids[slot] = int(bones[bone])
		wts[slot] = float(w[bone])
		slot += 1
	if slot == 0:
		ids[0] = int(bones.get("hips", 0))
		wts[0] = 1.0
	tool.set_bones(ids)
	tool.set_weights(wts)
	tool.add_vertex(pos)


func _tri(si: int, a: Vector3, b: Vector3, c: Vector3, w: Dictionary) -> void:
	_push(si, a, w)
	_push(si, b, w)
	_push(si, c, w)


## Emits a quad with outward-facing winding, decided against the local centre so
## the result is correct whatever the handedness of the ring basis.
func _quad(si: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, w: Dictionary, center: Vector3) -> void:
	var n := (b - a).cross(c - a)
	var mid := (a + b + c + d) * 0.25
	if n.dot(mid - center) < 0.0:
		_tri(si, a, d, c, w)
		_tri(si, a, c, b, w)
	else:
		_tri(si, a, b, c, w)
		_tri(si, a, c, d, w)


func _shell(rings: Array, surf_a: int, surf_b: int, cap_start: bool = false, cap_end: bool = false) -> void:
	for r in rings.size() - 1:
		var lower: Dictionary = rings[r]
		var upper: Dictionary = rings[r + 1]
		var lp: PackedVector3Array = lower["pts"]
		var up: PackedVector3Array = upper["pts"]
		var w: Dictionary = upper["w"]
		var center: Vector3 = ((lower["c"] as Vector3) + (upper["c"] as Vector3)) * 0.5
		for s in SIDES:
			var s1 := (s + 1) % SIDES
			var surf := _pattern_surface(surf_a, surf_b, (lp[s] + up[s] + up[s1] + lp[s1]) * 0.25)
			_quad(surf, lp[s], up[s], up[s1], lp[s1], w, center)
	if cap_start:
		_cap(rings[0], surf_a, false)
	if cap_end:
		_cap(rings[rings.size() - 1], surf_a, true)


func _cap(ring: Dictionary, surf: int, flip: bool) -> void:
	var pts: PackedVector3Array = ring["pts"]
	var w: Dictionary = ring["w"]
	var c: Vector3 = ring["c"]
	var tip := c
	for p in pts:
		tip += p
	tip = (tip / float(SIDES + 1))
	var axis := c - tip
	if axis.length() < 0.0001:
		axis = Vector3.UP if flip else Vector3.DOWN
	for s in SIDES:
		var s1 := (s + 1) % SIDES
		var a := c
		var b := pts[s]
		var d := pts[s1]
		var n := (b - a).cross(d - a)
		var dir := (b + d) * 0.5 - c
		var want := axis
		if n.dot(want) >= 0.0:
			_tri(surf, a, b, d, w)
		else:
			_tri(surf, a, d, b, w)


## Rings kept in the X-Y plane and swept along +Z, for parts shaped like a foot.
func _sweep_z(slices: Array, weights: Array, surf: int) -> void:
	var rings := []
	for i in slices.size():
		var s: Dictionary = slices[i]
		var c: Vector3 = s["c"]
		var rx := float(s["rx"])
		var ry := float(s["ry"])
		var pts := PackedVector3Array()
		pts.resize(SIDES)
		for k in SIDES:
			var a := TAU * float(k) / float(SIDES)
			pts[k] = c + Vector3(cos(a) * rx, sin(a) * ry, 0.0)
		rings.append({"pts": pts, "w": weights[i], "c": c})
	_shell(rings, surf, surf, true, true)


## A limb: slices swept along the bone chain, weighted per slice.
func _limb(slices: Array, weights: Array, surf: int, cap_start: bool = true, cap_end: bool = true) -> void:
	var rings := []
	for i in slices.size():
		var s: Dictionary = slices[i]
		var center: Vector3 = s["c"]
		var axis := Vector3.UP
		if i + 1 < slices.size():
			axis = (slices[i + 1]["c"] as Vector3) - center
		elif i > 0:
			axis = center - (slices[i - 1]["c"] as Vector3)
		rings.append(_ring(center, axis, float(s["rx"]), float(s.get("rz", s["rx"])), weights[i]))
	_shell(rings, surf, surf, cap_start, cap_end)


# ------------------------------------------------------------------ torso -----

func _build_torso() -> void:
	var rows := [
		[0.885, 0.150, 0.104, 0.000, "hips", "", 0.0],
		[0.945, 0.148, 0.102, 0.000, "hips", "spine", 0.15],
		[1.010, 0.140, 0.096, 0.000, "spine", "", 0.0],
		[1.075, 0.136, 0.094, 0.004, "spine", "", 0.0],
		[1.140, 0.146, 0.100, 0.006, "spine", "chest", 0.25],
		[1.205, 0.162, 0.108, 0.008, "chest", "", 0.0],
		[1.270, 0.176, 0.116, 0.008, "chest", "", 0.0],
		[1.330, 0.196, 0.122, 0.006, "chest", "", 0.0],
		[1.385, 0.196, 0.118, 0.002, "chest", "", 0.0],
		[1.412, 0.192, 0.112, 0.000, "chest", "", 0.0],
		[1.438, 0.170, 0.104, -0.002, "chest", "", 0.0],
		[1.458, 0.106, 0.088, -0.004, "chest", "", 0.0],
	]
	var rings := []
	for row in rows:
		var w := _blend(row[4], row[5], row[6])
		rings.append(_ring(Vector3(0.0, row[0], row[3]), Vector3.UP, row[1], row[2], w))
	_shell(rings, SHIRT_A, SHIRT_B, true, false)

	# Neck column in skin tone, from the collar up to the jaw.
	_limb([
		{"c": Vector3(0.0, 1.436, -0.004), "rx": 0.072, "rz": 0.064},
		{"c": Vector3(0.0, 1.492, -0.008), "rx": 0.060, "rz": 0.056},
		{"c": Vector3(0.0, 1.556, -0.012), "rx": 0.061, "rz": 0.058},
	], [_blend("chest", "neck", 0.6), _blend("neck", "", 0.0), _blend("neck", "head", 0.35)], SKIN)

	# Shorts: hip block plus the two fabric tubes the thighs hang from.
	_limb([
		{"c": Vector3(0.0, 0.995, 0.0), "rx": 0.166, "rz": 0.114},
		{"c": Vector3(0.0, 0.940, 0.0), "rx": 0.172, "rz": 0.118},
		{"c": Vector3(0.0, 0.870, 0.002), "rx": 0.174, "rz": 0.120},
		{"c": Vector3(0.0, 0.800, 0.004), "rx": 0.168, "rz": 0.116},
	], [_blend("spine", "hips", 0.4), _blend("hips", "", 0.0), _blend("hips", "", 0.0), _blend("hips", "", 0.0)], SHORTS)
	for side in ["l", "r"]:
		var hip := _joint("thigh", side)
		var leg_bone: String = "thigh_" + side
		_limb([
			{"c": Vector3(hip.x, 0.830, 0.004), "rx": 0.092, "rz": 0.096},
			{"c": Vector3(hip.x, 0.740, 0.004), "rx": 0.094, "rz": 0.096},
			{"c": Vector3(hip.x, 0.688, 0.004), "rx": 0.089, "rz": 0.091},
		], [_blend("hips", leg_bone, 0.3), _blend(leg_bone, "", 0.0), _blend(leg_bone, "", 0.0)], SHORTS)

	# Collar band.
	_limb([
		{"c": Vector3(0.0, 1.444, -0.004), "rx": 0.106, "rz": 0.090},
		{"c": Vector3(0.0, 1.462, -0.004), "rx": 0.092, "rz": 0.078},
	], [_blend("chest", "", 0.0), _blend("chest", "", 0.0)], TRIM)


func _build_arms() -> void:
	for side in ["l", "r"]:
		var shoulder := _joint("upper_arm", side)
		var elbow := _joint("forearm", side)
		var wrist := _joint("hand", side)
		var upper: String = "upper_arm_" + side
		var fore: String = "forearm_" + side
		var hand: String = "hand_" + side
		# Deltoid cap, then the arm: bicep, elbow, forearm taper down to the wrist.
		_limb([
			{"c": Vector3(shoulder.x, 1.414, 0.0), "rx": 0.060, "rz": 0.058},
			{"c": Vector3(shoulder.x, 1.372, 0.0), "rx": 0.064, "rz": 0.062},
			{"c": Vector3(lerpf(shoulder.x, elbow.x, 0.28), lerpf(shoulder.y, elbow.y, 0.28), 0.0), "rx": 0.060, "rz": 0.058},
			{"c": Vector3(lerpf(shoulder.x, elbow.x, 0.60), lerpf(shoulder.y, elbow.y, 0.60), -0.006), "rx": 0.052, "rz": 0.050},
			{"c": Vector3(lerpf(shoulder.x, elbow.x, 0.86), lerpf(shoulder.y, elbow.y, 0.86), -0.008), "rx": 0.046, "rz": 0.045},
			{"c": elbow, "rx": 0.044, "rz": 0.044},
			{"c": Vector3(lerpf(elbow.x, wrist.x, 0.22), lerpf(elbow.y, wrist.y, 0.22), -0.012), "rx": 0.048, "rz": 0.046},
			{"c": Vector3(lerpf(elbow.x, wrist.x, 0.62), lerpf(elbow.y, wrist.y, 0.62), -0.010), "rx": 0.038, "rz": 0.037},
			{"c": Vector3(lerpf(elbow.x, wrist.x, 0.90), lerpf(elbow.y, wrist.y, 0.90), -0.008), "rx": 0.030, "rz": 0.031},
		], [
			_blend("chest", upper, 0.7), _blend("chest", upper, 0.25), _blend(upper, "", 0.0), _blend(upper, "", 0.0),
			_blend(upper, "", 0.0), _blend(upper, fore, 0.5), _blend(fore, "", 0.0), _blend(fore, "", 0.0),
			_blend(fore, hand, 0.3),
		], SKIN)

		# Fabric shoulder cap: a closed dome over the joint, so the sleeve never
		# shows its own opening (which read as a bright disc on the shoulder).
		_limb([
			{"c": Vector3(shoulder.x, 1.432, 0.0), "rx": 0.058, "rz": 0.057},
			{"c": Vector3(shoulder.x, 1.404, 0.0), "rx": 0.083, "rz": 0.081},
			{"c": Vector3(shoulder.x, 1.372, 0.0), "rx": 0.080, "rz": 0.078},
		], [_blend("chest", upper, 0.65), _blend("chest", upper, 0.25), _blend(upper, "", 0.0)], SHIRT_A, true, true)

		if sleeve_long:
			var cuff := Vector3(lerpf(elbow.x, wrist.x, 0.94), lerpf(elbow.y, wrist.y, 0.94), -0.008)
			_limb([
				{"c": Vector3(shoulder.x, 1.410, 0.0), "rx": 0.062, "rz": 0.061},
				{"c": Vector3(shoulder.x, 1.412, 0.0), "rx": 0.081, "rz": 0.079},
				{"c": Vector3(lerpf(shoulder.x, elbow.x, 0.45), lerpf(shoulder.y, elbow.y, 0.45), 0.0), "rx": 0.068, "rz": 0.066},
				{"c": elbow, "rx": 0.054, "rz": 0.054},
				{"c": Vector3(lerpf(elbow.x, wrist.x, 0.60), lerpf(elbow.y, wrist.y, 0.60), -0.012), "rx": 0.050, "rz": 0.048},
				{"c": cuff, "rx": 0.036, "rz": 0.036},
			], [_blend("chest", upper, 0.7), _blend("chest", upper, 0.2), _blend(upper, "", 0.0),
				_blend(upper, fore, 0.5), _blend(fore, "", 0.0), _blend(fore, hand, 0.3)], SHIRT_A, true, true)
			_limb([
				{"c": cuff + Vector3(0.0, 0.014, 0.0), "rx": 0.038, "rz": 0.038},
				{"c": cuff - Vector3(0.0, 0.012, 0.0), "rx": 0.037, "rz": 0.037},
			], [_blend(fore, "", 0.0), _blend(fore, "", 0.0)], TRIM)
		else:
			var hem := Vector3(lerpf(shoulder.x, elbow.x, 0.46), lerpf(shoulder.y, elbow.y, 0.46), -0.002)
			_limb([
				{"c": Vector3(shoulder.x, 1.410, 0.0), "rx": 0.064, "rz": 0.063},
				{"c": Vector3(shoulder.x, 1.412, 0.0), "rx": 0.083, "rz": 0.081},
				{"c": Vector3(lerpf(shoulder.x, elbow.x, 0.24), lerpf(shoulder.y, elbow.y, 0.24), 0.0), "rx": 0.072, "rz": 0.070},
				{"c": hem, "rx": 0.062, "rz": 0.060},
			], [_blend("chest", upper, 0.7), _blend("chest", upper, 0.25), _blend(upper, "", 0.0), _blend(upper, "", 0.0)], SHIRT_A, true, true)
			_limb([
				{"c": hem + Vector3(0.0, 0.012, 0.0), "rx": 0.064, "rz": 0.062},
				{"c": hem - Vector3(0.0, 0.012, 0.0), "rx": 0.063, "rz": 0.061},
			], [_blend(upper, "", 0.0), _blend(upper, "", 0.0)], TRIM)


## Palm plus five fingers, each driven by the pack's own finger bones.
func _build_hands() -> void:
	for side in ["l", "r"]:
		var wrist := _joint("hand", side)
		var hand: String = "hand_" + side
		var thumb: String = "thumb_" + side
		var index: String = "index_" + side
		var rest: String = "fingers_" + side
		_limb([
			{"c": wrist + Vector3(0.0, -0.006, -0.002), "rx": 0.032, "rz": 0.040},
			{"c": Vector3(wrist.x, wrist.y - 0.036, -0.002), "rx": 0.030, "rz": 0.049},
			{"c": Vector3(wrist.x, wrist.y - 0.064, -0.002), "rx": 0.028, "rz": 0.050},
		], [_blend("forearm_" + side, hand, 0.45), _blend(hand, "", 0.0), _blend(hand, "", 0.0)], SKIN)

		var finger_z := [0.042, 0.014, -0.014, -0.040]
		var finger_len := [0.048, 0.056, 0.052, 0.043]
		var finger_bone := [index, index, rest, rest]
		for f in 4:
			var base := Vector3(wrist.x, wrist.y - 0.064, finger_z[f] - 0.002)
			var tip := base + Vector3(0.0, -float(finger_len[f]), 0.0)
			var bone: String = finger_bone[f]
			_limb([
				{"c": base, "rx": 0.012, "rz": 0.012},
				{"c": base.lerp(tip, 0.55), "rx": 0.011, "rz": 0.011},
				{"c": tip, "rx": 0.008, "rz": 0.008},
			], [_blend(hand, bone, 0.6), _blend(bone, "", 0.0), _blend(bone, "", 0.0)], SKIN)

		var thumb_base := Vector3(wrist.x, wrist.y - 0.026, 0.034)
		var thumb_tip := thumb_base + Vector3(0.0, -0.048, 0.034)
		_limb([
			{"c": thumb_base, "rx": 0.014, "rz": 0.014},
			{"c": thumb_base.lerp(thumb_tip, 0.6), "rx": 0.012, "rz": 0.012},
			{"c": thumb_tip, "rx": 0.009, "rz": 0.009},
		], [_blend(hand, thumb, 0.6), _blend(thumb, "", 0.0), _blend(thumb, "", 0.0)], SKIN)

func _build_legs() -> void:
	for side in ["l", "r"]:
		var hip := _joint("thigh", side)
		var knee := _joint("shin", side)
		var ankle := _joint("foot", side)
		var thigh: String = "thigh_" + side
		var shin: String = "shin_" + side
		_limb([
			{"c": Vector3(hip.x, 0.900, 0.002), "rx": 0.088, "rz": 0.090},
			{"c": Vector3(lerpf(hip.x, knee.x, 0.18), lerpf(hip.y, knee.y, 0.18), 0.002), "rx": 0.092, "rz": 0.094},
			{"c": Vector3(lerpf(hip.x, knee.x, 0.45), lerpf(hip.y, knee.y, 0.45), 0.002), "rx": 0.080, "rz": 0.084},
			{"c": Vector3(lerpf(hip.x, knee.x, 0.75), lerpf(hip.y, knee.y, 0.75), 0.0), "rx": 0.064, "rz": 0.068},
			{"c": knee + Vector3(0.0, 0.020, 0.002), "rx": 0.058, "rz": 0.060},
			{"c": knee, "rx": 0.055, "rz": 0.056},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.14), lerpf(knee.y, ankle.y, 0.14), 0.006), "rx": 0.058, "rz": 0.062},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.32), lerpf(knee.y, ankle.y, 0.32), 0.006), "rx": 0.059, "rz": 0.063},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.62), lerpf(knee.y, ankle.y, 0.62), 0.002), "rx": 0.046, "rz": 0.048},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.90), lerpf(knee.y, ankle.y, 0.90), 0.0), "rx": 0.034, "rz": 0.036},
			{"c": ankle + Vector3(0.0, 0.020, -0.002), "rx": 0.032, "rz": 0.034},
		], [
			_blend("hips", thigh, 0.35), _blend(thigh, "", 0.0), _blend(thigh, "", 0.0), _blend(thigh, "", 0.0),
			_blend(thigh, shin, 0.3), _blend(thigh, shin, 0.6), _blend(shin, "", 0.0), _blend(shin, "", 0.0),
			_blend(shin, "", 0.0), _blend(shin, "", 0.0), _blend(shin, "", 0.0),
		], SKIN)

		var sock_w := _blend(shin, "", 0.0)
		_limb([
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.06), lerpf(knee.y, ankle.y, 0.06), 0.006), "rx": 0.062, "rz": 0.066},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.34), lerpf(knee.y, ankle.y, 0.34), 0.006), "rx": 0.064, "rz": 0.068},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.66), lerpf(knee.y, ankle.y, 0.66), 0.002), "rx": 0.050, "rz": 0.052},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.94), lerpf(knee.y, ankle.y, 0.94), 0.0), "rx": 0.038, "rz": 0.040},
			{"c": ankle + Vector3(0.0, 0.014, -0.004), "rx": 0.040, "rz": 0.042},
		], [sock_w, sock_w, sock_w, sock_w, sock_w], SOCKS)
		_limb([
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.22), lerpf(knee.y, ankle.y, 0.22), 0.006), "rx": 0.0645, "rz": 0.0685},
			{"c": Vector3(lerpf(knee.x, ankle.x, 0.13), lerpf(knee.y, ankle.y, 0.13), 0.006), "rx": 0.064, "rz": 0.068},
		], [sock_w, sock_w], TRIM)


func _build_boots() -> void:
	for side in ["l", "r"]:
		var ankle := _joint("foot", side)
		var x := ankle.x
		var bone: String = "foot_" + side
		var fw := _blend(bone, "", 0.0)
		# Ankle collar, then the foot itself swept forward along +Z with the
		# cross sections kept vertical, so the boot sits flat on the grass.
		_limb([
			{"c": Vector3(x, 0.162, -0.010), "rx": 0.042, "rz": 0.048},
			{"c": Vector3(x, 0.120, -0.006), "rx": 0.048, "rz": 0.056},
			{"c": Vector3(x, 0.092, -0.004), "rx": 0.050, "rz": 0.060},
		], [_blend("shin_" + side, bone, 0.55), _blend("shin_" + side, bone, 0.2), fw], BOOTS)
		_sweep_z([
			{"c": Vector3(x, 0.052, -0.078), "rx": 0.038, "ry": 0.042},
			{"c": Vector3(x, 0.050, -0.030), "rx": 0.046, "ry": 0.048},
			{"c": Vector3(x, 0.046, 0.030), "rx": 0.050, "ry": 0.046},
			{"c": Vector3(x, 0.040, 0.090), "rx": 0.048, "ry": 0.038},
			{"c": Vector3(x, 0.036, 0.150), "rx": 0.040, "ry": 0.028},
			{"c": Vector3(x, 0.034, 0.196), "rx": 0.024, "ry": 0.016},
		], [fw, fw, fw, fw, fw, fw], BOOTS)
		_sweep_z([
			{"c": Vector3(x, 0.012, -0.082), "rx": 0.044, "ry": 0.012},
			{"c": Vector3(x, 0.010, -0.030), "rx": 0.052, "ry": 0.012},
			{"c": Vector3(x, 0.010, 0.060), "rx": 0.055, "ry": 0.012},
			{"c": Vector3(x, 0.012, 0.150), "rx": 0.046, "ry": 0.010},
			{"c": Vector3(x, 0.020, 0.202), "rx": 0.026, "ry": 0.008},
		], [fw, fw, fw, fw, fw], SOLE)
		# Lace panel on the instep and a heel tab.
		_sweep_z([
			{"c": Vector3(x, 0.078, 0.020), "rx": 0.030, "ry": 0.008},
			{"c": Vector3(x, 0.072, 0.080), "rx": 0.034, "ry": 0.008},
			{"c": Vector3(x, 0.056, 0.130), "rx": 0.026, "ry": 0.007},
		], [fw, fw, fw], TRIM)

## The head is built from a skull profile of stacked rings, then the face parts
## are placed against the front surface plane (z = cz + 0.083 on the eye line),
## so eyes, brows, nose and mouth sit on the skin instead of floating inside it.
func _build_head() -> void:
	var head: Vector3 = joints.get("head", Vector3(0.0, 1.537, -0.014))
	var cz: float = head.z
	var rows := [
		[1.545, 0.036, 0.044, 0.010],
		[1.560, 0.052, 0.062, 0.008],
		[1.580, 0.065, 0.076, 0.004],
		[1.604, 0.072, 0.082, 0.000],
		[1.632, 0.076, 0.086, -0.002],
		[1.660, 0.077, 0.087, -0.004],
		[1.688, 0.075, 0.085, -0.006],
		[1.716, 0.070, 0.079, -0.010],
		[1.744, 0.058, 0.066, -0.014],
		[1.768, 0.036, 0.042, -0.018],
		[1.780, 0.016, 0.020, -0.020],
	]
	var w_head := _blend("head", "", 0.0)
	var w_base := _blend("neck", "head", 0.7)
	var rings := []
	for i in rows.size():
		rings.append(_ring(Vector3(0.0, rows[i][0], cz + rows[i][3]), Vector3.UP, rows[i][1], rows[i][2],
			w_base if i == 0 else w_head))
	_shell(rings, SKIN, SKIN, true, true)

	# Jaw and chin, shallow enough to keep a jawline instead of a beak.
	_limb([
		{"c": Vector3(0.0, 1.560, cz + 0.028), "rx": 0.034, "rz": 0.026},
		{"c": Vector3(0.0, 1.578, cz + 0.038), "rx": 0.048, "rz": 0.036},
		{"c": Vector3(0.0, 1.600, cz + 0.042), "rx": 0.056, "rz": 0.042},
	], [w_base, w_head, w_head], SKIN)

	# Nose: bridge, tip and nostril base.
	_limb([
		{"c": Vector3(0.0, 1.674, cz + 0.076), "rx": 0.009, "rz": 0.007},
		{"c": Vector3(0.0, 1.648, cz + 0.094), "rx": 0.010, "rz": 0.009},
		{"c": Vector3(0.0, 1.628, cz + 0.088), "rx": 0.008, "rz": 0.007},
	], [w_head, w_head, w_head], SKIN)
	_limb([
		{"c": Vector3(-0.014, 1.630, cz + 0.080), "rx": 0.006, "rz": 0.006},
		{"c": Vector3(0.014, 1.630, cz + 0.080), "rx": 0.006, "rz": 0.006},
	], [w_head, w_head], SKIN)
	# Ears, sitting on the sides of the skull.
	for s in [-1.0, 1.0]:
		_limb([
			{"c": Vector3(s * 0.074, 1.652, cz - 0.004), "rx": 0.007, "rz": 0.020},
			{"c": Vector3(s * 0.084, 1.652, cz - 0.008), "rx": 0.005, "rz": 0.015},
		], [w_head, w_head], SKIN)

	# Mouth: lips in a darker skin tone, with a slight upper lip.
	_limb([
		{"c": Vector3(0.0, 1.586, cz + 0.078), "rx": 0.019, "rz": 0.005},
		{"c": Vector3(0.0, 1.590, cz + 0.084), "rx": 0.016, "rz": 0.004},
	], [w_head, w_head], LIP)
	_limb([
		{"c": Vector3(0.0, 1.580, cz + 0.080), "rx": 0.017, "rz": 0.004},
		{"c": Vector3(0.0, 1.583, cz + 0.085), "rx": 0.014, "rz": 0.003},
	], [w_head, w_head], LIP)

	# Eyes: a dark almond set into the socket. No painted eye white: at this
	# polycount a white sclera reads as a mask band, not as an eye.
	for s in [-1.0, 1.0]:
		_limb([
			{"c": Vector3(s * 0.030, 1.658, cz + 0.072), "rx": 0.013, "rz": 0.008},
			{"c": Vector3(s * 0.030, 1.658, cz + 0.084), "rx": 0.011, "rz": 0.007},
		], [w_head, w_head], EYE)
		# Eyebrow, slightly lighter than the hair so it does not merge with the eye.
		_limb([
			{"c": Vector3(s * 0.038, 1.674, cz + 0.078), "rx": 0.014, "rz": 0.0035},
			{"c": Vector3(s * 0.022, 1.677, cz + 0.083), "rx": 0.012, "rz": 0.003},
		], [w_head, w_head], BROW)
	# Hair: a cap that hugs the skull. Its front edge is pulled back a little so the
	# hairline sits behind the forehead instead of floating in front of it, which is
	# what made the brow read as a black band.
	var cap := []
	for i in range(6, rows.size()):
		var y: float = rows[i][0] + 0.002
		var rx: float = rows[i][1] + 0.007
		var rz: float = rows[i][2] + 0.007
		var z: float = cz + rows[i][3] - 0.002
		if i == rows.size() - 1:
			y = rows[i][0] + 0.004
			rx = 0.020
			rz = 0.024
		var ring := _ring(Vector3(0.0, y, z), Vector3.UP, rx, rz, w_head)
		if i <= 6:
			var pts: PackedVector3Array = ring["pts"]
			for k in pts.size():
				if pts[k].z > cz + 0.040:
					pts[k].z -= 0.016
		cap.append(ring)
	_shell(cap, HAIR, HAIR, false, true)
	for s in [-1.0, 1.0]:
		_limb([
			{"c": Vector3(s * 0.070, 1.700, cz - 0.006), "rx": 0.008, "rz": 0.024},
			{"c": Vector3(s * 0.068, 1.664, cz - 0.004), "rx": 0.006, "rz": 0.018},
		], [w_head, w_head], HAIR)
	_limb([
		{"c": Vector3(0.0, 1.716, cz - 0.062), "rx": 0.058, "rz": 0.020},
		{"c": Vector3(0.0, 1.664, cz - 0.070), "rx": 0.050, "rz": 0.018},
	], [w_head, w_head], HAIR)
	if bool(look.get("beard", false)):
		_limb([
			{"c": Vector3(0.0, 1.552, cz + 0.016), "rx": 0.036, "rz": 0.038},
			{"c": Vector3(0.0, 1.578, cz + 0.012), "rx": 0.062, "rz": 0.070},
			{"c": Vector3(0.0, 1.606, cz + 0.006), "rx": 0.072, "rz": 0.080},
		], [w_base, w_head, w_head], HAIR)

# -------------------------------------------------------------- assemble ------

func _commit(kit: Dictionary, variant: int) -> ArrayMesh:
	var hair: Color = look.get("hair", Color(0.10, 0.08, 0.07))
	var mats := {}
	mats[SKIN] = Characters.skin_material(kit.get("skin", Color(0.72, 0.52, 0.38)))
	mats[SHIRT_A] = Characters.garment_material("shirt_a", kit.get("primary", Color.WHITE))
	mats[SHIRT_B] = Characters.garment_material("shirt_b", kit.get("secondary", Color.BLACK))
	mats[SHORTS] = Characters.garment_material("shorts", kit.get("shorts", Color.BLACK))
	mats[SOCKS] = Characters.garment_material("socks", kit.get("socks", Color.WHITE))
	mats[BOOTS] = Characters.garment_material("boots", Color(0.97, 0.97, 0.95))
	mats[TRIM] = Characters.garment_material("socks", kit.get("trim", Color.WHITE))
	mats[SOLE] = Characters.garment_material("boots", Color(0.09, 0.10, 0.11))
	mats[HAIR] = Characters.hair_material(hair)
	mats[EYE] = Characters.eye_material()
	mats[LIP] = Characters.lip_material(kit.get("skin", Color(0.72, 0.52, 0.38)))
	mats[BROW] = Characters.brow_material(hair)
	var names := ["skin", "shirt_a", "shirt_b", "shorts", "socks", "boots", "hair", "trim", "eye", "sole", "lip", "brow"]
	var mesh := ArrayMesh.new()
	mesh.resource_name = "footballer_%d" % variant
	for i in SURFACE_COUNT:
		var tool: SurfaceTool = st[i]
		tool.index()
		tool.generate_normals()
		tool.commit(mesh)
		var idx := mesh.get_surface_count() - 1
		if idx < 0:
			continue
		mesh.surface_set_material(idx, mats.get(i, mats[SKIN]))
		mesh.surface_set_name(idx, names[i])
	return mesh
