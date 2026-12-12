class_name IdleMotion
extends SkeletonModifier3D
## Subtle additive life while the character stands still: breathing, weight
## shifts between the legs, shoulder and arm drift and slow head look-arounds,
## layered on top of the imported idle clip.

const BONES := [
	"hips", "spine", "chest", "neck", "head",
	"upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "hand_l", "hand_r",
	"thigh_l", "thigh_r", "shin_l", "shin_r",
]

var weight := 0.0
var phase := 0.0
var _time := 0.0
var _idx := {}


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or weight <= 0.001:
		return
	if _idx.is_empty():
		for bone in BONES:
			var i := skel.find_bone(bone)
			if i >= 0:
				_idx[bone] = i
	_time += delta
	var w := weight
	var t := _time

	# Breathing: chest rises faster than the belly, shoulders follow.
	var breath := sin(t * 1.32 + phase)
	var breath2 := sin(t * 1.32 + phase + 0.9)
	_add(skel, "chest", Vector3(1, 0, 0), breath * 0.016 * w)
	_add(skel, "spine", Vector3(1, 0, 0), breath2 * 0.009 * w)
	_add(skel, "neck", Vector3(1, 0, 0), -breath2 * 0.006 * w)

	# Weight shift from one leg to the other, with a slow wobble on top.
	var shift := sin(t * 0.34 + phase)
	var wobble := sin(t * 0.57 + phase * 1.7) * 0.35
	var lean := shift + wobble
	_add(skel, "hips", Vector3(0, 0, 1), lean * 0.013 * w)
	_add(skel, "hips", Vector3(0, 1, 0), sin(t * 0.21 + phase) * 0.01 * w)
	_add(skel, "spine", Vector3(0, 0, 1), -lean * 0.008 * w)
	_add(skel, "chest", Vector3(0, 0, 1), -lean * 0.005 * w)
	_add(skel, "thigh_l", Vector3(0, 0, 1), lean * 0.014 * w)
	_add(skel, "thigh_r", Vector3(0, 0, 1), lean * 0.012 * w)
	_add(skel, "shin_l", Vector3(1, 0, 0), maxf(lean, 0.0) * 0.016 * w)
	_add(skel, "shin_r", Vector3(1, 0, 0), maxf(-lean, 0.0) * 0.016 * w)

	# Arms: small swing that lags the torso, never a metronome.
	_add(skel, "upper_arm_l", Vector3(0, 0, 1), sin(t * 0.83 + phase) * 0.026 * w)
	_add(skel, "upper_arm_r", Vector3(0, 0, 1), -sin(t * 0.79 + phase + 0.5) * 0.024 * w)
	_add(skel, "upper_arm_l", Vector3(1, 0, 0), sin(t * 0.61 + phase + 0.3) * 0.014 * w)
	_add(skel, "upper_arm_r", Vector3(1, 0, 0), sin(t * 0.67 + phase + 1.1) * 0.013 * w)
	_add(skel, "forearm_l", Vector3(1, 0, 0), sin(t * 0.71 + phase + 0.9) * 0.018 * w)
	_add(skel, "forearm_r", Vector3(1, 0, 0), sin(t * 0.74 + phase + 1.6) * 0.017 * w)
	_add(skel, "hand_l", Vector3(0, 1, 0), sin(t * 0.52 + phase) * 0.02 * w)
	_add(skel, "hand_r", Vector3(0, 1, 0), -sin(t * 0.49 + phase + 0.8) * 0.02 * w)

	# Head: slow look-around and the tiny stabilising counter-rotation.
	_add(skel, "head", Vector3(0, 1, 0), (sin(t * 0.19 + phase) + sin(t * 0.31 + phase * 1.3) * 0.5) * 0.055 * w)
	_add(skel, "head", Vector3(1, 0, 0), (sin(t * 0.43 + phase) + sin(t * 0.27 + phase) * 0.4) * 0.02 * w)
	_add(skel, "neck", Vector3(0, 1, 0), sin(t * 0.19 + phase) * 0.022 * w)

	# Hips travel a touch sideways with the weight shift.
	var hips := int(_idx.get("hips", -1))
	if hips >= 0:
		var p := skel.get_bone_pose_position(hips)
		p.x += lean * 0.006 * w
		p.y += sin(t * 1.32 + phase) * 0.0015 * w
		skel.set_bone_pose_position(hips, p)


func _add(skel: Skeleton3D, bone: String, axis: Vector3, angle: float) -> void:
	var i := int(_idx.get(bone, -1))
	if i < 0 or absf(angle) < 0.00001:
		return
	var q := skel.get_bone_pose_rotation(i)
	q = q * Quaternion(axis, angle)
	skel.set_bone_pose_rotation(i, q)
