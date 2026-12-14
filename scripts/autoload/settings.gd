extends Node
## Persisted user preferences: controls, camera, audio and quality.

const PATH := "user://settings.cfg"

signal changed

var stick_sensitivity: float = 1.0
var stick_dead_zone: float = 0.09
var stick_curve: float = 1.55
var stick_size: float = 1.0
var button_scale: float = 1.0
var button_opacity: float = 0.82
var vibration: bool = true
var left_handed: bool = false
var edit_layout_mode: bool = false
var cam_distance: float = 1.0
var cam_height: float = 1.0
var cam_sensitivity: float = 1.0
var sfx_volume: float = 0.9
var crowd_volume: float = 0.55
var quality: int = 1
var difficulty: int = 1
var match_minutes: int = 3
var team_id: int = 0
var seen_tutorial: bool = false
var weather_weights: Array = [35, 25, 20, 20]
var weather_changes: bool = true
var weather_last: int = -1
var layout: Dictionary = {}

const DEFAULT_LAYOUT := {
	"stick": Vector2(0.150, 0.705),
	"pass": Vector2(0.765, 0.860),
	"shoot": Vector2(0.900, 0.720),
	"sprint": Vector2(0.962, 0.520),
	"tackle": Vector2(0.822, 0.600),
	"switch": Vector2(0.672, 0.660),
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


func load_settings() -> void:
	layout = DEFAULT_LAYOUT.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	stick_sensitivity = cfg.get_value("controls", "sensitivity", stick_sensitivity)
	stick_size = cfg.get_value("controls", "stick_size", stick_size)
	stick_dead_zone = clampf(cfg.get_value("controls", "dead_zone", stick_dead_zone), 0.0, 0.45)
	stick_curve = clampf(cfg.get_value("controls", "curve", stick_curve), 0.6, 2.6)
	button_scale = cfg.get_value("controls", "button_scale", button_scale)
	button_opacity = cfg.get_value("controls", "button_opacity", button_opacity)
	vibration = cfg.get_value("controls", "vibration", vibration)
	left_handed = cfg.get_value("controls", "left_handed", left_handed)
	edit_layout_mode = cfg.get_value("controls", "edit_layout", edit_layout_mode)
	cam_distance = cfg.get_value("camera", "distance", cam_distance)
	cam_height = cfg.get_value("camera", "height", cam_height)
	cam_sensitivity = cfg.get_value("camera", "sensitivity", cam_sensitivity)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
	crowd_volume = cfg.get_value("audio", "crowd", crowd_volume)
	quality = clampi(cfg.get_value("video", "quality", quality), 0, 3)
	difficulty = cfg.get_value("game", "difficulty", difficulty)
	match_minutes = cfg.get_value("game", "minutes", match_minutes)
	team_id = cfg.get_value("game", "team", team_id)
	seen_tutorial = cfg.get_value("game", "seen_tutorial", seen_tutorial)
	var ww = cfg.get_value("weather", "weights", weather_weights)
	if ww is Array and ww.size() == 4:
		weather_weights = ww
	weather_changes = cfg.get_value("weather", "changes", weather_changes)
	weather_last = cfg.get_value("weather", "last", weather_last)
	var saved_layout = cfg.get_value("controls", "layout", {})
	if saved_layout is Dictionary:
		for key in DEFAULT_LAYOUT.keys():
			if saved_layout.has(key):
				layout[key] = _vec(saved_layout[key])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "sensitivity", stick_sensitivity)
	cfg.set_value("controls", "stick_size", stick_size)
	cfg.set_value("controls", "dead_zone", stick_dead_zone)
	cfg.set_value("controls", "curve", stick_curve)
	cfg.set_value("controls", "button_scale", button_scale)
	cfg.set_value("controls", "button_opacity", button_opacity)
	cfg.set_value("controls", "vibration", vibration)
	cfg.set_value("controls", "left_handed", left_handed)
	cfg.set_value("controls", "edit_layout", edit_layout_mode)
	cfg.set_value("camera", "distance", cam_distance)
	cfg.set_value("camera", "height", cam_height)
	cfg.set_value("camera", "sensitivity", cam_sensitivity)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "crowd", crowd_volume)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("game", "minutes", match_minutes)
	cfg.set_value("game", "team", team_id)
	cfg.set_value("game", "seen_tutorial", seen_tutorial)
	cfg.set_value("weather", "weights", weather_weights)
	cfg.set_value("weather", "changes", weather_changes)
	cfg.set_value("weather", "last", weather_last)
	cfg.set_value("controls", "layout", layout)
	cfg.save(PATH)


func apply() -> void:
	Engine.max_fps = 60 if OS.has_feature("mobile") else 0
	Sfx.set_bus_levels()
	changed.emit()


func reset_layout() -> void:
	layout = DEFAULT_LAYOUT.duplicate(true)
	save_settings()
	changed.emit()


func mirror_layout() -> void:
	for key in layout.keys():
		var p: Vector2 = layout[key]
		layout[key] = Vector2(1.0 - p.x, p.y)
	save_settings()
	changed.emit()


func _vec(value) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO
