class_name ShotDirector
extends Node

signal presentation_changed(room_id: StringName, shot_id: StringName, visibility_state: String)

@export var rooms_root: Node
@export var room_manager: DioramaRoomManager
@export var camera_rig: DioramaCameraRig
@export var player: Node3D

var active_room: DioramaRoom
var active_shot_id: StringName = &""
var active_portal
var overview_enabled := false
var current_visibility_state := "Hidden"
var camera_owner := "Shot"
var movement_direction := "Idle"
var lookahead_offset := Vector3.ZERO
var dead_zone_state := "Idle"
var occluder_count := 0
var occluder_names: Array[String] = []

var _rooms: Array[DioramaRoom] = []
var _rooms_by_id: Dictionary = {}
var _fade_original_materials: Dictionary = {}
var _fade_current_alpha: Dictionary = {}


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	if active_portal != null and is_instance_valid(active_portal) and active_portal.has_camera_control():
		apply_portal_profile(active_portal)
	_update_camera_owner()
	_update_movement_debug()
	_update_occlusion_fade(delta)


func refresh() -> void:
	_collect_rooms()
	if room_manager != null and not room_manager.room_changed.is_connected(_on_room_changed):
		room_manager.room_changed.connect(_on_room_changed)
	if room_manager != null and not room_manager.portal_state_changed.is_connected(_on_portal_state_changed):
		room_manager.portal_state_changed.connect(_on_portal_state_changed)
	if room_manager != null and not room_manager.portal_settled.is_connected(_on_portal_settled):
		room_manager.portal_settled.connect(_on_portal_settled)
	if camera_rig != null and player != null:
		camera_rig.follow_player(player, true)
	if room_manager != null and room_manager.current_room != null:
		set_active_room(room_manager.current_room.room_id, true)
	elif not _rooms.is_empty():
		set_active_room(_rooms[0].room_id, true)


func set_active_room(room_id: StringName, immediate := false) -> void:
	var room := _room_by_id(room_id)
	if room == null:
		return

	active_portal = null
	active_room = room
	room.set_active_shot(room.default_shot_id)
	active_shot_id = room.active_shot_id
	current_visibility_state = "Current"
	camera_owner = "Shot"
	if overview_enabled:
		apply_overview_profile()
	else:
		apply_camera_profile(room, immediate)
		apply_visibility_profile(room)
		apply_cutaway_profile([room])
		apply_light_profile(room)
	presentation_changed.emit(room.room_id, active_shot_id, current_visibility_state)


func apply_camera_profile(room: DioramaRoom, immediate := false) -> void:
	if camera_rig == null or player == null:
		return
	camera_rig.clear_portal_blend(room, immediate)
	camera_rig.follow_player(player, immediate)


func apply_portal_profile(portal) -> void:
	if portal == null:
		return
	var room_a := _room_by_id(portal.room_a_id)
	var room_b := _room_by_id(portal.room_b_id)
	if room_a == null or room_b == null:
		return

	active_portal = portal
	room_a.set_active_shot(portal.shot_a_id)
	room_b.set_active_shot(portal.shot_b_id)
	active_shot_id = portal.shot_a_id if portal.blend_t < 0.5 else portal.shot_b_id
	if portal.shot_a_id == portal.shot_b_id:
		active_shot_id = portal.shot_a_id

	if camera_rig != null:
		camera_rig.set_portal_blend(room_a, room_b, portal.blend_t)
	camera_owner = "Portal"
	_apply_portal_visibility(portal, room_a, room_b)
	apply_cutaway_profile([room_a, room_b])
	_apply_portal_light_profile(portal, room_a, room_b)
	presentation_changed.emit(current_room_id(), active_shot_id, current_visibility_state)


func apply_visibility_profile(room: DioramaRoom) -> void:
	for candidate in _rooms:
		if candidate == room:
			_set_room_visibility(candidate, "Current", "")
		elif candidate.room_id == room.previous_neighbor_id:
			_set_room_visibility(candidate, "Adjacent", "NextAdjacent")
		elif candidate.room_id == room.next_neighbor_id:
			_set_room_visibility(candidate, "Adjacent", "PreviousAdjacent")
		else:
			_set_room_visibility(candidate, "Hidden", "")


func apply_cutaway_profile(current_rooms: Array[DioramaRoom]) -> void:
	for candidate in _rooms:
		_set_path_list_visible(candidate, candidate.main_walls, true)
		_set_path_list_visible(candidate, candidate.transition_walls, true)
		_set_path_list_visible(candidate, candidate.cutaway_walls, true)

	for room in current_rooms:
		if room == null:
			continue
		_set_path_list_visible(room, room.cutaway_walls, false)
		_set_path_list_visible(room, room.main_walls, true)
		_set_path_list_visible(room, room.transition_walls, true)


func apply_light_profile(room: DioramaRoom) -> void:
	for candidate in _rooms:
		if candidate == room:
			candidate.set_light_ratio(1.0, room.get_camera_transition_duration())
		elif candidate.room_id == room.previous_neighbor_id or candidate.room_id == room.next_neighbor_id:
			candidate.set_light_ratio(0.30, room.get_camera_transition_duration())
		else:
			candidate.set_light_ratio(0.02, room.get_camera_transition_duration())


func set_overview_enabled(enabled: bool) -> void:
	overview_enabled = enabled
	if overview_enabled:
		apply_overview_profile()
	elif active_room != null:
		set_active_room(active_room.room_id, true)


func cycle_camera_profile() -> void:
	if _rooms.is_empty():
		return
	var index := 0
	if active_room != null:
		index = _rooms.find(active_room)
		if index < 0:
			index = 0
	index = (index + 1) % _rooms.size()
	set_active_room(_rooms[index].room_id, false)


func apply_overview_profile() -> void:
	for room in _rooms:
		_set_room_visibility(room, "Current", "")
		room.set_light_ratio(0.68, 0.18)
		_set_path_list_visible(room, room.cutaway_walls, true)
	if camera_rig != null:
		camera_rig.camera_size = 17.5
		camera_rig.camera_distance = 27.0
	current_visibility_state = "Overview"
	camera_owner = "Overview"


func current_room_id() -> StringName:
	if room_manager != null and room_manager.current_room != null:
		return room_manager.current_room.room_id
	return active_room.room_id if active_room != null else &""


func portal_state() -> StringName:
	return active_portal.state if active_portal != null else &""


func portal_signed_distance() -> float:
	return active_portal.signed_distance if active_portal != null else 0.0


func portal_blend_t() -> float:
	return active_portal.blend_t if active_portal != null else 0.0


func _collect_rooms() -> void:
	_rooms.clear()
	_rooms_by_id.clear()
	if rooms_root == null:
		return
	for node in rooms_root.get_children():
		if node is DioramaRoom:
			var room := node as DioramaRoom
			_rooms.append(room)
			_rooms_by_id[String(room.room_id)] = room


func _room_by_id(room_id: StringName) -> DioramaRoom:
	var key := String(room_id)
	if not _rooms_by_id.has(key):
		return null
	return _rooms_by_id[key] as DioramaRoom


func _on_room_changed(room: DioramaRoom) -> void:
	if room != null and active_portal == null:
		set_active_room(room.room_id, false)


func _on_portal_state_changed(portal) -> void:
	if portal == null:
		return
	if portal.has_camera_control():
		apply_portal_profile(portal)


func _on_portal_settled(portal, _from_room: DioramaRoom, to_room: DioramaRoom) -> void:
	if to_room == null:
		return
	active_portal = null
	to_room.set_active_shot(portal.current_shot_id())
	active_room = to_room
	active_shot_id = to_room.active_shot_id
	current_visibility_state = "Current"
	camera_owner = "Shot"
	apply_camera_profile(to_room, false)
	apply_visibility_profile(to_room)
	apply_cutaway_profile([to_room])
	apply_light_profile(to_room)
	presentation_changed.emit(to_room.room_id, active_shot_id, current_visibility_state)


func _apply_portal_visibility(portal, room_a: DioramaRoom, room_b: DioramaRoom) -> void:
	for candidate in _rooms:
		if candidate == room_a or candidate == room_b:
			_set_room_visibility(candidate, "Current", "")
		else:
			_set_room_visibility(candidate, "Hidden", "")
	if portal.state == &"APPROACHING_FROM_A":
		_set_room_visibility(room_a, "Current", "")
		_set_room_visibility(room_b, "Adjacent", "PreviousAdjacent")
	elif portal.state == &"APPROACHING_FROM_B":
		_set_room_visibility(room_b, "Current", "")
		_set_room_visibility(room_a, "Adjacent", "NextAdjacent")
	current_visibility_state = String(portal.state)


func _apply_portal_light_profile(portal, room_a: DioramaRoom, room_b: DioramaRoom) -> void:
	var t: float = portal.blend_t
	for room in _rooms:
		if room == room_a:
			room.set_light_ratio(lerpf(1.0, 0.42, t), 0.10)
		elif room == room_b:
			room.set_light_ratio(lerpf(0.42, 1.0, t), 0.10)
		else:
			room.set_light_ratio(0.02, 0.10)


func _set_room_visibility(room: DioramaRoom, state: String, adjacent_group_name: String) -> void:
	room.set_meta(&"visibility_state", state)

	if room.visuals != null:
		room.visuals.visible = state == "Current"

	if room.visibility_groups != null:
		room.visibility_groups.visible = true
		for child in room.visibility_groups.get_children():
			var child_node := child as Node3D
			if child_node == null:
				continue
			child_node.visible = false
		if state == "Current":
			var current_group := room.visibility_groups.get_node_or_null("Current") as Node3D
			if current_group != null:
				current_group.visible = true
		elif state == "Adjacent" and adjacent_group_name != "":
			var adjacent_group := room.visibility_groups.get_node_or_null(adjacent_group_name) as Node3D
			if adjacent_group != null:
				adjacent_group.visible = true

	for extra_name in ["Shared", "BeforeState", "AfterState"]:
		var extra_node := room.get_node_or_null(extra_name) as Node3D
		if extra_node != null:
			extra_node.visible = state == "Current"


func _set_path_list_visible(room: DioramaRoom, paths: Array[NodePath], visible: bool) -> void:
	for path in paths:
		if path.is_empty():
			continue
		var node := room.get_node_or_null(path) as Node3D
		if node != null:
			node.visible = visible


func _update_camera_owner() -> void:
	if overview_enabled:
		camera_owner = "Overview"
	elif active_portal != null and active_portal.has_camera_control():
		camera_owner = "Portal"
	else:
		camera_owner = "Shot"


func _update_movement_debug() -> void:
	if not (player is CharacterBody3D):
		movement_direction = "Idle"
		lookahead_offset = Vector3.ZERO
		dead_zone_state = "Idle"
		return
	var velocity := (player as CharacterBody3D).velocity
	var move := Vector3(velocity.x, 0.0, velocity.z)
	if move.length_squared() <= 0.0025:
		movement_direction = "Idle"
		lookahead_offset = Vector3.ZERO
	else:
		var dir := move.normalized()
		lookahead_offset = dir * (active_room.get_camera_lookahead_distance() if active_room != null else 0.0)
		if absf(dir.x) > absf(dir.z):
			movement_direction = "East" if dir.x > 0.0 else "West"
		else:
			movement_direction = "South" if dir.z > 0.0 else "North"
	dead_zone_state = "Portal" if camera_owner == "Portal" else "Active"


func _update_occlusion_fade(delta: float) -> void:
	occluder_count = 0
	occluder_names.clear()
	if player == null:
		return
	for room in _rooms:
		for path in room.occlusion_fade_paths:
			if path.is_empty():
				continue
			var node := room.get_node_or_null(path) as Node3D
			if node == null:
				continue
			var target_alpha := 1.0
			if room == active_room and not overview_enabled:
				var line_distance := _planar_distance_to_camera_line(node.global_position)
				var planar_player_distance := Vector2(
					player.global_position.x - node.global_position.x,
					player.global_position.z - node.global_position.z
				).length()
				if line_distance <= room.occlusion_fade_radius * 0.45 or planar_player_distance <= room.occlusion_fade_radius:
					target_alpha = room.occlusion_fade_alpha
					occluder_count += 1
					occluder_names.append(node.name)
			_set_node_alpha(node, target_alpha, delta)


func _planar_distance_to_camera_line(point: Vector3) -> float:
	if camera_rig == null or player == null:
		return INF
	var a := Vector2(camera_rig.global_position.x, camera_rig.global_position.z)
	var b := Vector2(player.global_position.x, player.global_position.z)
	var p := Vector2(point.x, point.z)
	var ab := b - a
	if ab.length_squared() <= 0.0001:
		return p.distance_to(b)
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _set_node_alpha(node: Node, target_alpha: float, delta: float) -> void:
	if node is MeshInstance3D:
		_set_mesh_alpha(node as MeshInstance3D, target_alpha, delta)
	for child in node.get_children():
		_set_node_alpha(child, target_alpha, delta)


func _set_mesh_alpha(mesh: MeshInstance3D, target_alpha: float, delta: float) -> void:
	if not _fade_original_materials.has(mesh):
		_fade_original_materials[mesh] = mesh.material_override
	var current_alpha: float = _fade_current_alpha.get(mesh, 1.0)
	var speed := 7.0 if target_alpha < current_alpha else 3.2
	var alpha := lerpf(current_alpha, target_alpha, clampf(delta * speed, 0.0, 1.0))
	_fade_current_alpha[mesh] = alpha

	var original_material: Material = _fade_original_materials[mesh]
	if alpha >= 0.985:
		mesh.material_override = original_material
		return

	var material := StandardMaterial3D.new()
	if original_material is StandardMaterial3D:
		var standard := original_material as StandardMaterial3D
		material.albedo_color = standard.albedo_color
		material.roughness = standard.roughness
	else:
		material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.albedo_color.a = alpha
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = maxf(material.roughness, 0.65)
	mesh.material_override = material
