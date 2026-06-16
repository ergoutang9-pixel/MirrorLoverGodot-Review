class_name DioramaRoom
extends Node3D

@export var room_id: StringName = &""
@export var spatial_unit_id: StringName = &""
@export var active_on_start := false
@export var room_size := Vector2.ONE
@export var room_light_layer_index := 0
@export_range(0.0, 0.60, 0.01) var inactive_light_ratio := 0.38
@export var camera_size := 8.2
@export var camera_offset := Vector3.ZERO
@export var camera_distance := 14.8
@export var camera_transition_duration := 0.65
@export var camera_target_offset := Vector3.ZERO
@export_range(0.0, 1.0, 0.01) var camera_room_center_weight := 0.35
@export var camera_anchor_path: NodePath = ^"CameraAnchor"
@export var current_visibility_group: NodePath = ^"VisibilityGroups/Current"
@export var previous_neighbor_id: StringName = &""
@export var next_neighbor_id: StringName = &""
@export var default_shot_id: StringName = &"default"
@export var main_walls: Array[NodePath] = []
@export var cutaway_walls: Array[NodePath] = []
@export var transition_walls: Array[NodePath] = []
@export var occlusion_fade_paths: Array[NodePath] = []
@export var occlusion_fade_radius := 2.15
@export_range(0.05, 1.0, 0.01) var occlusion_fade_alpha := 0.34
@export var shot_profiles: Array[Resource] = []

@onready var trigger: Area3D = get_node_or_null("TriggerArea") as Area3D
@onready var center: Marker3D = get_node_or_null("Center") as Marker3D
@onready var visuals: Node3D = get_node_or_null("Visuals") as Node3D
@onready var collisions: Node3D = get_node_or_null("Collisions") as Node3D
@onready var props: Node3D = get_node_or_null("Visuals/Props") as Node3D
@onready var interact_markers: Node3D = _node3d("InteractionMarkers", "InteractMarkers")
@onready var spawn_points: Node3D = get_node_or_null("SpawnPoints") as Node3D
@onready var exits: Node3D = get_node_or_null("Exits") as Node3D
@onready var lights: Node3D = get_node_or_null("Lights") as Node3D
@onready var visibility_groups: Node3D = get_node_or_null("VisibilityGroups") as Node3D

var camera_anchor: Marker3D
var active_shot_id: StringName = &"default"
var _light_energy: Dictionary = {}
var _light_tween: Tween


func _ready() -> void:
	add_to_group(&"diorama_rooms")
	camera_anchor = get_node_or_null(camera_anchor_path) as Marker3D
	active_shot_id = default_shot_id
	_cache_light_energy(lights)
	if visuals != null:
		visuals.visible = true
	if lights != null:
		lights.visible = true
	set_active(active_on_start, 0.0)


func set_active(active: bool, light_fade_time := 0.0) -> void:
	if _light_tween != null:
		_light_tween.kill()
		_light_tween = null

	if lights != null:
		lights.visible = true
		if light_fade_time > 0.0:
			_fade_lights(active, light_fade_time)
		else:
			_apply_light_energy(lights, active)


func set_light_ratio(ratio: float, light_fade_time := 0.0) -> void:
	if lights == null:
		return

	if _light_tween != null:
		_light_tween.kill()
		_light_tween = null

	if _light_energy.is_empty():
		_cache_light_energy(lights)

	lights.visible = true
	if light_fade_time > 0.0:
		_fade_lights_to_ratio(ratio, light_fade_time)
	else:
		_apply_light_ratio(lights, ratio)


func apply_room_light_layer(layer_index: int) -> void:
	room_light_layer_index = layer_index
	var mask := 1 << layer_index
	_apply_visual_layer(self, mask)
	_apply_light_mask(self, mask)


func set_active_shot(shot_id: StringName) -> void:
	var requested_id := default_shot_id if shot_id == &"" else shot_id
	if _shot_profile(requested_id) == null:
		requested_id = default_shot_id
	active_shot_id = requested_id


func active_shot() -> Resource:
	return _shot_profile(active_shot_id)


func get_camera_size() -> float:
	var shot := active_shot()
	return float(shot.get("orthographic_size")) if shot != null else camera_size


func get_camera_distance() -> float:
	var shot := active_shot()
	return float(shot.get("camera_distance")) if shot != null else camera_distance


func get_camera_transition_duration() -> float:
	var shot := active_shot()
	return float(shot.get("transition_duration")) if shot != null else camera_transition_duration


func get_camera_target_offset() -> Vector3:
	var shot := active_shot()
	return shot.get("base_target_offset") if shot != null else camera_target_offset


func get_camera_room_center_weight() -> float:
	var shot := active_shot()
	return float(shot.get("room_center_weight")) if shot != null else camera_room_center_weight


func get_camera_dead_zone() -> Vector2:
	var shot := active_shot()
	return Vector2(float(shot.get("dead_zone_width")), float(shot.get("dead_zone_height"))) if shot != null else Vector2(0.55, 0.45)


func get_camera_lookahead_distance() -> float:
	var shot := active_shot()
	return float(shot.get("forward_look_ahead")) if shot != null else 0.55


func focus_position(player_position: Vector3, player_velocity := Vector3.ZERO) -> Vector3:
	var center_weight := get_camera_room_center_weight()
	var planar_velocity := Vector3(player_velocity.x, 0.0, player_velocity.z)
	var lookahead := Vector3.ZERO
	if planar_velocity.length_squared() > 0.0025:
		lookahead = planar_velocity.normalized() * get_camera_lookahead_distance() * (1.0 - center_weight)
	var player_focus := player_position + camera_offset + get_camera_target_offset() + lookahead
	if center_weight <= 0.001:
		return player_focus

	var anchor_position := global_position
	if center != null:
		anchor_position = center.global_position
	if camera_anchor != null:
		anchor_position = camera_anchor.global_position
	var room_focus := anchor_position + camera_offset + get_camera_target_offset()
	return player_focus.lerp(room_focus, center_weight)


func _shot_profile(shot_id: StringName) -> Resource:
	for profile in shot_profiles:
		if profile != null and profile.get("shot_id") == shot_id:
			return profile
	return null


func _node3d(primary_name: String, fallback_name := "") -> Node3D:
	var node := get_node_or_null(primary_name) as Node3D
	if node == null and fallback_name != "":
		node = get_node_or_null(fallback_name) as Node3D
	return node


func _cache_light_energy(root: Node) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child is Light3D:
			var light := child as Light3D
			_light_energy[light] = light.light_energy
		_cache_light_energy(child)


func _apply_light_energy(root: Node, active: bool) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child is Light3D:
			var light := child as Light3D
			var base_energy: float = _light_energy.get(light, light.light_energy)
			light.light_energy = base_energy if active else base_energy * inactive_light_ratio
		_apply_light_energy(child, active)


func _apply_light_ratio(root: Node, ratio: float) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child is Light3D:
			var light := child as Light3D
			var base_energy: float = _light_energy.get(light, light.light_energy)
			light.light_energy = base_energy * ratio
		_apply_light_ratio(child, ratio)


func _fade_lights(active: bool, duration: float) -> void:
	_light_tween = create_tween()
	_light_tween.set_parallel(true)
	_light_tween.set_trans(Tween.TRANS_SINE)
	_light_tween.set_ease(Tween.EASE_IN_OUT)
	for light in _all_lights(lights):
		var base_energy: float = _light_energy.get(light, light.light_energy)
		var target := base_energy if active else base_energy * inactive_light_ratio
		_light_tween.tween_property(light, "light_energy", target, duration).from_current()


func _fade_lights_to_ratio(ratio: float, duration: float) -> void:
	_light_tween = create_tween()
	_light_tween.set_parallel(true)
	_light_tween.set_trans(Tween.TRANS_SINE)
	_light_tween.set_ease(Tween.EASE_IN_OUT)
	for light in _all_lights(lights):
		var base_energy: float = _light_energy.get(light, light.light_energy)
		_light_tween.tween_property(light, "light_energy", base_energy * ratio, duration).from_current()


func _all_lights(root: Node) -> Array[Light3D]:
	var result: Array[Light3D] = []
	if root == null:
		return result
	for child in root.get_children():
		if child is Light3D:
			result.append(child as Light3D)
		result.append_array(_all_lights(child))
	return result


func _apply_visual_layer(root: Node, mask: int) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child is VisualInstance3D:
			var visual := child as VisualInstance3D
			visual.layers = mask
		_apply_visual_layer(child, mask)


func _apply_light_mask(root: Node, mask: int) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child is Light3D:
			var light := child as Light3D
			light.light_cull_mask = mask
		_apply_light_mask(child, mask)
