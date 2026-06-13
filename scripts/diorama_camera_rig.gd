class_name DioramaCameraRig
extends Node3D

@export var camera: Camera3D
@export var fixed_rotation_degrees := Vector3(-38.0, 45.0, 0.0)
@export var camera_distance := 14.8
@export var follow_smoothing := 0.28
@export var camera_size := 8.2

var _player: Node3D
var _room: DioramaRoom
var _position_velocity := Vector3.ZERO
var _has_camera_position := false


func _ready() -> void:
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	_lock_camera()


func follow_player(player: Node3D, immediate := false) -> void:
	_player = player
	_lock_camera()
	if _player == null:
		return

	var target_pos := _position_for_focus(_player.global_position)
	if immediate or not _has_camera_position:
		global_position = target_pos
		_position_velocity = Vector3.ZERO
		_has_camera_position = true


func set_room_context(room: DioramaRoom, immediate := false) -> void:
	_room = room
	if _room != null:
		camera_size = _room.camera_size
		camera_distance = _room.camera_distance
	_lock_camera()
	if immediate and _player != null:
		global_position = _position_for_focus(_player.global_position)
		_position_velocity = Vector3.ZERO
		_has_camera_position = true


func _process(delta: float) -> void:
	_lock_camera()
	if _player == null:
		return

	var target_pos := _position_for_focus(_player.global_position)
	global_position = _smooth_damp_vec3(global_position, target_pos, delta)


func _position_for_focus(focus: Vector3) -> Vector3:
	if _room != null:
		focus = _room.focus_position(focus)
	var forward := -global_transform.basis.z.normalized()
	return focus - forward * camera_distance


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
