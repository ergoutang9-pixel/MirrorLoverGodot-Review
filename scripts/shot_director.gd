class_name ShotDirector
extends Node

signal presentation_changed(room_id: StringName, shot_id: StringName, visibility_state: String)

const EXPLORATION_FOLLOW_SHOT := &"CharacterFollowInterior"

@export var rooms_root: Node
@export var room_manager: DioramaRoomManager
@export var camera_rig: DioramaCameraRig
@export var player: Node3D
@export var transition_overlay: Node
@export var continuous_spatial_units := true

var active_room: DioramaRoom
var active_shot_id: StringName = &""
var active_portal
var overview_enabled := false
var presentation_mode := "Exploration"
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

var _rooms: Array[DioramaRoom] = []
var _rooms_by_id: Dictionary = {}
var _fade_original_materials: Dictionary = {}
var _fade_material_cache: Dictionary = {}
var _fade_current_alpha: Dictionary = {}
var _camera_transition_target_t := 0.0
var _active_portal_origin_side := -1
var _active_portal_owner_side := -1
var _pending_commit_room: DioramaRoom
var _last_presentation_key := ""
var _saved_exploration_state
var _input_locked := false
var _unlock_after_restore := false
var _unlock_timer := 0.0
var _continuous_light_timer := 0.0
var _last_light_targets: Dictionary = {}


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_refresh_portal_continuous_state()
	_advance_camera_transition(delta)
	_update_continuous_lighting(delta)
	_update_input_unlock(delta)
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

	if continuous_spatial_units and not overview_enabled:
		_apply_logic_zone(room, immediate)
		return

	active_portal = null
	_pending_commit_room = null
	camera_transition_active = false
	camera_transition_t = 0.0
	_camera_transition_target_t = 0.0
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
	_apply_camera_zone(room)
	camera_rig.clear_portal_blend(room, immediate)
	camera_rig.follow_player(player, immediate)


func _apply_logic_zone(room: DioramaRoom, immediate := false) -> void:
	if room == null:
		return
	var previous_room := active_room
	active_room = room
	active_portal = null
	_pending_commit_room = null
	camera_transition_active = false
	camera_transition_t = 0.0
	_camera_transition_target_t = 0.0
	camera_owner = "Shot"
	room.set_active_shot(room.default_shot_id)
	active_shot_id = EXPLORATION_FOLLOW_SHOT
	current_visibility_state = "Continuous"
	visibility_owner_id = room.room_id
	preview_room_id = &""
	previous_trace_room_id = &""
	_last_presentation_key = ""
	_apply_camera_zone(room)
	if camera_rig != null and player != null:
		if continuous_spatial_units and camera_rig.has_method("set_logic_zone_context"):
			var preserve_camera_state := previous_room != null and previous_room.spatial_unit_id == room.spatial_unit_id
			camera_rig.set_logic_zone_context(room, preserve_camera_state, immediate)
		else:
			camera_rig.clear_portal_blend(room, immediate)
		camera_rig.follow_player(player, immediate)
	_apply_continuous_presentation(room)
	_apply_continuous_lighting(true)
	presentation_changed.emit(room.room_id, active_shot_id, current_visibility_state)


func apply_portal_profile(portal) -> void:
	_begin_or_update_portal_control(portal)


func apply_visibility_profile(room: DioramaRoom) -> void:
	_apply_single_current_presentation(room)


func apply_cutaway_profile(current_rooms: Array[DioramaRoom]) -> void:
	var owner := current_rooms[0] if not current_rooms.is_empty() else null
	_apply_cutaway_for_owner(owner)


func apply_light_profile(room: DioramaRoom) -> void:
	if continuous_spatial_units:
		_apply_continuous_lighting(true)
		return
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


func enter_dialogue(anchor: Node3D) -> void:
	if camera_rig == null:
		return
	if presentation_mode == "Exploration":
		_saved_exploration_state = camera_rig.capture_state()
	presentation_mode = "Dialogue"
	active_shot_id = &"Dialogue"
	camera_owner = "Dialogue"
	_lock_exploration_input(true)
	if anchor != null:
		camera_rig.move_to_focus(anchor.global_position, anchor.yaw, anchor.zoom, anchor.camera_distance, 0.62)


func exit_dialogue() -> void:
	if camera_rig != null and _saved_exploration_state != null:
		camera_rig.restore_state(_saved_exploration_state, 0.62)
		_schedule_unlock(0.64)
	else:
		_lock_exploration_input(false)
	presentation_mode = "Exploration"
	active_shot_id = EXPLORATION_FOLLOW_SHOT
	camera_owner = "Shot"


func keep_dialogue_camera_for_event() -> void:
	presentation_mode = "Event"
	active_shot_id = &"Event"
	camera_owner = "Event"
	_lock_exploration_input(true)


func enter_event(anchor: Node3D, save_state := true, duration := 0.75) -> void:
	if camera_rig == null:
		return
	if save_state:
		_saved_exploration_state = camera_rig.capture_state()
	presentation_mode = "Event"
	active_shot_id = &"Event"
	camera_owner = "Event"
	_lock_exploration_input(true)
	if anchor != null:
		camera_rig.move_to_focus(anchor.global_position, anchor.yaw, anchor.zoom, anchor.camera_distance, duration)


func restore_after_event(duration := 0.75) -> void:
	if camera_rig != null and _saved_exploration_state != null:
		camera_rig.restore_state(_saved_exploration_state, duration)
		_schedule_unlock(duration + 0.02)
	else:
		_lock_exploration_input(false)
	presentation_mode = "Exploration"
	active_shot_id = EXPLORATION_FOLLOW_SHOT
	camera_owner = "Shot"


func keep_event_camera_and_unlock() -> void:
	presentation_mode = "Exploration"
	active_shot_id = EXPLORATION_FOLLOW_SHOT
	camera_owner = "Shot"
	_lock_exploration_input(false)
	if camera_rig != null:
		camera_rig.set_manual_input_enabled(true)


func flash_black(duration := 0.08) -> void:
	if transition_overlay != null:
		transition_overlay.flash_black(duration)


func fade_from_black(duration := 0.35) -> void:
	if transition_overlay != null:
		transition_overlay.fade_from_black(duration)


func fade_to_black(duration := 0.25) -> void:
	if transition_overlay != null:
		transition_overlay.fade_to_black(duration)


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


func _room_for_side(portal, side: int) -> DioramaRoom:
	return _room_by_id(portal.room_a_id if side < 0 else portal.room_b_id)


func _shot_for_side(portal, side: int) -> StringName:
	return portal.shot_a_id if side < 0 else portal.shot_b_id


func _on_room_changed(room: DioramaRoom) -> void:
	if room != null and active_portal == null and not camera_transition_active:
		if continuous_spatial_units:
			_apply_logic_zone(room, false)
		else:
			set_active_room(room.room_id, false)


func _on_portal_state_changed(portal) -> void:
	if portal == null:
		return
	if portal.has_method("is_logic_only") and portal.is_logic_only():
		portal_engaged = portal.is_engaged() if portal.has_method("is_engaged") else false
		portal_direction = portal.portal_direction
		portal_lateral_distance = portal.lateral_distance
		current_visibility_state = "LogicOnlyPortal"
		return
	if active_portal == portal and portal.has_method("is_engaged") and not portal.is_engaged():
		_prepare_portal_settled_commit(portal, portal.last_settled_side)
		return
	if portal.has_method("is_engaged") and portal.is_engaged():
		_begin_or_update_portal_control(portal)


func _on_portal_settled(portal, _from_room: DioramaRoom, to_room: DioramaRoom) -> void:
	if to_room == null:
		return
	if portal != null and portal.has_method("is_logic_only") and portal.is_logic_only():
		_apply_logic_zone(to_room, false)
		current_visibility_state = "LogicOnlySettled"
		presentation_changed.emit(to_room.room_id, active_shot_id, current_visibility_state)
		return
	active_room = to_room
	to_room.set_active_shot(portal.current_shot_id())
	active_shot_id = to_room.active_shot_id
	_prepare_portal_settled_commit(portal, portal.last_settled_side)
	_apply_single_current_presentation(to_room)
	presentation_changed.emit(to_room.room_id, active_shot_id, "Current")


func _begin_or_update_portal_control(portal) -> void:
	if portal == null:
		return
	if portal.has_method("is_logic_only") and portal.is_logic_only():
		portal_engaged = portal.is_engaged() if portal.has_method("is_engaged") else false
		portal_direction = portal.portal_direction
		portal_lateral_distance = portal.lateral_distance
		camera_owner = "Shot"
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
		_camera_transition_target_t = 1.0 if portal.origin_side < 0 else 0.0
		camera_transition_elapsed = camera_transition_t * camera_transition_duration
		camera_transition_direction = 1 if _camera_transition_target_t > camera_transition_t else -1
		camera_transition_active = true
		_pending_commit_room = null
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
	if active_portal.has_method("is_logic_only") and active_portal.is_logic_only():
		portal_engaged = active_portal.is_engaged() if active_portal.has_method("is_engaged") else false
		portal_direction = active_portal.portal_direction
		portal_lateral_distance = active_portal.lateral_distance
		return
	portal_engaged = active_portal.is_engaged() if active_portal.has_method("is_engaged") else active_portal.has_camera_control()
	portal_direction = active_portal.portal_direction
	portal_lateral_distance = active_portal.lateral_distance
	if portal_engaged:
		_update_portal_camera_target(active_portal)
		_apply_portal_visibility_if_needed(active_portal, false)


func _update_portal_camera_target(portal) -> void:
	if _pending_commit_room != null:
		_camera_transition_target_t = 0.0 if portal.last_settled_side < 0 else 1.0
		return
	if portal.movement_direction > 0:
		_camera_transition_target_t = 1.0
	elif portal.movement_direction < 0:
		_camera_transition_target_t = 0.0
	elif portal.portal_direction > 0:
		_camera_transition_target_t = 1.0
	elif portal.portal_direction < 0:
		_camera_transition_target_t = 0.0
	camera_transition_direction = 1 if _camera_transition_target_t > camera_transition_t else (-1 if _camera_transition_target_t < camera_transition_t else 0)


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
	_camera_transition_target_t = 0.0 if side < 0 else 1.0
	camera_transition_direction = 1 if _camera_transition_target_t > camera_transition_t else (-1 if _camera_transition_target_t < camera_transition_t else 0)
	camera_transition_active = true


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
		camera_transition_active = false
		camera_owner = "Shot"
		current_visibility_state = "Current"
		presentation_changed.emit(active_room.room_id, active_shot_id, current_visibility_state)


func _ease_camera_t(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))


func _apply_single_current_presentation(room: DioramaRoom) -> void:
	if room == null:
		return
	if continuous_spatial_units:
		_apply_continuous_presentation(room)
		return
	visibility_owner_id = room.room_id
	preview_room_id = &""
	previous_trace_room_id = &""
	for candidate in _rooms:
		_set_room_visibility(candidate, "Current" if candidate == room else "Hidden")
	_apply_cutaway_for_owner(room)
	_apply_visibility_lights(room, null, "Hidden")
	_update_current_room_count()


func _apply_continuous_presentation(room: DioramaRoom) -> void:
	visibility_owner_id = room.room_id if room != null else &""
	preview_room_id = &""
	previous_trace_room_id = &""
	for candidate in _rooms:
		_set_room_visibility(candidate, "Continuous")
	_apply_cutaway_for_owner(null)
	_update_current_room_count()


func _apply_camera_zone(room: DioramaRoom) -> void:
	if camera_rig == null or room == null:
		return
	var yaw_range := _yaw_range_for_spatial_unit(room.spatial_unit_id) if continuous_spatial_units else _yaw_range_for_room(room.room_id)
	var preferred_zoom := room.get_camera_size()
	var zoom_range := _zoom_range_for_spatial_unit(room.spatial_unit_id) if continuous_spatial_units else Vector2(maxf(preferred_zoom - 3.0, 5.8), minf(preferred_zoom + 3.8, 14.8))
	var min_zoom := zoom_range.x
	var max_zoom := zoom_range.y
	if not continuous_spatial_units and (room.room_id == &"SmallGarden" or room.room_id == &"CremationHallInterior"):
		max_zoom = 15.2
	if continuous_spatial_units and camera_rig.has_method("set_camera_policy"):
		camera_rig.set_camera_policy(DioramaCameraRig.CHARACTER_FOLLOW_INTERIOR, false)
	if continuous_spatial_units and camera_rig.has_method("set_composition_hint"):
		camera_rig.set_composition_hint(_composition_hint_for_room(room))
	camera_rig.set_zone_settings(
		room.room_id,
		min_zoom,
		max_zoom,
		yaw_range.x,
		yaw_range.y,
		3.5,
		5.6,
		preferred_zoom,
		false
	)


func _yaw_range_for_spatial_unit(unit_id: StringName) -> Vector2:
	match unit_id:
		&"Unit_A_EarRoom_RearCorridor":
			return Vector2(14.0, 80.0)
		&"Unit_B_Garden_Crossroad_Porch":
			return Vector2(4.0, 92.0)
		&"Unit_C_Entrance_Hall_WorkArea":
			return Vector2(8.0, 78.0)
	return Vector2(-18.0, 98.0)


func _zoom_range_for_spatial_unit(unit_id: StringName) -> Vector2:
	match unit_id:
		&"Unit_A_EarRoom_RearCorridor":
			return Vector2(5.8, 11.8)
		&"Unit_B_Garden_Crossroad_Porch":
			return Vector2(6.6, 13.6)
		&"Unit_C_Entrance_Hall_WorkArea":
			return Vector2(7.2, 14.6)
	return Vector2(5.8, 15.2)


func _yaw_range_for_room(room_id: StringName) -> Vector2:
	match room_id:
		&"EarRoom":
			return Vector2(20.0, 64.0)
		&"RearDormCorridor":
			return Vector2(16.0, 78.0)
		&"SmallGarden":
			return Vector2(4.0, 92.0)
		&"Crossroad", &"CremationHallEntrance":
			return Vector2(12.0, 82.0)
		&"CremationHallInterior":
			return Vector2(10.0, 74.0)
	return Vector2(-18.0, 98.0)


func _composition_hint_for_room(room: DioramaRoom) -> Vector3:
	match room.room_id:
		&"EarRoom":
			return Vector3(0.06, 0.0, -0.04)
		&"RearDormCorridor":
			return Vector3(0.10, 0.0, 0.02)
		&"SmallGarden":
			return Vector3(0.14, 0.0, 0.18)
		&"Crossroad", &"CremationHallEntrance":
			return Vector3(0.12, 0.0, -0.06)
		&"CremationHallInterior":
			return Vector3(-0.08, 0.0, 0.20)
	return Vector3.ZERO


func _update_continuous_lighting(delta: float) -> void:
	if not continuous_spatial_units or overview_enabled:
		return
	_continuous_light_timer -= delta
	if _continuous_light_timer > 0.0:
		return
	_continuous_light_timer = 0.18
	_apply_continuous_lighting(false)


func _apply_continuous_lighting(force := false) -> void:
	if not continuous_spatial_units:
		return
	for room in _rooms:
		var target := _continuous_light_ratio(room)
		var key := String(room.room_id)
		var previous: float = _last_light_targets.get(key, -1.0)
		if force or absf(previous - target) >= 0.025:
			_last_light_targets[key] = target
			room.set_light_ratio(target, 0.45)


func _continuous_light_ratio(room: DioramaRoom) -> float:
	if room == null:
		return 0.45
	if player == null or room.center == null:
		return 0.70
	var room_pos := room.center.global_position
	var player_pos := player.global_position
	var planar_distance := Vector2(player_pos.x - room_pos.x, player_pos.z - room_pos.z).length()
	var ratio := lerpf(0.88, 0.46, clampf(planar_distance / 25.0, 0.0, 1.0))
	if room.spatial_unit_id == &"Unit_C_Entrance_Hall_WorkArea":
		ratio += 0.06
	return clampf(ratio, 0.42, 0.94)


func _apply_cutaway_for_owner(owner: DioramaRoom) -> void:
	for candidate in _rooms:
		_set_path_list_visible(candidate, candidate.main_walls, true)
		_set_path_list_visible(candidate, candidate.transition_walls, true)
		_set_path_list_visible(candidate, candidate.cutaway_walls, true)

	if continuous_spatial_units:
		return

	if owner != null:
		_set_path_list_visible(owner, owner.cutaway_walls, false)
		_set_path_list_visible(owner, owner.main_walls, true)
		_set_path_list_visible(owner, owner.transition_walls, true)


func _apply_visibility_lights(current: DioramaRoom, secondary: DioramaRoom, secondary_state: String) -> void:
	if continuous_spatial_units:
		_apply_continuous_lighting(true)
		return
	var current_unit := current.spatial_unit_id if current != null else &""
	for room in _rooms:
		if room == current:
			room.set_light_ratio(1.0, 0.12)
		elif continuous_spatial_units and current_unit != &"" and room.spatial_unit_id == current_unit:
			room.set_light_ratio(0.58, 0.12)
		elif room == secondary and secondary_state == "NextPreview":
			room.set_light_ratio(0.42 if continuous_spatial_units else 0.22, 0.12)
		elif room == secondary and secondary_state == "PreviousTrace":
			room.set_light_ratio(0.34 if continuous_spatial_units else 0.12, 0.12)
		else:
			room.set_light_ratio(0.18 if continuous_spatial_units else 0.02, 0.12)


func _set_room_visibility(room: DioramaRoom, state: String) -> void:
	room.set_meta(&"visibility_state", "Continuous" if continuous_spatial_units else state)

	if room.visuals != null:
		room.visuals.visible = true if continuous_spatial_units else state == "Current"

	if room.visibility_groups != null:
		room.visibility_groups.visible = false
		for child in room.visibility_groups.get_children():
			var child_node := child as Node3D
			if child_node != null:
				child_node.visible = false

	for extra_name in ["Shared", "BeforeState", "AfterState"]:
		var extra_node := room.get_node_or_null(extra_name) as Node3D
		if extra_node != null:
			if extra_name == "Shared":
				extra_node.visible = true if continuous_spatial_units else state == "Current"
			elif not continuous_spatial_units:
				extra_node.visible = state == "Current"


func _set_path_list_visible(room: DioramaRoom, paths: Array[NodePath], visible: bool) -> void:
	for path in paths:
		if path.is_empty():
			continue
		var node := room.get_node_or_null(path) as Node3D
		if node != null:
			node.visible = visible


func _update_current_room_count() -> void:
	current_room_count = 0
	if continuous_spatial_units:
		return
	for room in _rooms:
		if String(room.get_meta(&"visibility_state", "Hidden")) == "Current":
			current_room_count += 1
	if current_room_count > 1:
		push_error("Current Room Count > 1")


func _update_camera_owner() -> void:
	if presentation_mode == "Dialogue":
		camera_owner = "Dialogue"
	elif presentation_mode == "Event":
		camera_owner = "Event"
	elif overview_enabled:
		camera_owner = "Overview"
	elif (active_portal != null and active_portal.has_camera_control()) or camera_transition_active:
		camera_owner = "Portal"
	else:
		camera_owner = "Shot"


func _lock_exploration_input(locked: bool) -> void:
	_input_locked = locked
	if player != null and player.has_method("set_input_enabled"):
		player.set_input_enabled(not locked)
	if camera_rig != null:
		camera_rig.set_manual_input_enabled(not locked)


func _schedule_unlock(duration: float) -> void:
	_unlock_after_restore = true
	_unlock_timer = maxf(duration, 0.0)


func _update_input_unlock(delta: float) -> void:
	if not _unlock_after_restore:
		return
	_unlock_timer -= delta
	if _unlock_timer <= 0.0:
		_unlock_after_restore = false
		_lock_exploration_input(false)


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
	var handled: Dictionary = {}
	for room in _rooms:
		for node in _occlusion_candidates_for_room(room):
			if node == null or handled.has(node):
				continue
			handled[node] = true
			var target_alpha := 1.0
			if not overview_enabled and _node_should_fade_for_camera(room, node):
				target_alpha = room.occlusion_fade_alpha
				occluder_count += 1
				occluder_names.append(node.name)
			_set_node_alpha(node, target_alpha, delta)


func _occlusion_candidates_for_room(room: DioramaRoom) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if room == null:
		return result
	for path in room.occlusion_fade_paths:
		var node := room.get_node_or_null(path) as Node3D
		if node != null and not _is_structural_occlusion_exempt(node):
			result.append(node)
	for path in room.cutaway_walls:
		var node := room.get_node_or_null(path) as Node3D
		if node != null and not _is_structural_occlusion_exempt(node):
			result.append(node)
	for group_name in [&"camera_occluder", &"foreground_occluder", &"cuttable_wall", &"roof_segment"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if not (node is Node3D):
				continue
			if room.is_ancestor_of(node) and not _is_structural_occlusion_exempt(node):
				result.append(node as Node3D)
	return result


func _is_structural_occlusion_exempt(node: Node) -> bool:
	return node.is_in_group(&"structural_always_visible") or node.is_in_group(&"door_threshold")


func _node_should_fade_for_camera(room: DioramaRoom, node: Node3D) -> bool:
	if _is_structural_occlusion_exempt(node) or node.is_in_group(&"far_wall"):
		return false
	var yaw_bucket := _camera_yaw_bucket()
	if (
		(yaw_bucket == 0 and node.is_in_group(&"near_wall_yaw_0"))
		or (yaw_bucket == 1 and node.is_in_group(&"near_wall_yaw_1"))
		or (yaw_bucket == 2 and node.is_in_group(&"near_wall_yaw_2"))
	):
		return true
	if node.is_in_group(&"roof_segment"):
		return yaw_bucket != 2
	var line_distance := _planar_distance_to_camera_line(node.global_position)
	var player_distance := Vector2(
		player.global_position.x - node.global_position.x,
		player.global_position.z - node.global_position.z
	).length()
	var radius := maxf(room.occlusion_fade_radius, 1.35)
	if node.is_in_group(&"cuttable_wall"):
		radius = maxf(radius, 2.25)
	return line_distance <= radius * 0.42 or player_distance <= radius * 0.72


func _camera_yaw_bucket() -> int:
	var yaw := camera_rig.yaw_degrees if camera_rig != null else 42.0
	if yaw < 30.0:
		return 0
	if yaw < 66.0:
		return 1
	return 2


func _planar_distance_to_camera_line(point: Vector3) -> float:
	if camera_rig == null or player == null:
		return INF
	var a := Vector2(camera_rig.global_position.x, camera_rig.global_position.z)
	var focus := camera_rig.current_focus_position() if camera_rig.has_method("current_focus_position") else player.global_position
	var b := Vector2(focus.x, focus.z)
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

	var material := _fade_material_cache.get(mesh) as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		if original_material is StandardMaterial3D:
			var standard := original_material as StandardMaterial3D
			material.albedo_color = standard.albedo_color
			material.roughness = standard.roughness
			material.metallic = standard.metallic
			material.normal_enabled = standard.normal_enabled
			material.normal_texture = standard.normal_texture
			material.albedo_texture = standard.albedo_texture
		else:
			material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = maxf(material.roughness, 0.65)
		_fade_material_cache[mesh] = material
	material.albedo_color.a = alpha
	mesh.material_override = material
