extends Node
## Procedurally synthesised sound bank: no external audio assets needed.

const RATE := 22050

var _pool: Array[AudioStreamPlayer] = []
var _pool_index := 0
var _bank: Dictionary = {}
var _crowd: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _crowd_energy := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 20261211
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_bank["kick"] = _make(_snd_kick(), false)
	_bank["pass"] = _make(_snd_pass(), false)
	_bank["whistle"] = _make(_snd_whistle(0.45), false)
	_bank["whistle_long"] = _make(_snd_whistle(1.1), false)
	_bank["goal"] = _make(_snd_goal(), false)
	_bank["post"] = _make(_snd_post(), false)
	_bank["tackle"] = _make(_snd_tackle(), false)
	_bank["ui"] = _make(_snd_ui(), false)
	_bank["bounce"] = _make(_snd_bounce(), false)
	_crowd = AudioStreamPlayer.new()
	_crowd.stream = _make(_snd_crowd(6.0), true)
	add_child(_crowd)
	set_bus_levels()
	_crowd.play()


func set_bus_levels() -> void:
	if not is_instance_valid(_crowd):
		return
	var level: float = Settings.crowd_volume * (1.0 + 0.6 * _crowd_energy)
	_crowd.volume_db = linear_to_db(maxf(level, 0.0001)) - 6.0


## Pushes the crowd volume up on big moments; it decays on its own.
func set_crowd_energy(value: float) -> void:
	_crowd_energy = maxf(_crowd_energy, clampf(value, 0.0, 1.0))
	set_bus_levels()


func _process(delta: float) -> void:
	if _crowd_energy <= 0.0:
		return
	_crowd_energy = maxf(0.0, _crowd_energy - delta * 0.34)
	set_bus_levels()


func play(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _bank.has(name):
		return
	var player := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	player.stream = _bank[name]
	player.volume_db = linear_to_db(maxf(Settings.sfx_volume, 0.0001)) + volume_db
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()


func buzz(ms: int = 22) -> void:
	if Settings.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _make(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	var n := samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _quiet(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(RATE * seconds))
	return out


func _snd_kick() -> PackedFloat32Array:
	var out := _quiet(0.20)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 26.0)
		phase += TAU * (150.0 - 80.0 * minf(t * 8.0, 1.0)) / RATE
		var v: float = sin(phase) * 0.85 * env
		v += _rng.randf_range(-1.0, 1.0) * exp(-t * 130.0) * 0.6
		v += sin(TAU * 58.0 * t) * env * 0.35
		out[i] = v * 0.9
	return out


func _snd_pass() -> PackedFloat32Array:
	var out := _quiet(0.10)
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 60.0)
		out[i] = (sin(TAU * 240.0 * t) * 0.5 + _rng.randf_range(-1.0, 1.0) * 0.4) * env * 0.7
	return out


func _snd_bounce() -> PackedFloat32Array:
	var out := _quiet(0.14)
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 40.0)
		out[i] = (sin(TAU * 170.0 * t) * 0.5 + _rng.randf_range(-1.0, 1.0) * 0.25) * env * 0.55
	return out


func _snd_whistle(length: float) -> PackedFloat32Array:
	var out := _quiet(length)
	for i in out.size():
		var t := float(i) / RATE
		var attack: float = minf(t * 40.0, 1.0)
		var release: float = clampf((length - t) * 14.0, 0.0, 1.0)
		var trill: float = sin(TAU * 31.0 * t) * 0.35
		var v: float = sin(TAU * 2350.0 * t + trill) * 0.55
		v += sin(TAU * 3120.0 * t + trill * 1.3) * 0.22
		v += _rng.randf_range(-1.0, 1.0) * 0.03
		out[i] = v * attack * release * 0.55
	return out


func _snd_goal() -> PackedFloat32Array:
	var seconds := 2.9
	var out := _quiet(seconds)
	var lp := 0.0
	var shout_phase := 0.0
	var chord := [196.0, 246.9, 293.7, 392.0]
	for i in out.size():
		var t := float(i) / RATE
		var attack: float = minf(t * 4.0, 1.0)
		var decay: float = exp(-maxf(t - 0.9, 0.0) * 1.4)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + noise * 0.14
		var crowd := lp * 6.0
		var mod: float = 0.65 + 0.35 * sin(TAU * 1.7 * t + sin(TAU * 0.5 * t) * 2.0)
		var v := crowd * mod * attack * decay
		for f in chord:
			v += sin(TAU * float(f) * t + sin(TAU * 5.0 * t) * 0.4) * 0.06 * attack * decay
		shout_phase += TAU * (520.0 + 90.0 * sin(TAU * 4.5 * t)) / RATE
		v += sin(shout_phase) * 0.05 * attack * exp(-maxf(t - 0.3, 0.0) * 2.0) * (0.5 + 0.5 * sin(TAU * 3.0 * t))
		out[i] = clampf(v * 0.55, -1.0, 1.0)
	return out


func _snd_post() -> PackedFloat32Array:
	var out := _quiet(0.55)
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 9.0)
		var v: float = sin(TAU * 880.0 * t) * 0.4 + sin(TAU * 1310.0 * t) * 0.3
		v += _rng.randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.5
		out[i] = v * env * 0.7
	return out


func _snd_tackle() -> PackedFloat32Array:
	var out := _quiet(0.3)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 16.0)
		lp = lp * 0.7 + _rng.randf_range(-1.0, 1.0) * 0.3
		out[i] = (lp * 1.4 + sin(TAU * 90.0 * t) * 0.4) * env * 0.8
	return out


func _snd_ui() -> PackedFloat32Array:
	var out := _quiet(0.07)
	for i in out.size():
		var t := float(i) / RATE
		var env: float = exp(-t * 55.0)
		out[i] = (sin(TAU * 920.0 * t) * 0.7 + sin(TAU * 1360.0 * t) * 0.25) * env * 0.5
	return out


func _snd_crowd(seconds: float) -> PackedFloat32Array:
	var out := _quiet(seconds)
	var lp := 0.0
	var lp2 := 0.0
	var cheer_phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		lp = lp * 0.92 + noise * 0.08
		lp2 = lp2 * 0.7 + noise * 0.3
		var swell: float = 0.55 + 0.18 * sin(TAU * 0.11 * t) + 0.12 * sin(TAU * 0.27 * t + 1.4)
		var v := (lp * 2.6 + lp2 * 0.35) * swell
		cheer_phase += TAU * (420.0 + 120.0 * sin(TAU * 0.9 * t)) / RATE
		v += sin(cheer_phase) * 0.025 * (0.5 + 0.5 * sin(TAU * 1.9 * t)) * swell
		out[i] = clampf(v * 0.32, -1.0, 1.0)
	return out
