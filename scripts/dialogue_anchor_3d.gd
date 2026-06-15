class_name DialogueAnchor3D
extends Marker3D

@export var anchor_id: StringName = &""
@export var yaw := 42.0
@export var zoom := 8.8
@export var camera_distance := 18.0
@export var actor_a: NodePath
@export var actor_b: NodePath
@export var optional_context_target: NodePath
@export var ui_safe_area := Rect2(0.0, 0.72, 1.0, 0.28)
