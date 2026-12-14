extends Node
## GLB character pack: the eight mannequin variants from res://assets/characters.
## The pack is optional on purpose: when the folder is missing the players fall
## back to the procedural mannequins, so the game always runs. Rig facts were
## taken from the pack manifest (24 bones, 10 clips, identical on every variant).

const ROOT := "res://assets/characters"

## Rig layout shared by all eight variants (see assets/characters/validation.json).
const BONES := [
	"root", "hips", "spine", "chest", "neck", "head",
	"upper_arm_l", "forearm_l", "hand_l", "thumb_l", "index_l", "fingers_l",
	"upper_arm_r", "forearm_r", "hand_r", "thumb_r", "index_r", "fingers_r",
	"thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r",
]

## Clip names as exported by the pack, mapped to gameplay roles. Godot strips
## the "-loop" suffix on import, so names are resolved at runtime by
## resolve_clip() instead of being hardcoded.
const CLIPS := {
	"idle": "idle",
	"walk": "walk",
	"run": "run",
	"sneak": "sneak",
	"jump": "jump",
	"turn_left": "turn_left",
	"turn_right": "turn_right",
	"stand_up": "stand_up",
	"sit": "sit",
	"sit_down": "sit_down",
}

var ROSTER := [
	{"id": "01_esmeralda", "name": "Esmeralda", "skin": Color("#e7b48b"), "shirt": Color("#10c08a"), "pattern": "stripes", "sleeve": "short"},
	{"id": "02_coral", "name": "Coral", "skin": Color("#c98a5e"), "shirt": Color("#e1482e"), "pattern": "solid", "sleeve": "long"},
	{"id": "03_azul", "name": "Azul", "skin": Color("#8c5a3c"), "shirt": Color("#2760db"), "pattern": "stripes", "sleeve": "short"},
	{"id": "04_areia", "name": "Areia", "skin": Color("#6b4229"), "shirt": Color("#f2c94c"), "pattern": "solid", "sleeve": "long"},
	{"id": "05_violeta", "name": "Violeta", "skin": Color("#3e2418"), "shirt": Color("#7b3fe4"), "pattern": "halves", "sleeve": "short"},
	{"id": "06_serra", "name": "Serra", "skin": Color("#f1c7a5"), "shirt": Color("#f7f7f2"), "pattern": "halves", "sleeve": "long"},
	{"id": "07_laranja", "name": "Laranja", "skin": Color("#a66a42"), "shirt": Color("#ff7a1a"), "pattern": "solid", "sleeve": "short"},
	{"id": "08_neon", "name": "Neon", "skin": Color("#5a3524"), "shirt": Color("#101418"), "pattern": "stripes", "sleeve": "long"},
]

const TINT_KEYS := ["shirt_a", "shirt_b", "shorts", "socks", "boots"]

var _cache := {}
var _materials := {}
var _weave: ImageTexture
var _skin_grain: ImageTexture
var _weave_relief: ImageTexture
var _available := -1

static var _fabric_shader: Shader


func available() -> bool:
	if _available < 0:
		_available = 0
		if DirAccess.dir_exists_absolute(ROOT):
			for i in ROSTER.size():
				if ResourceLoader.exists(model_path(i)):
					_available = 1
					break
	return _available == 1


func variant_count() -> int:
	return ROSTER.size()


func entry(index: int) -> Dictionary:
	return ROSTER[clampi(index, 0, ROSTER.size() - 1)]


func model_path(index: int) -> String:
	return "%s/%s/character.glb" % [ROOT, entry(index).id]


func has_model(index: int) -> bool:
	return ResourceLoader.exists(model_path(index))


func instance_model(index: int) -> Node3D:
	var path := model_path(index)
	if not ResourceLoader.exists(path):
		return null
	if not _cache.has(path):
		_cache[path] = load(path)
	var packed: PackedScene = _cache[path]
	if packed == null:
		return null
	var scene: Node = packed.instantiate()
	if scene is Node3D:
		return scene as Node3D
	scene.queue_free()
	return null


## Repaints the garment surfaces with the club kit, keeping each variant's own
## skin tone, sleeve length and shirt pattern (the pattern lives in the material
## assignment, so shirt_a/shirt_b stay distinguishable).
func apply_kit(root: Node, kit: Dictionary) -> void:
	var colors := {
		"shirt_a": kit.get("primary", Color.WHITE),
		"shirt_b": kit.get("secondary", Color.WHITE),
		"shorts": kit.get("shorts", Color.BLACK),
		"socks": kit.get("socks", Color.WHITE),
		"boots": Color(0.045, 0.05, 0.06),
	}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface in mesh_node.mesh.get_surface_count():
			var source: Material = mesh_node.mesh.surface_get_material(surface)
			var key := _tint_key(source)
			if key == "":
				var skin_color := Color(0.72, 0.52, 0.38)
				if source is StandardMaterial3D:
					skin_color = (source as StandardMaterial3D).albedo_color
				mesh_node.set_surface_override_material(surface, skin_material(skin_color))
				continue
			mesh_node.set_surface_override_material(surface, garment_material(key, colors[key]))


## Sportswear material: triplanar woven fabric for the shirt, shorts, socks and
## leather boots. The pack has no UVs, so the weave is sampled in object space.
func garment_material(role: String, color: Color) -> ShaderMaterial:
	var cache_key: String = role + color.to_html(false)
	if _materials.has(cache_key):
		return _materials[cache_key]
	if _fabric_shader == null:
		_fabric_shader = load("res://scripts/entities/fabric.gdshader")
	var mat := ShaderMaterial.new()
	if _fabric_shader != null:
		mat.shader = _fabric_shader
		var weave := _weave_texture()
		mat.set_shader_parameter("weave_tex", weave)
		mat.set_shader_parameter("relief_tex", weave_relief())
		mat.set_shader_parameter("albedo", color)
		match role:
			"shirt_a", "shirt_b":
				mat.set_shader_parameter("roughness", 0.62)
				mat.set_shader_parameter("weave_scale", 34.0)
				mat.set_shader_parameter("weave_strength", 0.05)
				mat.set_shader_parameter("sheen", 0.55)
				mat.set_shader_parameter("relief", 0.38)
			"shorts":
				mat.set_shader_parameter("roughness", 0.46)
				mat.set_shader_parameter("weave_scale", 26.0)
				mat.set_shader_parameter("weave_strength", 0.035)
				mat.set_shader_parameter("sheen", 0.72)
				mat.set_shader_parameter("relief", 0.30)
			"socks":
				mat.set_shader_parameter("roughness", 0.84)
				mat.set_shader_parameter("weave_scale", 60.0)
				mat.set_shader_parameter("weave_strength", 0.09)
				mat.set_shader_parameter("sheen", 0.18)
				mat.set_shader_parameter("relief", 0.46)
			"boots":
				mat.set_shader_parameter("roughness", 0.24)
				mat.set_shader_parameter("metallic", 0.08)
				mat.set_shader_parameter("weave_scale", 26.0)
				mat.set_shader_parameter("weave_strength", 0.02)
				mat.set_shader_parameter("sheen", 0.9)
				mat.set_shader_parameter("warp_strength", 0.35)
				mat.set_shader_parameter("relief", 0.22)
			_:
				mat.set_shader_parameter("roughness", 0.7)
				mat.set_shader_parameter("weave_strength", 0.05)
	_materials[cache_key] = mat
	return mat


func skin_material(color: Color) -> StandardMaterial3D:
	var cache_key: String = "skin" + color.to_html(false)
	if _materials.has(cache_key):
		return _materials[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	# Micro-detail in object space: the pack has no UVs, so the skin grain is
	# triplanar. It breaks the flat plastic look without changing the tone.
	mat.albedo_texture = _skin_texture()
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(11.0, 11.0, 11.0)
	mat.roughness = 0.58
	mat.rim_enabled = true
	mat.rim = 0.22
	mat.rim_tint = 0.45
	mat.metallic_specular = 0.45
	_materials[cache_key] = mat
	return mat


## Soft mottled grain for skin, so faces and arms pick up light unevenly.
func _skin_texture() -> ImageTexture:
	if _skin_grain != null:
		return _skin_grain
	var size := 96
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.06
	noise.fractal_octaves = 3
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n: float = 0.5 + 0.5 * noise.get_noise_2d(float(x), float(y))
			var v: float = clampf(0.90 + n * 0.14, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.985, v * 0.97))
	img.generate_mipmaps()
	_skin_grain = ImageTexture.create_from_image(img)
	return _skin_grain


## Fine woven pattern used by the triplanar fabric shader (no external texture).
## Low contrast on purpose: the weave should catch light in close-ups without
## moiring into visible checks at gameplay distance.
func _weave_texture() -> ImageTexture:
	if _weave != null:
		return _weave
	var size := 128
	var height := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var warp: float = 0.5 + 0.5 * sin(u * TAU * 9.0)
			var weft: float = 0.5 + 0.5 * sin(v * TAU * 9.0)
			var value: float = 0.90 + 0.10 * (warp * 0.55 + weft * 0.45)
			height.set_pixel(x, y, Color(value, value, value))
	height.generate_mipmaps()
	_weave = ImageTexture.create_from_image(height)
	_weave_relief = _normal_from_height(height)
	return _weave


func weave_relief() -> ImageTexture:
	if _weave == null:
		_weave_texture()
	return _weave_relief


## Turns a height image into an object-space normal map, so the shader can light
## the weave ridges without needing UVs or tangents.
func _normal_from_height(height: Image) -> ImageTexture:
	var img := height
	var size := img.get_width()
	var out := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var l: float = img.get_pixel((x - 1 + size) % size, y).r
			var r: float = img.get_pixel((x + 1) % size, y).r
			var u: float = img.get_pixel(x, (y - 1 + size) % size).r
			var d: float = img.get_pixel(x, (y + 1) % size).r
			var nx: float = (l - r) * 4.0
			var ny: float = (u - d) * 4.0
			out.set_pixel(x, y, Color(0.5 + nx * 0.5, 0.5 + ny * 0.5, 1.0))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)

func _tint_key(material: Material) -> String:
	if material == null:
		return ""
	var mat_name := material.resource_name.to_lower()
	for key in TINT_KEYS:
		if mat_name.contains(key):
			return key
	if mat_name.contains("shirt"):
		return "shirt_a"
	return ""


## Finds the animation clip that matches a gameplay role, tolerating the
## "-loop" suffix that the glTF source uses but the importer drops.
func resolve_clip(anim: AnimationPlayer, role: String) -> String:
	if anim == null:
		return ""
	var want: String = CLIPS.get(role, role)
	for candidate in [want, want + "-loop"]:
		if anim.has_animation(candidate):
			return candidate
	return ""


func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	var found := root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	return found[0] as Skeleton3D


func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	var found := root.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return null
	return found[0] as AnimationPlayer


## Per-character hair look, used by the generated body mesh so the eight
## variants keep recognisable silhouettes without new textures.
const HAIR_STYLES := [
	{"hair": Color("#241610"), "beard": false},
	{"hair": Color("#120d0a"), "beard": true},
	{"hair": Color("#1d120c"), "beard": false},
	{"hair": Color("#332415"), "beard": true},
	{"hair": Color("#0d0a08"), "beard": false},
	{"hair": Color("#8a6a3f"), "beard": false},
	{"hair": Color("#4a2f1c"), "beard": true},
	{"hair": Color("#100e0b"), "beard": true},
]


func look(index: int) -> Dictionary:
	var who := entry(index)
	var style: Dictionary = HAIR_STYLES[clampi(index, 0, HAIR_STYLES.size() - 1)]
	return {
		"skin": who.get("skin", Color(0.72, 0.52, 0.38)),
		"hair": style.get("hair", Color(0.1, 0.08, 0.07)),
		"beard": style.get("beard", false),
		"sleeve": who.get("sleeve", "short"),
	}


func hair_material(color: Color) -> StandardMaterial3D:
	var cache_key := "hair" + color.to_html(false)
	if _materials.has(cache_key):
		return _materials[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mat.rim_enabled = true
	mat.rim = 0.18
	mat.rim_tint = 0.5
	mat.metallic_specular = 0.25
	_materials[cache_key] = mat
	return mat


func eye_material() -> StandardMaterial3D:
	var cache_key := "eye"
	if _materials.has(cache_key):
		return _materials[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.05, 0.05)
	mat.roughness = 0.12
	mat.metallic_specular = 0.9
	_materials[cache_key] = mat
	return mat


var _bodies := {}


func _body_key(variant: int, kit: Dictionary) -> String:
	return "%d|%s|%s|%s|%s|%s|%s" % [
		variant,
		kit.get("primary", Color.WHITE).to_html(false),
		kit.get("secondary", Color.BLACK).to_html(false),
		kit.get("trim", Color.WHITE).to_html(false),
		kit.get("shorts", Color.BLACK).to_html(false),
		kit.get("socks", Color.WHITE).to_html(false),
		String(kit.get("pattern", "solid")),
	]


## Generated footballer bodies repeat across the players of a match, so the
## geometry is built twice per game (one per team) instead of ten times.
func cached_body(variant: int, kit: Dictionary) -> ArrayMesh:
	return _bodies.get(_body_key(variant, kit), null)


func store_body(variant: int, kit: Dictionary, mesh: ArrayMesh) -> void:
	_bodies[_body_key(variant, kit)] = mesh


## Lips: the same skin tone, darker and glossier so the mouth reads as a mouth
## instead of a hair-coloured bar.
func lip_material(skin: Color) -> StandardMaterial3D:
	var cache_key := "lip" + skin.to_html(false)
	if _materials.has(cache_key):
		return _materials[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = skin.darkened(0.35)
	mat.roughness = 0.38
	mat.metallic_specular = 0.55
	_materials[cache_key] = mat
	return mat


func brow_material(hair: Color) -> StandardMaterial3D:
	var cache_key := "brow" + hair.to_html(false)
	if _materials.has(cache_key):
		return _materials[cache_key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = hair.lightened(0.18)
	mat.roughness = 0.9
	_materials[cache_key] = mat
	return mat
