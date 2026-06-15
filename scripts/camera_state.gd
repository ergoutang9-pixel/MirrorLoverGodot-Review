class_name CameraState
extends Resource

@export var camera_position := Vector3.ZERO
@export var focus_position := Vector3.ZERO
@export var yaw := 42.0
@export var pitch := -46.0
@export var zoom := 9.6
@export var camera_distance := 18.0
@export var pan_offset := Vector3.ZERO
@export var active_zone := StringName()


func duplicate_state():
	var state = get_script().new()
	state.camera_position = camera_position
	state.focus_position = focus_position
	state.yaw = yaw
	state.pitch = pitch
	state.zoom = zoom
	state.camera_distance = camera_distance
	state.pan_offset = pan_offset
	state.active_zone = active_zone
	return state
