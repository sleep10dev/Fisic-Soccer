class_name IdleMotion
extends SkeletonModifier3D
## Subtle additive life while the character stands still: breathing, weight
## shifts and small head/arm motion layered over the imported idle clip.

var weight := 0.0
var phase := 0.0
var _time := 0.0
var _idx := {}


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or weight <= 0.001:
		return
	if _idx.is_empty():
		for bone in ["spine", "chest", "neck", "head", "upper_arm_l", "upper_arm_r", "hips"]:
			var i := skel.find_bone(bone)
			if i >= 0:
				_idx[bone] = i
	_time += delta
	var w := weight
	_add(skel, "chest", Vector3(1, 0, 0), sin(_time * 1.45 + phase) * 0.014 * w)
	_add(skel, "chest", Vector3(0, 0, 1), sin(_time * 0.33 + phase) * 0.008 * w)
	_add(skel, "spine", Vector3(1, 0, 0), sin(_time * 1.45 + phase + 0.7) * 0.009 * w)
	_add(skel, "head", Vector3(0, 1, 0), sin(_time * 0.41 + phase * 1.7) * 0.055 * w)
	_add(skel, "head", Vector3(1, 0, 0), sin(_time * 0.57 + phase) * 0.022 * w)
	_add(skel, "neck", Vector3(1, 0, 0), sin(_time * 0.51 + phase + 1.2) * 0.012 * w)
	_add(skel, "upper_arm_l", Vector3(0, 0, 1), sin(_time * 1.1 + phase) * 0.022 * w)
	_add(skel, "upper_arm_r", Vector3(0, 0, 1), -sin(_time * 1.1 + phase + 0.4) * 0.020 * w)
	_add(skel, "upper_arm_l", Vector3(1, 0, 0), sin(_time * 0.73 + phase) * 0.012 * w)
	_add(skel, "upper_arm_r", Vector3(1, 0, 0), sin(_time * 0.68 + phase + 0.6) * 0.011 * w)
	_add(skel, "hips", Vector3(0, 0, 1), sin(_time * 0.31 + phase) * 0.010 * w)
	var hips := int(_idx.get("hips", -1))
	if hips >= 0:
		var p := skel.get_bone_pose_position(hips)
		p.x += sin(_time * 0.31 + phase) * 0.006 * w
		skel.set_bone_pose_position(hips, p)


func _add(skel: Skeleton3D, bone: String, axis: Vector3, angle: float) -> void:
	var i := int(_idx.get(bone, -1))
	if i < 0 or absf(angle) < 0.00001:
		return
	var q := skel.get_bone_pose_rotation(i)
	q = q * Quaternion(axis, angle)
	skel.set_bone_pose_rotation(i, q)
