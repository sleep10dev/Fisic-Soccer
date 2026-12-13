class_name CharacterLook
extends RefCounted
## Adds hair and a swappable face to the existing mannequin character without
## touching its mesh, skeleton or proportions. Everything is parented to a
## BoneAttachment3D on the head bone, so it follows animation and ragdolls.

const HEAD_C := Vector3(0.0, 1.665, -0.004)
const HEAD_A := Vector3(0.0931, 0.1152, 0.1081)

const STYLES := ["buzz", "short", "bun", "ponytail", "mohawk", "long"]
const COLORS := [
	Color(0.07, 0.06, 0.06),
	Color(0.15, 0.09, 0.06),
	Color(0.26, 0.16, 0.09),
	Color(0.05, 0.05, 0.05),
	Color(0.38, 0.26, 0.12),
	Color(0.20, 0.10, 0.07),
	Color(0.22, 0.21, 0.20),
	Color(0.09, 0.08, 0.09),
]

static var _hair_cache := {}
static var _hair_mats := {}


static func attach(char_root: Node3D, kit: Dictionary, id: String) -> FaceController:
	var skel: Skeleton3D = char_root.find_child("Skeleton3D", true, false)
	if skel == null:
		return null
	var head := skel.find_bone("head")
	if head < 0:
		return null
	var anchor := BoneAttachment3D.new()
	anchor.name = "LookAnchor"
	anchor.bone_name = skel.get_bone_name(head)
	skel.add_child(anchor)
	var space := Node3D.new()
	space.name = "HeadSpace"
	space.transform = skel.get_bone_global_rest(head).affine_inverse()
	anchor.add_child(space)

	var look := resolve(id, kit)
	space.add_child(_build_hair(str(look.style), look.color))
	var face := FaceController.new()
	face.name = "Face"
	face.skin = kit.get("skin", Color(0.85, 0.66, 0.5))
	face.build()
	space.add_child(face)
	return face


static func resolve(id: String, kit: Dictionary) -> Dictionary:
	var h := 0
	for i in id.length():
		h = (h * 31 + id.unicode_at(i)) % 9973
	var style: String = str(STYLES[h % STYLES.size()])
	var color: Color = COLORS[(h / 7) % COLORS.size()]
	if kit.get("hair", null) is Color:
		color = kit.hair
	if kit.get("hair_style", null) is String:
		style = kit.hair_style
	return {"style": style, "color": color}


static func _hair_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _hair_mats.has(key):
		return _hair_mats[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	mat.metallic = 0.0
	mat.metallic_specular = 0.14
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.rim_enabled = true
	mat.rim = 0.06
	mat.rim_tint = 0.35
	_hair_mats[key] = mat
	return mat


static func _build_hair(style: String, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Hair"
	mi.mesh = _hair_mesh(style)
	mi.material_override = _hair_material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


static func _hairline(phi: float, style: String) -> float:
	var a := absf(phi) / PI
	var front := 74.0
	var side := 88.0
	var back := 102.0
	match style:
		"buzz":
			front = 68.0
			side = 96.0
			back = 102.0
		"short":
			front = 61.0
			side = 93.0
			back = 100.0
		"bun":
			front = 63.0
			side = 95.0
			back = 104.0
		"ponytail":
			front = 63.0
			side = 96.0
			back = 106.0
		"mohawk":
			front = 58.0
			side = 104.0
			back = 100.0
		"long":
			front = 68.0
			side = 100.0
			back = 112.0
	var deg := front
	if a > 0.5:
		deg = lerpf(front, side, clampf((a - 0.5) / 0.35, 0.0, 1.0))
	else:
		deg = lerpf(front, side, clampf(a / 0.5, 0.0, 1.0))
	if a > 0.86:
		deg = lerpf(side, back, clampf((a - 0.86) / 0.14, 0.0, 1.0))
	if a < 0.34 and style != "mohawk":
		deg += 5.0 * (1.0 - a / 0.34)
	return deg


static func _head_point(theta: float, phi: float, grow: float) -> Vector3:
	var s := sin(theta)
	var dir := Vector3(s * sin(phi), cos(theta), s * cos(phi))
	var p := Vector3(dir.x * HEAD_A.x, dir.y * HEAD_A.y, dir.z * HEAD_A.z) * grow
	return HEAD_C + p


static func _hair_mesh(style: String) -> ArrayMesh:
	if _hair_cache.has(style):
		return _hair_cache[style]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grow := 1.055
	var volume := 1.0
	match style:
		"buzz":
			grow = 1.018
		"short":
			grow = 1.05
			volume = 1.08
		"bun":
			grow = 1.052
			volume = 1.05
		"ponytail":
			grow = 1.05
			volume = 1.04
		"mohawk":
			grow = 1.02
			volume = 1.0
		"long":
			grow = 1.058
			volume = 1.07

	var rings := 16
	var segs := 40
	var grid: Array = []
	for i in rings + 1:
		var row: Array = []
		for j in segs + 1:
			var phi := -PI + TAU * float(j) / float(segs)
			var tmax := deg_to_rad(_hairline(phi, style))
			var theta := tmax * pow(float(i) / float(rings), 0.92)
			var t := 1.0 - float(i) / float(rings)
			var extra := 1.0 + (volume - 1.0) * t * 0.9 + 0.075 * pow(t, 2.2)
			if style == "mohawk":
				var crest := 1.0 + 0.09 * (1.0 - absf(phi) / PI) * (1.0 - float(i) / float(rings))
				extra *= crest
			row.append(_head_point(theta, phi, grow * extra))
		grid.append(row)
	for i in rings:
		for j in segs:
			var p0: Vector3 = grid[i][j]
			var p1: Vector3 = grid[i][j + 1]
			var p2: Vector3 = grid[i + 1][j + 1]
			var p3: Vector3 = grid[i + 1][j]
			_add_tri(st, p0, p1, p2)
			_add_tri(st, p0, p2, p3)

	match style:
		"bun":
			_add_ellipsoid(st, HEAD_C + Vector3(0.0, 0.075, -0.085), Vector3(0.055, 0.05, 0.05), 10, 13)
			_add_ellipsoid(st, HEAD_C + Vector3(0.0, 0.045, -0.075), Vector3(0.03, 0.024, 0.03), 7, 9)
		"ponytail":
			_add_ellipsoid(st, HEAD_C + Vector3(0.0, 0.055, -0.098), Vector3(0.033, 0.028, 0.03), 8, 10)
			_add_tube(st, [
				HEAD_C + Vector3(0.0, 0.055, -0.112),
				HEAD_C + Vector3(0.0, 0.020, -0.168),
				HEAD_C + Vector3(0.0, -0.030, -0.196),
				HEAD_C + Vector3(0.0, -0.085, -0.192),
			], [0.026, 0.030, 0.022, 0.007], 10)
		"long":
			_add_tube(st, [
				HEAD_C + Vector3(0.0, 0.085, -0.075),
				HEAD_C + Vector3(0.0, 0.0, -0.125),
				HEAD_C + Vector3(0.0, -0.10, -0.132),
				HEAD_C + Vector3(0.0, -0.20, -0.118),
			], [0.085, 0.088, 0.078, 0.05], 14)
			_add_ellipsoid(st, HEAD_C + Vector3(0.0, -0.215, -0.116), Vector3(0.045, 0.028, 0.032), 8, 12)
		"mohawk":
			for k in 11:
				var u := -1.0 + 2.0 * float(k) / 10.0
				var phi2 := u * 0.82
				var h := 0.062 * (1.0 - u * u * 0.85)
				var base := _head_point(deg_to_rad(_hairline(phi2, style)) * 0.72, phi2, 1.0)
				var top := base + Vector3(0.0, h, 0.0) + Vector3(0.0, 0.0, 0.01)
				_add_tri(st, base + Vector3(0.014, 0.0, 0.0), top, base + Vector3(-0.014, 0.0, 0.0))
				_add_tri(st, base + Vector3(-0.014, 0.0, 0.0), top, base + Vector3(0.014, 0.0, 0.0) + Vector3(0.0, -0.03, -0.03))
		"short":
			_add_ellipsoid(st, HEAD_C + Vector3(0.0, 0.098, 0.012), Vector3(0.072, 0.032, 0.062), 9, 12)

	var mesh := st.commit()
	_hair_cache[style] = mesh
	return mesh


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


static func _add_ellipsoid(st: SurfaceTool, center: Vector3, radii: Vector3, rings: int, segs: int) -> void:
	var grid: Array = []
	for i in rings + 1:
		var row: Array = []
		var theta := PI * float(i) / float(rings)
		for j in segs + 1:
			var phi := TAU * float(j) / float(segs)
			var d := Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))
			row.append(center + Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z))
		grid.append(row)
	for i in rings:
		for j in segs:
			var p0: Vector3 = grid[i][j]
			var p1: Vector3 = grid[i][j + 1]
			var p2: Vector3 = grid[i + 1][j + 1]
			var p3: Vector3 = grid[i + 1][j]
			_add_tri(st, p0, p1, p2)
			_add_tri(st, p0, p2, p3)


static func _add_tube(st: SurfaceTool, path: Array, radii: Array, segs: int) -> void:
	for k in path.size() - 1:
		var a: Vector3 = path[k]
		var b: Vector3 = path[k + 1]
		var axis := (b - a).normalized()
		var up := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var side := axis.cross(up).normalized()
		var up2 := side.cross(axis).normalized()
		var ra: float = radii[k]
		var rb: float = radii[k + 1]
		for j in segs:
			var a0 := TAU * float(j) / float(segs)
			var a1 := TAU * float(j + 1) / float(segs)
			var d0 := side * cos(a0) + up2 * sin(a0)
			var d1 := side * cos(a1) + up2 * sin(a1)
			_add_tri(st, a + d0 * ra, a + d1 * ra, b + d1 * rb)
			_add_tri(st, a + d0 * ra, b + d1 * rb, b + d0 * rb)
