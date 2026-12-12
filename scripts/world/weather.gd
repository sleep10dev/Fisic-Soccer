class_name GameWeather
extends Node3D
## Sky3D driven weather: clear, cloudy, rain and night, selected per match.

signal weather_changed(kind: int)

enum Kind { CLEAR, CLOUDY, RAIN, NIGHT }

const NAMES := ["TEMPO FIRME", "NUBLADO", "CHUVA", "NOITE"]

var state: int = Kind.CLEAR
var sky3d: Sky3D
var rain: GPUParticles3D
var floods: Array[SpotLight3D] = []
var flood_fill: OmniLight3D
var flood_fixtures: Array[StandardMaterial3D] = []
var flood_panels: Array[MeshInstance3D] = []

var _quality := 1
var _values: Dictionary = {}
var _target: Dictionary = {}
var _is_match := false
var _change_timer := 0.0


func setup(quality: int) -> void:
	_quality = quality
	_setup_floods()
	_setup_rain()
	_target = _params(Kind.CLEAR)
	_values = _target.duplicate(true)
	_ensure_sky()
	_apply(true)


func _ready() -> void:
	_ensure_sky()
	_configure_post()


func _ensure_sky() -> void:
	if sky3d != null:
		if sky3d.sky != null and not _values.is_empty():
			_apply(true)
		return
	sky3d = Sky3D.new()
	add_child(sky3d)
	if sky3d.sky == null:
		return
	sky3d.game_time_enabled = false
	sky3d.minutes_per_day = 240.0
	sky3d.sky_contribution = 0.85
	sky3d.night_sky_contribution = 0.45
	sky3d.night_ambient_boost = true
	sky3d.sky.fog_visible = true
	sky3d.sky.fog_density = 0.0025
	sky3d.sky.cumulus_coverage = 0.3
	sky3d.sky.cirrus_coverage = 0.3
	_configure_sun()
	_configure_post()
	sky3d.moon.shadow_enabled = false
	if not _values.is_empty():
		_apply(true)


## Post-processing per quality preset. SSAO is Forward+ only, so grounding
## comes from the baked contact shadows; glow and atmospheric depth fog are
## supported by the Compatibility renderer and give the pitch its depth.
func _configure_post() -> void:
	if sky3d == null or sky3d.environment == null:
		return
	var env := sky3d.environment
	env.ssao_enabled = false
	env.glow_enabled = _quality >= 3
	if env.glow_enabled:
		env.glow_intensity = 0.12
		env.glow_strength = 1.0
		env.glow_bloom = 0.0
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.glow_hdr_threshold = 0.98
	env.fog_enabled = true
	env.fog_sky_affect = 0.06
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.045
	env.adjustment_saturation = 1.03


func _configure_sun() -> void:
	var sun := sky3d.sun
	sun.shadow_enabled = _quality > 0
	if _quality <= 0:
		return
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if _quality >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 56.0 + float(_quality) * 11.0
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.9
	sun.shadow_bias = 0.022
	sun.shadow_normal_bias = 1.1
	sun.shadow_blur = 1.6 if _quality >= 2 else 1.0


func start_match() -> void:
	_is_match = true
	var picked := _pick_initial()
	state = picked
	_target = _params(picked)
	_values = _target.duplicate(true)
	_change_timer = randf_range(75.0, 130.0)
	_apply(true)
	Settings.weather_last = picked
	Settings.save_settings()
	weather_changed.emit(state)


func set_weather(kind: int, immediate: bool = false) -> void:
	state = clampi(kind, 0, 3)
	_target = _params(state)
	if immediate:
		_values = _target.duplicate(true)
		_apply(true)
	weather_changed.emit(state)


func weather_name() -> String:
	return NAMES[state]


func _params(kind: int) -> Dictionary:
	match kind:
		Kind.CLOUDY:
			return {"time": 12.5, "sun": 0.45, "ambient": 0.8, "cloud": 0.95, "cirrus": 0.9, "fog": 0.005, "depth": 0.0004, "exposure": 0.95, "rain": 0.0, "flood": 0.0}
		Kind.RAIN:
			return {"time": 11.8, "sun": 0.22, "ambient": 0.62, "cloud": 1.0, "cirrus": 1.0, "fog": 0.009, "depth": 0.0026, "exposure": 0.9, "rain": 1.0, "flood": 0.2}
		Kind.NIGHT:
			return {"time": 21.5, "sun": 0.0, "ambient": 0.92, "cloud": 0.35, "cirrus": 0.3, "fog": 0.004, "depth": 0.0018, "exposure": 1.25, "rain": 0.0, "flood": 1.0}
		_:
			return {"time": 13.0, "sun": 1.0, "ambient": 1.0, "cloud": 0.3, "cirrus": 0.32, "fog": 0.0022, "depth": 0.0, "exposure": 1.0, "rain": 0.0, "flood": 0.0}


func _process(delta: float) -> void:
	if sky3d == null or sky3d.sky == null:
		return
	if _is_match and Settings.weather_changes and state != Kind.NIGHT:
		_change_timer -= delta
		if _change_timer <= 0.0:
			_change_timer = randf_range(70.0, 120.0)
			if randf() < 0.4:
				_auto_change()

	var k: float = 1.0 - exp(-delta * 0.55)
	for key in _target.keys():
		_values[key] = lerpf(float(_values.get(key, _target[key])), float(_target[key]), k)
	_apply(false)

	if rain != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			rain.global_position = Vector3(cam.global_position.x, 24.0, cam.global_position.z)
		var intensity := clampf(float(_values.rain), 0.0, 1.0)
		rain.amount_ratio = intensity
		rain.emitting = intensity > 0.03


func _apply(immediate: bool) -> void:
	if sky3d == null or sky3d.sky == null or _values.is_empty():
		return
	if absf(sky3d.current_time - float(_values.time)) > 0.001:
		sky3d.current_time = float(_values.time)
	sky3d.sun_energy = float(_values.sun)
	sky3d.ambient_energy = float(_values.ambient)
	sky3d.cloud_intensity = lerpf(0.4, 1.25, float(_values.cloud))
	sky3d.sky.cumulus_coverage = lerpf(0.15, 1.0, float(_values.cloud))
	sky3d.sky.cirrus_coverage = lerpf(0.12, 1.0, float(_values.cirrus))
	sky3d.sky.fog_density = float(_values.fog)
	if sky3d.environment != null:
		sky3d.environment.tonemap_exposure = float(_values.exposure)
		if sky3d.environment.fog_enabled:
			sky3d.environment.fog_density = float(_values.get("depth", 0.002))
			var flood_tint := clampf(float(_values.flood), 0.0, 1.0)
			sky3d.environment.fog_light_color = Color(0.66, 0.73, 0.82).lerp(Color(0.12, 0.14, 0.20), flood_tint)
			sky3d.environment.fog_light_energy = lerpf(1.0, 0.55, flood_tint)
		sky3d.environment.glow_enabled = _quality >= 3 and float(_values.flood) > 0.5

	var flood := clampf(float(_values.flood), 0.0, 1.0)
	for light in floods:
		light.visible = flood > 0.02
		light.light_energy = flood * 16.0
	if flood_fill != null:
		flood_fill.visible = flood > 0.02
		flood_fill.light_energy = flood * 11.0
	for mat in flood_fixtures:
		mat.emission_energy_multiplier = flood * 4.0
	for panel in flood_panels:
		panel.visible = flood > 0.02


func _pick_initial() -> int:
	var weights: Array = Settings.weather_weights.duplicate()
	if weights.size() != 4:
		weights = [35, 25, 20, 20]
	if Settings.weather_last >= 0 and Settings.weather_last < 4:
		weights[Settings.weather_last] = 0
	var total := 0.0
	for w in weights:
		total += maxf(0.0, float(w))
	if total <= 0.0:
		weights = Settings.weather_weights.duplicate()
		if weights.size() != 4:
			weights = [35, 25, 20, 20]
		for w in weights:
			total += maxf(0.0, float(w))
		if total <= 0.0:
			return randi() % 4
	var roll := randf() * total
	for i in 4:
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return 0


func _auto_change() -> void:
	var weights: Array = Settings.weather_weights
	var options: Array[int] = []
	var total := 0.0
	for i in 3:
		if i == state:
			continue
		var w: float = maxf(0.0, float(weights[i])) if weights.size() == 4 else 1.0
		if w > 0.0:
			options.append(i)
			total += w
	if options.is_empty() or total <= 0.0:
		return
	var roll := randf() * total
	for i in options:
		roll -= maxf(0.0, float(weights[i]))
		if roll <= 0.0:
			set_weather(i)
			return
	set_weather(options[options.size() - 1])


func _setup_floods() -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var light := SpotLight3D.new()
			var light_pos := Vector3(x * 32.0, 23.0, z * 40.0)
			light.light_color = Color(1.0, 0.96, 0.88)
			light.spot_range = 120.0
			light.spot_angle = 64.0
			light.shadow_enabled = false
			light.light_energy = 0.0
			light.visible = false
			add_child(light)
			light.look_at_from_position(light_pos, Vector3(0, 0, 0), Vector3.UP)
			floods.append(light)

			var panel := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(4.2, 0.35, 1.0)
			panel.mesh = mesh
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.16, 0.17, 0.18)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.95, 0.82)
			mat.emission_energy_multiplier = 0.0
			panel.material_override = mat
			panel.position = light_pos
			panel.visible = false
			add_child(panel)
			flood_fixtures.append(mat)
			flood_panels.append(panel)

	flood_fill = OmniLight3D.new()
	flood_fill.position = Vector3(0, 17.0, 0)
	flood_fill.light_color = Color(1.0, 0.97, 0.9)
	flood_fill.omni_range = 108.0
	flood_fill.shadow_enabled = false
	flood_fill.light_energy = 0.0
	flood_fill.visible = false
	add_child(flood_fill)


func _setup_rain() -> void:
	rain = GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = 3600 if _quality >= 2 else (2400 if _quality >= 1 else 1200)
	rain.lifetime = 1.7
	rain.preprocess = 0.45
	rain.local_coords = false
	rain.emitting = false
	rain.visibility_aabb = AABB(Vector3(-50, -30, -50), Vector3(100, 60, 100))
	rain.position = Vector3(0, 24, 0)

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(32, 0.5, 32)
	process.direction = Vector3(0, -1, 0)
	process.spread = 4.0
	process.initial_velocity_min = 18.0
	process.initial_velocity_max = 26.0
	process.gravity = Vector3(0, -7.0, 0)
	process.scale_min = 0.7
	process.scale_max = 1.35
	rain.process_material = process

	var quad := QuadMesh.new()
	quad.size = Vector2(0.032, 0.72)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.74, 0.86, 1.0, 0.68)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.disable_receive_shadows = true
	quad.material = mat
	rain.draw_pass_1 = quad
	add_child(rain)
