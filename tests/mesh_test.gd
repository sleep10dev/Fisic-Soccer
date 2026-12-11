extends Node


func _ready() -> void:
	_check("prism", LowPoly.prism(0.09, 0.08, 0.4, 6))
	_check("icosa", LowPoly.icosahedron(0.16))
	get_tree().quit()


func _check(label: String, mesh: ArrayMesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var good := 0
	var bad := 0
	for i in verts.size():
		var d := norms[i].dot(verts[i])
		if d > 0.0:
			good += 1
		else:
			bad += 1
	print(label, " verts=", verts.size(), " outward=", good, " inward=", bad)
