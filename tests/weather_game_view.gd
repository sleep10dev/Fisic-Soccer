extends Node
## In-match weather view: rain around the game camera and night floodlights.

var m: Match


func _ready() -> void:
	Settings.quality = 1
	Settings.weather_changes = false
	m = Match.new()
	add_child(m)
	m.autoplay = false
	m.setup({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(1.5).timeout

	var w: GameWeather = m.stadium.weather
	w.set_weather(GameWeather.Kind.RAIN, true)
	await get_tree().create_timer(1.4).timeout
	var cam: Camera3D = m.camera.cam
	print("RAIN cam=", cam.global_position.snapped(Vector3.ONE * 0.1),
		" emitter=", w.rain.global_position.snapped(Vector3.ONE * 0.1),
		" emitting=", w.rain.emitting, " ratio=", snappedf(w.rain.amount_ratio, 0.01))
	get_viewport().get_texture().get_image().save_png("res://shots/45_weather_game_rain.png")

	w.set_weather(GameWeather.Kind.NIGHT, true)
	await get_tree().create_timer(1.4).timeout
	print("NIGHT floods=", w.floods[0].visible, " energy=", snappedf(w.floods[0].light_energy, 0.1),
		" ambient=", snappedf(w.sky3d.ambient_energy, 0.01), " rain=", w.rain.emitting)
	get_viewport().get_texture().get_image().save_png("res://shots/46_weather_game_night.png")

	w.set_weather(GameWeather.Kind.CLEAR, true)
	await get_tree().create_timer(0.4).timeout
	print("CLEAR rain=", w.rain.emitting, " ratio=", snappedf(w.rain.amount_ratio, 0.01),
		" floods=", w.floods[0].visible)
	Settings.weather_changes = true
	Settings.save_settings()
	print("WEATHER GAME VIEW DONE")
	get_tree().quit()
