class_name RoomPortal3D
extends Node3D

signal portal_state_changed(portal)
signal portal_settled(portal, room_id: StringName, shot_id: StringName)

const SETTLED_A := &"SETTLED_A"
const APPROACHING_FROM_A := &"APPROACHING_FROM_A"
const CROSSING_A_TO_B := &"CROSSING_A_TO_B"
const SETTLED_B := &"SETTLED_B"
const APPROACHING_FROM_B := &"APPROACHING_FROM_B"
const CROSSING_B_TO_A := &"CROSSING_B_TO_A"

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
@export var enabled := true

var player: Node3D
var state: StringName = SETTLED_A
var signed_distance := 0.0
var lateral_distance := 0.0
var blend_t := 0.0
var previous_state: StringName = &""
var last_settled_side := -1
var previous_signed_distance := 0.0
var _has_previous_sample := false


func set_player(player_node: Node3D) -> void:
	player = player_node


func sync_to_player() -> void:
	if player == null:
		return
	_sample_player_position()
	previous_signed_distance = signed_distance
	_has_previous_sample = true
	if signed_distance > settle_distance:
		last_settled_side = 1
		state = SETTLED_B
		blend_t = 1.0
	else:
		last_settled_side = -1
		state = SETTLED_A
		blend_t = 0.0
	previous_state = state


func _physics_process(_delta: float) -> void:
	if not enabled or player == null:
		return
	_update_sample()


func current_room_id() -> StringName:
	return room_a_id if last_settled_side < 0 else room_b_id


func current_shot_id() -> StringName:
	return shot_a_id if last_settled_side < 0 else shot_b_id


func room_id_for_side(side: int) -> StringName:
	return room_a_id if side < 0 else room_b_id


func shot_id_for_side(side: int) -> StringName:
	return shot_a_id if side < 0 else shot_b_id


func has_camera_control() -> bool:
	return state == APPROACHING_FROM_A or state == APPROACHING_FROM_B or state == CROSSING_A_TO_B or state == CROSSING_B_TO_A


func _update_sample() -> void:
	_sample_player_position()

	var was_signed_distance := previous_signed_distance
	if not _has_previous_sample:
		was_signed_distance = signed_distance
		_has_previous_sample = true
	var moving_toward_b := signed_distance > was_signed_distance + 0.01
	var moving_toward_a := signed_distance < was_signed_distance - 0.01
	previous_signed_distance = signed_distance

	blend_t = smoothstep(0.0, 1.0, clampf(inverse_lerp(-blend_distance, blend_distance, signed_distance), 0.0, 1.0))

	if lateral_distance > portal_width * 0.5 + lateral_margin:
		if signed_distance > settle_distance:
			_set_state(SETTLED_B)
		elif signed_distance < -settle_distance:
			_set_state(SETTLED_A)
		else:
			_set_state(SETTLED_A if last_settled_side < 0 else SETTLED_B)
		return

	var next_state := state
	if signed_distance < -settle_distance:
		if state == CROSSING_B_TO_A:
			next_state = SETTLED_A
		elif last_settled_side < 0 and absf(signed_distance) <= preview_distance and (moving_toward_b or state == APPROACHING_FROM_A):
			next_state = APPROACHING_FROM_A
		else:
			next_state = SETTLED_A
	elif signed_distance > settle_distance:
		if state == CROSSING_A_TO_B:
			next_state = SETTLED_B
		elif last_settled_side > 0 and absf(signed_distance) <= preview_distance and (moving_toward_a or state == APPROACHING_FROM_B):
			next_state = APPROACHING_FROM_B
		else:
			next_state = SETTLED_B
	else:
		next_state = CROSSING_A_TO_B if last_settled_side < 0 else CROSSING_B_TO_A

	_set_state(next_state)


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

	if changed and state == SETTLED_A:
		portal_settled.emit(self, room_a_id, shot_a_id)
	elif changed and state == SETTLED_B:
		portal_settled.emit(self, room_b_id, shot_b_id)
