class_name CameraRig
extends Node3D
## Broadcast-style follow camera tuned for one-thumb mobile play.

var cam: Camera3D
var focus_player: Node3D
var ball: Node3D
var attack_sign := 1.0
var _smooth_pos := Vector3.ZERO
var _smooth_look := Vector3.ZERO
var _shake := 0.0
var _initialised := false
var _last_focus := Vector3.ZERO


func setup(sign_value: float) -> void:
	attack_sign = sign_value
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.25
	cam.far = 260.0
	cam.current = true
	add_child(cam)


func snap() -> void:
	_initialised = false


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func tick(delta: float, player: Node3D, ball_node: Node3D, sign_value: float) -> void:
	if cam == null:
		return
	focus_player = player
	ball = ball_node
	attack_sign = sign_value
	if focus_player == null:
		return

	var player_pos: Vector3 = focus_player.global_position
	var ball_pos: Vector3 = player_pos if ball == null else ball.global_position
	var focus: Vector3 = player_pos.lerp(ball_pos, 0.3)
	focus.y = 0.0

	var spread: float = Vector3(player_pos.x - ball_pos.x, 0, player_pos.z - ball_pos.z).length()
	var dist: float = (15.5 + clampf(spread * 0.2, 0.0, 6.0)) * Settings.cam_distance
	var height: float = (8.6 + clampf(spread * 0.08, 0.0, 2.2)) * Settings.cam_height
	var desired := Vector3(focus.x * 0.86, height, focus.z - attack_sign * dist)
	desired.z = clampf(desired.z, -PITCH_LIMIT_Z(), PITCH_LIMIT_Z())

	var lead: Vector3 = Vector3.ZERO
	if ball != null:
		lead = Vector3(ball.linear_velocity.x, 0, ball.linear_velocity.z) * 0.10
	var look_target: Vector3 = focus + lead * 0.5 + Vector3(0, 0.6, attack_sign * 1.2)

	if not _initialised:
		_smooth_pos = desired
		_smooth_look = look_target
		_last_focus = focus
		_initialised = true
	else:
		var k: float = 1.0 - exp(-delta * 4.2)
		var look_k: float = 1.0 - exp(-delta * 6.5)
		var focus_delta: float = (focus - _last_focus).length()
		_smooth_pos = _smooth_pos.lerp(desired, k)
		_smooth_look = _smooth_look.lerp(look_target, look_k)
		_last_focus = focus
		if focus_delta > 40.0:
			_smooth_pos = desired

	var shake_offset := Vector3.ZERO
	if _shake > 0.001:
		shake_offset = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = lerpf(_shake, 0.0, clampf(delta * 6.0, 0.0, 1.0))

	cam.global_position = _smooth_pos + shake_offset
	cam.look_at(_smooth_look + shake_offset * 0.6, Vector3.UP)

	var target_fov: float = clampf(58.0 + spread * 0.28, 58.0, 70.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))


func PITCH_LIMIT_Z() -> float:
	return 47.0
