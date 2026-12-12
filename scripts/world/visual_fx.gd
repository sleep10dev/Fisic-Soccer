class_name VisualFX
## Shared procedural detail textures and material polish for the compatibility renderer.

static var _fabric_normal: NoiseTexture2D
static var _grass_normal: NoiseTexture2D
static var _grass_micro: NoiseTexture2D
static var _concrete_normal: NoiseTexture2D
static var _blob_tex: GradientTexture2D


static func fabric_normal() -> NoiseTexture2D:
	if _fabric_normal == null:
		_fabric_normal = _noise_normal(0.16, 2.2, 256)
	return _fabric_normal


static func grass_normal() -> NoiseTexture2D:
	if _grass_normal == null:
		_grass_normal = _noise_normal(0.035, 1.6, 256)
	return _grass_normal


static func grass_micro() -> NoiseTexture2D:
	if _grass_micro == null:
		_grass_micro = _noise_normal(0.30, 1.15, 512)
	return _grass_micro


static func concrete_normal() -> NoiseTexture2D:
	if _concrete_normal == null:
		_concrete_normal = _noise_normal(0.05, 2.0, 256)
	return _concrete_normal


static func _noise_normal(frequency: float, strength: float, size: int) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.5
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.as_normal_map = true
	tex.bump_strength = strength
	tex.noise = noise
	return tex


static func dress_character(mat: StandardMaterial3D, mat_name: String) -> void:
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if "shirt" in mat_name:
		mat.roughness = 0.72
		mat.metallic_specular = 0.24
		mat.normal_enabled = true
		mat.normal_texture = fabric_normal()
		mat.normal_scale = 0.32
		mat.uv1_scale = Vector3(5.0, 5.0, 1.0)
		mat.rim_enabled = true
		mat.rim = 0.16
		mat.rim_tint = 0.5
	elif "shorts" in mat_name:
		mat.roughness = 0.8
		mat.normal_enabled = true
		mat.normal_texture = fabric_normal()
		mat.normal_scale = 0.28
		mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
	elif "socks" in mat_name:
		mat.roughness = 0.86
		mat.normal_enabled = true
		mat.normal_texture = fabric_normal()
		mat.normal_scale = 0.22
		mat.uv1_scale = Vector3(6.0, 6.0, 1.0)
	elif "skin" in mat_name:
		mat.roughness = 0.56
		mat.normal_enabled = true
		mat.normal_texture = fabric_normal()
		mat.normal_scale = 0.08
		mat.uv1_scale = Vector3(2.0, 2.0, 1.0)


static func blob_shadow(size: Vector2, alpha: float = 0.3) -> MeshInstance3D:
	if _blob_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.9), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.0)])
		_blob_tex = GradientTexture2D.new()
		_blob_tex.gradient = g
		_blob_tex.width = 64
		_blob_tex.height = 64
		_blob_tex.fill = GradientTexture2D.FILL_RADIAL
		_blob_tex.fill_from = Vector2(0.5, 0.5)
		_blob_tex.fill_to = Vector2(1.0, 0.5)
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _blob_tex
	mat.albedo_color = Color(0, 0, 0, alpha)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func dress_stadium(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = mi
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.mesh.surface_get_material(i)
			if not (mat is StandardMaterial3D):
				continue
			var std: StandardMaterial3D = mat
			std.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var name := std.resource_name.to_lower()
			if "pitch" in name:
				var grass := ShaderMaterial.new()
				grass.shader = load("res://scripts/world/pitch.gdshader")
				grass.set_shader_parameter("half_w", 32.0)
				grass.set_shader_parameter("half_l", 50.0)
				grass.set_shader_parameter("grass_micro", grass_micro())
				grass.set_shader_parameter("micro_scale", 2.6)
				mesh.set_surface_override_material(i, grass)
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			elif "apron" in name:
				std.roughness = 0.93
				if std.normal_texture == null:
					std.normal_enabled = true
					std.normal_texture = concrete_normal()
					std.normal_scale = 0.5
				std.uv1_scale = Vector3(3.0, 3.0, 1.0)
			elif "concrete" in name:
				if std.normal_texture != null:
					std.normal_enabled = true
					std.normal_scale = 0.7
				std.uv1_scale = Vector3(2.0, 2.0, 1.0)
			elif "seat" in name:
				std.roughness = 0.52
				std.metallic_specular = 0.32
			elif "steel" in name:
				std.metallic = 0.72
				std.roughness = 0.3
			elif "roof" in name:
				std.metallic = 0.25
				std.roughness = 0.46
			elif "net" in name:
				var net := ShaderMaterial.new()
				net.shader = load("res://scripts/world/net.gdshader")
				mesh.set_surface_override_material(i, net)
				continue
			elif "line" in name:
				std.albedo_color = Color(0.90, 0.91, 0.88)
				std.roughness = 0.68
				std.metallic_specular = 0.2
