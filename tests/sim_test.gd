extends Node

var m: Match
var _t := 0.0
var _last_log := 0.0
var _events := 0


func _ready() -> void:
	Settings.difficulty = 2
	Settings.quality = 0
	m = Match.new()
	add_child(m)
	m.autoplay = true
	m.setup({"team": 0, "opponent": 1, "minutes": 1, "difficulty": 2})
	m.toast.connect(func(text: String, big: bool) -> void:
		_events += 1
		print("[%6.1f] EVENT %s" % [m.clock + 60.0 * (m.half - 1), text]))
	m.match_finished.connect(_on_finished)
	Engine.time_scale = 4.0


func _process(delta: float) -> void:
	_t += delta
	if _t - _last_log > 8.0:
		_last_log = _t
		var b = m.ball
		var near := 99.0
		var near_name := "-"
		for p in m.players:
			var d: float = p.global_position.distance_to(b.global_position)
			if d < near:
				near = d
				near_name = "%d:%s:%s" % [p.team, p.role, p.state]
		print("[sim %.1f] half=%d clock=%.1f score=%s state=%s ball=(%.1f,%.1f,%.1f) v=%.1f near=%s %.1f poss=%s stats=%s" % [
			_t, m.half, m.clock, str(m.score), m.state, b.global_position.x, b.global_position.y, b.global_position.z,
			b.linear_velocity.length(), near_name, near, str(m.possession_team()), str(m.stats)])
	if _t > 200.0:
		print("TIMEOUT state=%s score=%s" % [m.state, str(m.score)])
		get_tree().quit(1)


func _on_finished(result: Dictionary) -> void:
	print("FULLTIME ", result)
	print("events=", _events)
	Engine.time_scale = 1.0
	get_tree().quit(0)
