extends SceneTree
## Bakes external glTF animations onto the game's character skeleton.
## Works for both skinned rigs (Skeleton3D bones) and animation-only node rigs
## (KinemIQ clips carry no skin, only animated Node3D transforms).
## Rotations are transferred in global space so the source rest pose and bone
## naming do not have to match ours; only the joint chain has to line up.

const OUT_DIR := "res://assets/animations/"
const CHARACTER := "res://assets/characters/01_esmeralda/character.glb"
const SRC := "res://anim_pack_src/"
const FPS := 30

const CLIPS := [
	{"file": "Idle_relaxed.glb", "name": "idle_loose", "loop": true},
	{"file": "Walk_forwards.glb", "name": "walk2", "loop": true},
	{"file": "Run_jog_forwards.glb", "name": "run2", "loop": true},
	{"file": "Run_sprint.glb", "name": "sprint", "loop": true},
	{"file": "Jump_take_off.glb", "name": "jump_off", "loop": false},
	{"file": "Jump_in_the_air.glb", "name": "jump_air", "loop": false},
	{"file": "Jump_landing.glb", "name": "jump_land", "loop": false},
	{"file": "Hit_knockback.glb", "name": "stumble", "loop": false},
	{"file": "Move_get_up_from_the_ground.glb", "name": "getup", "loop": false},
	{"file": "Death_fall_backwards.glb", "name": "fall_back", "loop": false},
	{"file": "Idle_crouching.glb", "name": "keeper_ready", "loop": true},
	{"file": "MotionSmith_soccer_kick_left_take3.glb", "name": "kick", "loop": false, "skip_arms": true},
	{"file": "MotionSmith_soccer_header_take1.glb", "name": "header", "loop": false},
	{"file": "MotionSmith_goalkeeper_dive_take2.glb", "name": "dive", "loop": false},
	{"file": "MotionSmith_soccer_backpedal_take2.glb", "name": "backpedal", "loop": true},
	{"file": "MotionSmith_soccer_dribble_curve_left_take3.glb", "name": "dribble", "loop": true},
]

const BONE_MAP := {
	"hips": ["pelvis"],
	"spine": ["spine_01"],
	"chest": ["spine_02", "spine_03", "spine_04"],
	"neck": ["neck_01"],
	"head": ["Head", "head"],
	"upper_arm_l": ["upperarm_l"],
	"forearm_l": ["lowerarm_l"],
	"hand_l": ["hand_l"],
	"upper_arm_r": ["upperarm_r"],
	"forearm_r": ["lowerarm_r"],
	"hand_r": ["hand_r"],
	"thigh_l": ["thigh_l"],
	"shin_l": ["calf_l"],
	"foot_l": ["foot_l"],
	"thigh_r": ["thigh_r"],
	"shin_r": ["calf_r"],
	"foot_r": ["foot_r"],
}

var _started := false


func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	print("BAKE START")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var dst := _load_character()
	for clip in CLIPS:
		_bake(clip, dst)
	print("BAKE DONE")
	quit()
	return false


func _load_character() -> Dictionary:
	var inst: Node = (load(CHARACTER) as PackedScene).instantiate()
	var skel: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var names: Array[String] = []
	var parents: Array[int] = []
	var rests: Array[Transform3D] = []
	for i in skel.get_bone_count():
		names.append(skel.get_bone_name(i))
		parents.append(skel.get_bone_parent(i))
		rests.append(skel.get_bone_rest(i))
	var globals: Array[Transform3D] = []
	globals.resize(names.size())
	for i in names.size():
		globals[i] = globals[parents[i]] * rests[i] if parents[i] >= 0 else rests[i]
	var prefix := ""
	for child in inst.find_children("*", "AnimationPlayer", true, false):
		var ap: AnimationPlayer = child
		if ap.get_animation_list().size() > 0:
			var a: Animation = ap.get_animation(ap.get_animation_list()[0])
			if a.get_track_count() > 0:
				prefix = str(a.track_get_path(0)).split(":")[0]
			break
	inst.free()
	return {"names": names, "parents": parents, "rests": rests, "globals": globals, "prefix": prefix}


func _bake(clip: Dictionary, dst: Dictionary) -> void:
	var scene: PackedScene = load(SRC + str(clip.file))
	if scene == null:
		print("SKIP (load) ", clip.name)
		return
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	var ap := _find_player(inst)
	if ap == null:
		print("SKIP (anim) ", clip.name)
		inst.queue_free()
		return
	var anim_name := _pick_animation(ap)
	if anim_name == "":
		print("SKIP (anim) ", clip.name)
		inst.queue_free()
		return
	var anim := ap.get_animation(anim_name)
	var length := anim.length

	var skel: Skeleton3D = null
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if skels.size() > 0:
		skel = skels[0]

	var src_rest := {}
	var src_rest_local := {}
	if skel != null:
		var acc := {}
		for i in skel.get_bone_count():
			var bn := skel.get_bone_name(i)
			var p := skel.get_bone_parent(i)
			var rest_bone := skel.get_bone_rest(i)
			acc[bn] = (acc[skel.get_bone_name(p)] * rest_bone) if p >= 0 else rest_bone
			src_rest[bn] = acc[bn].basis.get_rotation_quaternion()
			src_rest_local[bn] = rest_bone.basis.get_rotation_quaternion()
	else:
		var reference := _node_reference()
		for node in inst.find_children("*", "Node3D", true, false):
			var n: Node3D = node
			if src_rest.has(str(n.name)) or not reference.has(str(n.name)):
				continue
			src_rest[str(n.name)] = reference[str(n.name)]
			src_rest_local[str(n.name)] = n.transform.basis.get_rotation_quaternion()

	var src_hips := "pelvis" if src_rest.has("pelvis") else ""
	var src_hips_rest_y := 0.0
	if src_hips != "":
		if skel == null:
			src_hips_rest_y = _world_position(_find_node(inst, src_hips)).y
		else:
			src_hips_rest_y = skel.get_bone_global_pose(skel.find_bone(src_hips)).origin.y

	var dst_names: Array[String] = dst.names
	var dst_parents: Array[int] = dst.parents
	var dst_rests: Array[Transform3D] = dst.rests
	var dst_globals: Array[Transform3D] = dst.globals

	var mapping := {}
	var align := {}
	for dname in BONE_MAP.keys():
		var didx := dst_names.find(dname)
		if didx < 0:
			continue
		for cand in BONE_MAP[dname]:
			if src_rest.has(cand):
				mapping[didx] = str(cand)
				var sq: Quaternion = src_rest[cand]
				var dq: Quaternion = dst_globals[didx].basis.get_rotation_quaternion()
				align[didx] = sq.inverse() * dq
				break
	if mapping.is_empty():
		print("SKIP (map) ", clip.name)
		inst.queue_free()
		return

	var skip_arms := bool(clip.get("skip_arms", false))
	if skip_arms:
		for dname in ["upper_arm_l", "forearm_l", "hand_l", "upper_arm_r", "forearm_r", "hand_r"]:
			mapping.erase(dst_names.find(dname))
			align.erase(dst_names.find(dname))

	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR if bool(clip.loop) else Animation.LOOP_NONE
	var tracks := {}
	for didx in mapping.keys():
		var tr := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tr, "%s:%s" % [dst.prefix, dst_names[didx]])
		out.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
		tracks[didx] = tr

	var hips_idx: int = dst_names.find("hips")
	var hips_track := -1
	var hips_rest_pos := Vector3.ZERO
	var hips_parent_q := Quaternion.IDENTITY
	var hip_scale := 1.0
	if hips_idx >= 0 and src_hips != "":
		var r_hips := skel.find_bone(src_hips) if skel != null else -1
		if skel == null or r_hips >= 0:
			hips_track = out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(hips_track, "%s:%s" % [dst.prefix, "hips"])
			out.track_set_interpolation_type(hips_track, Animation.INTERPOLATION_LINEAR)
			hips_rest_pos = dst_rests[hips_idx].origin
			var hp: int = dst_parents[hips_idx]
			if hp >= 0:
				hips_parent_q = dst_globals[hp].basis.get_rotation_quaternion()
			if absf(src_hips_rest_y) > 0.05:
				hip_scale = dst_globals[hips_idx].origin.y / src_hips_rest_y

	ap.play(anim_name)
	var order := _hierarchy_order(dst_parents)
	var steps := maxi(2, int(round(length * FPS)) + 1)
	var last := {}
	for s in steps:
		var t: float = minf(float(s) / float(FPS), length)
		ap.seek(t, true)
		var src_now := {}
		for didx in mapping.keys():
			var sname: String = mapping[didx]
			if skel != null:
				var idx := skel.find_bone(sname)
				if idx >= 0:
					src_now[didx] = skel.get_bone_global_pose(idx).basis.get_rotation_quaternion()
			else:
				var node := _find_node(inst, sname)
				if node != null:
					src_now[didx] = _world_rotation(node)
		if hips_track >= 0:
			var src_y := 0.0
			if skel == null:
				src_y = _world_position(_find_node(inst, src_hips)).y
			else:
				src_y = skel.get_bone_global_pose(skel.find_bone(src_hips)).origin.y
			var dy: float = (src_y - src_hips_rest_y) * hip_scale
			out.track_insert_key(hips_track, t, hips_rest_pos + hips_parent_q.inverse() * Vector3(0.0, dy, 0.0))
		var applied := {}
		for didx in order:
			if not mapping.has(didx) or not src_now.has(didx):
				continue
			var parent: int = dst_parents[didx]
			var parent_q: Quaternion = applied[parent] if applied.has(parent) else dst_globals[parent].basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
			var target: Quaternion = (src_now[didx] as Quaternion) * align[didx]
			applied[didx] = target
			var local_q: Quaternion = parent_q.inverse() * target
			if last.has(didx) and local_q.dot(last[didx]) < 0.0:
				local_q = -local_q
			last[didx] = local_q
			out.track_insert_key(tracks[didx], t, local_q)

	var err := ResourceSaver.save(out, OUT_DIR + str(clip.name) + ".res")
	print("BAKED ", clip.name, " <- ", clip.file, " anim=", anim_name, " len=", snappedf(length, 0.01), " bones=", mapping.size(), " err=", err)
	inst.queue_free()


var _node_ref := {}


func _node_reference() -> Dictionary:
	if not _node_ref.is_empty():
		return _node_ref
	var inst: Node = (load(SRC + "Idle_relaxed.glb") as PackedScene).instantiate()
	root.add_child(inst)
	var ap := _find_player(inst)
	if ap != null:
		ap.play(_pick_animation(ap))
		ap.seek(0.01, true)
	for node in inst.find_children("*", "Node3D", true, false):
		var n: Node3D = node
		if not _node_ref.has(str(n.name)):
			_node_ref[str(n.name)] = _world_rotation(n)
	inst.free()
	print("neutral reference captured: ", _node_ref.size(), " nodes")
	return _node_ref


func _world_position(n: Node3D) -> Vector3:
	if n == null:
		return Vector3.ZERO
	return n.global_position


func _world_rotation(n: Node3D) -> Quaternion:
	var q := Quaternion.IDENTITY
	var cur: Node = n
	while cur != null and cur is Node3D:
		q = (cur as Node3D).transform.basis.get_rotation_quaternion() * q
		cur = cur.get_parent()
	if cur != null and cur is Node3D:
		q = (cur as Node3D).global_transform.basis.get_rotation_quaternion() * q
	return q


func _find_player(inst: Node) -> AnimationPlayer:
	for child in inst.find_children("*", "AnimationPlayer", true, false):
		var ap: AnimationPlayer = child
		if ap.get_animation_list().size() > 0:
			return ap
	return null


func _pick_animation(ap: AnimationPlayer) -> String:
	for n in ap.get_animation_list():
		var low := str(n).to_lower()
		if low != "tpose" and low != "restpose" and low != "tp_pose":
			return str(n)
	return ""


func _find_node(inst: Node, name: String) -> Node3D:
	for n in inst.find_children("*", "Node3D", true, false):
		if str(n.name) == name:
			return n
	return null


func _hierarchy_order(parents: Array[int]) -> Array[int]:
	var order: Array[int] = []
	var pending: Array[int] = []
	for i in parents.size():
		pending.append(i)
	while pending.size() > 0:
		var progressed := false
		var rest: Array[int] = []
		for idx in pending:
			var parent: int = parents[idx]
			if parent < 0 or order.has(parent):
				order.append(idx)
				progressed = true
			else:
				rest.append(idx)
		pending = rest
		if not progressed:
			break
	return order
