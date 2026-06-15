class_name ShotDirector
extends Node

signal presentation_changed(room_id: StringName, shot_id: StringName, visibility_state: String)

@export var rooms_root: Node
@export var portals_root: Node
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

var visibility_owner_id: StringName = &""
var preview_room_id: StringName = &""
var previous_trace_room_id: StringName = &""
var current_room_count := 0
var portal_engaged := false
var portal_direction := 0
var portal_lateral_distance := 0.0

var camera_transition_active := false
var camera_transition_elapsed := 0.0
var camera_transition_duration := 0.75
var camera_transition_direction := 0
var camera_transition_t := 0.0
var camera_transition_phase: StringName = &"IDLE"
var portal_cancel_reason: StringName = &""

var _rooms: Array[DioramaRoom] = []
var _rooms_by_id: Dictionary = {}
var _portals: Array = []
var _fade_original_materials: Dictionary = {}
var _fade_current_alpha: Dictionary = {}
var _camera_transition_target_t := 0.0
var _shared_transition_visuals_id: StringName = &""
var _active_portal_origin_side := -1
var _active_portal_owner_side := -1
var _pending_commit_room: DioramaRoom
var _pending_cancel_room: DioramaRoom
var _transition_final_action: StringName = &""
var _last_presentation_key := ""


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_refresh_portal_continuous_state()
	_advance_camera_transition(delta)
	_update_camera_owner()
	_update_movement_debug()
	_update_occlusion_fade(delta)


func refresh() -> void:
	_collect_rooms()
	_collect_portals()
	if room_manager != null and not room_manager.room_changed.is_connected(_on_room_changed):
		room_manager.room_changed.connect(_on_room_changed)
	if room_manager != null and not room_manager.portal_state_changed.is_connected(_on_portal_state_changed):
		room_manager.portal_state_changed.connect(_on_portal_state_changed)
	if room_manager != null and room_manager.has_signal("portal_canceled") and not room_manager.portal_canceled.is_connected(_on_portal_canceled):
		room_manager.portal_canceled.connect(_on_portal_canceled)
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
	_pending_commit_room = null
	camera_transition_active = false
	camera_transition_t = 0.0
	_camera_transition_target_t = 0.0
	camera_transition_phase = &"IDLE"
	_transition_final_action = &""
	_pending_cancel_room = null
	portal_cancel_reason = &""
	active_room = room
	room.set_active_shot(room.default_shot_id)
	active_shot_id = room.active_shot_id
	current_visibility_state = "Current"
	camera_owner = "Shot"
	visibility_owner_id = room.room_id
	preview_room_id = &""
	previous_trace_room_id = &""
	_last_presentation_key = ""
	if overview_enabled:
		apply_overview_profile()
	else:
		apply_camera_profile(room, immediate)
		_apply_single_current_presentation(room)
	presentation_changed.emit(room.room_id, active_shot_id, current_visibility_state)


func apply_camera_profile(room: DioramaRoom, immediate := false) -> void:
	if camera_rig == null or player == null:
		return
	camera_rig.clear_portal_blend(room, immediate)
	camera_rig.follow_player(player, immediate)


func apply_portal_profile(portal) -> void:
	_begin_or_update_portal_control(portal)


func apply_visibility_profile(room: DioramaRoom) -> void:
	_apply_single_current_presentation(room)


func apply_cutaway_profile(current_rooms: Array[DioramaRoom]) -> void:
	var owner := current_rooms[0] if not current_rooms.is_empty() else null
	_apply_cutaway_for_owner(owner)


func apply_light_profile(room: DioramaRoom) -> void:
	for candidate in _rooms:
		candidate.set_light_ratio(1.0 if candidate == room else 0.02, room.get_camera_transition_duration())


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
	_set_all_shared_transition_visuals_visible(false)
	for room in _rooms:
		_set_room_visibility(room, "Current")
		room.set_light_ratio(0.68, 0.18)
		_set_path_list_visible(room, room.cutaway_walls, true)
	if camera_rig != null:
		camera_rig.camera_size = 24.5
		camera_rig.camera_distance = 34.0
	current_visibility_state = "Overview"
	camera_owner = "Overview"
	_update_current_room_count()


func current_room_id() -> StringName:
	if room_manager != null and room_manager.current_room != null:
		return room_manager.current_room.room_id
	return active_room.room_id if active_room != null else &""


func portal_state() -> StringName:
	return active_portal.state if active_portal != null else &""


func portal_signed_distance() -> float:
	return active_portal.signed_distance if active_portal != null else 0.0


func portal_blend_t() -> float:
	return active_portal.blend_t if active_portal != null else camera_transition_t


func camera_transition_target_t() -> float:
	return _camera_transition_target_t


func shared_transition_visuals_id() -> StringName:
	return _shared_transition_visuals_id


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


func _collect_portals() -> void:
	_portals.clear()
	if portals_root == null:
		return
	for node in portals_root.get_children():
		if node.has_signal("portal_state_changed"):
			_portals.append(node)


func _room_by_id(room_id: StringName) -> DioramaRoom:
	var key := String(room_id)
	if not _rooms_by_id.has(key):
		return null
	return _rooms_by_id[key] as DioramaRoom


func _room_for_side(portal, side: int) -> DioramaRoom:
	return _room_by_id(portal.room_a_id if side < 0 else portal.room_b_id)


func _shot_for_side(portal, side: int) -> StringName:
	return portal.shot_a_id if side < 0 else portal.shot_b_id


func _on_room_changed(room: DioramaRoom) -> void:
	if room != null and active_portal == null and not camera_transition_active:
		set_active_room(room.room_id, false)


func _on_portal_state_changed(portal) -> void:
	if portal == null:
		return
	if portal.has_method("is_engaged") and portal.is_engaged():
		_begin_or_update_portal_control(portal)


func _on_portal_settled(portal, _from_room: DioramaRoom, to_room: DioramaRoom) -> void:
	if to_room == null:
		return
	active_room = to_room
	to_room.set_active_shot(portal.current_shot_id())
	active_shot_id = to_room.active_shot_id
	_prepare_portal_settled_commit(portal, portal.last_settled_side)
	presentation_changed.emit(to_room.room_id, active_shot_id, "SettleCommit")


func _on_portal_canceled(portal, return_side: int, reason: StringName, _signed_distance: float, _lateral_distance: float) -> void:
	if portal == null:
		return
	var return_room := _room_for_side(portal, return_side)
	if return_room == null:
		return
	portal_cancel_reason = reason
	_pending_commit_room = null
	_pending_cancel_room = return_room
	_transition_final_action = &"Cancel"
	_set_camera_transition_target(0.0 if return_side < 0 else 1.0, &"CANCEL_RETURN", portal)
	_apply_single_current_presentation(return_room)
	current_visibility_state = "Cancel:%s" % String(reason)
	presentation_changed.emit(return_room.room_id, return_room.active_shot_id, current_visibility_state)


func _begin_or_update_portal_control(portal) -> void:
	if portal == null:
		return
	var room_a := _room_by_id(portal.room_a_id)
	var room_b := _room_by_id(portal.room_b_id)
	if room_a == null or room_b == null:
		return

	var new_portal: bool = active_portal != portal
	active_portal = portal
	portal_engaged = portal.is_engaged() if portal.has_method("is_engaged") else portal.has_camera_control()
	portal_direction = portal.portal_direction
	portal_lateral_distance = portal.lateral_distance
	room_a.set_active_shot(portal.shot_a_id)
	room_b.set_active_shot(portal.shot_b_id)

	if new_portal:
		_active_portal_origin_side = portal.origin_side
		_active_portal_owner_side = portal.origin_side
		camera_transition_t = 0.0 if portal.origin_side < 0 else 1.0
		_camera_transition_target_t = _approach_target_for_side(portal.origin_side)
		camera_transition_elapsed = camera_transition_t * camera_transition_duration
		camera_transition_duration = _transition_duration_for_portal(portal)
		camera_transition_phase = &"APPROACH_PREVIEW"
		camera_transition_direction = 1 if _camera_transition_target_t > camera_transition_t else -1
		camera_transition_active = not is_equal_approx(camera_transition_t, _camera_transition_target_t)
		_transition_final_action = &""
		_pending_commit_room = null
		_pending_cancel_room = null
		portal_cancel_reason = &""
		if camera_rig != null:
			camera_rig.begin_portal_transition(room_a, room_b, _ease_camera_t(camera_transition_t))
	else:
		_update_portal_camera_target(portal)

	active_shot_id = portal.shot_a_id if camera_transition_t < 0.5 else portal.shot_b_id
	if portal.shot_a_id == portal.shot_b_id:
		active_shot_id = portal.shot_a_id
	camera_owner = "Portal"
	_apply_portal_visibility_if_needed(portal, true)


func _refresh_portal_continuous_state() -> void:
	if active_portal == null or not is_instance_valid(active_portal):
		portal_engaged = false
		portal_direction = 0
		portal_lateral_distance = 0.0
		return
	portal_engaged = active_portal.is_engaged() if active_portal.has_method("is_engaged") else active_portal.has_camera_control()
	portal_direction = active_portal.portal_direction
	portal_lateral_distance = active_portal.lateral_distance
	if portal_engaged:
		_update_portal_camera_target(active_portal)
		_apply_portal_visibility_if_needed(active_portal, false)


func _update_portal_camera_target(portal) -> void:
	if _pending_commit_room != null:
		_set_camera_transition_target(0.0 if portal.last_settled_side < 0 else 1.0, &"SETTLE_COMMIT", portal)
		return
	var target_t := camera_transition_t
	if portal.movement_direction > 0:
		target_t = _target_t_for_portal_progress(portal)
	elif portal.movement_direction < 0:
		target_t = _target_t_for_portal_progress(portal)
	elif portal.state == RoomPortal3D.APPROACHING_FROM_A or portal.state == RoomPortal3D.APPROACHING_FROM_B:
		target_t = _approach_target_for_side(portal.origin_side)
	elif portal.state == RoomPortal3D.CROSSING_A_TO_B or portal.state == RoomPortal3D.CROSSING_B_TO_A:
		target_t = _target_t_for_portal_progress(portal)
	var phase := &"CROSSING_TRANSITION" if (portal.state == RoomPortal3D.CROSSING_A_TO_B or portal.state == RoomPortal3D.CROSSING_B_TO_A) else &"APPROACH_PREVIEW"
	_set_camera_transition_target(target_t, phase, portal)


func _apply_portal_visibility_if_needed(portal, force := false) -> void:
	var owner_side := _active_portal_owner_side
	if portal.signed_distance > portal.handoff_distance:
		owner_side = 1
	elif portal.signed_distance < -portal.handoff_distance:
		owner_side = -1

	var owner := _room_for_side(portal, owner_side)
	var other_side := 1 if owner_side < 0 else -1
	var other := _room_for_side(portal, other_side)
	if owner == null:
		return

	var other_state := "NextPreview"
	if owner_side != _active_portal_origin_side:
		other_state = "PreviousTrace"

	var key := "%s:%s:%s:%s" % [portal.portal_id, owner.room_id, other.room_id if other != null else "", other_state]
	if not force and key == _last_presentation_key:
		return
	_last_presentation_key = key
	_set_all_shared_transition_visuals_visible(false)
	_set_portal_shared_transition_visible(portal, true)
	_active_portal_owner_side = owner_side
	visibility_owner_id = owner.room_id
	preview_room_id = other.room_id if other != null and other_state == "NextPreview" else &""
	previous_trace_room_id = other.room_id if other != null and other_state == "PreviousTrace" else &""
	active_room = owner
	active_shot_id = _shot_for_side(portal, owner_side)
	if portal.shot_a_id == portal.shot_b_id:
		active_shot_id = portal.shot_a_id

	for room in _rooms:
		if room == owner:
			_set_room_visibility(room, "Current")
		elif room == other:
			_set_room_visibility(room, other_state)
		else:
			_set_room_visibility(room, "Hidden")
	_apply_cutaway_for_owner(owner)
	_apply_visibility_lights(owner, other, other_state)
	current_visibility_state = "Portal:%s" % other_state
	_update_current_room_count()
	presentation_changed.emit(owner.room_id, active_shot_id, current_visibility_state)


func _prepare_portal_settled_commit(portal, side: int) -> void:
	var target_room := _room_for_side(portal, side)
	if target_room == null:
		return
	_pending_commit_room = target_room
	_pending_cancel_room = null
	_transition_final_action = &"Commit"
	_set_camera_transition_target(0.0 if side < 0 else 1.0, &"SETTLE_COMMIT", portal)


func _advance_camera_transition(delta: float) -> void:
	if not camera_transition_active:
		return
	var previous_t := camera_transition_t
	var step := delta / maxf(camera_transition_duration, 0.001)
	if camera_transition_t < _camera_transition_target_t:
		camera_transition_t = minf(camera_transition_t + step, _camera_transition_target_t)
	elif camera_transition_t > _camera_transition_target_t:
		camera_transition_t = maxf(camera_transition_t - step, _camera_transition_target_t)
	camera_transition_elapsed = camera_transition_t * camera_transition_duration
	camera_transition_direction = 1 if camera_transition_t > previous_t else (-1 if camera_transition_t < previous_t else 0)

	if camera_rig != null:
		camera_rig.update_portal_transition(_ease_camera_t(camera_transition_t))

	if absf(camera_transition_t - _camera_transition_target_t) <= 0.001 and _pending_commit_room != null:
		if camera_rig != null:
			camera_rig.commit_portal_transition(_pending_commit_room)
		active_portal = null
		active_room = _pending_commit_room
		active_shot_id = active_room.active_shot_id
		visibility_owner_id = active_room.room_id
		preview_room_id = &""
		previous_trace_room_id = &""
		_pending_commit_room = null
		_transition_final_action = &""
		camera_transition_active = false
		camera_transition_phase = &"IDLE"
		camera_owner = "Shot"
		current_visibility_state = "Current"
		_apply_single_current_presentation(active_room)
		presentation_changed.emit(active_room.room_id, active_shot_id, current_visibility_state)
	elif absf(camera_transition_t - _camera_transition_target_t) <= 0.001 and _pending_cancel_room != null:
		if camera_rig != null:
			camera_rig.commit_portal_transition(_pending_cancel_room)
		active_portal = null
		active_room = _pending_cancel_room
		active_shot_id = active_room.active_shot_id
		visibility_owner_id = active_room.room_id
		preview_room_id = &""
		previous_trace_room_id = &""
		_pending_cancel_room = null
		_transition_final_action = &""
		camera_transition_active = false
		camera_transition_phase = &"IDLE"
		camera_owner = "Shot"
		current_visibility_state = "Current"
		_apply_single_current_presentation(active_room)
		presentation_changed.emit(active_room.room_id, active_shot_id, current_visibility_state)
	elif absf(camera_transition_t - _camera_transition_target_t) <= 0.001 and _transition_final_action == &"":
		camera_transition_active = false


func _ease_camera_t(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))


func _set_camera_transition_target(target_t: float, phase: StringName, portal) -> void:
	_camera_transition_target_t = clampf(target_t, 0.0, 1.0)
	camera_transition_phase = phase
	camera_transition_duration = _transition_duration_for_portal(portal)
	camera_transition_direction = 1 if _camera_transition_target_t > camera_transition_t else (-1 if _camera_transition_target_t < camera_transition_t else 0)
	camera_transition_active = not is_equal_approx(camera_transition_t, _camera_transition_target_t) or _pending_commit_room != null or _pending_cancel_room != null


func _approach_target_for_side(side: int) -> float:
	return 0.15 if side < 0 else 0.85


func _target_t_for_portal_progress(portal) -> float:
	if portal == null:
		return camera_transition_t
	var raw := clampf(inverse_lerp(-portal.settle_distance, portal.settle_distance, portal.signed_distance), 0.0, 1.0)
	return lerpf(0.15, 0.85, raw)


func _transition_duration_for_portal(portal) -> float:
	if portal == null:
		return 0.65
	var room_a := _room_by_id(portal.room_a_id)
	var room_b := _room_by_id(portal.room_b_id)
	var duration := 0.65
	if room_a != null and room_b != null:
		duration = (room_a.get_camera_transition_duration() + room_b.get_camera_transition_duration()) * 0.5
	if portal.shot_a_id == portal.shot_b_id:
		return clampf(duration * 0.55, 0.25, 0.45)
	return clampf(duration, 0.55, 0.95)


func _apply_single_current_presentation(room: DioramaRoom) -> void:
	if room == null:
		return
	_set_all_shared_transition_visuals_visible(false)
	visibility_owner_id = room.room_id
	preview_room_id = &""
	previous_trace_room_id = &""
	for candidate in _rooms:
		_set_room_visibility(candidate, "Current" if candidate == room else "Hidden")
	_apply_cutaway_for_owner(room)
	_apply_visibility_lights(room, null, "Hidden")
	_update_current_room_count()


func _apply_cutaway_for_owner(owner: DioramaRoom) -> void:
	for candidate in _rooms:
		_set_path_list_visible(candidate, candidate.main_walls, true)
		_set_path_list_visible(candidate, candidate.transition_walls, true)
		_set_path_list_visible(candidate, candidate.cutaway_walls, true)

	if owner != null:
		_set_path_list_visible(owner, owner.cutaway_walls, false)
		_set_path_list_visible(owner, owner.main_walls, true)
		_set_path_list_visible(owner, owner.transition_walls, true)


func _apply_visibility_lights(current: DioramaRoom, secondary: DioramaRoom, secondary_state: String) -> void:
	for room in _rooms:
		if room == current:
			room.set_light_ratio(1.0, 0.12)
		elif room == secondary and secondary_state == "NextPreview":
			room.set_light_ratio(0.22, 0.12)
		elif room == secondary and secondary_state == "PreviousTrace":
			room.set_light_ratio(0.12, 0.12)
		else:
			room.set_light_ratio(0.02, 0.12)


func _set_room_visibility(room: DioramaRoom, state: String) -> void:
	room.set_meta(&"visibility_state", state)

	if room.visuals != null:
		room.visuals.visible = state == "Current"

	if room.visibility_groups != null:
		room.visibility_groups.visible = false
		for child in room.visibility_groups.get_children():
			var child_node := child as Node3D
			if child_node != null:
				child_node.visible = false
		var group_name := ""
		if state == "NextPreview":
			group_name = "NextAdjacent"
		elif state == "PreviousTrace":
			group_name = "PreviousAdjacent"
		if group_name != "":
			var active_group := room.visibility_groups.get_node_or_null(group_name) as Node3D
			if active_group != null:
				room.visibility_groups.visible = true
				active_group.visible = true
				_set_node_tree_visible(active_group, true)

	for extra_name in ["Shared", "BeforeState", "AfterState"]:
		var extra_node := room.get_node_or_null(extra_name) as Node3D
		if extra_node != null:
			extra_node.visible = state == "Current"


func _set_node_tree_visible(node: Node, visible: bool) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = visible
	elif node is Node3D:
		(node as Node3D).visible = visible
	for child in node.get_children():
		_set_node_tree_visible(child, visible)


func _set_all_shared_transition_visuals_visible(visible: bool) -> void:
	_shared_transition_visuals_id = &""
	for portal in _portals:
		_set_portal_shared_transition_visible(portal, visible)


func _set_portal_shared_transition_visible(portal, visible: bool) -> void:
	if portal == null or not is_instance_valid(portal):
		return
	var shared := portal.get_node_or_null("SharedTransitionVisuals") as Node3D
	if shared == null:
		return
	shared.visible = visible
	if visible:
		_shared_transition_visuals_id = portal.portal_id


func _set_path_list_visible(room: DioramaRoom, paths: Array[NodePath], visible: bool) -> void:
	for path in paths:
		if path.is_empty():
			continue
		var node := room.get_node_or_null(path) as Node3D
		if node != null:
			node.visible = visible


func _update_current_room_count() -> void:
	current_room_count = 0
	for room in _rooms:
		if String(room.get_meta(&"visibility_state", "Hidden")) == "Current":
			current_room_count += 1
	if current_room_count > 1:
		push_error("Current Room Count > 1")


func _update_camera_owner() -> void:
	if overview_enabled:
		camera_owner = "Overview"
	elif active_portal != null or camera_transition_active:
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
