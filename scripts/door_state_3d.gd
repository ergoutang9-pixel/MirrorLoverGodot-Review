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
@export_range(0.0, 1.0, 0.01) var passable_open_ratio := 0.68
@export_range(0.0, 1.0, 0.01) var closing_block_ratio := 0.22
@export var pivot_path: NodePath
@export var leaf_path: NodePath
@export var collision_shape_path: NodePath

var _pivot: Node3D
var _leaf: Node3D
var _collision_shape: CollisionShape3D
var _collision_body: Node3D
var _tween: Tween


func _ready() -> void:
	_pivot = get_node_or_null(pivot_path) as Node3D
	_leaf = get_node_or_null(leaf_path) as Node3D
	_collision_shape = get_node_or_null(collision_shape_path) as CollisionShape3D
	if _collision_shape != null:
		_collision_body = _collision_shape.get_parent() as Node3D
	_apply_state(true)


func _process(_delta: float) -> void:
	_update_collision_state()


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

	var rotating_node := _rotating_node()
	if rotating_node == null:
		door_state = final_state
		_apply_state(true)
		state_changed.emit(door_state)
		return

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(rotating_node, "rotation_degrees:y", target_yaw, animation_duration).from_current()
	_tween.finished.connect(func() -> void:
		door_state = final_state
		_apply_state(true)
		state_changed.emit(door_state)
	)


func _apply_state(immediate: bool) -> void:
	var yaw := closed_yaw_degrees
	if door_state == OPEN or door_state == OPENING:
		yaw = open_yaw_degrees
	if immediate:
		_set_yaw(yaw)
	_update_collision_state()


func _set_yaw(yaw: float) -> void:
	var rotating_node := _rotating_node()
	if rotating_node != null:
		rotating_node.rotation_degrees.y = yaw


func _current_open_ratio() -> float:
	var current_yaw := closed_yaw_degrees
	var rotating_node := _rotating_node()
	if rotating_node != null:
		current_yaw = rotating_node.rotation_degrees.y
	var span := open_yaw_degrees - closed_yaw_degrees
	if absf(span) <= 0.001:
		return 0.0
	return clampf((current_yaw - closed_yaw_degrees) / span, 0.0, 1.0)


func _rotating_node() -> Node3D:
	if _pivot != null:
		return _pivot
	return _leaf


func _update_collision_state() -> void:
	if _collision_shape != null:
		var ratio := _current_open_ratio()
		match door_state:
			OPEN:
				_collision_shape.disabled = true
			OPENING:
				_collision_shape.disabled = ratio >= passable_open_ratio
			CLOSING:
				_collision_shape.disabled = ratio > closing_block_ratio
			_:
				_collision_shape.disabled = false
