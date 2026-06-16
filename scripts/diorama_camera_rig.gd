class_name DioramaCameraRig
extends Node3D

const CAMERA_STATE_SCRIPT := preload("res://scripts/camera_state.gd")
const CHARACTER_FOLLOW_INTERIOR := &"CHARACTER_FOLLOW_INTERIOR"
const CITY_OVERVIEW_EXTERIOR := &"CITY_OVERVIEW_EXTERIOR"
const CINEMATIC_OVERRIDE := &"CINEMATIC_OVERRIDE"

@export var camera: Camera3D
@export var fixed_rotation_degrees := Vector3(-36.6, 41.5, 0.0)
@export var camera_distance := 16.0
@export var follow_smoothing := 0.36
@export var camera_size := 9.2
@export var lock_camera_scale := true
@export var camera_policy: StringName = CHARACTER_FOLLOW_INTERIOR
@export var min_zoom := 6.2
@export var max_zoom := 13.2
@export var zoom_step := 0.55
@export var yaw_min := -18.0
@export var yaw_max := 98.0
@export var mouse_yaw_sensitivity := 0.18
@export var mouse_pan_sensitivity := 0.008
@export var keyboard_pan_speed := 4.2
@export var pan_soft_limit := 3.4
@export var pan_hard_limit := 5.4
@export var recenter_duration := 0.55
@export var interior_pan_return_speed := 4.8
@export var composition_hint_smoothing := 5.0
@export var interior_composition_hint_limit := 0.75

var active_zone := StringName()
var manual_input_enabled := true
var yaw_degrees := 41.5
var pitch_degrees := -36.6
var target_yaw_degrees := 41.5
var target_camera_size := 9.2
var pan_offset := Vector3.ZERO
var shake_offset := Vector3.ZERO
var composition_hint := Vector3.ZERO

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
var _right_dragging := false
var _middle_dragging := false
var _manual_pan_this_frame := false
var _recenter_active := false
var _recenter_elapsed := 0.0
var _recenter_from := Vector3.ZERO
var _state_transition_active := false
var _state_transition_elapsed := 0.0
var _state_transition_duration := 0.0
var _state_transition_from
var _state_transition_to
var _state_transition_release_override := false
var _focus_override_active := false
var _focus_override_position := Vector3.ZERO
var _shake_time := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _target_composition_hint := Vector3.ZERO


func _ready() -> void:
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	pitch_degrees = fixed_rotation_degrees.x
	yaw_degrees = fixed_rotation_degrees.y
	target_yaw_degrees = yaw_degrees
	target_camera_size = camera_size
	_lock_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not manual_input_enabled:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			_right_dragging = mouse_event.pressed
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_MIDDLE:
			_middle_dragging = mouse_event.pressed and _manual_pan_allowed()
			get_viewport().set_input_as_handled()
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(-zoom_step)
			get_viewport().set_input_as_handled()
		elif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(zoom_step)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _right_dragging:
			rotate_yaw(-motion.relative.x * mouse_yaw_sensitivity)
			get_viewport().set_input_as_handled()
		elif _middle_dragging and _manual_pan_allowed():
			var scale_factor := camera_size * mouse_pan_sensitivity
			add_pan((-_camera_right() * motion.relative.x + _camera_forward_planar() * motion.relative.y) * scale_factor)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and (key_event.keycode == KEY_C or key_event.keycode == KEY_HOME):
			recenter()
			get_viewport().set_input_as_handled()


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
	active_zone = _room.room_id if _room != null else &""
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
		target_camera_size = target_size
		camera_distance = target_distance
	else:
		_camera_tween = create_tween()
		_camera_tween.set_parallel(true)
		_camera_tween.set_trans(Tween.TRANS_SINE)
		_camera_tween.set_ease(Tween.EASE_IN_OUT)
		_camera_tween.tween_property(self, "camera_size", target_size, duration).from_current()
		_camera_tween.tween_property(self, "target_camera_size", target_size, duration).from_current()
		_camera_tween.tween_property(self, "camera_distance", target_distance, duration).from_current()

	_lock_camera()
	if immediate and _player != null:
		global_position = _position_for_focus(_target_focus_position())
		_position_velocity = Vector3.ZERO
		_has_camera_position = true


func set_logic_zone_context(room: DioramaRoom, preserve_camera_state := true, immediate := false) -> void:
	_room = room
	_portal_blend_active = false
	_portal_control_started = false
	_portal_room_a = null
	_portal_room_b = null
	active_zone = _room.room_id if _room != null else &""
	if _camera_tween != null:
		_camera_tween.kill()
		_camera_tween = null
	if not preserve_camera_state:
		if _room != null:
			target_camera_size = _room.get_camera_size()
			camera_distance = _room.get_camera_distance()
			if immediate:
				camera_size = target_camera_size
		if immediate:
			_has_focus_anchor = false
			_position_velocity = Vector3.ZERO
			if _player != null:
				global_position = _position_for_focus(_target_focus_position())
				_has_camera_position = true
	_lock_camera()


func set_zone_settings(
	zone_id: StringName,
	zone_min_zoom: float,
	zone_max_zoom: float,
	zone_yaw_min: float,
	zone_yaw_max: float,
	zone_pan_soft_limit: float,
	zone_pan_hard_limit: float,
	preferred_zoom: float,
	apply_preferred_zoom := false
) -> void:
	active_zone = zone_id
	min_zoom = zone_min_zoom
	max_zoom = zone_max_zoom
	yaw_min = zone_yaw_min
	yaw_max = zone_yaw_max
	pan_soft_limit = zone_pan_soft_limit
	pan_hard_limit = zone_pan_hard_limit
	target_yaw_degrees = clampf(target_yaw_degrees, yaw_min, yaw_max)
	if apply_preferred_zoom:
		target_camera_size = clampf(preferred_zoom, min_zoom, max_zoom)


func set_manual_input_enabled(enabled: bool) -> void:
	manual_input_enabled = enabled
	if not manual_input_enabled:
		_right_dragging = false
		_middle_dragging = false


func set_camera_policy(policy: StringName, immediate := false) -> void:
	camera_policy = policy
	if camera_policy == CHARACTER_FOLLOW_INTERIOR:
		_middle_dragging = false
		if immediate:
			pan_offset = Vector3.ZERO
		else:
			_recenter_active = true
			_recenter_elapsed = 0.0
			_recenter_from = pan_offset


func set_composition_hint(hint: Vector3) -> void:
	hint.y = 0.0
	if hint.length() > interior_composition_hint_limit:
		hint = hint.normalized() * interior_composition_hint_limit
	_target_composition_hint = hint


func manual_pan_allowed() -> bool:
	return _manual_pan_allowed()


func rotate_yaw(delta_degrees: float) -> void:
	if _state_transition_active:
		return
	target_yaw_degrees = clampf(target_yaw_degrees + delta_degrees, yaw_min, yaw_max)


func zoom_by(delta_zoom: float) -> void:
	if _state_transition_active:
		return
	target_camera_size = clampf(target_camera_size + delta_zoom, min_zoom, max_zoom)


func add_pan(delta_pan: Vector3) -> void:
	if _state_transition_active or not _manual_pan_allowed():
		return
	_manual_pan_this_frame = true
	_recenter_active = false
	delta_pan.y = 0.0
	pan_offset = _limit_pan(pan_offset + delta_pan)


func recenter(duration := -1.0) -> void:
	_recenter_active = true
	_recenter_elapsed = 0.0
	_recenter_from = pan_offset
	if duration > 0.0:
		recenter_duration = duration


func capture_state():
	var state = CAMERA_STATE_SCRIPT.new()
	state.camera_position = global_position
	state.focus_position = _focus_override_position if _focus_override_active else _base_focus_position()
	state.yaw = target_yaw_degrees
	state.pitch = pitch_degrees
	state.zoom = target_camera_size
	state.camera_distance = camera_distance
	state.pan_offset = pan_offset
	state.active_zone = active_zone
	return state


func move_to_focus(focus: Vector3, yaw: float, zoom: float, distance: float, duration := 0.65) -> void:
	var target = capture_state()
	target.focus_position = focus
	target.yaw = clampf(yaw, yaw_min, yaw_max)
	target.zoom = clampf(zoom, min_zoom, max_zoom)
	target.camera_distance = distance
	target.pan_offset = Vector3.ZERO
	_begin_state_transition(target, duration, false)


func restore_state(state, duration := 0.65) -> void:
	if state == null:
		return
	_begin_state_transition(state.duplicate_state(), duration, true)


func clear_focus_override() -> void:
	_focus_override_active = false


func shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(strength, 0.0)
	_shake_duration = maxf(duration, 0.001)
	_shake_time = _shake_duration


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
		target_camera_size = camera_size
		camera_distance = _room.get_camera_distance()
	_lock_camera()


func clear_portal_blend(room: DioramaRoom, immediate := false) -> void:
	_portal_blend_active = false
	_portal_control_started = false
	_portal_room_a = null
	_portal_room_b = null
	set_room_context(room, immediate)


func _process(delta: float) -> void:
	_manual_pan_this_frame = false
	_update_keyboard_pan(delta)
	_update_recenter(delta)
	_update_policy_offsets(delta)
	_update_pan_soft_limit(delta)
	_update_state_transition(delta)
	_update_shake(delta)
	_update_camera_values(delta)
	_lock_camera()
	if _player == null:
		return

	var target_pos := _position_for_focus(_target_focus_position()) + shake_offset
	global_position = _smooth_damp_vec3(global_position, target_pos, delta)


func _begin_state_transition(target, duration: float, release_override_when_done: bool) -> void:
	_state_transition_from = capture_state()
	_state_transition_to = target
	_state_transition_elapsed = 0.0
	_state_transition_duration = maxf(duration, 0.001)
	_state_transition_active = true
	_state_transition_release_override = release_override_when_done
	_focus_override_active = true
	_focus_override_position = _state_transition_from.focus_position
	_recenter_active = false


func _update_state_transition(delta: float) -> void:
	if not _state_transition_active:
		return
	_state_transition_elapsed += delta
	var t := smoothstep(0.0, 1.0, clampf(_state_transition_elapsed / _state_transition_duration, 0.0, 1.0))
	_focus_override_position = _state_transition_from.focus_position.lerp(_state_transition_to.focus_position, t)
	target_yaw_degrees = lerpf(_state_transition_from.yaw, _state_transition_to.yaw, t)
	yaw_degrees = target_yaw_degrees
	target_camera_size = lerpf(_state_transition_from.zoom, _state_transition_to.zoom, t)
	camera_size = target_camera_size
	camera_distance = lerpf(_state_transition_from.camera_distance, _state_transition_to.camera_distance, t)
	pan_offset = _state_transition_from.pan_offset.lerp(_state_transition_to.pan_offset, t)
	if t >= 0.999:
		_state_transition_active = false
		active_zone = _state_transition_to.active_zone
		_focus_anchor = _state_transition_to.focus_position
		_has_focus_anchor = true
		if _state_transition_release_override:
			_focus_override_active = false


func _update_keyboard_pan(delta: float) -> void:
	if not manual_input_enabled or _state_transition_active or not _manual_pan_allowed():
		return
	var input := Vector3.ZERO
	if Input.is_key_pressed(KEY_J):
		input -= _camera_right()
	if Input.is_key_pressed(KEY_L):
		input += _camera_right()
	if Input.is_key_pressed(KEY_I):
		input -= _camera_forward_planar()
	if Input.is_key_pressed(KEY_K):
		input += _camera_forward_planar()
	if input.length_squared() > 0.001:
		add_pan(input.normalized() * keyboard_pan_speed * delta)


func _update_recenter(delta: float) -> void:
	if not _recenter_active:
		return
	_recenter_elapsed += delta
	var t := smoothstep(0.0, 1.0, clampf(_recenter_elapsed / maxf(recenter_duration, 0.001), 0.0, 1.0))
	pan_offset = _recenter_from.lerp(Vector3.ZERO, t)
	if t >= 0.999:
		pan_offset = Vector3.ZERO
		_recenter_active = false


func _update_pan_soft_limit(delta: float) -> void:
	if _manual_pan_this_frame or _recenter_active or _state_transition_active:
		return
	var length := pan_offset.length()
	if length > pan_soft_limit:
		var excess := length - pan_soft_limit
		pan_offset -= pan_offset.normalized() * minf(excess, delta * 0.65)
	pan_offset = _limit_pan(pan_offset)


func _update_policy_offsets(delta: float) -> void:
	composition_hint = composition_hint.lerp(_target_composition_hint, clampf(delta * composition_hint_smoothing, 0.0, 1.0))
	if camera_policy == CHARACTER_FOLLOW_INTERIOR and not _recenter_active and not _state_transition_active:
		pan_offset = pan_offset.lerp(Vector3.ZERO, clampf(delta * interior_pan_return_speed, 0.0, 1.0))
		if pan_offset.length_squared() <= 0.0004:
			pan_offset = Vector3.ZERO


func _update_camera_values(delta: float) -> void:
	camera_size = lerpf(camera_size, target_camera_size, clampf(delta * 7.0, 0.0, 1.0))
	yaw_degrees = lerpf(yaw_degrees, target_yaw_degrees, clampf(delta * 7.5, 0.0, 1.0))


func _update_shake(delta: float) -> void:
	if _shake_time <= 0.0:
		shake_offset = Vector3.ZERO
		return
	_shake_time = maxf(_shake_time - delta, 0.0)
	var intensity := _shake_strength * (_shake_time / _shake_duration)
	var phase := Time.get_ticks_msec() * 0.045
	shake_offset = (_camera_right() * sin(phase) + _camera_forward_planar() * cos(phase * 1.37)) * intensity


func _position_for_focus(focus: Vector3) -> Vector3:
	var forward := _camera_forward()
	return focus - forward * camera_distance


func _target_focus_position() -> Vector3:
	if _focus_override_active:
		return _focus_override_position
	return _base_focus_position() + pan_offset + composition_hint


func _current_focus_position() -> Vector3:
	if _focus_override_active:
		return _focus_override_position
	if _has_focus_anchor:
		return _focus_anchor + pan_offset + composition_hint
	return _base_focus_position() + pan_offset + composition_hint


func current_focus_position() -> Vector3:
	return _current_focus_position()


func _base_focus_position() -> Vector3:
	if _player == null:
		return global_position
	var focus := _player.global_position
	if _portal_blend_active and _portal_room_a != null and _portal_room_b != null:
		focus = _portal_focus_position()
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


func _apply_portal_camera_values() -> void:
	if _portal_room_a == null or _portal_room_b == null:
		return
	if lock_camera_scale:
		_lock_camera()
		return
	camera_size = lerpf(_portal_room_a.get_camera_size(), _portal_room_b.get_camera_size(), _portal_blend_t)
	target_camera_size = camera_size
	camera_distance = lerpf(_portal_room_a.get_camera_distance(), _portal_room_b.get_camera_distance(), _portal_blend_t)
	_lock_camera()


func _lock_camera() -> void:
	rotation_degrees = Vector3(pitch_degrees, yaw_degrees, 0.0)
	if camera != null:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.rotation = Vector3.ZERO
		camera.size = camera_size


func _limit_pan(value: Vector3) -> Vector3:
	value.y = 0.0
	var length := value.length()
	if length > pan_hard_limit:
		value = value.normalized() * pan_hard_limit
	return value


func _manual_pan_allowed() -> bool:
	return manual_input_enabled and camera_policy == CITY_OVERVIEW_EXTERIOR


func _camera_forward() -> Vector3:
	var basis := Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(yaw_degrees), 0.0))
	return -basis.z.normalized()


func _camera_right() -> Vector3:
	var yaw_rad := deg_to_rad(yaw_degrees)
	return Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)).normalized()


func _camera_forward_planar() -> Vector3:
	var yaw_rad := deg_to_rad(yaw_degrees)
	return Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()


func _smooth_damp_vec3(current: Vector3, target: Vector3, delta: float) -> Vector3:
	var smooth_time := maxf(follow_smoothing, 0.001)
	var omega := 2.0 / smooth_time
	var x := omega * delta
	var exp_term := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (_position_velocity + omega * change) * delta
	_position_velocity = (_position_velocity - omega * temp) * exp_term
	return target + (change + temp) * exp_term
