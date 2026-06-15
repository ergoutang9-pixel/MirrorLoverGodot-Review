class_name DioramaCameraRig
extends Node3D

@export var camera: Camera3D
@export var fixed_rotation_degrees := Vector3(-46.0, 42.0, 0.0)
@export var camera_distance := 14.8
@export var follow_smoothing := 0.28
@export var camera_size := 8.2
@export var lock_camera_scale := true

var _player: Node3D
var _room: DioramaRoom
var _portal_room_a: DioramaRoom
var _portal_room_b: DioramaRoom
var _portal_blend_t := 0.0
var _portal_blend_active := false
var _portal_control_started := false
var _position_velocity := Vector3.ZERO
var _focus_anchor := Vector3.ZERO
var _has_camera_position := false
var _has_focus_anchor := false
var _camera_tween: Tween


func _ready() -> void:
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	_lock_camera()


func follow_player(player: Node3D, immediate := false) -> void:
	_player = player
	_lock_camera()
	if _player == null:
		return

	var target_pos := _position_for_focus(_target_focus_position())
	if immediate or not _has_camera_position:
		global_position = target_pos
		_position_velocity = Vector3.ZERO
		_has_camera_position = true


func set_room_context(room: DioramaRoom, immediate := false) -> void:
	var room_changed := _room != room
	_room = room
	_portal_blend_active = false
	_portal_control_started = false
	var target_size := camera_size
	var target_distance := camera_distance
	var duration := 0.65
	if _room != null and not lock_camera_scale:
		target_size = _room.get_camera_size()
		target_distance = _room.get_camera_distance()
		duration = _room.get_camera_transition_duration()

	if immediate or room_changed:
		_has_focus_anchor = false
	if immediate:
		_position_velocity = Vector3.ZERO

	if _camera_tween != null:
		_camera_tween.kill()
		_camera_tween = null

	if lock_camera_scale:
		_lock_camera()
		if immediate and _player != null:
			global_position = _position_for_focus(_target_focus_position())
			_position_velocity = Vector3.ZERO
			_has_camera_position = true
		return

	if immediate:
		camera_size = target_size
		camera_distance = target_distance
	else:
		_camera_tween = create_tween()
		_camera_tween.set_parallel(true)
		_camera_tween.set_trans(Tween.TRANS_SINE)
		_camera_tween.set_ease(Tween.EASE_IN_OUT)
		_camera_tween.tween_property(self, "camera_size", target_size, duration).from_current()
		_camera_tween.tween_property(self, "camera_distance", target_distance, duration).from_current()

	_lock_camera()
	if immediate and _player != null:
		global_position = _position_for_focus(_target_focus_position())
		_position_velocity = Vector3.ZERO
		_has_camera_position = true


func set_portal_blend(room_a: DioramaRoom, room_b: DioramaRoom, blend_t: float) -> void:
	begin_portal_transition(room_a, room_b, blend_t)
	update_portal_transition(blend_t)


func begin_portal_transition(room_a: DioramaRoom, room_b: DioramaRoom, blend_t: float) -> void:
	if room_a == null or room_b == null:
		return
	if _camera_tween != null:
		_camera_tween.kill()
		_camera_tween = null
	_portal_room_a = room_a
	_portal_room_b = room_b
	_portal_blend_t = clampf(blend_t, 0.0, 1.0)
	_portal_blend_active = true
	_portal_control_started = true
	_room = null
	_has_focus_anchor = false
	_apply_portal_camera_values()


func update_portal_transition(blend_t: float) -> void:
	if not _portal_blend_active or _portal_room_a == null or _portal_room_b == null:
		return
	_portal_blend_t = clampf(blend_t, 0.0, 1.0)
	_apply_portal_camera_values()


func commit_portal_transition(room: DioramaRoom) -> void:
	_portal_blend_active = false
	_portal_control_started = false
	_portal_room_a = null
	_portal_room_b = null
	_room = room
	_has_focus_anchor = false
	if _room != null and not lock_camera_scale:
		camera_size = _room.get_camera_size()
		camera_distance = _room.get_camera_distance()
	_lock_camera()


func _apply_portal_camera_values() -> void:
	if _portal_room_a == null or _portal_room_b == null:
		return
	if lock_camera_scale:
		_lock_camera()
		return
	camera_size = lerpf(_portal_room_a.get_camera_size(), _portal_room_b.get_camera_size(), _portal_blend_t)
	camera_distance = lerpf(_portal_room_a.get_camera_distance(), _portal_room_b.get_camera_distance(), _portal_blend_t)
	_lock_camera()


func clear_portal_blend(room: DioramaRoom, immediate := false) -> void:
	_portal_blend_active = false
	_portal_control_started = false
	_portal_room_a = null
	_portal_room_b = null
	set_room_context(room, immediate)


func _process(delta: float) -> void:
	_lock_camera()
	if _player == null:
		return

	var target_pos := _position_for_focus(_target_focus_position())
	global_position = _smooth_damp_vec3(global_position, target_pos, delta)


func _position_for_focus(focus: Vector3) -> Vector3:
	var forward := -global_transform.basis.z.normalized()
	return focus - forward * camera_distance


func _target_focus_position() -> Vector3:
	if _player == null:
		return global_position
	var focus := _player.global_position
	if _portal_blend_active and _portal_room_a != null and _portal_room_b != null:
		return _portal_focus_position()
	elif _room != null:
		focus = _room.focus_position(_player.global_position, _player_velocity())
		focus = _apply_dead_zone(focus, _room.get_camera_dead_zone())
	return focus


func _portal_focus_position() -> Vector3:
	var velocity := _player_velocity()
	var planar_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var lookahead := Vector3.ZERO
	if planar_velocity.length_squared() > 0.0025:
		var lookahead_distance := lerpf(
			_portal_room_a.get_camera_lookahead_distance(),
			_portal_room_b.get_camera_lookahead_distance(),
			_portal_blend_t
		) * 0.45
		lookahead = planar_velocity.normalized() * lookahead_distance

	var offset_a := _portal_room_a.camera_offset + _portal_room_a.get_camera_target_offset()
	var offset_b := _portal_room_b.camera_offset + _portal_room_b.get_camera_target_offset()
	return _player.global_position + offset_a.lerp(offset_b, _portal_blend_t) + lookahead


func _player_velocity() -> Vector3:
	if _player is CharacterBody3D:
		return (_player as CharacterBody3D).velocity
	return Vector3.ZERO


func _apply_dead_zone(raw_focus: Vector3, dead_zone: Vector2) -> Vector3:
	if dead_zone.x <= 0.001 and dead_zone.y <= 0.001:
		_focus_anchor = raw_focus
		_has_focus_anchor = true
		return raw_focus
	if not _has_focus_anchor:
		_focus_anchor = raw_focus
		_has_focus_anchor = true
		return _focus_anchor

	var offset := raw_focus - _focus_anchor
	if absf(offset.x) > dead_zone.x:
		_focus_anchor.x = raw_focus.x - signf(offset.x) * dead_zone.x
	if absf(offset.z) > dead_zone.y:
		_focus_anchor.z = raw_focus.z - signf(offset.z) * dead_zone.y
	_focus_anchor.y = raw_focus.y
	return _focus_anchor


func _lock_camera() -> void:
	rotation_degrees = fixed_rotation_degrees
	if camera != null:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.rotation = Vector3.ZERO
		camera.size = camera_size


func _smooth_damp_vec3(current: Vector3, target: Vector3, delta: float) -> Vector3:
	var smooth_time := maxf(follow_smoothing, 0.001)
	var omega := 2.0 / smooth_time
	var x := omega * delta
	var exp_term := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (_position_velocity + omega * change) * delta
	_position_velocity = (_position_velocity - omega * temp) * exp_term
	return target + (change + temp) * exp_term
