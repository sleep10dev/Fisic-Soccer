class_name LowPoly
extends RefCounted
## Flat-shaded low-poly primitives for the chunky faceted character style.

static func prism(top_radius: float, bottom_radius: float, height: float, sides: int = 6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := height * 0.5
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var b0 := Vector3(cos(a0) * bottom_radius, -half, sin(a0) * bottom_radius)
		var b1 := Vector3(cos(a1) * bottom_radius, -half, sin(a1) * bottom_radius)
		var t0 := Vector3(cos(a0) * top_radius, half, sin(a0) * top_radius)
		var t1 := Vector3(cos(a1) * top_radius, half, sin(a1) * top_radius)
		_tri(st, b0, t1, b1)
		_tri(st, b0, t0, t1)
	var top_center := Vector3(0, half, 0)
	var bottom_center := Vector3(0, -half, 0)
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var t0 := Vector3(cos(a0) * top_radius, half, sin(a0) * top_radius)
		var t1 := Vector3(cos(a1) * top_radius, half, sin(a1) * top_radius)
		var b0 := Vector3(cos(a0) * bottom_radius, -half, sin(a0) * bottom_radius)
		var b1 := Vector3(cos(a1) * bottom_radius, -half, sin(a1) * bottom_radius)
		_tri(st, top_center, t1, t0)
		_tri(st, bottom_center, b0, b1)
	return st.commit()


static func icosahedron(radius: float) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	for i in verts.size():
		verts[i] = verts[i].normalized() * radius
	var faces := [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		var a: Vector3 = verts[face[0]]
		var b: Vector3 = verts[face[1]]
		var c: Vector3 = verts[face[2]]
		var center := (a + b + c) / 3.0
		if (b - a).cross(c - a).dot(center) < 0.0:
			var tmp := b
			b = c
			c = tmp
		_tri(st, a, b, c)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)
