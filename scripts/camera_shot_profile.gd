class_name CameraShotProfile
extends Resource

@export var shot_id: StringName = &""
@export var orthographic_size := 8.2
@export var camera_distance := 14.8
@export var camera_rotation := Vector3(-38.0, 45.0, 0.0)
@export var base_target_offset := Vector3.ZERO
@export var forward_look_ahead := 0.8
@export var max_follow_offset := 1.2
@export var dead_zone_width := 0.55
@export var dead_zone_height := 0.45
@export var transition_duration := 0.65
@export_range(0.0, 1.0, 0.01) var room_center_weight := 0.35
@export var current_room_ids: Array[StringName] = []
@export var adjacent_room_ids: Array[StringName] = []
@export var hidden_room_ids: Array[StringName] = []


func dead_zone() -> Vector2:
	return Vector2(dead_zone_width, dead_zone_height)
