class_name CameraRig
extends Node3D
## Low third-person action camera: sits behind the player's shoulders,
## follows their facing smoothly and keeps the character centred.

var cam: Camera3D
var focus_player: Node3D
var ball: Node3D
var attack_sign := 1.0
var _smooth_pos := Vector3.ZERO
var _smooth_look := Vector3.ZERO
var _view_yaw := 0.0
var _shake := 0.0
var _initialised := false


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
		if body.visual != null:
			target_yaw = body.visual.rotation.y

	if not _initialised:
		_view_yaw = target_yaw
	else:
		# The camera trails the facing direction instead of yawing instantly.
		var follow_rate := 3.4 if speed > 0.8 else 1.1
		_view_yaw = lerp_angle(_view_yaw, target_yaw, 1.0 - exp(-delta * follow_rate))

	var forward := Vector3(sin(_view_yaw), 0.0, cos(_view_yaw))
	var dist: float = 5.3 * Settings.cam_distance
	var height: float = 1.72 * Settings.cam_height
	var desired: Vector3 = player_pos - forward * dist + Vector3.UP * height
	var look_target: Vector3 = player_pos + forward * 1.7 + Vector3.UP * 1.18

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
	desired.y = maxf(desired.y, 0.55)

	if not _initialised:
		_smooth_pos = desired
		_smooth_look = look_target
		_initialised = true
	else:
		var pos_k: float = 1.0 - exp(-delta * 7.5)
		var look_k: float = 1.0 - exp(-delta * 10.0)
		_smooth_pos = _smooth_pos.lerp(desired, pos_k)
		_smooth_look = _smooth_look.lerp(look_target, look_k)

	var shake_offset := Vector3.ZERO
	if _shake > 0.001:
		shake_offset = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = lerpf(_shake, 0.0, clampf(delta * 6.0, 0.0, 1.0))

	cam.global_position = _smooth_pos + shake_offset
	cam.look_at(_smooth_look + shake_offset * 0.6, Vector3.UP)
	_update_occluders(delta)

	var target_fov: float = clampf(58.0 + speed * 0.35, 58.0, 64.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))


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
		other.set_camera_fade(0.22 if distance < 0.9 else 1.0, delta)
