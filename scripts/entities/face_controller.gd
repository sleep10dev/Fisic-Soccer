class_name FaceController
extends Node3D
## Procedural face for the mannequin head: eyes, brows and a segmented mouth
## driven by a few expression parameters, so no shape keys or extra bones are
## needed on the original model.

const HEAD_C := Vector3(0.0, 1.665, -0.004)
const HEAD_A := Vector3(0.0931, 0.1152, 0.1081)
const EYE_X := 0.0355
const EYE_Y := 0.012
const BROW_Y := 0.030
const MOUTH_Y := -0.048
const MOUTH_X := 0.026

const EXPRESSIONS := {
	"neutral": {"brow_up": 0.05, "brow_down": 0.0, "squint": 0.0, "wide": 0.0, "smile": 0.12, "open": 0.0},
	"smile": {"brow_up": 0.35, "brow_down": 0.0, "squint": 0.05, "wide": 0.0, "smile": 1.0, "open": 0.12},
	"effort": {"brow_up": 0.0, "brow_down": 0.6, "squint": 0.55, "wide": 0.0, "smile": -0.3, "open": 0.4},
	"surprise": {"brow_up": 0.85, "brow_down": 0.0, "squint": 0.0, "wide": 0.9, "smile": 0.05, "open": 0.75},
	"impact": {"brow_up": 0.0, "brow_down": 0.75, "squint": 0.95, "wide": 0.0, "smile": -0.15, "open": 0.9},
}

const MOUTHS := {
	"neutral": [0.15, 0.0],
	"smile": [1.35, 0.05],
	"effort": [-0.35, 0.35],
	"surprise": [0.05, 0.9],
	"impact": [-0.1, 0.75],
}

var skin := Color(0.85, 0.66, 0.5)
var expression := "neutral"

var _eye_l: Node3D
var _eye_r: Node3D
var _brow_l: Node3D
var _brow_r: Node3D
var _mouth_meshes := {}
var _mouth_on := ""
var _eye_base: Array[Vector3] = []
var _brow_base: Array[Vector3] = []
var _mouth_base: Array[Vector3] = []
var _mouth_u: Array[float] = []
var _cur := {"brow_up": 0.05, "brow_down": 0.0, "squint": 0.0, "wide": 0.0, "smile": 0.12, "open": 0.0}
var _target := {"brow_up": 0.05, "brow_down": 0.0, "squint": 0.0, "wide": 0.0, "smile": 0.12, "open": 0.0}
var _blink_in := 2.4
var _blink := 0.0


func _surface_z(x: float, y_off: float) -> float:
	var k := 1.0 - pow(x / HEAD_A.x, 2.0) - pow(y_off / HEAD_A.y, 2.0)
	return HEAD_C.z + HEAD_A.z * sqrt(maxf(k, 0.02))


func build() -> void:
	var eye_mat := _mat(Color(0.10, 0.09, 0.10), 0.3)
	var sclera_mat := _mat(Color(0.93, 0.91, 0.89), 0.45)
	var brow_mat := _mat(_darken(skin, 0.55), 0.7)
	var mouth_mat := _mat(_darken(skin, 0.45).lerp(Color(0.34, 0.15, 0.14), 0.45), 0.78)

	for side in [-1.0, 1.0]:
		var white := _part(_ellipsoid(Vector3(0.0158, 0.0106, 0.0072), 8, 12), sclera_mat)
		var eye := _part(_ellipsoid(Vector3(0.0104, 0.0104, 0.0076), 8, 12), eye_mat)
		eye.position = Vector3(side * -0.0016, 0.0, 0.0028)
		white.add_child(eye)
		var pos := Vector3(side * EYE_X, HEAD_C.y + EYE_Y, _surface_z(EYE_X, EYE_Y) - 0.0042)
		white.position = pos
		white.rotation.y = -side * 0.12
		add_child(white)
		if side < 0.0:
			_eye_l = white
		else:
			_eye_r = white
		_eye_base.append(pos)

		var glint := _part(_ellipsoid(Vector3(0.0042, 0.0042, 0.0042), 5, 8), _mat(Color(1, 1, 1), 0.2))
		glint.position = Vector3(side * 0.0045, 0.0042, 0.0068)
		eye.add_child(glint)

		var brow := _part(_box(Vector3(0.0225, 0.0044, 0.0048)), brow_mat)
		var bpos := Vector3(side * EYE_X, HEAD_C.y + BROW_Y, _surface_z(EYE_X, BROW_Y) - 0.001)
		brow.position = bpos
		brow.rotation.z = side * 0.06
		add_child(brow)
		if side < 0.0:
			_brow_l = brow
		else:
			_brow_r = brow
		_brow_base.append(bpos)

	for name in MOUTHS.keys():
		var mouth := _part(_mouth_mesh(float(MOUTHS[name][0]), float(MOUTHS[name][1])), mouth_mat)
		mouth.name = "Mouth_" + str(name)
		mouth.visible = false
		add_child(mouth)
		_mouth_meshes[str(name)] = mouth

	var nose := _part(_ellipsoid(Vector3(0.0105, 0.0135, 0.0115), 7, 10), _mat(skin.lerp(Color(0.9, 0.62, 0.5), 0.25), 0.6))
	nose.position = Vector3(0.0, HEAD_C.y - 0.012, _surface_z(0.0, -0.012) - 0.0045)
	nose.rotation.x = 0.25
	add_child(nose)

	set_expression("neutral")
	_apply()


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.0
	m.metallic_specular = 0.2
	return m


func _darken(c: Color, factor: float) -> Color:
	return Color(c.r * factor, c.g * factor, c.b * factor)


func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _ellipsoid(radii: Vector3, rings: int, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for i in rings + 1:
		var row: Array = []
		var theta := PI * float(i) / float(rings)
		for j in segs + 1:
			var phi := TAU * float(j) / float(segs)
			var d := Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))
			row.append(Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z))
		grid.append(row)
	for i in rings:
		for j in segs:
			var p0: Vector3 = grid[i][j]
			var p1: Vector3 = grid[i][j + 1]
			var p2: Vector3 = grid[i + 1][j + 1]
			var p3: Vector3 = grid[i + 1][j]
			_tri(st, p0, p1, p2)
			_tri(st, p0, p2, p3)
	return st.commit()


func _box(size: Vector3) -> Mesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 0.0:
		n = n.normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


func _show_mouth(name: String) -> void:
	var key := name if _mouth_meshes.has(name) else "neutral"
	if key == _mouth_on:
		return
	for k in _mouth_meshes.keys():
		(_mouth_meshes[k] as MeshInstance3D).visible = str(k) == key
	_mouth_on = key


func _mouth_mesh(curve: float, open: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var prev_top := Vector3.ZERO
	var prev_bot := Vector3.ZERO
	for k in segs + 1:
		var u := -1.0 + 2.0 * float(k) / float(segs)
		var x := u * 0.030
		var dy := curve * u * u * 0.0142
		var y := HEAD_C.y + MOUTH_Y + dy - open * 0.002
		var z := _surface_z(x, MOUTH_Y + dy) + 0.0016
		var half := (0.0016 + open * 0.0075 * (1.0 - 0.55 * u * u))
		var top := Vector3(x, y + half, z)
		var bot := Vector3(x, y - half, z)
		if k > 0:
			_rgn(st, prev_bot, prev_top, top)
			_rgn(st, prev_bot, top, bot)
		prev_top = top
		prev_bot = bot
	return st.commit()


func _rgn(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for p in [a, b, c]:
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		st.add_vertex(p)


func set_expression(name: String) -> void:
	if not EXPRESSIONS.has(name):
		return
	expression = name
	var e: Dictionary = EXPRESSIONS[name]
	for key in e.keys():
		_target[key] = float(e[key])


func _process(delta: float) -> void:
	var moving := false
	for key in _cur.keys():
		var d: float = float(_target[key]) - float(_cur[key])
		if absf(d) > 0.0015:
			moving = true
			_cur[key] = lerpf(float(_cur[key]), float(_target[key]), clampf(delta * 9.0, 0.0, 1.0))
		else:
			_cur[key] = float(_target[key])
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.11
		_blink_in = randf_range(2.2, 5.6)
	if _blink > 0.0:
		_blink = maxf(0.0, _blink - delta)
		moving = true
	if moving:
		_apply()


func _apply() -> void:
	var squint: float = _cur.squint
	var wide: float = _cur.wide
	var up: float = _cur.brow_up
	var down: float = _cur.brow_down
	var smile: float = _cur.smile
	var open: float = _cur.open
	var blink := 0.12 if _blink > 0.0 else 1.0
	var eye_y: float = (1.0 - squint * 0.78) * blink
	var eye_x: float = 1.0 + wide * 0.12

	for i in 2:
		var eye: Node3D = _eye_l if i == 0 else _eye_r
		var base: Vector3 = _eye_base[i]
		eye.scale = Vector3(eye_x, maxf(eye_y, 0.08), 1.0)
		eye.position = base + Vector3(0.0, wide * 0.0016 - squint * 0.0012, 0.0)

	for i in 2:
		var brow: Node3D = _brow_l if i == 0 else _brow_r
		var base: Vector3 = _brow_base[i]
		var side := -1.0 if i == 0 else 1.0
		brow.position = base + Vector3(0.0, up * 0.0095 - down * 0.0045, 0.0)
		brow.rotation.z = side * (0.06 + up * 0.05 - down * 0.30)

	_show_mouth(expression)


