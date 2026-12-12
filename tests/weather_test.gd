extends Node3D
## Weather regression: per-match draw, no immediate repeat, rain and night state.

var _stadium: Stadium
var _results: Array[int] = []


func _ready() -> void:
	_stadium = Stadium.new()
	add_child(_stadium)
	_stadium.build(2)

	var cam := Camera3D.new()
	cam.fov = 66.0
	cam.position = Vector3(0, 11.5, -42.0)
	add_child(cam)
	cam.look_at(Vector3(0, 1.5, 4.0))
	cam.current = true

	_add_player("res://assets/characters/01_esmeralda/character.glb", Vector3(-3.5, 0, 3.0))
	_add_player("res://assets/characters/02_coral/character.glb", Vector3(3.0, 0, -5.0))
	_add_player("res://assets/characters/03_azul/character.glb", Vector3(0, 0, -10.0))

	await get_tree().process_frame
	await get_tree().process_frame

	_test_weights()
	_test_randomiser()
	await _test_transition()
	await _shoot_states()

	var rain: GPUParticles3D = _stadium.weather.rain
	print("WEATHER NAMES ", GameWeather.NAMES)
	print("WEATHER DRAWS ", _results)
	print("WEATHER RAIN_EMITTING_IN_RAIN ", rain.emitting)
	print("WEATHER TEST DONE")
	get_tree().quit()


func _add_player(path: String, pos: Vector3) -> void:
	var scene: PackedScene = load(path)
	if scene == null:
		return
	var node: Node3D = scene.instantiate()
	node.position = pos
	add_child(node)


func _test_weights() -> void:
	var saved_weights: Array = Settings.weather_weights.duplicate()
	var saved_last: int = Settings.weather_last
	Settings.weather_weights = [100, 0, 0, 0]
	Settings.weather_last = -1
	var only_clear := true
	for i in 20:
		_stadium.weather.start_match()
		if _stadium.weather.state != GameWeather.Kind.CLEAR:
			only_clear = false
	print("WEATHER WEIGHT_ONLY_CLEAR ", only_clear)

	Settings.weather_weights = [0, 0, 0, 100]
	Settings.weather_last = -1
	var only_night := true
	for i in 20:
		_stadium.weather.start_match()
		if _stadium.weather.state != GameWeather.Kind.NIGHT:
			only_night = false
	print("WEATHER WEIGHT_ONLY_NIGHT ", only_night)

	Settings.weather_weights = saved_weights
	Settings.weather_last = saved_last


func _test_randomiser() -> void:
	for i in 60:
		_stadium.weather.start_match()
		_results.append(_stadium.weather.state)
	var repeats := 0
	for i in range(1, _results.size()):
		if _results[i] == _results[i - 1]:
			repeats += 1
	var counts := [0, 0, 0, 0]
	for s in _results:
		counts[s] += 1
	print("WEATHER REPEATS ", repeats)
	print("WEATHER COUNTS ", counts)


func _test_transition() -> void:
	var w: GameWeather = _stadium.weather
	w.set_weather(GameWeather.Kind.CLEAR, true)
	await get_tree().process_frame
	var start_sun: float = w.sky3d.sun_energy
	w.set_weather(GameWeather.Kind.CLOUDY, false)
	for i in 15:
		await get_tree().process_frame
	var mid_sun: float = w.sky3d.sun_energy
	for i in 300:
		await get_tree().process_frame
	var end_sun: float = w.sky3d.sun_energy
	print("WEATHER TRANSITION start=", snappedf(start_sun, 0.01),
		" mid=", snappedf(mid_sun, 0.01), " end=", snappedf(end_sun, 0.01))
	w.set_weather(GameWeather.Kind.CLEAR, true)


func _shoot_states() -> void:
	var rain: GPUParticles3D = _stadium.weather.rain
	for kind in 4:
		_stadium.weather.set_weather(kind, true)
		await get_tree().process_frame
		await get_tree().process_frame
		for i in 80:
			await get_tree().process_frame
		print("WEATHER STATE ", GameWeather.NAMES[kind],
			" time=", snappedf(_stadium.weather.sky3d.current_time, 0.01),
			" rain=", rain.emitting, "/", snappedf(rain.amount_ratio, 0.01),
			" flood=", _stadium.weather.floods[0].visible,
			"/", snappedf(_stadium.weather.floods[0].light_energy, 0.01))
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://shots/4%d_weather_%s.png" % [kind + 1, GameWeather.NAMES[kind].to_lower().replace(" ", "_")])
