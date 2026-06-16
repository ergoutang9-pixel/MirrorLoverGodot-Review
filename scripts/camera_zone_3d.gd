class_name CameraZone3D
extends Node3D

@export var zone_id: StringName = &""
@export var preferred_focus := Vector3.ZERO
@export var preferred_zoom := 9.6
@export var min_zoom := 6.2
@export var max_zoom := 13.2
@export var yaw_min := -18.0
@export var yaw_max := 98.0
@export var pan_soft_limit := 3.4
@export var pan_hard_limit := 5.4
@export var camera_policy: StringName = &"CHARACTER_FOLLOW_INTERIOR"
@export var composition_hint := Vector3.ZERO
@export var dialogue_anchor: NodePath
@export var transition_policy := "continuous"
