class_name DioramaRoom
extends Node3D

@export var room_id: StringName = &""
@export var active_on_start := false
@export var room_size := Vector2.ONE
@export var room_light_layer_index := 0
@export_range(0.0, 0.60, 0.01) var inactive_light_ratio := 0.38
@export var camera_size := 8.2
@export var camera_offset := Vector3.ZERO
@export var camera_distance := 14.8
@export_range(0.0, 1.0, 0.01) var camera_room_center_weight := 0.35

@onready var trigger: Area3D = $TriggerArea
@onready var center: Marker3D = $Center
@onready var visuals: Node3D = $Visuals
@onready var collisions: Node3D = $Collisions
@onready var props: Node3D = $Props
@onready var interact_markers: Node3D = $InteractMarkers
@onready var spawn_points: Node3D = $SpawnPoints
@onready var exits: Node3D = $Exits
@onready var lights: Node3D = $Lights

var _light_energy: Dictionary = {}
var _light_tween: Tween


func _ready() -> void:
	add_to_group(&"diorama_rooms")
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

	if visuals != null:
		visuals.visible = true
	if lights != null:
		lights.visible = true
		if light_fade_time > 0.0:
			_fade_lights(active, light_fade_time)
		else:
			_apply_light_energy(lights, active)


func apply_room_light_layer(layer_index: int) -> void:
	room_light_layer_index = layer_index
	var mask := 1 << layer_index
	_apply_visual_layer(self, mask)
	_apply_light_mask(self, mask)


func focus_position(player_position: Vector3) -> Vector3:
	var room_focus := center.global_position if center != null else global_position
	return player_position.lerp(room_focus, camera_room_center_weight) + camera_offset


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


func _fade_lights(active: bool, duration: float) -> void:
	_light_tween = create_tween()
	_light_tween.set_parallel(true)
	_light_tween.set_trans(Tween.TRANS_SINE)
	_light_tween.set_ease(Tween.EASE_IN_OUT)
	for light in _all_lights(lights):
		var base_energy: float = _light_energy.get(light, light.light_energy)
		var target := base_energy if active else base_energy * inactive_light_ratio
		_light_tween.tween_property(light, "light_energy", target, duration).from_current()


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
