class_name DoorState3D
extends Node3D

signal state_changed(state: StringName)

const CLOSED := &"Closed"
const OPENING := &"Opening"
const OPEN := &"Open"
const CLOSING := &"Closing"
const LOCKED := &"Locked"

@export var door_state: StringName = CLOSED
@export var closed_yaw_degrees := 0.0
@export var open_yaw_degrees := -92.0
@export var animation_duration := 0.42
@export var leaf_path: NodePath
@export var collision_shape_path: NodePath

var _leaf: Node3D
var _collision_shape: CollisionShape3D
var _tween: Tween


func _ready() -> void:
	_leaf = get_node_or_null(leaf_path) as Node3D
	_collision_shape = get_node_or_null(collision_shape_path) as CollisionShape3D
	_apply_state(true)


func set_state(next_state: StringName, immediate := true) -> void:
	match next_state:
		CLOSED:
			close(immediate)
		OPEN:
			open(immediate)
		LOCKED:
			lock()
		OPENING, CLOSING:
			door_state = next_state
			_apply_state(immediate)
			state_changed.emit(door_state)


func open(immediate := false) -> bool:
	if door_state == LOCKED:
		return false
	if door_state == OPEN or door_state == OPENING:
		return true
	if immediate:
		door_state = OPEN
		_apply_state(true)
		state_changed.emit(door_state)
	else:
		_animate_to(OPEN, open_yaw_degrees)
	return true


func close(immediate := false) -> bool:
	if door_state == LOCKED:
		return false
	if door_state == CLOSED or door_state == CLOSING:
		return true
	if immediate:
		door_state = CLOSED
		_apply_state(true)
		state_changed.emit(door_state)
	else:
		_animate_to(CLOSED, closed_yaw_degrees)
	return true


func lock() -> void:
	door_state = LOCKED
	_apply_state(true)
	state_changed.emit(door_state)


func unlock(open_after := false) -> void:
	door_state = OPEN if open_after else CLOSED
	_apply_state(true)
	state_changed.emit(door_state)


func is_open() -> bool:
	return door_state == OPEN or door_state == OPENING


func is_closed() -> bool:
	return door_state == CLOSED or door_state == LOCKED


func _animate_to(final_state: StringName, target_yaw: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null

	door_state = OPENING if final_state == OPEN else CLOSING
	_apply_state(false)
	state_changed.emit(door_state)

	if _leaf == null:
		door_state = final_state
		_apply_state(true)
		state_changed.emit(door_state)
		return

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_leaf, "rotation_degrees:y", target_yaw, animation_duration).from_current()
	_tween.finished.connect(func() -> void:
		door_state = final_state
		_apply_state(true)
		state_changed.emit(door_state)
	)


func _apply_state(immediate: bool) -> void:
	var yaw := closed_yaw_degrees
	if door_state == OPEN or door_state == OPENING:
		yaw = open_yaw_degrees
	if _leaf != null and immediate:
		_leaf.rotation_degrees.y = yaw
	if _collision_shape != null:
		_collision_shape.disabled = door_state == OPEN or door_state == OPENING
