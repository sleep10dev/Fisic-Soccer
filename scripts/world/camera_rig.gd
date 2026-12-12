class_name CameraRig
extends Node3D
## Third-person action camera. It follows the controlled player, but frames the
## play: the ball pulls the view when it is away, the distance opens up for long
## balls and everything is smoothed so direction changes never snap.

var cam: Camera3D
var focus_player: Node3D
var ball: Node3D
var attack_sign := 1.0
var _smooth_pos := Vector3.ZERO
var _smooth_look := Vector3.ZERO
var _view_yaw := 0.0
var _shake := 0.0
var _initialised := false
var _last_player: Node3D


func setup(sign_value: float) -> void:
	attack_sign = sign_value
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.12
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
	if player != _last_player:
		_last_player = player
		_initialised = false
	focus_player = player
	ball = ball_node
	attack_sign = sign_value
	if focus_player == null:
		return

	var player_pos: Vector3 = focus_player.global_position
	var speed := 0.0
	var target_yaw := 0.0 if attack_sign > 0.0 else PI
	if focus_player is PlayerBody:
		var body: PlayerBody = focus_player
		speed = Vector2(body.velocity.x, body.velocity.z).length()
		if body.visual != null and body.state != PlayerBody.St.FALL:
			target_yaw = body.visual.rotation.y

	var ball_pos: Vector3 = ball.global_position if ball != null else player_pos + Vector3(0, 0, attack_sign * 8.0)
	var to_ball := ball_pos - player_pos
	to_ball.y = 0.0
	var ball_dist := to_ball.length()

	# Yaw leans toward the ball when the play runs away from the player, so the
	# camera never stares at a player while the action happens off screen.
	var bias := clampf((ball_dist - 10.0) / 32.0, 0.0, 0.38)
	bias *= 1.0 - clampf(speed / 9.0, 0.0, 1.0) * 0.65
	if ball_dist < 2.5:
		bias = 0.0
	var want_yaw := target_yaw
	if ball_dist > 0.6:
		want_yaw = lerp_angle(target_yaw, atan2(to_ball.x, to_ball.z), bias)
	if not _initialised:
		_view_yaw = want_yaw
	else:
		var follow_rate := 4.6 if speed > 0.8 else 2.0
		_view_yaw = lerp_angle(_view_yaw, want_yaw, 1.0 - exp(-delta * follow_rate))

	var forward := Vector3(sin(_view_yaw), 0.0, cos(_view_yaw))
	var dist: float = 5.2 * Settings.cam_distance + clampf((ball_dist - 9.0) * 0.05, 0.0, 1.0)
	var height: float = 1.72 * Settings.cam_height + clampf((ball_pos.y - 0.4) * 0.25, 0.0, 0.6)

	# Focus between the player and the ball: the player stays in frame while the
	# ball drags the composition toward the action.
	var focus: Vector3 = player_pos + (ball_pos - player_pos).limit_length(8.0) * 0.22
	focus.y = player_pos.y
	var desired: Vector3 = focus - forward * dist + Vector3.UP * height
	var look_target: Vector3 = focus + forward * 2.0 + Vector3.UP * 1.12

	# Keep the camera out of boards, net and stands without snapping the view.
	var pivot: Vector3 = player_pos + Vector3.UP * 1.35
	var space := get_world_3d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(pivot, desired, 1)
		if focus_player is CollisionObject3D:
			query.exclude = [focus_player.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position + hit.normal * 0.32
	desired.y = maxf(desired.y, 0.6)

	if not _initialised:
		_smooth_pos = desired
		_smooth_look = look_target
		_initialised = true
	else:
		var pos_k: float = 1.0 - exp(-delta * (7.5 + minf(speed, 8.0) * 0.25))
		var look_k: float = 1.0 - exp(-delta * 10.5)
		_smooth_pos = _smooth_pos.lerp(desired, pos_k)
		_smooth_look = _smooth_look.lerp(look_target, look_k)

	var shake_offset := Vector3.ZERO
	if _shake > 0.001:
		shake_offset = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = lerpf(_shake, 0.0, clampf(delta * 6.0, 0.0, 1.0))

	cam.global_position = _smooth_pos + shake_offset
	cam.look_at(_smooth_look + shake_offset * 0.6, Vector3.UP)
	_update_occluders(delta)

	# Wider when the ball is far so both the player and the play stay readable.
	var target_fov: float = clampf(57.0 + speed * 0.32 + clampf(ball_dist * 0.14, 0.0, 5.0), 57.0, 68.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 3.2, 0.0, 1.0))


func _update_occluders(delta: float) -> void:
	if not (focus_player is PlayerBody):
		return
	var body: PlayerBody = focus_player
	var match_node = body.match_ref
	if match_node == null:
		return
	var players: Array = match_node.get("players")
	if players == null:
		return
	var cam_pos: Vector3 = _smooth_pos
	var chest: Vector3 = body.global_position + Vector3.UP * 1.1
	for item in players:
		var other: PlayerBody = item
		if other == body or other.ragdoll != null:
			continue
		var point: Vector3 = other.global_position + Vector3.UP * 1.1
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(point, cam_pos, chest)
		var distance: float = point.distance_to(closest)
		# Fade only bodies that actually cut the line between camera and player.
		other.set_camera_fade(0.25 if distance < 1.0 else 1.0, delta)
