class_name DioramaRoomManager
extends Node

signal room_changed(room: DioramaRoom)
signal portal_state_changed(portal)
signal portal_engaged(portal)
signal portal_canceled(portal, return_side: int, reason: StringName, signed_distance: float, lateral_distance: float)
signal portal_settled(portal, from_room: DioramaRoom, to_room: DioramaRoom)

@export var player: Node3D
@export var camera_rig: DioramaCameraRig
@export var rooms_root: Node
@export var portals_root: Node
@export var world_environment: WorldEnvironment
@export var player_light_layer_index := 19
@export var use_internal_camera_updates := false

var current_room: DioramaRoom
var current_portal_id: StringName = &""
var last_settled_portal_id: StringName = &""
var current_portal_state: StringName = &""
var current_signed_distance := 0.0
var current_lateral_distance := 0.0
var current_blend_t := 0.0
var current_cancel_reason: StringName = &""
var active_portal
var _rooms: Array[DioramaRoom] = []
var _rooms_by_id: Dictionary = {}
var _portals: Array = []
var _switch_cooldown := 0.0


func _ready() -> void:
	_setup_void()
	_collect_zones()
	_collect_portals()
	_apply_room_light_layers()
	_apply_player_light_layers()
	_connect_zones()
	_connect_portals()
	_activate_start_zone()
	if use_internal_camera_updates and camera_rig != null and player != null:
		camera_rig.follow_player(player, true)


func _process(delta: float) -> void:
	_switch_cooldown = maxf(_switch_cooldown - delta, 0.0)
	if _active_portal_is_engaged():
		_refresh_active_portal_sample()
		return
	var zone := _zone_containing_player()
	if zone != null and zone != current_room and _switch_cooldown <= 0.0:
		_activate_zone(zone, false)


func _setup_void() -> void:
	if world_environment == null:
		return

	var env := world_environment.environment
	if env == null:
		env = Environment.new()
		world_environment.environment = env

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.030, 0.028)
	env.ambient_light_energy = 0.24


func _collect_zones() -> void:
	_rooms.clear()
	_rooms_by_id.clear()
	if rooms_root == null:
		return

	for node in rooms_root.get_children():
		var room := node as DioramaRoom
		if room != null:
			_rooms.append(room)
			_rooms_by_id[String(room.room_id)] = room


func _collect_portals() -> void:
	_portals.clear()
	if portals_root == null:
		return
	for node in portals_root.get_children():
		if node.has_method("set_player") and node.has_signal("portal_state_changed"):
			var portal := node
			portal.set_player(player)
			_portals.append(portal)


func _connect_zones() -> void:
	for room in _rooms:
		if room.trigger == null:
			continue
		room.trigger.monitoring = true
		room.trigger.monitorable = true
		if not room.trigger.body_entered.is_connected(_on_zone_entered):
			room.trigger.body_entered.connect(_on_zone_entered.bind(room))
		if not room.trigger.body_exited.is_connected(_on_zone_exited):
			room.trigger.body_exited.connect(_on_zone_exited.bind(room))


func _connect_portals() -> void:
	for portal in _portals:
		if portal.has_signal("portal_engaged") and not portal.portal_engaged.is_connected(_on_portal_engaged):
			portal.portal_engaged.connect(_on_portal_engaged)
		if not portal.portal_state_changed.is_connected(_on_portal_state_changed):
			portal.portal_state_changed.connect(_on_portal_state_changed)
		if portal.has_signal("portal_canceled") and not portal.portal_canceled.is_connected(_on_portal_canceled):
			portal.portal_canceled.connect(_on_portal_canceled)
		if not portal.portal_settled.is_connected(_on_portal_settled):
			portal.portal_settled.connect(_on_portal_settled)


func _activate_start_zone() -> void:
	for room in _rooms:
		if room.active_on_start:
			_activate_zone(room, true)
			return

	if not _rooms.is_empty():
		_activate_zone(_rooms[0], true)


func activate_room_by_id(room_id: StringName, immediate := false) -> void:
	var room := _room_by_id(room_id)
	if room != null:
		_activate_zone(room, immediate)


func _room_by_id(room_id: StringName) -> DioramaRoom:
	var key := String(room_id)
	if not _rooms_by_id.has(key):
		return null
	return _rooms_by_id[key] as DioramaRoom


func _on_zone_entered(body: Node3D, room: DioramaRoom) -> void:
	if body != player:
		return
	if _active_portal_is_engaged():
		return
	var zone := _zone_containing_player()
	_activate_zone(zone if zone != null else room, false)


func _on_zone_exited(body: Node3D, _room: DioramaRoom) -> void:
	if body != player:
		return
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	await tree.physics_frame
	if _active_portal_is_engaged():
		return
	var zone := _zone_containing_player()
	if zone != null:
		_activate_zone(zone, false)


func _on_portal_engaged(portal) -> void:
	if not _portal_relevant_to_current_room(portal):
		return
	active_portal = portal
	current_portal_id = portal.portal_id
	current_portal_state = portal.state
	current_signed_distance = portal.signed_distance
	current_lateral_distance = portal.lateral_distance
	current_blend_t = portal.blend_t
	current_cancel_reason = &""
	portal_engaged.emit(portal)


func _on_portal_state_changed(portal) -> void:
	if not _portal_relevant_to_current_room(portal):
		return
	if portal.has_method("is_engaged") and not portal.is_engaged():
		return
	active_portal = portal
	current_portal_id = portal.portal_id
	current_portal_state = portal.state
	current_signed_distance = portal.signed_distance
	current_lateral_distance = portal.lateral_distance
	current_blend_t = portal.blend_t
	portal_state_changed.emit(portal)


func _on_portal_canceled(portal, return_side: int, reason: StringName, signed_distance: float, lateral_distance: float) -> void:
	if not _portal_relevant_to_current_room(portal):
		return
	current_portal_id = &""
	current_portal_state = portal.state
	current_signed_distance = signed_distance
	current_lateral_distance = lateral_distance
	current_blend_t = portal.blend_t
	current_cancel_reason = reason
	active_portal = null
	_switch_cooldown = maxf(_switch_cooldown, 0.35)
	portal_canceled.emit(portal, return_side, reason, signed_distance, lateral_distance)


func _on_portal_settled(portal, room_id: StringName, shot_id: StringName) -> void:
	if not _portal_relevant_to_current_room(portal):
		return
	var target_room := _room_by_id(room_id)
	if target_room == null:
		return
	var from_room := current_room
	current_portal_id = portal.portal_id
	last_settled_portal_id = portal.portal_id
	current_portal_state = portal.state
	current_signed_distance = portal.signed_distance
	current_lateral_distance = portal.lateral_distance
	current_blend_t = portal.blend_t
	current_cancel_reason = &""
	target_room.set_active_shot(shot_id)
	_activate_zone(target_room, false)
	_switch_cooldown = maxf(_switch_cooldown, 0.45)
	portal_settled.emit(portal, from_room, target_room)
	active_portal = null


func _active_portal_has_control() -> bool:
	if active_portal == null or not is_instance_valid(active_portal):
		return false
	return active_portal.has_camera_control()


func _active_portal_is_engaged() -> bool:
	if active_portal == null or not is_instance_valid(active_portal):
		return false
	if active_portal.has_method("is_engaged"):
		return active_portal.is_engaged()
	return _active_portal_has_control()


func _refresh_active_portal_sample() -> void:
	if active_portal == null or not is_instance_valid(active_portal):
		return
	current_portal_id = active_portal.portal_id
	current_portal_state = active_portal.state
	current_signed_distance = active_portal.signed_distance
	current_lateral_distance = active_portal.lateral_distance
	current_blend_t = active_portal.blend_t


func _portal_relevant_to_current_room(portal) -> bool:
	if current_room == null:
		return true
	return current_room.room_id == portal.room_a_id or current_room.room_id == portal.room_b_id


func _zone_containing_player() -> DioramaRoom:
	if player == null:
		return null

	var best_room: DioramaRoom = null
	var best_distance := INF
	for room in _rooms:
		if room.trigger == null:
			continue
		if not room.trigger.get_overlapping_bodies().has(player):
			continue
		var distance := player.global_position.distance_squared_to(room.center.global_position)
		if distance < best_distance:
			best_distance = distance
			best_room = room
	return best_room


func _activate_zone(room: DioramaRoom, immediate: bool) -> void:
	if room == null:
		return
	var changed := current_room != room
	current_room = room
	_switch_cooldown = 0.12

	if use_internal_camera_updates and camera_rig != null and player != null:
		camera_rig.set_room_context(room, immediate)
		camera_rig.follow_player(player, immediate)

	if changed or immediate:
		room_changed.emit(room)


func _apply_room_light_layers() -> void:
	for index in range(_rooms.size()):
		_rooms[index].apply_room_light_layer(index)


func _apply_player_light_layers() -> void:
	if player == null:
		return

	var mask := 0
	for index in range(_rooms.size()):
		mask |= 1 << index
	var player_light_mask := 1 << player_light_layer_index
	mask |= player_light_mask
	_apply_visual_layer(player, mask)
	_apply_player_light_mask(player, player_light_mask)


func _apply_visual_layer(root: Node, mask: int) -> void:
	for child in root.get_children():
		if child is VisualInstance3D:
			var visual := child as VisualInstance3D
			visual.layers = mask
		_apply_visual_layer(child, mask)


func _apply_player_light_mask(root: Node, mask: int) -> void:
	for child in root.get_children():
		if child is Light3D:
			var light := child as Light3D
			if light.get_meta(&"is_player_fill_light", false):
				light.light_cull_mask = mask
		_apply_player_light_mask(child, mask)
