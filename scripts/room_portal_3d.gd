class_name RoomPortal3D
extends Node3D

signal portal_state_changed(portal)
signal portal_engaged(portal)
signal portal_canceled(portal, return_side: int, reason: StringName, signed_distance: float, lateral_distance: float)
signal portal_settled(portal, room_id: StringName, shot_id: StringName)

const SETTLED_A := &"SETTLED_A"
const APPROACHING_FROM_A := &"APPROACHING_FROM_A"
const CROSSING_A_TO_B := &"CROSSING_A_TO_B"
const SETTLED_B := &"SETTLED_B"
const APPROACHING_FROM_B := &"APPROACHING_FROM_B"
const CROSSING_B_TO_A := &"CROSSING_B_TO_A"
const CANCEL_OUTSIDE_APERTURE := &"OUTSIDE_APERTURE"
const CANCEL_RETURNED_TO_ORIGIN := &"RETURNED_TO_ORIGIN"
const CANCEL_LOST_PLAYER := &"LOST_PLAYER"
const CANCEL_DISABLED := &"DISABLED"
const CANCEL_DEBUG_RESET := &"DEBUG_RESET"

@export var portal_id: StringName = &""
@export var room_a_id: StringName = &""
@export var room_b_id: StringName = &""
@export var shot_a_id: StringName = &""
@export var shot_b_id: StringName = &""
@export var portal_normal := Vector3.FORWARD
@export var preview_distance := 2.2
@export var settle_distance := 0.9
@export var blend_distance := 1.8
@export var portal_width := 1.8
@export var lateral_margin := 0.35
@export var handoff_distance := 0.28
@export var enabled := true

var player: Node3D
var state: StringName = SETTLED_A
var signed_distance := 0.0
var lateral_distance := 0.0
var blend_t := 0.0
var engaged := false
var origin_side := -1
var portal_direction := 0
var movement_direction := 0
var previous_state: StringName = &""
var last_settled_side := -1
var last_cancel_reason: StringName = &""
var last_cancel_return_side := -1
var previous_signed_distance := 0.0
var _has_previous_sample := false


func set_player(player_node: Node3D) -> void:
	player = player_node


func sync_to_player() -> void:
	if player == null:
		if engaged:
			_cancel_engagement(CANCEL_LOST_PLAYER)
		return
	_sample_player_position()
	previous_signed_distance = signed_distance
	_has_previous_sample = true
	engaged = false
	portal_direction = 0
	movement_direction = 0
	last_cancel_reason = CANCEL_DEBUG_RESET
	if signed_distance > settle_distance:
		last_settled_side = 1
		origin_side = 1
		state = SETTLED_B
		blend_t = 1.0
	else:
		last_settled_side = -1
		origin_side = -1
		state = SETTLED_A
		blend_t = 0.0
	previous_state = state


func _physics_process(_delta: float) -> void:
	if not enabled or player == null:
		if engaged:
			_cancel_engagement(CANCEL_DISABLED if not enabled else CANCEL_LOST_PLAYER)
		return
	_update_sample()


func current_room_id() -> StringName:
	return room_a_id if last_settled_side < 0 else room_b_id


func current_shot_id() -> StringName:
	return shot_a_id if last_settled_side < 0 else shot_b_id


func is_engaged() -> bool:
	return engaged


func room_id_for_side(side: int) -> StringName:
	return room_a_id if side < 0 else room_b_id


func shot_id_for_side(side: int) -> StringName:
	return shot_a_id if side < 0 else shot_b_id


func has_camera_control() -> bool:
	return engaged and (state == APPROACHING_FROM_A or state == APPROACHING_FROM_B or state == CROSSING_A_TO_B or state == CROSSING_B_TO_A)


func _update_sample() -> void:
	_sample_player_position()

	var was_signed_distance := previous_signed_distance
	if not _has_previous_sample:
		was_signed_distance = signed_distance
		_has_previous_sample = true
	var moving_toward_b := signed_distance > was_signed_distance + 0.01
	var moving_toward_a := signed_distance < was_signed_distance - 0.01
	movement_direction = 1 if moving_toward_b else (-1 if moving_toward_a else 0)
	previous_signed_distance = signed_distance

	blend_t = smoothstep(0.0, 1.0, clampf(inverse_lerp(-blend_distance, blend_distance, signed_distance), 0.0, 1.0))

	if lateral_distance > portal_width * 0.5 + lateral_margin:
		if engaged:
			_cancel_engagement(CANCEL_OUTSIDE_APERTURE)
		else:
			blend_t = 0.0 if last_settled_side < 0 else 1.0
		return

	if not engaged:
		if _should_engage_from_a(moving_toward_b):
			_begin_engagement(-1, 1, APPROACHING_FROM_A)
		elif _should_engage_from_b(moving_toward_a):
			_begin_engagement(1, -1, APPROACHING_FROM_B)
		else:
			blend_t = 0.0 if last_settled_side < 0 else 1.0
		return

	if origin_side < 0:
		if signed_distance > settle_distance:
			_settle(1)
		elif signed_distance < -preview_distance:
			_cancel_engagement(CANCEL_RETURNED_TO_ORIGIN)
		elif signed_distance < -settle_distance:
			_set_state(APPROACHING_FROM_A)
		else:
			_set_state(CROSSING_A_TO_B)
	else:
		if signed_distance < -settle_distance:
			_settle(-1)
		elif signed_distance > preview_distance:
			_cancel_engagement(CANCEL_RETURNED_TO_ORIGIN)
		elif signed_distance > settle_distance:
			_set_state(APPROACHING_FROM_B)
		else:
			_set_state(CROSSING_B_TO_A)


func _sample_player_position() -> void:
	var normal := portal_normal
	normal.y = 0.0
	if normal.length_squared() <= 0.001:
		normal = Vector3.FORWARD
	normal = normal.normalized()

	var offset := player.global_position - global_position
	offset.y = 0.0
	signed_distance = offset.dot(normal)
	var tangent := Vector3(-normal.z, 0.0, normal.x).normalized()
	lateral_distance = absf(offset.dot(tangent))


func _set_state(next_state: StringName) -> void:
	var changed := next_state != state
	if next_state == SETTLED_A:
		last_settled_side = -1
		blend_t = 0.0
	elif next_state == SETTLED_B:
		last_settled_side = 1
		blend_t = 1.0

	if changed:
		previous_state = state
		state = next_state
		portal_state_changed.emit(self)


func _should_engage_from_a(moving_toward_b: bool) -> bool:
	if last_settled_side >= 0:
		return false
	if not moving_toward_b:
		return false
	return signed_distance <= settle_distance and signed_distance >= -preview_distance


func _should_engage_from_b(moving_toward_a: bool) -> bool:
	if last_settled_side <= 0:
		return false
	if not moving_toward_a:
		return false
	return signed_distance >= -settle_distance and signed_distance <= preview_distance


func _begin_engagement(from_side: int, direction: int, next_state: StringName) -> void:
	engaged = true
	origin_side = from_side
	portal_direction = direction
	_set_state(next_state)
	portal_engaged.emit(self)


func _cancel_engagement(reason: StringName) -> void:
	var return_side := origin_side
	engaged = false
	last_cancel_return_side = return_side
	last_cancel_reason = reason
	origin_side = return_side
	portal_direction = 0
	last_settled_side = return_side
	_set_state(SETTLED_A if return_side < 0 else SETTLED_B)
	portal_canceled.emit(self, return_side, reason, signed_distance, lateral_distance)


func _settle(side: int) -> void:
	var was_engaged := engaged
	engaged = false
	origin_side = side
	portal_direction = 0
	_set_state(SETTLED_A if side < 0 else SETTLED_B)
	if not was_engaged:
		push_error("Portal settled without engagement: %s" % portal_id)
		return
	if side < 0:
		portal_settled.emit(self, room_a_id, shot_a_id)
	else:
		portal_settled.emit(self, room_b_id, shot_b_id)
