extends Node3D

const ROOM_SCRIPT := preload("res://scripts/diorama_room.gd")
const PLAYER_SCRIPT := preload("res://scripts/diorama_player.gd")
const CAMERA_RIG_SCRIPT := preload("res://scripts/diorama_camera_rig.gd")
const ROOM_MANAGER_SCRIPT := preload("res://scripts/diorama_room_manager.gd")
const DIRECTOR_SCRIPT := preload("res://scripts/shot_director.gd")
const PORTAL_SCRIPT := preload("res://scripts/room_portal_3d.gd")
const SHOT_SCRIPT := preload("res://scripts/camera_shot_profile.gd")
const CAMERA_ZONE_SCRIPT := preload("res://scripts/camera_zone_3d.gd")
const DIALOGUE_ANCHOR_SCRIPT := preload("res://scripts/dialogue_anchor_3d.gd")
const DIALOGUE_MANAGER_SCRIPT := preload("res://scripts/dialogue_manager.gd")
const TRANSITION_OVERLAY_SCRIPT := preload("res://scripts/transition_overlay.gd")
const DOOR_STATE_SCRIPT := preload("res://scripts/door_state_3d.gd")

const FLOOR_THICKNESS := 0.16
const WALL_THICKNESS := 0.24
const LOW_WALL_HEIGHT := 1.05
const ROOM_WALL_HEIGHT := 2.75
const HALL_WALL_HEIGHT := 4.00
const REFERENCE_HUMAN_HEIGHT := 1.75
const PLAYER_RADIUS := 0.34
const PLAYER_HEIGHT := 1.75
const PLAYER_START := Vector3(-8.65, 0.08, -4.95)

var _mat_cache: Dictionary = {}
var _architecture_root: Node3D
var _zones_root: Node3D
var _interactions_root: Node3D
var _npcs_root: Node3D
var _story_triggers_root: Node3D
var _camera_system_root: Node3D
var _rooms_root: Node3D
var _portals_root: Node3D
var _player: DioramaPlayer
var _camera_rig: DioramaCameraRig
var _manager: DioramaRoomManager
var _director
var _dialogue_manager
var _transition_overlay
var _camera_zones_root: Node3D
var _dialogue_anchors_root: Node3D
var _debug_label: Label
var _collision_debug_root: Node3D
var _boundary_debug_root: Node3D
var _shot_debug_root: Node3D
var _scale_debug_root: Node3D
var _hall_before_state: Node3D
var _hall_after_state: Node3D
var _hall_after_accident := false
var _show_boundaries := false
var _show_collision_debug := false
var _show_shot_debug := false
var _show_occlusion_debug := false
var _show_scale_debug := false
var _last_safe_position := PLAYER_START
var _minimum_player_y := 999.0
var _marker_nodes: Array[Marker3D] = []
var _threshold_markers: Array[Marker3D] = []
var _portal_nodes: Array[Node] = []
var _rooms_by_id: Dictionary = {}
var _dialogue_anchors: Dictionary = {}
var _furnace_sequence_running := false
var _ear_room_door
var _ear_room_door_prompt: Label3D

var _auto_right := false
var _auto_right_elapsed := 0.0
var _auto_right_seconds := 10.0
var _auto_route := false
var _auto_route_index := 0
var _auto_route_wait := 0.0
var _auto_route_waypoints: Array[Vector3] = []
var _auto_test := false
var _auto_portal_test := false
var _auto_route_test := false
var _auto_corridor_garden_test := false
var _auto_tree_occlusion_test := false
var _auto_wall_visibility_test := false
var _auto_wall_expansion_state_test := false
var _auto_collision_regression_test := false
var _auto_scale_clearance_test := false
var _auto_door_clearance_test := false
var _auto_interaction_clearance_test := false
var _auto_camera_controls_test := false
var _auto_dialogue_test := false
var _auto_transition_overlay_test := false
var _auto_furnace_event_test := false
var _auto_ear_room_corridor_continuity_test := false
var _auto_garden_porch_continuity_test := false
var _auto_cremation_hall_spatial_unit_test := false
var _auto_portal_no_whole_room_visibility_switch_test := false
var _auto_camera_state_across_threshold_test := false
var _auto_single_active_camera_test := false
var _auto_door_state_and_visibility_test := false
var _auto_occlusion_rotation_regression_test := false
var _auto_same_unit_portal_logic_only_test := false
var _auto_interior_camera_policy_test := false
var _auto_dynamic_occlusion_rotation_test := false
var _auto_adjacent_preview_disabled_test := false
var _auto_door_interaction_collision_test := false
var _auto_lighting_continuity_test := false
var _auto_spatial_connection_test := false
var _auto_round_trip_regression_test := false
var _auto_architecture_layer_test := false
var _auto_unit_a_structure_test := false
var _auto_unit_b_structure_test := false
var _auto_unit_c_structure_test := false
var _auto_camera_focus_preserve_test := false
var _auto_cutaway_material_cache_test := false
var _auto_light_ratio_immediate_test := false
var _auto_garden_return_video := false
var _auto_wall_expansion_video := false
var _auto_scale_review_video := false
var _auto_unit_a_reference_video := false
var _auto_speed_override := -1.0
var _auto_unit_a_reference_elapsed := 0.0
var _auto_unit_a_reference_phase := 0
var _auto_unit_a_reference_waypoints: Array[Vector3] = []
var _auto_unit_a_reference_index := 0
var _auto_test_cases: Array = []
var _auto_test_index := -1
var _auto_test_target := Vector3.ZERO
var _auto_test_room := StringName()
var _auto_test_elapsed := 0.0
var _auto_test_stuck_time := 0.0
var _auto_test_best_distance := INF
var _auto_test_failed := false
var _auto_test_path: Array[Vector3] = []
var _auto_test_path_index := 0
var _auto_portal_cases: Array = []
var _auto_portal_index := -1
var _auto_portal_target := Vector3.ZERO
var _auto_portal_expected_room := StringName()
var _auto_portal_expected_portal := StringName()
var _auto_portal_expected_shot := StringName()
var _auto_portal_expected_state := StringName()
var _auto_portal_expected_blend := 0.0
var _auto_portal_elapsed := 0.0
var _auto_portal_verify_wait := 0.0
var _auto_portal_stuck_time := 0.0
var _auto_portal_best_distance := INF
var _auto_portal_failed := false
var _auto_sequence_name := ""
var _auto_sequence_waypoints: Array[Vector3] = []
var _auto_sequence_index := -1
var _auto_sequence_wait := 0.0
var _auto_sequence_finish_wait := -1.0
var _auto_sequence_elapsed := 0.0
var _auto_sequence_stuck_time := 0.0
var _auto_sequence_best_distance := INF
var _auto_sequence_failed := false
var _auto_sequence_expected_room := StringName()
var _auto_sequence_expected_shot := StringName()
var _auto_sequence_timeout := 35.0
var _auto_sequence_seen_occluder := false
var _auto_sequence_min_tree_alpha := 1.0
var _auto_sequence_tree_restored := false
var _auto_sequence_max_camera_step := 0.0
var _auto_sequence_last_camera_position := Vector3.ZERO
var _auto_sequence_has_camera_position := false
var _test_metric_elapsed := 0.0
var _test_metric_last_room := StringName()
var _test_metric_room_flip_times: Array[float] = []
var _capture_dir := ""
var _capture_name := ""
var _capture_frames_remaining := -1


func _ready() -> void:
	if has_node("Rooms"):
		return
	_read_automation_env()
	_build_stage()
	_start_automation()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_minimum_player_y = minf(_minimum_player_y, _player.global_position.y)
	if _player.is_on_floor() and _player.global_position.y > -0.25:
		_last_safe_position = _player.global_position
	if _player.global_position.y < -2.0:
		print("FallRecoveryArea: restoring player from ", _player.global_position, " to ", _last_safe_position)
		_set_player_position(_last_safe_position + Vector3(0.0, 0.08, 0.0))


func _process(delta: float) -> void:
	_update_ear_room_door()
	_update_automation(delta)
	_reapply_hall_state_when_current()
	_update_debug_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_E:
		_try_interaction()
		get_viewport().set_input_as_handled()
		return

	match key_event.keycode:
		KEY_F5:
			_show_boundaries = not _show_boundaries
			if _boundary_debug_root != null:
				_boundary_debug_root.visible = _show_boundaries
			get_viewport().set_input_as_handled()
		KEY_F6:
			_set_hall_accident_state(not _hall_after_accident)
			get_viewport().set_input_as_handled()
		KEY_F7:
			_show_collision_debug = not _show_collision_debug
			if _collision_debug_root != null:
				_collision_debug_root.visible = _show_collision_debug
			get_viewport().set_input_as_handled()
		KEY_F8:
			_show_shot_debug = not _show_shot_debug
			if _shot_debug_root != null:
				_shot_debug_root.visible = _show_shot_debug
			get_viewport().set_input_as_handled()
		KEY_F9:
			if _director != null:
				_director.set_overview_enabled(not _director.overview_enabled)
			get_viewport().set_input_as_handled()
		KEY_F10:
			_show_occlusion_debug = not _show_occlusion_debug
			get_viewport().set_input_as_handled()
		KEY_F11:
			_show_scale_debug = not _show_scale_debug
			if _scale_debug_root != null:
				_scale_debug_root.visible = _show_scale_debug
			get_viewport().set_input_as_handled()


func _build_stage() -> void:
	add_child(_make_world_environment())
	add_child(_make_global_light())

	_collision_debug_root = Node3D.new()
	_collision_debug_root.name = "CollisionDebug"
	_collision_debug_root.visible = false
	add_child(_collision_debug_root)

	_boundary_debug_root = Node3D.new()
	_boundary_debug_root.name = "RoomBoundaryDebug"
	_boundary_debug_root.visible = false
	add_child(_boundary_debug_root)

	_shot_debug_root = Node3D.new()
	_shot_debug_root.name = "ShotAnchorDeadZoneDebug"
	_shot_debug_root.visible = false
	add_child(_shot_debug_root)

	_scale_debug_root = Node3D.new()
	_scale_debug_root.name = "ScaleDebug"
	_scale_debug_root.visible = false
	add_child(_scale_debug_root)

	_architecture_root = Node3D.new()
	_architecture_root.name = "Architecture"
	add_child(_architecture_root)
	for unit_name in ["Unit_A_DormWing", "Unit_B_CourtyardApproach", "Unit_C_CremationBuilding", "SharedThresholds"]:
		_architecture_root.add_child(_make_group(unit_name))

	_zones_root = Node3D.new()
	_zones_root.name = "Zones"
	add_child(_zones_root)
	_rooms_root = _zones_root

	_interactions_root = Node3D.new()
	_interactions_root.name = "Interactions"
	add_child(_interactions_root)

	_npcs_root = Node3D.new()
	_npcs_root.name = "NPCs"
	add_child(_npcs_root)

	_story_triggers_root = Node3D.new()
	_story_triggers_root.name = "StoryTriggers"
	add_child(_story_triggers_root)

	_camera_system_root = Node3D.new()
	_camera_system_root.name = "CameraSystem"
	add_child(_camera_system_root)

	_portals_root = Node3D.new()
	_portals_root.name = "Portals"
	_story_triggers_root.add_child(_portals_root)

	_camera_zones_root = Node3D.new()
	_camera_zones_root.name = "CameraZones"
	_camera_system_root.add_child(_camera_zones_root)

	_dialogue_anchors_root = Node3D.new()
	_dialogue_anchors_root.name = "DialogueAnchors"
	_story_triggers_root.add_child(_dialogue_anchors_root)

	_build_ear_room()
	_build_rear_dorm_corridor()
	_build_small_garden()
	_build_crossroad()
	_build_cremation_hall_entrance()
	_build_cremation_hall_interior()
	_build_portals()
	_build_camera_zones()
	_build_dialogue_anchors()
	_build_shot_debug_visuals()
	_build_scale_debug_visuals()

	_player = _make_player()
	add_child(_player)

	_camera_rig = _make_camera_rig()
	add_child(_camera_rig)

	_manager = ROOM_MANAGER_SCRIPT.new() as DioramaRoomManager
	_manager.name = "RoomManager"
	_manager.player = _player
	_manager.camera_rig = _camera_rig
	_manager.rooms_root = _rooms_root
	_manager.portals_root = _portals_root
	_manager.world_environment = get_node("WorldEnvironment") as WorldEnvironment
	_manager.use_internal_camera_updates = false
	add_child(_manager)

	_transition_overlay = TRANSITION_OVERLAY_SCRIPT.new()
	_transition_overlay.name = "TransitionOverlay"
	add_child(_transition_overlay)

	_director = DIRECTOR_SCRIPT.new()
	_director.name = "ShotDirector"
	_director.rooms_root = _rooms_root
	_director.room_manager = _manager
	_director.camera_rig = _camera_rig
	_director.player = _player
	_director.transition_overlay = _transition_overlay
	add_child(_director)

	_dialogue_manager = DIALOGUE_MANAGER_SCRIPT.new()
	_dialogue_manager.name = "DialogueManager"
	_dialogue_manager.shot_director = _director
	add_child(_dialogue_manager)

	_debug_label = _make_debug_ui()
	_set_hall_accident_state(false)
	if not _any_automation_requested():
		call_deferred("_play_opening_fade")


func _make_world_environment() -> WorldEnvironment:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.016, 0.017)
	env.ambient_light_energy = 0.54
	world_environment.environment = env
	return world_environment


func _make_global_light() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.name = "GlobalSoftKeyLight"
	light.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	light.light_energy = 0.78
	light.light_color = Color(0.88, 0.90, 0.84)
	light.shadow_enabled = false
	return light


func _create_room(
	room_name: String,
	center: Vector3,
	size: Vector2,
	active_on_start: bool,
	camera_size: float,
	camera_transition_duration: float,
	camera_target_offset: Vector3,
	camera_distance: float,
	camera_center_weight: float,
	previous_id: StringName,
	next_id: StringName,
	light_range: float,
	light_energy: float
) -> DioramaRoom:
	var room := ROOM_SCRIPT.new() as DioramaRoom
	room.name = "%sZone" % room_name
	room.room_id = StringName(room_name)
	room.spatial_unit_id = _spatial_unit_id_for_room(room.room_id)
	room.active_on_start = active_on_start
	room.room_size = size
	room.camera_size = camera_size
	room.camera_transition_duration = camera_transition_duration
	room.camera_target_offset = camera_target_offset
	room.camera_distance = camera_distance
	room.camera_room_center_weight = camera_center_weight
	room.previous_neighbor_id = previous_id
	room.next_neighbor_id = next_id

	var center_marker := Marker3D.new()
	center_marker.name = "Center"
	center_marker.position = center
	room.add_child(center_marker)

	var visuals := _make_group("Visuals")
	visuals.add_child(_make_group("Floor"))
	visuals.add_child(_make_group("MainWalls"))
	visuals.add_child(_make_group("TransitionWalls"))
	visuals.add_child(_make_group("Props"))
	visuals.add_child(_make_group("DecorativeElements"))
	room.add_child(visuals)

	var collisions := _make_group("Collisions")
	collisions.add_child(_make_group("FloorCollision"))
	collisions.add_child(_make_group("VisibleWallCollisions"))
	collisions.add_child(_make_group("HiddenBoundaryCollisions"))
	collisions.add_child(_make_group("PropCollisions"))
	room.add_child(collisions)

	room.add_child(_make_group("SpawnPoints"))
	room.add_child(_make_group("Exits"))
	room.add_child(_make_group("InteractionMarkers"))

	var trigger := Area3D.new()
	trigger.name = "TriggerArea"
	trigger.position = Vector3(center.x, 1.0, center.z)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var trigger_shape := CollisionShape3D.new()
	trigger_shape.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size.x, 2.6, size.y)
	trigger_shape.shape = box_shape
	trigger.add_child(trigger_shape)
	room.add_child(trigger)

	var camera_anchor := Marker3D.new()
	camera_anchor.name = "CameraAnchor"
	camera_anchor.position = center
	room.add_child(camera_anchor)

	var lights := _make_group("Lights")
	var light := OmniLight3D.new()
	light.name = "RoomKeyLight"
	light.position = center + Vector3(-0.75, 4.0, -0.9)
	light.omni_range = light_range
	light.light_energy = light_energy
	light.light_color = Color(0.78, 0.82, 0.76)
	light.shadow_enabled = true
	lights.add_child(light)
	room.add_child(lights)

	var visibility := _make_group("VisibilityGroups")
	visibility.add_child(_make_group("Current"))
	room.add_child(visibility)

	_rooms_root.add_child(room)
	_rooms_by_id[room_name] = room
	return room


func _spatial_unit_id_for_room(room_id: StringName) -> StringName:
	match room_id:
		&"EarRoom", &"RearDormCorridor":
			return &"Unit_A_EarRoom_RearCorridor"
		&"SmallGarden", &"Crossroad", &"CremationHallEntrance":
			return &"Unit_B_Garden_Crossroad_Porch"
		&"CremationHallInterior":
			return &"Unit_C_Entrance_Hall_WorkArea"
	return &"Unit_Unassigned"


func _make_group(group_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	return group


func _ensure_child_group(parent: Node3D, group_name: String) -> Node3D:
	var existing := parent.get_node_or_null(group_name) as Node3D
	if existing != null:
		return existing
	var group := _make_group(group_name)
	parent.add_child(group)
	return group


func _ensure_path_group(parent: Node3D, group_path: String) -> Node3D:
	var current := parent
	for part in group_path.split("/", false):
		current = _ensure_child_group(current, part)
	return current


func _arch_group(unit_name: String, group_path: String) -> Node3D:
	if _architecture_root == null:
		return null
	var unit := _architecture_root.get_node_or_null(unit_name) as Node3D
	if unit == null:
		unit = _make_group(unit_name)
		_architecture_root.add_child(unit)
	return _ensure_path_group(unit, group_path)


func _add_shot_profile(
	room: DioramaRoom,
	shot_id: StringName,
	camera_size: float,
	transition_duration: float,
	target_offset: Vector3,
	camera_distance: float,
	center_weight: float,
	dead_zone: Vector2,
	lookahead_distance: float
) -> Resource:
	var profile := SHOT_SCRIPT.new()
	profile.shot_id = shot_id
	profile.orthographic_size = camera_size
	profile.transition_duration = transition_duration
	profile.base_target_offset = target_offset
	profile.camera_distance = camera_distance
	profile.room_center_weight = clampf(center_weight, 0.0, 0.92)
	profile.dead_zone_width = dead_zone.x
	profile.dead_zone_height = dead_zone.y
	profile.forward_look_ahead = minf(lookahead_distance, 0.40)
	room.shot_profiles.append(profile)
	return profile


func _build_ear_room() -> void:
	var room := _create_room(
		"EarRoom",
		Vector3(-8.62, 0.0, -4.55),
		Vector2(3.75, 3.70),
		true,
		5.00,
		0.40,
		Vector3(0.02, 0.0, -0.22),
		10.3,
		0.84,
		&"",
		&"RearDormCorridor",
		5.2,
		1.05
	)
	var floor := _arch_group("Unit_A_DormWing", "Floors")
	var walls := _arch_group("Unit_A_DormWing", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_A_EarRoomDoor")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _arch_group("Unit_A_DormWing", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_A_DormWing", "Collisions/Walls")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "DormWing_EarRoomFloor_ContinuousPlankField", Vector3(3.70, FLOOR_THICKNESS, 3.68), Vector3(-8.62, -0.08, -4.55), Color(0.62, 0.63, 0.59), false)
	_add_box(floor, floor_collision, "DormWing_EarRoomDoor_FloorBlend", Vector3(1.30, FLOOR_THICKNESS, 0.54), Vector3(-8.60, -0.08, -2.72), Color(0.60, 0.61, 0.57), false)
	for i in range(5):
		var plank_z := -6.08 + float(i) * 0.70
		_add_box(floor, null, "DormWing_EarRoom_PlankSeam_%d" % i, Vector3(3.50, 0.018, 0.035), Vector3(-8.62, 0.012, plank_z), Color(0.43, 0.45, 0.42), false)

	var west := _add_box(walls, wall_collision, "DormWing_EarRoomWestCutawayWall", Vector3(WALL_THICKNESS, 2.38, 3.52), Vector3(-10.48, 1.19, -4.62), Color(0.70, 0.71, 0.67))
	var north := _add_box(walls, wall_collision, "DormWing_EarRoomBackWall_Far", Vector3(3.72, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-8.62, ROOM_WALL_HEIGHT * 0.5, -6.42), Color(0.72, 0.73, 0.69))
	var east := _add_box(walls, wall_collision, "DormWing_EarRoomEastReturnCutawayWall", Vector3(WALL_THICKNESS, 2.46, 3.16), Vector3(-6.76, 1.23, -4.84), Color(0.70, 0.71, 0.67))
	var corridor_cut_wall_height := 0.82
	var wall_left := _add_box(walls, wall_collision, "DormWing_ContinuousCorridorWall_LeftRun", Vector3(1.20, corridor_cut_wall_height, WALL_THICKNESS), Vector3(-9.88, corridor_cut_wall_height * 0.5, -2.65), Color(0.70, 0.71, 0.67))
	var wall_right := _add_box(walls, wall_collision, "DormWing_ContinuousCorridorWall_RightRun", Vector3(8.00, corridor_cut_wall_height, WALL_THICKNESS), Vector3(-3.98, corridor_cut_wall_height * 0.5, -2.65), Color(0.70, 0.71, 0.67))
	var left_jamb := _add_box(transition, wall_collision, "DormWing_EarRoomDoorFrame_LeftJamb", Vector3(0.18, 2.26, 0.34), Vector3(-9.25, 1.13, -2.60), Color(0.58, 0.58, 0.54), false)
	var right_jamb := _add_box(transition, wall_collision, "DormWing_EarRoomDoorFrame_RightJamb", Vector3(0.18, 2.26, 0.34), Vector3(-7.96, 1.13, -2.60), Color(0.58, 0.58, 0.54), false)
	var lintel := _add_box(transition, null, "DormWing_EarRoomDoor_Lintel", Vector3(1.46, 0.36, 0.34), Vector3(-8.60, 2.36, -2.60), Color(0.62, 0.63, 0.59), false)
	var threshold := _add_box(transition, floor_collision, "DormWing_EarRoomDoor_Threshold", Vector3(1.34, FLOOR_THICKNESS, 0.72), Vector3(-8.60, -0.08, -2.36), Color(0.48, 0.50, 0.46), false)
	_ear_room_door = _build_ear_room_door(transition)

	_add_box(props, prop_collision, "EarRoom_NarrowBed", Vector3(1.95, 0.46, 0.86), Vector3(-9.45, 0.23, -5.58), Color(0.76, 0.75, 0.69))
	_add_box(props, null, "EarRoom_BedPillow", Vector3(0.54, 0.18, 0.46), Vector3(-10.00, 0.55, -5.58), Color(0.83, 0.82, 0.77), false)
	_add_box(props, prop_collision, "EarRoom_WorkDesk", Vector3(1.08, 0.74, 0.68), Vector3(-7.36, 0.37, -5.28), Color(0.56, 0.54, 0.47))
	_add_box(props, prop_collision, "EarRoom_Chair", Vector3(0.42, 0.72, 0.42), Vector3(-7.42, 0.36, -4.62), Color(0.50, 0.49, 0.43))
	_add_box(props, null, "EarRoom_DutyNoticeOnBackWall", Vector3(1.12, 0.66, 0.06), Vector3(-8.62, 1.50, -6.28), Color(0.43, 0.46, 0.42), false)
	_add_box(props, null, "EarRoom_DoorSidePoster", Vector3(0.72, 0.58, 0.06), Vector3(-7.32, 1.48, -2.78), Color(0.46, 0.44, 0.38), false)
	_add_box(props, null, "EarRoom_ClutterByDoor", Vector3(0.44, 0.11, 0.28), Vector3(-8.08, 0.06, -3.12), Color(0.40, 0.38, 0.33), false)

	room.main_walls = [room.get_path_to(north)]
	room.cutaway_walls = [room.get_path_to(west), room.get_path_to(east)]
	room.transition_walls = [room.get_path_to(wall_left), room.get_path_to(wall_right), room.get_path_to(left_jamb), room.get_path_to(right_jamb), room.get_path_to(lintel), room.get_path_to(threshold)]
	room.default_shot_id = &"Shot_EarRoom"
	_add_shot_profile(room, &"Shot_EarRoom", 5.00, 0.40, Vector3(0.02, 0.0, -0.22), 10.3, 0.88, Vector2(0.22, 0.18), 0.12)

	_add_marker(room, "SpawnPoints", "Spawn_EarRoom_FromCorridor", PLAYER_START)
	_add_marker(room, "Exits", "Exit_EarRoom_ToCorridor", Vector3(-8.60, 0.08, -2.38))
	_add_transition(room, "EarRoom_ToCorridor", Vector3(-8.60, 0.08, -3.03), Vector3(-8.60, 0.08, -2.50), Vector3(-8.60, 0.08, -1.78))
	_add_marker(room, "InteractionMarkers", "BedMarker", Vector3(-9.55, 0.08, -5.18))
	_add_marker(room, "InteractionMarkers", "DeskMarker", Vector3(-7.35, 0.08, -4.94))
	_add_marker(room, "InteractionMarkers", "EarRoomDoorMarker", Vector3(-8.60, 0.08, -2.98))


func _build_rear_dorm_corridor() -> void:
	var room := _create_room(
		"RearDormCorridor",
		Vector3(-5.12, 0.0, -1.08),
		Vector2(12.0, 2.30),
		false,
		5.00,
		0.42,
		Vector3(0.04, 0.0, -0.12),
		10.3,
		0.72,
		&"EarRoom",
		&"SmallGarden",
		5.4,
		0.92
	)
	var floor := _arch_group("Unit_A_DormWing", "Floors")
	var walls := _arch_group("Unit_A_DormWing", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_A_CorridorGardenThreshold")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _arch_group("Unit_A_DormWing", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_A_DormWing", "Collisions/Walls")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "DormWing_RearCorridor_Floor_ContinuousSidePassage", Vector3(12.05, FLOOR_THICKNESS, 2.56), Vector3(-5.10, -0.08, -1.36), Color(0.61, 0.62, 0.58), false)
	_add_box(floor, floor_collision, "DormWing_RearCorridor_DoorInteriorFlush", Vector3(1.40, FLOOR_THICKNESS, 0.48), Vector3(-8.60, -0.08, -2.06), Color(0.58, 0.60, 0.56), false)
	_add_box(floor, floor_collision, "DormWing_RearCorridor_GardenApproachKeptLocal", Vector3(2.10, FLOOR_THICKNESS, 1.18), Vector3(0.05, -0.08, -0.38), Color(0.58, 0.60, 0.56), false)
	for i in range(9):
		var plank_x := -10.24 + float(i) * 1.28
		_add_box(floor, null, "DormWing_RearCorridor_PlankBreak_%d" % i, Vector3(0.035, 0.018, 2.34), Vector3(plank_x, 0.012, -1.36), Color(0.43, 0.45, 0.42), false)

	var south_left := _add_box(walls, wall_collision, "DormWing_RearCorridor_LowCutawayRail_Left", Vector3(4.32, 0.78, WALL_THICKNESS), Vector3(-7.90, 0.39, -0.15), Color(0.56, 0.59, 0.55))
	var south_mid := _add_box(walls, wall_collision, "DormWing_RearCorridor_LowCutawayRail_Mid", Vector3(3.10, 0.72, WALL_THICKNESS), Vector3(-3.08, 0.36, -0.15), Color(0.56, 0.59, 0.55))
	var west := _add_box(walls, wall_collision, "DormWing_RearCorridor_WestEndWall", Vector3(WALL_THICKNESS, 2.40, 2.24), Vector3(-11.10, 1.20, -1.32), Color(0.68, 0.69, 0.65))
	_add_hidden_collision(hidden_collision, "RearCorridor_EastEndHiddenBoundary", Vector3(WALL_THICKNESS, 1.8, 1.55), Vector3(1.15, 0.90, -1.05))
	_add_box(transition, null, "DormWing_GardenExit_KeptDimBeam", Vector3(1.92, 0.20, 0.14), Vector3(0.05, 2.12, 0.18), Color(0.50, 0.52, 0.49), false)

	for i in range(4):
		var x := -7.60 + float(i) * 2.30
		_add_box(props, null, "RearCorridor_HighWindow_%d" % i, Vector3(0.90, 0.34, 0.06), Vector3(x, 1.76, -2.50), Color(0.42, 0.45, 0.45), false)
	_add_box(props, null, "RearCorridor_Radiator", Vector3(0.88, 0.58, 0.16), Vector3(-4.55, 0.34, -2.48), Color(0.55, 0.56, 0.52), false)
	_add_box(props, null, "RearCorridor_DutyBoard", Vector3(1.18, 0.68, 0.08), Vector3(-2.95, 1.28, -2.49), Color(0.43, 0.47, 0.43), false)
	_add_box(props, prop_collision, "RearCorridor_NarrowLedgerTable", Vector3(0.88, 0.76, 0.22), Vector3(-1.15, 0.38, -2.38), Color(0.55, 0.53, 0.47))

	var shared_left := find_child("DormWing_ContinuousCorridorWall_LeftRun", true, false) as Node3D
	var shared_right := find_child("DormWing_ContinuousCorridorWall_RightRun", true, false) as Node3D
	room.main_walls = []
	if shared_left != null:
		room.main_walls.append(room.get_path_to(shared_left))
	if shared_right != null:
		room.main_walls.append(room.get_path_to(shared_right))
	room.cutaway_walls = [room.get_path_to(south_left), room.get_path_to(south_mid)]
	room.transition_walls = [room.get_path_to(west)]
	room.default_shot_id = &"Shot_RearCorridor"
	_add_shot_profile(room, &"Shot_RearCorridor", 5.00, 0.42, Vector3(0.03, 0.0, -0.12), 10.3, 0.74, Vector2(0.30, 0.22), 0.14)

	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromEarRoom", Vector3(-8.60, 0.08, -1.28))
	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromGarden", Vector3(0.10, 0.08, -0.42))
	_add_marker(room, "Exits", "Exit_Corridor_ToEarRoom", Vector3(-8.60, 0.08, -2.02))
	_add_marker(room, "Exits", "Exit_Corridor_ToGarden", Vector3(0.08, 0.08, 0.32))
	_add_transition(room, "Corridor_ToGarden", Vector3(-0.25, 0.08, -0.32), Vector3(0.08, 0.08, 0.22), Vector3(0.38, 0.08, 0.74))
	_add_marker(room, "InteractionMarkers", "DutyBoardMarker", Vector3(-2.95, 0.08, -2.18))
	_add_marker(room, "InteractionMarkers", "LedgerMarker", Vector3(-1.15, 0.08, -2.08))


func _build_small_garden() -> void:
	var room := _create_room(
		"SmallGarden",
		Vector3(2.35, 0.0, 4.20),
		Vector2(9.8, 11.4),
		false,
		9.8,
		0.80,
		Vector3(0.08, 0.0, 0.10),
		19.2,
		0.54,
		&"RearDormCorridor",
		&"Crossroad",
		10.0,
		1.03
	)
	var floor := _arch_group("Unit_B_CourtyardApproach", "Floors")
	var walls := _arch_group("Unit_B_CourtyardApproach", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_B_CourtyardGates")
	var props := _group(room, "Visuals/Props")
	var deco := _group(room, "Visuals/DecorativeElements")
	var floor_collision := _arch_group("Unit_B_CourtyardApproach", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_B_CourtyardApproach", "Collisions/Walls")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "Courtyard_CorridorWalkoutApron", Vector3(3.35, FLOOR_THICKNESS, 2.18), Vector3(0.42, -0.08, 1.12), Color(0.59, 0.61, 0.58), false)
	_add_box(floor, floor_collision, "Courtyard_LowBasin_TreePaving", Vector3(7.25, FLOOR_THICKNESS, 6.80), Vector3(2.55, -0.08, 5.00), Color(0.60, 0.63, 0.58), false)
	_add_box(floor, floor_collision, "Courtyard_WestDrainEdgeFloor", Vector3(1.52, FLOOR_THICKNESS, 5.90), Vector3(-1.35, -0.08, 5.55), Color(0.54, 0.57, 0.53), false)
	_add_box(floor, floor_collision, "Courtyard_SouthApproachFan", Vector3(5.80, FLOOR_THICKNESS, 2.55), Vector3(4.55, -0.08, 8.10), Color(0.57, 0.60, 0.56), false)
	_add_box(floor, floor_collision, "Courtyard_EastDoglegPath", Vector3(1.72, FLOOR_THICKNESS, 4.10), Vector3(6.55, -0.08, 4.50), Color(0.56, 0.59, 0.55), false)

	var north_left := _add_box(walls, wall_collision, "Courtyard_DormRetainingWall_Left", Vector3(1.78, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(-1.66, LOW_WALL_HEIGHT * 0.5, -1.50), Color(0.56, 0.59, 0.55))
	var north_right := _add_box(walls, wall_collision, "Courtyard_DormRetainingWall_Right", Vector3(5.35, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(4.50, LOW_WALL_HEIGHT * 0.5, -1.50), Color(0.56, 0.59, 0.55))
	var west_south := _add_box(walls, wall_collision, "Courtyard_WestOldBoundaryWall_NearCutaway", Vector3(WALL_THICKNESS, 1.55, 8.80), Vector3(-2.55, 0.78, 5.50), Color(0.54, 0.57, 0.53))
	var south := _add_box(walls, wall_collision, "Courtyard_SouthRetainingWall_NearCutaway", Vector3(5.95, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(2.10, LOW_WALL_HEIGHT * 0.5, 9.90), Color(0.56, 0.59, 0.55))
	var east_n := _add_box(walls, wall_collision, "Courtyard_OfficeBackWall_WindowRun", Vector3(WALL_THICKNESS, 3.20, 4.25), Vector3(7.25, 1.60, 0.18), Color(0.58, 0.61, 0.58))
	var east_s := _add_box(walls, wall_collision, "Courtyard_OfficeServiceReturnWall", Vector3(WALL_THICKNESS, 2.15, 2.95), Vector3(7.25, 1.08, 7.98), Color(0.56, 0.59, 0.55))
	_add_hidden_collision(hidden_collision, "Garden_EastBoundaryCollision", Vector3(WALL_THICKNESS, 1.0, 0.95), Vector3(7.28, 0.50, 5.25))
	_add_hidden_collision(hidden_collision, "Garden_SouthEdgeHiddenBoundary", Vector3(9.90, 1.15, WALL_THICKNESS), Vector3(2.35, 0.58, 10.05))
	_add_hidden_collision(hidden_collision, "Garden_WestEdgeHiddenBoundary", Vector3(WALL_THICKNESS, 1.15, 8.90), Vector3(-2.68, 0.58, 5.50))
	_add_hidden_collision(hidden_collision, "Garden_SouthWestCornerHiddenBoundary", Vector3(0.85, 1.15, 0.85), Vector3(-2.28, 0.58, 9.62))
	_add_box(transition, null, "Courtyard_CorridorGate_HeadBeam", Vector3(1.92, 0.28, 0.16), Vector3(0.20, 2.15, 0.45), Color(0.54, 0.56, 0.52), false)
	_add_box(transition, null, "Courtyard_DoglegThreshold_StoneLip", Vector3(0.58, 0.08, 1.70), Vector3(6.62, 0.04, 3.45), Color(0.48, 0.50, 0.47), false)

	_add_box(props, prop_collision, "Garden_StarfruitTree_TreePlanterBase", Vector3(1.95, 0.34, 1.95), Vector3(3.28, 0.17, 5.05), Color(0.51, 0.54, 0.50))
	var tree := _make_group("StarfruitTree")
	deco.add_child(tree)
	_add_cylinder(tree, null, "Garden_StarfruitTree_Trunk", 0.24, 2.10, Vector3(3.28, 1.05, 5.05), Color(0.52, 0.50, 0.44))
	var far_canopy := _add_sphere(tree, "Garden_StarfruitTree_FarCanopy", Vector3(3.62, 3.28, 5.48), Vector3(1.92, 0.78, 1.78), Color(0.75, 0.78, 0.72))
	var near_canopy := _add_sphere(tree, "Garden_StarfruitTree_NearCanopy", Vector3(2.46, 2.92, 4.58), Vector3(1.30, 0.54, 1.14), Color(0.71, 0.75, 0.68))
	var low_branches := _add_sphere(tree, "Garden_StarfruitTree_LowBranches", Vector3(2.18, 2.20, 4.24), Vector3(0.78, 0.28, 0.68), Color(0.69, 0.73, 0.66))
	near_canopy.add_to_group(&"camera_occluder")
	low_branches.add_to_group(&"camera_occluder")
	_add_collision_body(prop_collision, "Garden_StarfruitTree_TreeCollision", Vector3(1.70, 1.32, 1.70), Vector3(3.28, 0.66, 5.05), Color(0.92, 0.28, 0.20, 0.24))
	_add_box(props, prop_collision, "Garden_Bench", Vector3(1.60, 0.46, 0.48), Vector3(0.25, 0.23, 8.18), Color(0.55, 0.53, 0.46))
	_add_box(props, prop_collision, "Garden_WestPlanter", Vector3(0.66, 0.42, 3.70), Vector3(-1.35, 0.21, 4.80), Color(0.44, 0.52, 0.45))
	_add_box(props, prop_collision, "Garden_EastPlanter", Vector3(0.66, 0.42, 3.20), Vector3(6.32, 0.21, 7.12), Color(0.44, 0.52, 0.45))
	_add_box(props, prop_collision, "Garden_WaterTrough", Vector3(1.45, 0.52, 0.62), Vector3(5.35, 0.26, 9.00), Color(0.42, 0.50, 0.50))
	_add_box(props, null, "Garden_DrainageChannel", Vector3(6.80, 0.05, 0.16), Vector3(2.35, 0.03, 9.35), Color(0.30, 0.36, 0.34), false)
	_add_box(props, null, "Garden_LockedOfficeDoorHint", Vector3(0.08, 1.90, 0.92), Vector3(7.14, 0.95, 1.05), Color(0.38, 0.40, 0.38), false)
	_add_box(props, null, "Courtyard_OfficeHighWindow_A", Vector3(0.08, 0.45, 0.92), Vector3(7.12, 1.95, -0.05), Color(0.42, 0.46, 0.45), false)
	_add_box(props, null, "Courtyard_OfficeHighWindow_B", Vector3(0.08, 0.45, 0.92), Vector3(7.12, 1.95, 2.25), Color(0.42, 0.46, 0.45), false)

	room.main_walls = [room.get_path_to(north_left), room.get_path_to(north_right), room.get_path_to(east_n)]
	room.cutaway_walls = [room.get_path_to(south), room.get_path_to(west_south)]
	room.transition_walls = [room.get_path_to(east_s)]
	room.occlusion_fade_paths = [room.get_path_to(far_canopy), room.get_path_to(near_canopy), room.get_path_to(low_branches)]
	room.occlusion_fade_radius = 3.25
	room.occlusion_fade_alpha = 0.22
	room.default_shot_id = &"Shot_SmallGarden"
	_add_shot_profile(room, &"Shot_SmallGarden", 11.0, 0.70, Vector3(0.12, 0.0, 0.18), 21.0, 0.14, Vector2(0.58, 0.45), 0.55)

	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCorridor", Vector3(0.45, 0.08, 1.25))
	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCrossroad", Vector3(6.15, 0.08, 3.45))
	_add_marker(room, "Exits", "Exit_Garden_ToCorridor", Vector3(0.28, 0.08, 0.68))
	_add_marker(room, "Exits", "Exit_Garden_ToCrossroad", Vector3(6.65, 0.08, 3.45))
	_add_transition(room, "Garden_ToCrossroad", Vector3(5.65, 0.08, 3.45), Vector3(6.55, 0.08, 3.45), Vector3(7.10, 0.08, 3.20))
	_add_marker(room, "InteractionMarkers", "CarambolaTreeMarker", Vector3(2.90, 0.08, 4.45))
	_add_marker(room, "InteractionMarkers", "BenchMarker", Vector3(1.05, 0.08, 6.28))
	_add_marker(room, "InteractionMarkers", "LockedOfficeMarker", Vector3(6.45, 0.08, 1.05))


func _build_crossroad() -> void:
	var room := _create_room(
		"Crossroad",
		Vector3(8.05, 0.0, 3.45),
		Vector2(3.0, 3.2),
		false,
		6.2,
		0.55,
		Vector3(0.08, 0.0, -0.08),
		14.4,
		0.54,
		&"SmallGarden",
		&"CremationHallEntrance",
		6.4,
		0.90
	)
	var floor := _arch_group("Unit_B_CourtyardApproach", "Floors")
	var walls := _arch_group("Unit_B_CourtyardApproach", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_B_DoglegToCremation")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _arch_group("Unit_B_CourtyardApproach", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_B_CourtyardApproach", "Collisions/Walls")

	_add_box(floor, floor_collision, "Courtyard_Dogleg_NorthMouthSlab", Vector3(1.02, FLOOR_THICKNESS, 1.75), Vector3(6.96, -0.08, 3.45), Color(0.54, 0.57, 0.53), false)
	_add_box(floor, floor_collision, "Courtyard_Dogleg_TurnPaving", Vector3(2.10, FLOOR_THICKNESS, 2.42), Vector3(8.03, -0.08, 3.42), Color(0.57, 0.59, 0.55), false)
	_add_box(floor, floor_collision, "Courtyard_Dogleg_PorchMouthSlab", Vector3(1.20, FLOOR_THICKNESS, 1.62), Vector3(9.32, -0.08, 3.08), Color(0.54, 0.57, 0.53), false)
	var garden_return := _add_box(walls, wall_collision, "Courtyard_Dogleg_GardenReturnWall", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 0.98), Vector3(7.22, ROOM_WALL_HEIGHT * 0.5, 2.18), Color(0.55, 0.58, 0.54))
	var turn_wall := _add_box(walls, wall_collision, "Courtyard_Dogleg_OfficeCornerWall_Far", Vector3(2.35, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(8.22, ROOM_WALL_HEIGHT * 0.5, 1.88), Color(0.55, 0.58, 0.54))
	var near_cut := _add_box(walls, wall_collision, "Courtyard_Dogleg_LowGuideWall_NearCutaway", Vector3(2.28, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(8.30, LOW_WALL_HEIGHT * 0.5, 5.02), Color(0.52, 0.55, 0.52))
	var guide_wall := _add_box(transition, wall_collision, "Courtyard_Dogleg_CremationOuterGuideWall", Vector3(1.30, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(8.78, ROOM_WALL_HEIGHT * 0.5, 4.58), Color(0.58, 0.60, 0.56))
	var porch_pier_n := _add_box(transition, wall_collision, "Courtyard_Dogleg_PorchOuterNorthPier", Vector3(0.34, 2.35, 0.68), Vector3(9.50, 1.17, 2.05), Color(0.58, 0.60, 0.56))
	var porch_pier_s := _add_box(transition, wall_collision, "Courtyard_Dogleg_PorchOuterSouthPier", Vector3(0.34, 2.35, 0.68), Vector3(9.50, 1.17, 4.05), Color(0.58, 0.60, 0.56))
	_add_box(props, null, "Crossroad_DrainageChannel_Turn", Vector3(2.15, 0.05, 0.14), Vector3(7.95, 0.03, 4.38), Color(0.30, 0.35, 0.33), false)
	_add_box(props, null, "Crossroad_WorkAreaSignBoard", Vector3(0.86, 0.62, 0.08), Vector3(8.62, 1.05, 2.04), Color(0.44, 0.45, 0.40), false)

	room.main_walls = [room.get_path_to(garden_return), room.get_path_to(turn_wall), room.get_path_to(porch_pier_n)]
	room.cutaway_walls = [room.get_path_to(near_cut), room.get_path_to(guide_wall)]
	room.transition_walls = [room.get_path_to(porch_pier_n), room.get_path_to(porch_pier_s)]
	room.default_shot_id = &"Shot_CremationApproach"
	_add_shot_profile(room, &"Shot_CremationApproach", 7.35, 0.52, Vector3(0.30, 0.0, -0.18), 16.0, 0.42, Vector2(0.70, 0.52), 0.85)

	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromGarden", Vector3(6.88, 0.08, 3.45))
	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromCremationEntrance", Vector3(9.35, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_Crossroad_ToGarden", Vector3(6.58, 0.08, 3.45))
	_add_marker(room, "Exits", "Exit_Crossroad_ToCremationEntrance", Vector3(9.60, 0.08, 3.05))
	_add_transition(room, "Crossroad_ToCremationEntrance", Vector3(8.70, 0.08, 3.25), Vector3(9.50, 0.08, 3.05), Vector3(9.92, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "WorkAreaSignMarker", Vector3(8.62, 0.08, 2.18))


func _build_cremation_hall_entrance() -> void:
	var room := _create_room(
		"CremationHallEntrance",
		Vector3(10.25, 0.0, 3.05),
		Vector2(3.2, 3.4),
		false,
		6.3,
		0.60,
		Vector3(0.10, 0.0, -0.02),
		14.7,
		0.52,
		&"Crossroad",
		&"CremationHallInterior",
		6.8,
		0.98
	)
	var floor := _arch_group("Unit_C_CremationBuilding", "Floors")
	var walls := _arch_group("Unit_C_CremationBuilding", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_C_OuterDoorway")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _arch_group("Unit_C_CremationBuilding", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_C_CremationBuilding", "Collisions/Walls")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")

	_add_box(floor, floor_collision, "CremationBuilding_OuterStepBroad", Vector3(1.70, 0.14, 1.85), Vector3(8.86, 0.02, 3.05), Color(0.48, 0.50, 0.47), false)
	_add_box(floor, floor_collision, "CremationBuilding_PorchApron_Integrated", Vector3(3.40, FLOOR_THICKNESS, 3.35), Vector3(10.28, -0.08, 3.05), Color(0.57, 0.58, 0.55), false)
	_add_box(floor, floor_collision, "CremationBuilding_OuterDoorSill", Vector3(0.88, FLOOR_THICKNESS, 1.62), Vector3(11.72, -0.08, 3.05), Color(0.47, 0.49, 0.46), false)
	var north := _add_box(walls, wall_collision, "CremationBuilding_PorchNorthReturnWall", Vector3(3.2, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(10.25, ROOM_WALL_HEIGHT * 0.5, 1.35), Color(0.66, 0.67, 0.63))
	var south := _add_box(walls, wall_collision, "CremationBuilding_PorchSouthReturnWall_NearCutaway", Vector3(3.2, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(10.25, ROOM_WALL_HEIGHT * 0.5, 4.75), Color(0.66, 0.67, 0.63))
	var outer_wall_n := _add_box(walls, wall_collision, "CremationBuilding_CourtyardFacade_NorthPier", Vector3(0.42, 3.15, 0.72), Vector3(8.78, 1.57, 2.00), Color(0.62, 0.63, 0.60))
	var outer_wall_s := _add_box(walls, wall_collision, "CremationBuilding_CourtyardFacade_SouthPier", Vector3(0.42, 3.15, 0.72), Vector3(8.78, 1.57, 4.10), Color(0.62, 0.63, 0.60))
	var hall_pier_n := _add_box(transition, wall_collision, "CremationBuilding_HallDoor_LeftJamb", Vector3(0.58, ROOM_WALL_HEIGHT, 0.70), Vector3(11.66, ROOM_WALL_HEIGHT * 0.5, 1.95), Color(0.62, 0.63, 0.60))
	var hall_pier_s := _add_box(transition, wall_collision, "CremationBuilding_HallDoor_RightJamb", Vector3(0.58, ROOM_WALL_HEIGHT, 0.70), Vector3(11.66, ROOM_WALL_HEIGHT * 0.5, 4.15), Color(0.62, 0.63, 0.60))
	_add_box(transition, null, "CremationBuilding_HallDoor_Lintel", Vector3(0.58, 0.34, 2.90), Vector3(11.66, 2.58, 3.05), Color(0.62, 0.63, 0.60), false)
	_add_box(transition, null, "CremationBuilding_HallDoor_WallThickness", Vector3(0.82, 2.45, 0.10), Vector3(11.42, 1.22, 3.05), Color(0.56, 0.57, 0.54), false)
	_add_hidden_collision(hidden_collision, "CremationEntrance_NorthBoundaryCollision", Vector3(1.15, 1.6, WALL_THICKNESS), Vector3(8.95, 0.80, 1.35))
	_add_hidden_collision(hidden_collision, "CremationEntrance_SouthBoundaryCollision", Vector3(1.15, 1.6, WALL_THICKNESS), Vector3(8.95, 0.80, 4.75))
	_add_box(props, null, "CremationEntrance_DoorPlaque", Vector3(0.08, 0.44, 0.80), Vector3(11.40, 1.34, 1.52), Color(0.42, 0.43, 0.38), false)

	room.main_walls = [room.get_path_to(north), room.get_path_to(outer_wall_n), room.get_path_to(hall_pier_n)]
	room.cutaway_walls = [room.get_path_to(south), room.get_path_to(outer_wall_s)]
	room.transition_walls = [room.get_path_to(outer_wall_n), room.get_path_to(hall_pier_n), room.get_path_to(hall_pier_s)]
	room.default_shot_id = &"Shot_CremationApproach"
	_add_shot_profile(room, &"Shot_CremationApproach", 7.35, 0.52, Vector3(0.24, 0.0, -0.14), 16.0, 0.42, Vector2(0.70, 0.52), 0.85)

	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromCrossroad", Vector3(9.55, 0.08, 3.05))
	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromHall", Vector3(11.38, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_CremationEntrance_ToCrossroad", Vector3(9.08, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_CremationEntrance_ToHall", Vector3(11.72, 0.08, 3.05))
	_add_transition(room, "CremationEntrance_ToHall", Vector3(10.92, 0.08, 3.05), Vector3(11.66, 0.08, 3.05), Vector3(12.22, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "CremationDoorPlaqueMarker", Vector3(11.28, 0.08, 1.72))


func _build_cremation_hall_interior() -> void:
	var room := _create_room(
		"CremationHallInterior",
		Vector3(16.55, 0.0, 3.45),
		Vector2(9.2, 11.0),
		false,
		10.2,
		0.75,
		Vector3(-0.18, 0.0, 0.08),
		21.2,
		0.52,
		&"CremationHallEntrance",
		&"",
		10.5,
		1.13
	)
	var floor := _arch_group("Unit_C_CremationBuilding", "Floors")
	var walls := _arch_group("Unit_C_CremationBuilding", "Walls")
	var transition := _arch_group("SharedThresholds", "Unit_C_HallDoorway")
	var props := _group(room, "Visuals/Props")
	var deco := _group(room, "Visuals/DecorativeElements")
	var floor_collision := _arch_group("Unit_C_CremationBuilding", "Collisions/Floors")
	var wall_collision := _arch_group("Unit_C_CremationBuilding", "Collisions/Walls")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	var shared := _make_group("Shared")
	var before := _make_group("BeforeState")
	var after := _make_group("AfterState")
	room.add_child(shared)
	room.add_child(before)
	room.add_child(after)
	_hall_before_state = before
	_hall_after_state = after

	_add_box(floor, floor_collision, "CremationBuilding_EntryBufferSlab", Vector3(2.30, FLOOR_THICKNESS, 2.45), Vector3(12.85, -0.08, 3.05), Color(0.53, 0.54, 0.51), false)
	_add_box(floor, floor_collision, "CremationBuilding_WorkBayCentralSlab", Vector3(5.45, FLOOR_THICKNESS, 6.25), Vector3(15.72, -0.08, 4.65), Color(0.56, 0.57, 0.54), false)
	_add_box(floor, floor_collision, "CremationBuilding_FurnaceLaneSlab", Vector3(4.80, FLOOR_THICKNESS, 3.15), Vector3(17.18, -0.08, 0.85), Color(0.55, 0.56, 0.53), false)
	_add_box(floor, floor_collision, "CremationBuilding_SideEquipmentPlatform", Vector3(2.85, FLOOR_THICKNESS, 6.35), Vector3(19.38, -0.08, 4.10), Color(0.52, 0.53, 0.50), false)
	_add_box(floor, floor_collision, "CremationBuilding_DrainServiceStrip", Vector3(6.80, FLOOR_THICKNESS, 1.16), Vector3(15.95, -0.08, 7.20), Color(0.51, 0.53, 0.50), false)
	var north := _add_box(walls, wall_collision, "CremationHall_FurnaceFunctionalWall", Vector3(9.2, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(16.55, HALL_WALL_HEIGHT * 0.5, -2.05), Color(0.69, 0.70, 0.67))
	var south := _add_box(walls, wall_collision, "CremationHall_SouthCutawayWall_NearCutaway", Vector3(8.25, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(16.78, HALL_WALL_HEIGHT * 0.5, 8.95), Color(0.69, 0.70, 0.67))
	var east := _add_box(walls, wall_collision, "CremationHall_EquipmentSideWall", Vector3(WALL_THICKNESS, 3.20, 6.40), Vector3(21.15, 1.60, 1.30), Color(0.69, 0.70, 0.67))
	var west_n := _add_box(transition, wall_collision, "CremationHall_EntranceWall_NorthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 4.25), Vector3(11.95, HALL_WALL_HEIGHT * 0.5, 0.08), Color(0.69, 0.70, 0.67))
	var west_s := _add_box(transition, wall_collision, "CremationHall_EntranceWall_SouthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 5.05), Vector3(11.95, HALL_WALL_HEIGHT * 0.5, 6.42), Color(0.69, 0.70, 0.67))
	_add_box(transition, null, "CremationHall_EntranceDoorFrame", Vector3(0.20, 2.45, 1.70), Vector3(12.12, 1.22, 3.05), Color(0.52, 0.53, 0.50), false)

	_add_box(shared, null, "CremationHall_DrainageChannel", Vector3(6.30, 0.06, 0.18), Vector3(15.55, 0.03, 6.95), Color(0.28, 0.34, 0.32), false)
	_add_box(shared, prop_collision, "CremationHall_MortuaryTable", Vector3(2.12, 0.82, 0.78), Vector3(14.35, 0.41, 3.75), Color(0.54, 0.54, 0.49))
	_add_box(shared, prop_collision, "CremationHall_FurnaceBody", Vector3(2.20, 2.60, 2.90), Vector3(17.55, 1.30, -0.40), Color(0.58, 0.59, 0.56))
	_add_box(shared, null, "CremationHall_FurnaceDoor", Vector3(1.05, 1.10, 0.12), Vector3(17.55, 1.05, 1.08), Color(0.22, 0.23, 0.21), false)
	_add_box(shared, prop_collision, "CremationHall_FurnaceServicePlatform", Vector3(2.65, 0.18, 0.72), Vector3(17.55, 0.09, 1.72), Color(0.48, 0.50, 0.47))
	_add_cylinder(shared, null, "CremationHall_Chimney", 0.24, 2.15, Vector3(17.55, 3.42, -0.58), Color(0.50, 0.51, 0.48))
	_add_cylinder(shared, null, "CremationHall_SidePipe_Left", 0.08, 1.62, Vector3(16.30, 1.82, -0.80), Color(0.47, 0.48, 0.45))
	_add_cylinder(shared, null, "CremationHall_SidePipe_Right", 0.08, 1.62, Vector3(18.80, 1.82, -0.80), Color(0.47, 0.48, 0.45))
	_add_box(shared, prop_collision, "CremationHall_WorkTable", Vector3(1.80, 0.86, 0.72), Vector3(13.55, 0.43, 6.50), Color(0.52, 0.50, 0.44))
	_add_box(shared, prop_collision, "CremationHall_WristbandRegister", Vector3(0.78, 0.88, 0.46), Vector3(13.02, 0.44, 5.62), Color(0.50, 0.49, 0.43))
	_add_box(shared, null, "CremationHall_WristbandTray", Vector3(0.48, 0.06, 0.24), Vector3(13.02, 0.91, 5.62), Color(0.30, 0.31, 0.29), false)
	_add_box(shared, prop_collision, "CremationHall_ControlEquipment", Vector3(1.12, 1.05, 0.72), Vector3(20.45, 0.52, 0.82), Color(0.55, 0.56, 0.52))
	_add_box(shared, null, "CremationHall_ControlPanel", Vector3(0.09, 0.92, 1.05), Vector3(21.02, 1.18, 0.82), Color(0.42, 0.44, 0.40), false)
	_add_box(shared, null, "CremationHall_SideWorkRouteMark", Vector3(0.18, 0.04, 5.80), Vector3(18.20, 0.04, 4.80), Color(0.32, 0.36, 0.34), false)
	_add_capsule(shared, "CremationHall_LaoZhangNPC", Vector3(13.15, 0.05, 2.20), Color(0.70, 0.70, 0.66), 0.28, REFERENCE_HUMAN_HEIGHT)

	_add_box(before, null, "CremationHall_CoveredBody", Vector3(1.62, 0.25, 0.48), Vector3(14.35, 0.88, 3.75), Color(0.82, 0.82, 0.78), false)
	_add_box(before, null, "CremationHall_FurnaceDoorClosed", Vector3(1.14, 1.10, 0.12), Vector3(17.55, 1.05, 1.16), Color(0.24, 0.25, 0.23), false)

	_add_box(after, null, "CremationHall_WhiteClothFallen", Vector3(1.48, 0.05, 0.82), Vector3(13.70, 0.03, 4.58), Color(0.82, 0.82, 0.78), false)
	_add_box(after, null, "CremationHall_FurnaceDoorOpen", Vector3(0.42, 1.10, 0.12), Vector3(16.92, 1.05, 1.24), Color(0.18, 0.19, 0.17), false)
	var accident_light := OmniLight3D.new()
	accident_light.name = "AccidentColdLeakLight"
	accident_light.position = Vector3(15.85, 3.25, 4.60)
	accident_light.omni_range = 4.0
	accident_light.light_energy = 0.0
	accident_light.light_color = Color(0.62, 0.75, 0.82)
	after.add_child(accident_light)

	room.main_walls = [room.get_path_to(north), room.get_path_to(east)]
	room.cutaway_walls = [room.get_path_to(south), room.get_path_to(west_s)]
	room.transition_walls = [room.get_path_to(west_n)]
	room.default_shot_id = &"Shot_CremationHall"
	_add_shot_profile(room, &"Shot_CremationHall", 11.4, 0.68, Vector3(-0.02, 0.0, 0.34), 22.0, 0.40, Vector2(0.92, 0.70), 0.75)

	_add_marker(room, "SpawnPoints", "Spawn_Hall_FromEntrance", Vector3(12.32, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_Hall_ToEntrance", Vector3(11.72, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "FurnaceMarker", Vector3(17.55, 0.08, 2.70))
	_add_marker(room, "InteractionMarkers", "BodyTableMarker", Vector3(14.35, 0.08, 4.65))
	_add_marker(room, "InteractionMarkers", "WristbandRegisterMarker", Vector3(13.02, 0.08, 5.15))
	_add_marker(room, "InteractionMarkers", "Trigger_FurnaceAccident", Vector3(16.95, 0.08, 2.70))
	_add_marker(room, "InteractionMarkers", "DrainageMarker", Vector3(15.55, 0.08, 6.95))


func _group(room: DioramaRoom, path: String) -> Node3D:
	return room.get_node(path) as Node3D


func _add_marker(room: DioramaRoom, group_name: String, marker_name: String, pos: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = pos
	var group := room.get_node(group_name) as Node3D
	group.add_child(marker)
	_marker_nodes.append(marker)
	return marker


func _add_transition(room: DioramaRoom, transition_name: String, approach_pos: Vector3, threshold_pos: Vector3, entered_pos: Vector3) -> void:
	var exits := room.get_node("Exits") as Node3D
	var group := Node3D.new()
	group.name = transition_name
	exits.add_child(group)
	group.add_child(_make_trigger_area("ApproachTrigger", approach_pos, Vector3(1.35, 1.5, 1.35)))
	var threshold := Marker3D.new()
	threshold.name = "ThresholdMarker"
	threshold.position = threshold_pos
	group.add_child(threshold)
	_marker_nodes.append(threshold)
	_threshold_markers.append(threshold)
	group.add_child(_make_trigger_area("EnteredTrigger", entered_pos, Vector3(1.20, 1.5, 1.20)))


func _build_ear_room_door(parent: Node3D):
	var door = DOOR_STATE_SCRIPT.new()
	door.name = "EarRoom_Door_ToCorridor"
	door.position = Vector3(-9.14, 0.0, -2.58)
	door.closed_yaw_degrees = 0.0
	door.open_yaw_degrees = -92.0
	door.animation_duration = 0.36

	var pivot := Node3D.new()
	pivot.name = "DoorPivot"
	door.add_child(pivot)

	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeafMesh"
	var leaf_mesh := BoxMesh.new()
	leaf_mesh.size = Vector3(1.04, 2.08, 0.06)
	leaf.mesh = leaf_mesh
	leaf.position = Vector3(0.52, 1.04, 0.0)
	leaf.material_override = _standard_material(Color(0.40, 0.36, 0.30))
	pivot.add_child(leaf)

	var collision_body := StaticBody3D.new()
	collision_body.name = "DoorCollision"
	collision_body.position = Vector3(0.52, 1.04, 0.0)
	collision_body.collision_layer = 1
	collision_body.collision_mask = 1
	var collision_shape := CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.04, 2.08, 0.08)
	collision_shape.shape = shape
	collision_body.add_child(collision_shape)
	pivot.add_child(collision_body)

	door.pivot_path = door.get_path_to(pivot)
	door.leaf_path = door.get_path_to(leaf)
	door.collision_shape_path = door.get_path_to(collision_shape)
	door.door_state = DOOR_STATE_SCRIPT.CLOSED
	parent.add_child(door)
	_ear_room_door_prompt = _add_scale_label(parent, "EarRoom_DoorPrompt", "E Open Door", Vector3(-8.58, 2.36, -2.30))
	_ear_room_door_prompt.visible = false
	_add_debug_box(_collision_debug_root, "EarRoom_DoorLeaf_Collision_Debug", shape.size, Vector3(-8.62, 1.04, -2.58), Color(0.92, 0.28, 0.20, 0.24))
	return door


func _build_camera_zones() -> void:
	if _camera_zones_root == null:
		return
	_add_camera_zone(&"EarRoom", Vector3(-8.62, 0.0, -4.55), 5.00, 4.6, 6.8, 24.0, 62.0)
	_add_camera_zone(&"RearDormCorridor", Vector3(-5.12, 0.0, -1.08), 5.00, 4.6, 6.8, 22.0, 68.0)
	_add_camera_zone(&"SmallGarden", Vector3(2.35, 0.0, 4.20), 10.2, 7.2, 14.4, 4.0, 92.0)
	_add_camera_zone(&"Crossroad", Vector3(8.05, 0.0, 3.45), 9.8, 7.0, 13.4, 12.0, 82.0)
	_add_camera_zone(&"CremationHallEntrance", Vector3(10.25, 0.0, 3.05), 9.8, 7.0, 13.4, 12.0, 82.0)
	_add_camera_zone(&"CremationHallInterior", Vector3(16.55, 0.0, 3.45), 11.2, 7.8, 15.2, 10.0, 74.0)


func _add_camera_zone(zone_id: StringName, preferred_focus: Vector3, preferred_zoom: float, min_zoom: float, max_zoom: float, yaw_min: float, yaw_max: float) -> void:
	var zone = CAMERA_ZONE_SCRIPT.new()
	zone.name = "%s_CameraZone" % String(zone_id)
	zone.zone_id = zone_id
	zone.preferred_focus = preferred_focus
	zone.preferred_zoom = preferred_zoom
	zone.min_zoom = min_zoom
	zone.max_zoom = max_zoom
	zone.yaw_min = yaw_min
	zone.yaw_max = yaw_max
	zone.pan_soft_limit = 3.5
	zone.pan_hard_limit = 5.6
	zone.camera_policy = CAMERA_RIG_SCRIPT.CHARACTER_FOLLOW_INTERIOR
	zone.composition_hint = Vector3.ZERO
	_camera_zones_root.add_child(zone)


func _build_dialogue_anchors() -> void:
	if _dialogue_anchors_root == null:
		return
	_add_dialogue_anchor(&"XiaoWu_Corridor", Vector3(-5.15, 0.10, -1.00), 42.0, 7.8, 16.8)
	_add_dialogue_anchor(&"LaoZhang_Hall", Vector3(14.95, 0.10, 3.05), 38.0, 10.2, 20.0)
	_add_dialogue_anchor(&"FurnaceDoor_Voice", Vector3(17.25, 0.14, 1.22), 34.0, 8.2, 18.2)
	_add_dialogue_anchor(&"FurnaceAccident_After", Vector3(16.20, 0.14, 4.45), 34.0, 9.4, 19.0)


func _add_dialogue_anchor(anchor_id: StringName, pos: Vector3, yaw: float, zoom: float, camera_distance: float) -> Node3D:
	var anchor = DIALOGUE_ANCHOR_SCRIPT.new()
	anchor.name = String(anchor_id)
	anchor.anchor_id = anchor_id
	anchor.position = pos
	anchor.yaw = yaw
	anchor.zoom = zoom
	anchor.camera_distance = camera_distance
	_dialogue_anchors_root.add_child(anchor)
	_dialogue_anchors[String(anchor_id)] = anchor
	return anchor


func _dialogue_anchor(anchor_id: StringName) -> Node3D:
	return _dialogue_anchors.get(String(anchor_id), null) as Node3D


func _build_portals() -> void:
	_add_portal("Portal_EarRoom_Corridor", &"EarRoom", &"RearDormCorridor", &"Shot_EarRoom", &"Shot_RearCorridor", Vector3(-8.60, 1.10, -2.45), Vector3(0.0, 0.0, 1.0), Vector3(1.18, 2.20, 2.20))
	_add_portal("Portal_Corridor_Garden", &"RearDormCorridor", &"SmallGarden", &"Shot_RearCorridor", &"Shot_SmallGarden", Vector3(0.16, 1.10, 0.50), Vector3(0.0, 0.0, 1.0), Vector3(1.95, 2.20, 2.50))
	_add_portal("Portal_Garden_Crossroad", &"SmallGarden", &"Crossroad", &"Shot_SmallGarden", &"Shot_CremationApproach", Vector3(7.25, 1.10, 3.45), Vector3(1.0, 0.0, 0.0), Vector3(2.20, 2.20, 1.75))
	_add_portal("Portal_Crossroad_CremationEntrance", &"Crossroad", &"CremationHallEntrance", &"Shot_CremationApproach", &"Shot_CremationApproach", Vector3(9.50, 1.10, 3.05), Vector3(1.0, 0.0, 0.0), Vector3(2.10, 2.20, 1.55))
	_add_portal("Portal_CremationEntrance_Hall", &"CremationHallEntrance", &"CremationHallInterior", &"Shot_CremationApproach", &"Shot_CremationHall", Vector3(11.66, 1.10, 3.05), Vector3(1.0, 0.0, 0.0), Vector3(2.20, 2.35, 1.58))


func _build_shot_debug_visuals() -> void:
	if _shot_debug_root == null:
		return
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null:
			continue
		var anchor := room.get_node_or_null("CameraAnchor") as Marker3D
		var center_marker := room.get_node_or_null("Center") as Marker3D
		var anchor_pos := anchor.position if anchor != null else (center_marker.position if center_marker != null else Vector3.ZERO)
		_add_debug_box(_shot_debug_root, "%s_ShotAnchor" % room.name, Vector3(0.22, 0.22, 0.22), anchor_pos + Vector3(0.0, 0.22, 0.0), Color(1.0, 0.92, 0.22, 0.88))
		_add_debug_box(_shot_debug_root, "%s_DeadZone" % room.name, Vector3(room.get_camera_dead_zone().x * 2.0, 0.035, room.get_camera_dead_zone().y * 2.0), anchor_pos + Vector3(0.0, 0.04, 0.0), Color(0.25, 0.86, 1.0, 0.26))


func _build_scale_debug_visuals() -> void:
	if _scale_debug_root == null:
		return

	var grid := _make_group("OneMeterGrid")
	var humans := _make_group("ReferenceHuman_175cm")
	var cubes := _make_group("OneMeterCube")
	var labels := _make_group("DimensionLabels")
	_scale_debug_root.add_child(grid)
	_scale_debug_root.add_child(humans)
	_scale_debug_root.add_child(cubes)
	_scale_debug_root.add_child(labels)

	for x in range(-11, 19):
		var color := Color(0.28, 0.38, 0.42, 0.30)
		if x == 0:
			color = Color(0.34, 0.74, 0.86, 0.44)
		_add_debug_box(grid, "Grid_X_%02d" % (x + 20), Vector3(0.018, 0.018, 17.5), Vector3(float(x), 0.018, 1.8), color)
	for z in range(-7, 11):
		var color := Color(0.28, 0.38, 0.42, 0.30)
		if z == 0:
			color = Color(0.34, 0.74, 0.86, 0.44)
		_add_debug_box(grid, "Grid_Z_%02d" % (z + 20), Vector3(30.0, 0.018, 0.018), Vector3(3.5, 0.02, float(z)), color)

	var human_positions := {
		"EarRoom": Vector3(-9.78, 0.02, -3.58),
		"RearCorridor": Vector3(-3.85, 0.02, -0.55),
		"SmallGarden": Vector3(4.95, 0.02, 6.95),
		"Crossroad": Vector3(7.35, 0.02, 2.58),
		"CremationEntrance": Vector3(9.55, 0.02, 2.15),
		"CremationHall": Vector3(11.25, 0.02, 3.88)
	}
	for key in human_positions.keys():
		_add_capsule(humans, "%s_ReferenceHuman_175cm" % key, human_positions[key], Color(0.86, 0.78, 0.58), 0.24, REFERENCE_HUMAN_HEIGHT)

	_add_debug_box(cubes, "OneMeterCube_Box", Vector3.ONE, Vector3(-10.9, 0.50, -6.20), Color(0.95, 0.85, 0.24, 0.38))
	_add_scale_label(labels, "OneMeterCube_Label", "1 m cube", Vector3(-10.9, 1.18, -6.20))
	_add_scale_label(labels, "Human_Label", "Reference human 1.75 m", Vector3(-9.78, 1.95, -3.58))

	_add_scale_label(labels, "EarRoom_Dimensions", "Ear room 3.7 x 3.7 m / shared wall door cut", Vector3(-8.65, 0.08, -6.95))
	_add_scale_label(labels, "RearCorridor_Dimensions", "Side corridor 12.0 x 2.3 m / local interior view", Vector3(-5.10, 0.08, 0.55))
	_add_scale_label(labels, "SmallGarden_Dimensions", "Small garden 8.6 x 9.8 m / tree crown ~5.5 m", Vector3(2.95, 0.08, 9.65))
	_add_scale_label(labels, "Crossroad_Dimensions", "Crossroad turn 3.0 x 3.2 m / clear path 1.55 m", Vector3(7.55, 0.08, 5.15))
	_add_scale_label(labels, "CremationEntrance_Dimensions", "Entrance porch 3.2 x 3.4 m / industrial door 1.45 x 2.45 m", Vector3(9.60, 0.08, 5.45))
	_add_scale_label(labels, "CremationHall_Dimensions", "Cremation hall 9.2 x 11.0 m / furnace 2.2 x 3.0 x 2.6 m", Vector3(14.15, 0.08, 8.95))
	_add_scale_label(labels, "Grid_Label", "1 Godot unit = 1 metre", Vector3(-10.2, 0.08, -6.75))


func _add_scale_label(parent: Node3D, node_name: String, text: String, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = pos
	label.font_size = 52
	label.pixel_size = 0.006
	label.modulate = Color(0.90, 0.94, 0.84)
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.78)
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	return label


func _add_portal(
	portal_name: String,
	room_a_id: StringName,
	room_b_id: StringName,
	shot_a_id: StringName,
	shot_b_id: StringName,
	pos: Vector3,
	normal: Vector3,
	debug_size: Vector3
) -> Node:
	var portal := PORTAL_SCRIPT.new()
	portal.name = portal_name
	portal.position = pos
	portal.portal_id = StringName(portal_name)
	portal.room_a_id = room_a_id
	portal.room_b_id = room_b_id
	portal.shot_a_id = shot_a_id
	portal.shot_b_id = shot_b_id
	portal.presentation_mode = PORTAL_SCRIPT.LOGIC_ONLY
	portal.portal_normal = normal.normalized()
	portal.preview_distance = 2.2
	portal.settle_distance = 0.92
	portal.blend_distance = 1.8
	portal.portal_width = debug_size.x if absf(normal.z) > absf(normal.x) else debug_size.z

	var threshold := Marker3D.new()
	threshold.name = "ThresholdMarker"
	portal.add_child(threshold)
	_marker_nodes.append(threshold)
	_threshold_markers.append(threshold)

	portal.add_child(_make_group("ApproachAreaA"))
	portal.add_child(_make_group("ApproachAreaB"))
	portal.add_child(_make_group("CrossingArea"))
	portal.add_child(_make_group("SettleAreaA"))
	portal.add_child(_make_group("SettleAreaB"))
	portal.add_child(_make_group("DebugVisuals"))

	_portals_root.add_child(portal)
	_portal_nodes.append(portal)
	_add_debug_box(_boundary_debug_root, "%s_CrossingDebug" % portal_name, debug_size, pos, Color(0.20, 0.95, 0.55, 0.30))
	var settle_size := debug_size
	settle_size.x = maxf(settle_size.x, 0.30)
	settle_size.z = maxf(settle_size.z, 0.30)
	_add_debug_box(_boundary_debug_root, "%s_SettleADebug" % portal_name, settle_size * 0.55, pos - portal.portal_normal.normalized() * portal.settle_distance, Color(0.25, 0.45, 1.0, 0.24))
	_add_debug_box(_boundary_debug_root, "%s_SettleBDebug" % portal_name, settle_size * 0.55, pos + portal.portal_normal.normalized() * portal.settle_distance, Color(1.0, 0.75, 0.20, 0.24))
	return portal


func _make_trigger_area(area_name: String, pos: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.name = area_name
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	area.add_child(collision)
	return area


func _add_box(
	visual_parent: Node3D,
	collision_parent: Node3D,
	node_name: String,
	size: Vector3,
	pos: Vector3,
	color: Color,
	casts_shadow := true
) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = pos
	visual.material_override = _standard_material(color)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tag_presentation_groups(visual, node_name)
	visual_parent.add_child(visual)

	if collision_parent != null:
		_add_collision_body(collision_parent, "%s_Collision" % node_name, size, pos, Color(0.92, 0.28, 0.20, 0.24))

	return visual


func _tag_presentation_groups(visual: MeshInstance3D, node_name: String) -> void:
	var lower := node_name.to_lower()
	if lower.contains("threshold"):
		visual.add_to_group(&"door_threshold")
		visual.add_to_group(&"structural_always_visible")
		return
	if lower.contains("doorframe") or lower.contains("lintel") or lower.contains("pier") or lower.contains("jamb") or lower.contains("furnacefunctionalwall") or lower.contains("furnacedoor") or lower.contains("furnacebody"):
		visual.add_to_group(&"structural_always_visible")
		return
	if lower.contains("nearcutaway") or lower.contains("cutawaywall") or lower.contains("outerrailing") or lower.contains("lowwall"):
		visual.add_to_group(&"cuttable_wall")
		visual.add_to_group(&"foreground_occluder")
		if lower.contains("south") or lower.contains("outerrailing"):
			visual.add_to_group(&"near_wall_yaw_0")
		elif lower.contains("west"):
			visual.add_to_group(&"near_wall_yaw_1")
		else:
			visual.add_to_group(&"near_wall_yaw_2")
	if lower.contains("far") or lower.contains("backwall") or lower.contains("functionalwall"):
		visual.add_to_group(&"far_wall")


func _add_hidden_collision(collision_parent: Node3D, node_name: String, size: Vector3, pos: Vector3) -> void:
	_add_collision_body(collision_parent, node_name, size, pos, Color(0.25, 0.55, 1.00, 0.28), true)


func _add_collision_body(collision_parent: Node3D, node_name: String, size: Vector3, pos: Vector3, debug_color: Color, boundary_debug := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	collision_parent.add_child(body)

	_add_debug_box(_collision_debug_root, "%s_Debug" % node_name, size, pos, debug_color)
	if boundary_debug:
		_add_debug_box(_boundary_debug_root, "%s_BoundaryDebug" % node_name, size, pos, Color(0.25, 0.72, 1.0, 0.34))
	return body


func _add_debug_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color) -> void:
	if parent == null:
		return
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position = pos
	visual.material_override = _transparent_material(color)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)


func _add_cylinder(
	visual_parent: Node3D,
	collision_parent: Node3D,
	node_name: String,
	radius: float,
	height: float,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	visual.mesh = mesh
	visual.position = pos
	visual.material_override = _standard_material(color)
	visual_parent.add_child(visual)

	if collision_parent != null:
		var body := StaticBody3D.new()
		body.name = "%s_Collision" % node_name
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 1
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		body.add_child(collision)
		collision_parent.add_child(body)
	return visual


func _add_sphere(visual_parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	visual.mesh = mesh
	visual.position = pos
	visual.scale = scale_value
	visual.material_override = _standard_material(color)
	visual_parent.add_child(visual)
	return visual


func _add_capsule(visual_parent: Node3D, node_name: String, pos: Vector3, color: Color, radius: float, height: float) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	visual.mesh = mesh
	visual.position = pos + Vector3(0.0, height * 0.5, 0.0)
	visual.material_override = _standard_material(color)
	visual_parent.add_child(visual)
	return visual


func _make_player() -> DioramaPlayer:
	var player := PLAYER_SCRIPT.new() as DioramaPlayer
	player.name = "Player"
	player.position = PLAYER_START
	player.speed = 2.45

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = PLAYER_RADIUS
	shape.height = PLAYER_HEIGHT
	collision.shape = shape
	collision.position = Vector3(0.0, PLAYER_HEIGHT * 0.5, 0.0)
	player.add_child(collision)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Body"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.28
	mesh.height = PLAYER_HEIGHT
	mesh_instance.mesh = mesh
	mesh_instance.position = Vector3(0.0, PLAYER_HEIGHT * 0.5, 0.0)
	mesh_instance.material_override = _standard_material(Color(0.76, 0.74, 0.68))
	player.add_child(mesh_instance)

	var fill_light := OmniLight3D.new()
	fill_light.name = "PlayerSoftFill"
	fill_light.position = Vector3(0.0, 1.58, -0.18)
	fill_light.omni_range = 2.1
	fill_light.light_energy = 0.42
	fill_light.light_color = Color(0.92, 0.86, 0.72)
	fill_light.shadow_enabled = false
	fill_light.light_cull_mask = 1 << 19
	fill_light.set_meta(&"is_player_fill_light", true)
	player.add_child(fill_light)
	return player


func _make_camera_rig() -> DioramaCameraRig:
	var rig := CAMERA_RIG_SCRIPT.new() as DioramaCameraRig
	rig.name = "CameraRig"
	rig.fixed_rotation_degrees = Vector3(-36.6, 41.5, 0.0)
	rig.camera_distance = 16.0
	rig.follow_smoothing = 0.32
	rig.camera_size = 9.2
	rig.lock_camera_scale = true

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = rig.camera_size
	camera.near = 0.05
	camera.far = 100.0
	camera.current = true
	rig.camera = camera
	rig.add_child(camera)
	return rig


func _make_debug_ui() -> Label:
	var canvas := CanvasLayer.new()
	canvas.name = "DebugUI"
	var label := Label.new()
	label.name = "DebugLabel"
	label.position = Vector2(14.0, 12.0)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.86))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(label)
	add_child(canvas)
	return label


func _update_debug_ui() -> void:
	if _debug_label == null or _player == null:
		return
	var show_debug_text := _show_boundaries or _show_collision_debug or _show_shot_debug or _show_occlusion_debug
	_debug_label.visible = show_debug_text
	if not show_debug_text:
		return
	var room_name := "None"
	var previous := "None"
	var next := "None"
	var portal := "None"
	var portal_state := "None"
	var portal_room_a := "None"
	var portal_room_b := "None"
	var signed_distance := 0.0
	var lateral_distance := 0.0
	var blend_t := 0.0
	var visibility := "Hidden"
	var portal_is_engaged := false
	var portal_direction := 0
	if _manager != null and _manager.current_room != null:
		room_name = String(_manager.current_room.room_id)
		previous = String(_manager.current_room.previous_neighbor_id)
		next = String(_manager.current_room.next_neighbor_id)
		portal = String(_manager.current_portal_id)
		portal_state = String(_manager.current_portal_state)
		signed_distance = _manager.current_signed_distance
		blend_t = _manager.current_blend_t
		visibility = String(_manager.current_room.get_meta(&"visibility_state", "Unknown"))
		if _manager.active_portal != null and is_instance_valid(_manager.active_portal):
			portal_room_a = String(_manager.active_portal.room_a_id)
			portal_room_b = String(_manager.active_portal.room_b_id)
			lateral_distance = _manager.active_portal.lateral_distance
			portal_is_engaged = _manager.active_portal.is_engaged() if _manager.active_portal.has_method("is_engaged") else _manager.active_portal.has_camera_control()
			portal_direction = _manager.active_portal.portal_direction
	var camera_profile := "None"
	var camera_size := 0.0
	var shot_profile := "None"
	var move_direction := "Idle"
	var lookahead := Vector3.ZERO
	var dead_zone := "Idle"
	var camera_owner := "None"
	var occluders := "None"
	var visibility_owner := "None"
	var preview_room := "None"
	var previous_trace_room := "None"
	var camera_transition_t := 0.0
	var camera_transition_direction := 0
	var current_room_count := 0
	if _director != null and _director.active_room != null:
		camera_profile = String(_director.active_room.room_id)
		camera_size = _director.active_room.get_camera_size()
		shot_profile = String(_director.active_shot_id)
		move_direction = _director.movement_direction
		lookahead = _director.lookahead_offset
		dead_zone = _director.dead_zone_state
		camera_owner = _director.camera_owner
		occluders = ",".join(_director.occluder_names) if _director.occluder_count > 0 else "None"
		visibility_owner = String(_director.visibility_owner_id)
		preview_room = String(_director.preview_room_id)
		previous_trace_room = String(_director.previous_trace_room_id)
		camera_transition_t = _director.camera_transition_t
		camera_transition_direction = _director.camera_transition_direction
		current_room_count = _director.current_room_count
	var pos := _player.global_position
	var hall_state := "AfterState" if _hall_after_accident else "BeforeState"
	_debug_label.text = "Current Room: %s\nVisibility Owner: %s\nActive Shot: %s\nActive Portal: %s\nPortal Engaged: %s\nPortal State: %s\nPortal Direction: %d\nRoom A: %s\nRoom B: %s\nSigned Distance: %.2f\nLateral Distance: %.2f\nCamera Transition T: %.2f\nCamera Transition Direction: %d\nCurrent Room Count: %d\nPreview Room: %s\nPrevious Trace Room: %s\nCamera Size: %.2f\nPlayer Position: %.2f, %.2f, %.2f\nPrevious Neighbor: %s\nNext Neighbor: %s\nVisibility State: %s\nMovement Direction: %s\nLook Ahead Offset: %.2f, %.2f, %.2f\nDead Zone State: %s\nCamera Owner: %s\nOccluder Count: %d\nOccluder Names: %s\nNearest Threshold: %s\nCremationHall State: %s\nF5 Boundary  F6 Accident  F7 Collision  F8 Shot/DeadZone  F9 Overview  F10 Occlusion  F11 Scale" % [
		room_name,
		visibility_owner,
		shot_profile,
		portal,
		str(portal_is_engaged),
		portal_state,
		portal_direction,
		portal_room_a,
		portal_room_b,
		signed_distance,
		lateral_distance,
		camera_transition_t,
		camera_transition_direction,
		current_room_count,
		preview_room,
		previous_trace_room,
		camera_size,
		pos.x,
		pos.y,
		pos.z,
		previous,
		next,
		visibility,
		move_direction,
		lookahead.x,
		lookahead.y,
		lookahead.z,
		dead_zone,
		camera_owner,
		_director.occluder_count if _director != null else 0,
		occluders,
		_nearest_threshold_name(pos),
		hall_state
	]


func _nearest_threshold_name(pos: Vector3) -> String:
	var best_name := "None"
	var best_distance := INF
	for marker in _threshold_markers:
		if marker == null or not is_instance_valid(marker):
			continue
		var distance := pos.distance_squared_to(marker.global_position)
		if distance < best_distance:
			best_distance = distance
			best_name = "%s/%s" % [marker.get_parent().name, marker.name]
	return best_name


func _try_interaction() -> void:
	if _dialogue_manager != null and _dialogue_manager.active:
		return
	if _furnace_sequence_running:
		return
	var marker := _nearest_interaction_marker(1.55)
	if marker == null:
		if _dialogue_manager != null:
			_dialogue_manager.show_ambient_bark("这里暂时没有需要处理的东西。", 1.6)
		return
	match marker.name:
		"EarRoomDoorMarker":
			_interact_ear_room_door()
		"DutyBoardMarker", "LedgerMarker":
			_start_xiao_wu_dialogue()
		"BodyTableMarker":
			_start_lao_zhang_dialogue()
		"FurnaceMarker", "Trigger_FurnaceAccident":
			_start_furnace_sequence()
		"CarambolaTreeMarker":
			_dialogue_manager.show_ambient_bark("杨桃树在雨里晃了一下。", 2.2)
		"LockedOfficeMarker":
			_dialogue_manager.show_ambient_bark("门锁着，里面没有灯。", 2.0)
		"BenchMarker":
			_dialogue_manager.show_ambient_bark("长椅潮得不能坐。", 1.8)
		_:
			_dialogue_manager.show_ambient_bark("李谦平停了一下，又继续往前。", 1.8)


func _interact_ear_room_door() -> void:
	if _ear_room_door == null or not _ear_room_door.has_method("open"):
		return
	if bool(_ear_room_door.call("is_closed")):
		_ear_room_door.open(false)
	elif _dialogue_manager != null:
		_dialogue_manager.show_ambient_bark("The door is already open.", 1.2)


func _nearest_interaction_marker(max_distance: float) -> Marker3D:
	if _player == null or _manager == null or _manager.current_room == null:
		return null
	var markers := _manager.current_room.get_node_or_null("InteractionMarkers") as Node3D
	if markers == null:
		return null
	var best: Marker3D = null
	var best_distance := max_distance * max_distance
	for child in markers.get_children():
		var marker := child as Marker3D
		if marker == null:
			continue
		var distance := marker.global_position.distance_squared_to(_player.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = marker
	return best


func _start_xiao_wu_dialogue() -> void:
	if _dialogue_manager == null:
		return
	_look_at_planar(_player, Vector3(-6.40, 0.08, -0.70))
	_look_at_planar(_find_node3d("CorridorNPC"), _player.global_position)
	_dialogue_manager.begin_dialogue(
		&"dialogue_xiao_wu",
		[
			{"speaker": "小吴", "text": "你醒了？雨一夜没停，交班簿我先放这儿。", "expression": "tired"},
			{"speaker": "李谦平", "text": "焚化厅那边已经开始了吗？"},
			{
				"speaker": "小吴",
				"text": "老张在里面等你。你过去前，最好先看一眼走廊留言。",
				"choices": [
					{"id": "ask_shift", "text": "问交班情况"},
					{"id": "end", "text": "先去焚化厅"}
				]
			},
			{"speaker": "小吴", "text": "别拖太久，今天的雨声让人心里不踏实。"}
		],
		_dialogue_anchor(&"XiaoWu_Corridor"),
		false,
		true
	)


func _start_lao_zhang_dialogue() -> void:
	if _dialogue_manager == null:
		return
	_look_at_planar(_player, Vector3(13.15, 0.08, 2.20))
	_look_at_planar(_find_node3d("CremationHall_LaoZhangNPC"), _player.global_position)
	_dialogue_manager.begin_dialogue(
		&"dialogue_lao_zhang",
		[
			{"speaker": "老张", "text": "站那儿就行，别靠炉门太近。"},
			{"speaker": "李谦平", "text": "这具是今天第一具？"},
			{
				"speaker": "老张",
				"text": "嗯。流程照旧，先核腕牌，再看炉温。",
				"choices": [
					{"id": "ask_temperature", "text": "看炉温表"},
					{"id": "ask_body", "text": "确认停尸台"}
				]
			},
			{"speaker": "老张", "text": "你听我的口令，别让雨声把注意力带跑。"}
		],
		_dialogue_anchor(&"LaoZhang_Hall"),
		false,
		true
	)


func _start_furnace_sequence() -> void:
	if _furnace_sequence_running:
		return
	_furnace_sequence_running = true
	call_deferred("_run_furnace_sequence")


func _run_furnace_sequence() -> void:
	if _director == null or _dialogue_manager == null:
		_furnace_sequence_running = false
		return
	_set_hall_accident_state(false)
	_director.enter_event(_dialogue_anchor(&"FurnaceDoor_Voice"), true, 1.0)
	await get_tree().create_timer(0.62).timeout
	_dialogue_manager.begin_invisible_voice(
		&"furnace_voice",
		[
			{"text": "杨桃。", "speed": 18.0, "hold": 0.92},
			{"text": "带杨桃回家。", "speed": 16.0, "hold": 0.95}
		],
		_dialogue_anchor(&"FurnaceDoor_Voice"),
		true,
		false
	)
	await _dialogue_manager.dialogue_finished
	await get_tree().create_timer(0.22).timeout
	if _camera_rig != null:
		_camera_rig.shake(0.10, 0.26)
	if _transition_overlay != null:
		await _transition_overlay.fade_to_black(0.08)
	_set_hall_accident_state(true)
	if _camera_rig != null:
		_camera_rig.move_to_focus(Vector3(16.20, 0.14, 4.45), 34.0, 9.4, 19.0, 0.42)
	if _transition_overlay != null:
		await _transition_overlay.fade_from_black(0.16)
	if _dialogue_manager != null:
		_dialogue_manager.show_ambient_bark("一声闷响后，雨从屋顶缝里落了下来。", 2.6)
	await get_tree().create_timer(1.4).timeout
	_director.restore_after_event(0.75)
	await get_tree().create_timer(0.82).timeout
	_furnace_sequence_running = false


func _look_at_planar(node: Node3D, target: Vector3) -> void:
	if node == null:
		return
	var delta := target - node.global_position
	delta.y = 0.0
	if delta.length_squared() <= 0.001:
		return
	node.rotation.y = atan2(delta.x, delta.z)


func _find_node3d(node_name: String) -> Node3D:
	return find_child(node_name, true, false) as Node3D


func _play_opening_fade() -> void:
	if _transition_overlay == null:
		return
	if _player != null:
		_player.set_input_enabled(false)
	if _camera_rig != null:
		_camera_rig.set_manual_input_enabled(false)
	_transition_overlay.cancel_and_restore(true)
	await get_tree().create_timer(0.18).timeout
	await _transition_overlay.fade_from_black(0.62)
	if _player != null:
		_player.set_input_enabled(true)
	if _camera_rig != null:
		_camera_rig.set_manual_input_enabled(true)


func _any_automation_requested() -> bool:
	return _auto_right or _auto_route or _auto_route_test or _auto_test or _auto_portal_test or _auto_corridor_garden_test or _auto_tree_occlusion_test or _auto_wall_visibility_test or _auto_wall_expansion_state_test or _auto_collision_regression_test or _auto_scale_clearance_test or _auto_door_clearance_test or _auto_interaction_clearance_test or _auto_camera_controls_test or _auto_dialogue_test or _auto_transition_overlay_test or _auto_furnace_event_test or _auto_ear_room_corridor_continuity_test or _auto_garden_porch_continuity_test or _auto_cremation_hall_spatial_unit_test or _auto_portal_no_whole_room_visibility_switch_test or _auto_camera_state_across_threshold_test or _auto_single_active_camera_test or _auto_door_state_and_visibility_test or _auto_occlusion_rotation_regression_test or _auto_same_unit_portal_logic_only_test or _auto_interior_camera_policy_test or _auto_dynamic_occlusion_rotation_test or _auto_adjacent_preview_disabled_test or _auto_door_interaction_collision_test or _auto_lighting_continuity_test or _auto_spatial_connection_test or _auto_round_trip_regression_test or _auto_architecture_layer_test or _auto_unit_a_structure_test or _auto_unit_b_structure_test or _auto_unit_c_structure_test or _auto_camera_focus_preserve_test or _auto_cutaway_material_cache_test or _auto_light_ratio_immediate_test or _auto_unit_a_reference_video


func _set_hall_accident_state(after_accident: bool) -> void:
	_hall_after_accident = after_accident
	if _hall_before_state != null:
		_hall_before_state.visible = not _hall_after_accident
	if _hall_after_state != null:
		_hall_after_state.visible = _hall_after_accident
		var accident_light := _hall_after_state.get_node_or_null("AccidentColdLeakLight") as OmniLight3D
		if accident_light != null:
			accident_light.light_energy = 0.72 if _hall_after_accident else 0.0


func _reapply_hall_state_when_current() -> void:
	if _manager == null or _manager.current_room == null:
		return
	if _manager.current_room.room_id == &"CremationHallInterior":
		_set_hall_accident_state(_hall_after_accident)


func _update_ear_room_door() -> void:
	if _ear_room_door == null or _player == null:
		return
	var threshold := Vector3(-8.60, 0.08, -2.50)
	var planar_player := Vector2(_player.global_position.x, _player.global_position.z)
	var planar_threshold := Vector2(threshold.x, threshold.z)
	var distance := planar_player.distance_to(planar_threshold)
	if _ear_room_door_prompt != null:
		_ear_room_door_prompt.visible = distance <= 1.55 and bool(_ear_room_door.call("is_closed"))


func _set_player_position(pos: Vector3) -> void:
	if _player == null:
		return
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_last_safe_position = pos
	for portal in _portal_nodes:
		if portal != null and is_instance_valid(portal) and portal.has_method("sync_to_player"):
			portal.sync_to_player()


func _open_ear_room_door_for_automation() -> void:
	if _ear_room_door != null and _ear_room_door.has_method("open"):
		_ear_room_door.open(true)
	if _ear_room_door_prompt != null:
		_ear_room_door_prompt.visible = false


func _force_active_room(room_id: StringName) -> void:
	if _manager != null:
		_manager.activate_room_by_id(room_id, true)
	if _director != null:
		if bool(_director.get("continuous_spatial_units")):
			var room := _room_by_id(room_id)
			if room != null:
				_director.call("_apply_logic_zone", room, false)
		else:
			_director.set_active_room(room_id, true)


func _standard_material(color: Color) -> StandardMaterial3D:
	var key := "std_%s" % color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	_mat_cache[key] = material
	return material


func _transparent_material(color: Color) -> StandardMaterial3D:
	var key := "alpha_%s" % color.to_html(true)
	if _mat_cache.has(key):
		return _mat_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.65
	_mat_cache[key] = material
	return material


func _read_automation_env() -> void:
	_auto_right = OS.get_environment("MIRROR_LOVER_AUTO_RIGHT") == "1"
	_auto_route = OS.get_environment("MIRROR_LOVER_AUTOROUTE") == "1"
	_auto_route_test = OS.get_environment("MIRROR_LOVER_ROUTE_TEST") == "1"
	_auto_test = OS.get_environment("MIRROR_LOVER_AUTO_TEST") == "1"
	_auto_portal_test = OS.get_environment("MIRROR_LOVER_PORTAL_TEST") == "1"
	_auto_corridor_garden_test = OS.get_environment("MIRROR_LOVER_CORRIDOR_GARDEN_TEST") == "1"
	_auto_tree_occlusion_test = OS.get_environment("MIRROR_LOVER_TREE_OCCLUSION_TEST") == "1"
	_auto_wall_visibility_test = OS.get_environment("MIRROR_LOVER_WALL_VISIBILITY_TEST") == "1"
	_auto_wall_expansion_state_test = OS.get_environment("MIRROR_LOVER_WALL_EXPANSION_STATE_TEST") == "1"
	_auto_collision_regression_test = OS.get_environment("MIRROR_LOVER_COLLISION_REGRESSION_TEST") == "1"
	_auto_scale_clearance_test = OS.get_environment("MIRROR_LOVER_SCALE_CLEARANCE_TEST") == "1"
	_auto_door_clearance_test = OS.get_environment("MIRROR_LOVER_DOOR_CLEARANCE_TEST") == "1"
	_auto_interaction_clearance_test = OS.get_environment("MIRROR_LOVER_INTERACTION_CLEARANCE_TEST") == "1"
	_auto_camera_controls_test = OS.get_environment("MIRROR_LOVER_CAMERA_CONTROLS_TEST") == "1"
	_auto_dialogue_test = OS.get_environment("MIRROR_LOVER_DIALOGUE_TEST") == "1"
	_auto_transition_overlay_test = OS.get_environment("MIRROR_LOVER_TRANSITION_OVERLAY_TEST") == "1"
	_auto_furnace_event_test = OS.get_environment("MIRROR_LOVER_FURNACE_EVENT_TEST") == "1"
	_auto_ear_room_corridor_continuity_test = OS.get_environment("MIRROR_LOVER_EAR_ROOM_CORRIDOR_CONTINUITY_TEST") == "1"
	_auto_garden_porch_continuity_test = OS.get_environment("MIRROR_LOVER_GARDEN_PORCH_CONTINUITY_TEST") == "1"
	_auto_cremation_hall_spatial_unit_test = OS.get_environment("MIRROR_LOVER_CREMATION_HALL_SPATIAL_UNIT_TEST") == "1"
	_auto_portal_no_whole_room_visibility_switch_test = OS.get_environment("MIRROR_LOVER_PORTAL_NO_WHOLE_ROOM_VISIBILITY_SWITCH_TEST") == "1"
	_auto_camera_state_across_threshold_test = OS.get_environment("MIRROR_LOVER_CAMERA_STATE_ACROSS_THRESHOLD_TEST") == "1"
	_auto_single_active_camera_test = OS.get_environment("MIRROR_LOVER_SINGLE_ACTIVE_CAMERA_TEST") == "1"
	_auto_door_state_and_visibility_test = OS.get_environment("MIRROR_LOVER_DOOR_STATE_AND_VISIBILITY_TEST") == "1"
	_auto_occlusion_rotation_regression_test = OS.get_environment("MIRROR_LOVER_OCCLUSION_ROTATION_REGRESSION_TEST") == "1"
	_auto_same_unit_portal_logic_only_test = OS.get_environment("MIRROR_LOVER_SAME_UNIT_PORTAL_LOGIC_ONLY_TEST") == "1"
	_auto_interior_camera_policy_test = OS.get_environment("MIRROR_LOVER_INTERIOR_CAMERA_POLICY_TEST") == "1"
	_auto_dynamic_occlusion_rotation_test = OS.get_environment("MIRROR_LOVER_DYNAMIC_OCCLUSION_ROTATION_TEST") == "1"
	_auto_adjacent_preview_disabled_test = OS.get_environment("MIRROR_LOVER_ADJACENT_PREVIEW_DISABLED_TEST") == "1"
	_auto_door_interaction_collision_test = OS.get_environment("MIRROR_LOVER_DOOR_INTERACTION_COLLISION_TEST") == "1"
	_auto_lighting_continuity_test = OS.get_environment("MIRROR_LOVER_LIGHTING_CONTINUITY_TEST") == "1"
	_auto_spatial_connection_test = OS.get_environment("MIRROR_LOVER_SPATIAL_CONNECTION_TEST") == "1"
	_auto_round_trip_regression_test = OS.get_environment("MIRROR_LOVER_ROUND_TRIP_REGRESSION_TEST") == "1"
	_auto_architecture_layer_test = OS.get_environment("MIRROR_LOVER_ARCHITECTURE_LAYER_TEST") == "1"
	_auto_unit_a_structure_test = OS.get_environment("MIRROR_LOVER_UNIT_A_STRUCTURE_TEST") == "1"
	_auto_unit_b_structure_test = OS.get_environment("MIRROR_LOVER_UNIT_B_STRUCTURE_TEST") == "1"
	_auto_unit_c_structure_test = OS.get_environment("MIRROR_LOVER_UNIT_C_STRUCTURE_TEST") == "1"
	_auto_camera_focus_preserve_test = OS.get_environment("MIRROR_LOVER_CAMERA_FOCUS_PRESERVE_TEST") == "1"
	_auto_cutaway_material_cache_test = OS.get_environment("MIRROR_LOVER_CUTAWAY_MATERIAL_CACHE_TEST") == "1"
	_auto_light_ratio_immediate_test = OS.get_environment("MIRROR_LOVER_LIGHT_RATIO_IMMEDIATE_TEST") == "1"
	_auto_garden_return_video = OS.get_environment("MIRROR_LOVER_GARDEN_RETURN_VIDEO") == "1"
	_auto_wall_expansion_video = OS.get_environment("MIRROR_LOVER_WALL_EXPANSION_VIDEO") == "1"
	_auto_scale_review_video = OS.get_environment("MIRROR_LOVER_SCALE_REVIEW_VIDEO") == "1"
	_auto_unit_a_reference_video = OS.get_environment("MIRROR_LOVER_UNIT_A_REFERENCE_VIDEO") == "1"
	_capture_dir = OS.get_environment("MIRROR_LOVER_CAPTURE_DIR")
	_capture_name = OS.get_environment("MIRROR_LOVER_CAPTURE_NAME")
	var seconds_text := OS.get_environment("MIRROR_LOVER_TEST_SECONDS")
	if seconds_text.is_valid_float():
		_auto_right_seconds = seconds_text.to_float()
	var speed_text := OS.get_environment("MIRROR_LOVER_AUTO_SPEED")
	if speed_text.is_valid_float():
		_auto_speed_override = speed_text.to_float()
	var sequence_timeout_text := OS.get_environment("MIRROR_LOVER_SEQUENCE_TIMEOUT")
	if sequence_timeout_text.is_valid_float():
		_auto_sequence_timeout = sequence_timeout_text.to_float()


func _start_automation() -> void:
	if _auto_unit_a_reference_video:
		_start_unit_a_reference_video()

	if _auto_right:
		_set_player_position(Vector3(-4.75, 0.08, -1.00))
		_force_active_room(&"RearDormCorridor")
		_player.set_forced_move_direction(Vector3.RIGHT)
		print("AUTO_RIGHT_START position=", _player.global_position)

	if _auto_route:
		_start_auto_route()

	if _auto_route_test:
		_start_sequence_test(
			"full_route_test",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.42),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-5.00, 0.08, -1.00),
				Vector3(-2.20, 0.08, -0.62),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-0.25, 0.08, -1.10),
				Vector3(0.22, 0.08, 0.66),
				Vector3(1.20, 0.08, 1.70),
				Vector3(2.40, 0.08, 2.55),
				Vector3(4.80, 0.08, 3.35),
				Vector3(6.80, 0.08, 3.45),
				Vector3(8.05, 0.08, 3.45),
				Vector3(9.60, 0.08, 3.05),
				Vector3(11.66, 0.08, 3.05),
				Vector3(12.85, 0.08, 3.05),
				Vector3(14.35, 0.08, 4.70),
				Vector3(16.40, 0.08, 3.10),
				Vector3(17.55, 0.08, 2.70)
			],
			&"EarRoom",
			&"CremationHallInterior",
			&"Shot_CremationHall"
		)

	if _auto_test:
		_start_auto_test()

	if _auto_portal_test:
		_start_auto_portal_test()

	if _auto_corridor_garden_test:
		_start_sequence_test(
			"corridor_garden_return_test",
			[
				Vector3(-0.20, 0.08, -0.65),
				Vector3(0.24, 0.08, 0.58),
				Vector3(0.92, 0.08, 1.36),
				Vector3(2.20, 0.08, 2.55),
				Vector3(3.72, 0.08, 3.28),
				Vector3(1.25, 0.08, 1.58),
				Vector3(0.18, 0.08, 0.32),
				Vector3(-0.28, 0.08, -0.72)
			],
			&"RearDormCorridor",
			&"RearDormCorridor",
			&"Shot_RearCorridor"
		)

	if _auto_garden_return_video:
		_start_sequence_test(
			"garden_return_video",
			[
				Vector3(-0.22, 0.08, -0.70),
				Vector3(0.22, 0.08, 0.58),
				Vector3(1.10, 0.08, 1.52),
				Vector3(0.20, 0.08, 0.35),
				Vector3(-0.26, 0.08, -0.72),
				Vector3(0.24, 0.08, 0.58),
				Vector3(1.35, 0.08, 1.70),
				Vector3(3.72, 0.08, 3.28),
				Vector3(1.20, 0.08, 1.58),
				Vector3(0.18, 0.08, 0.32),
				Vector3(-0.28, 0.08, -0.72),
				Vector3(0.24, 0.08, 0.58),
				Vector3(1.15, 0.08, 1.55),
				Vector3(0.16, 0.08, 0.30),
				Vector3(-0.28, 0.08, -0.72)
			],
			&"RearDormCorridor",
			&"RearDormCorridor",
			&"Shot_RearCorridor"
		)

	if _auto_wall_expansion_video:
		_start_sequence_test(
			"wall_expansion_video",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.42),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-5.00, 0.08, -1.00),
				Vector3(-2.20, 0.08, -0.62),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-0.25, 0.08, -1.10),
				Vector3(0.22, 0.08, 0.66),
				Vector3(1.20, 0.08, 1.70),
				Vector3(4.80, 0.08, 3.35),
				Vector3(6.80, 0.08, 3.45),
				Vector3(8.05, 0.08, 3.45),
				Vector3(9.60, 0.08, 3.05),
				Vector3(11.66, 0.08, 3.05),
				Vector3(12.85, 0.08, 3.05),
				Vector3(13.00, 0.08, 5.20),
				Vector3(15.40, 0.08, 4.80),
				Vector3(14.20, 0.08, 5.80),
				Vector3(12.85, 0.08, 5.20),
				Vector3(12.85, 0.08, 3.05),
				Vector3(10.55, 0.08, 3.05),
				Vector3(8.20, 0.08, 3.25),
				Vector3(6.20, 0.08, 3.45),
				Vector3(3.50, 0.08, 3.25),
				Vector3(1.00, 0.08, 1.55),
				Vector3(0.16, 0.08, 0.35),
				Vector3(-0.28, 0.08, -0.72),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-5.00, 0.08, -1.00),
				Vector3(-8.60, 0.08, -1.15),
				Vector3(-8.60, 0.08, -3.75)
			],
			&"EarRoom",
			&"EarRoom",
			&"Shot_EarRoom"
		)

	if _auto_scale_review_video:
		_show_scale_debug = true
		if _scale_debug_root != null:
			_scale_debug_root.visible = true
		_start_sequence_test(
			"scale_review_video",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.42),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-5.00, 0.08, -1.00),
				Vector3(-2.20, 0.08, -0.62),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-0.25, 0.08, -1.10),
				Vector3(0.22, 0.08, 0.66),
				Vector3(1.20, 0.08, 1.70),
				Vector3(2.40, 0.08, 2.55),
				Vector3(4.80, 0.08, 3.35),
				Vector3(6.80, 0.08, 3.45),
				Vector3(8.05, 0.08, 3.45),
				Vector3(9.60, 0.08, 3.05),
				Vector3(11.66, 0.08, 3.05),
				Vector3(12.85, 0.08, 3.05),
				Vector3(13.00, 0.08, 5.20),
				Vector3(14.35, 0.08, 4.70),
				Vector3(16.20, 0.08, 5.20),
				Vector3(17.55, 0.08, 2.70)
			],
			&"EarRoom",
			&"CremationHallInterior",
			&"Shot_CremationHall"
		)

	if _auto_tree_occlusion_test:
		_start_sequence_test(
			"tree_occlusion_test",
			[
				Vector3(0.78, 0.08, 1.65),
				Vector3(1.55, 0.08, 2.85),
				Vector3(2.12, 0.08, 3.62),
				Vector3(4.20, 0.08, 3.90),
				Vector3(4.72, 0.08, 5.25),
				Vector3(3.20, 0.08, 6.22),
				Vector3(1.55, 0.08, 5.35),
				Vector3(1.20, 0.08, 3.78),
				Vector3(4.95, 0.08, 0.92)
			],
			&"SmallGarden",
			&"SmallGarden",
			&"Shot_SmallGarden"
		)

	if _auto_wall_visibility_test:
		_start_sequence_test(
			"wall_visibility_test",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.44),
				Vector3(-8.60, 0.08, -1.18),
				Vector3(-2.20, 0.08, -0.62),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-0.25, 0.08, -1.10),
				Vector3(0.26, 0.08, 0.66),
				Vector3(1.15, 0.08, 1.68),
				Vector3(5.28, 0.08, 3.45),
				Vector3(7.70, 0.08, 3.45),
				Vector3(8.60, 0.08, 3.22),
				Vector3(9.80, 0.08, 3.05),
				Vector3(11.66, 0.08, 3.05),
				Vector3(12.95, 0.08, 3.05)
			],
			&"EarRoom",
			&"CremationHallInterior",
			&"Shot_CremationHall"
		)

	if _auto_wall_expansion_state_test:
		call_deferred("_run_wall_expansion_state_test")

	if _auto_collision_regression_test:
		_start_sequence_test(
			"collision_regression_test",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.42),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-2.20, 0.08, -0.62),
				Vector3(-2.20, 0.08, -1.10),
				Vector3(-0.25, 0.08, -1.10),
				Vector3(0.24, 0.08, 0.58),
				Vector3(1.35, 0.08, 1.75),
				Vector3(4.80, 0.08, 3.45),
				Vector3(6.80, 0.08, 3.45),
				Vector3(8.05, 0.08, 3.45),
				Vector3(9.60, 0.08, 3.05),
				Vector3(11.66, 0.08, 3.05),
				Vector3(12.85, 0.08, 3.05),
				Vector3(14.35, 0.08, 4.70),
				Vector3(17.20, 0.08, 2.70),
				Vector3(14.20, 0.08, 5.80),
				Vector3(13.00, 0.08, 3.05)
			],
			&"EarRoom",
			&"CremationHallInterior",
			&"Shot_CremationHall"
		)

	if _auto_scale_clearance_test:
		call_deferred("_run_scale_clearance_test")

	if _auto_door_clearance_test:
		call_deferred("_run_door_clearance_test")

	if _auto_interaction_clearance_test:
		call_deferred("_run_interaction_clearance_test")

	if _auto_camera_controls_test:
		call_deferred("_run_camera_controls_test")

	if _auto_dialogue_test:
		call_deferred("_run_dialogue_test")

	if _auto_transition_overlay_test:
		call_deferred("_run_transition_overlay_test")

	if _auto_furnace_event_test:
		call_deferred("_run_furnace_event_test")

	if _auto_ear_room_corridor_continuity_test:
		call_deferred("_run_ear_room_corridor_continuity_test")

	if _auto_garden_porch_continuity_test:
		call_deferred("_run_garden_porch_continuity_test")

	if _auto_cremation_hall_spatial_unit_test:
		call_deferred("_run_cremation_hall_spatial_unit_test")

	if _auto_portal_no_whole_room_visibility_switch_test:
		call_deferred("_run_portal_no_whole_room_visibility_switch_test")

	if _auto_camera_state_across_threshold_test:
		call_deferred("_run_camera_state_across_threshold_test")

	if _auto_single_active_camera_test:
		call_deferred("_run_single_active_camera_test")

	if _auto_door_state_and_visibility_test:
		call_deferred("_run_door_state_and_visibility_test")

	if _auto_occlusion_rotation_regression_test:
		call_deferred("_run_occlusion_rotation_regression_test")

	if _auto_same_unit_portal_logic_only_test:
		call_deferred("_run_same_unit_portal_logic_only_test")

	if _auto_interior_camera_policy_test:
		call_deferred("_run_interior_camera_policy_test")

	if _auto_dynamic_occlusion_rotation_test:
		call_deferred("_run_dynamic_occlusion_rotation_test")

	if _auto_adjacent_preview_disabled_test:
		call_deferred("_run_adjacent_preview_disabled_test")

	if _auto_door_interaction_collision_test:
		call_deferred("_run_door_interaction_collision_test")

	if _auto_lighting_continuity_test:
		call_deferred("_run_lighting_continuity_test")

	if _auto_spatial_connection_test:
		call_deferred("_run_spatial_connection_test")

	if _auto_architecture_layer_test:
		call_deferred("_run_architecture_layer_test")

	if _auto_unit_a_structure_test:
		call_deferred("_run_unit_a_structure_test")

	if _auto_unit_b_structure_test:
		call_deferred("_run_unit_b_structure_test")

	if _auto_unit_c_structure_test:
		call_deferred("_run_unit_c_structure_test")

	if _auto_camera_focus_preserve_test:
		call_deferred("_run_camera_focus_preserve_test")

	if _auto_cutaway_material_cache_test:
		call_deferred("_run_cutaway_material_cache_test")

	if _auto_light_ratio_immediate_test:
		call_deferred("_run_light_ratio_immediate_test")

	if _auto_round_trip_regression_test:
		_start_sequence_test(
			"round_trip_regression_test",
			[
				Vector3(-8.65, 0.08, -4.95),
				Vector3(-8.60, 0.08, -2.42),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-0.28, 0.08, -0.72),
				Vector3(0.24, 0.08, 0.58),
				Vector3(3.72, 0.08, 3.28),
				Vector3(6.20, 0.08, 3.45),
				Vector3(9.60, 0.08, 3.05),
				Vector3(12.85, 0.08, 3.05),
				Vector3(17.55, 0.08, 2.70),
				Vector3(12.85, 0.08, 3.05),
				Vector3(9.60, 0.08, 3.05),
				Vector3(6.20, 0.08, 3.45),
				Vector3(3.72, 0.08, 3.28),
				Vector3(0.24, 0.08, 0.58),
				Vector3(-0.28, 0.08, -0.72),
				Vector3(-8.60, 0.08, -1.20),
				Vector3(-8.60, 0.08, -3.75)
			],
			&"EarRoom",
			&"EarRoom",
			&"CharacterFollowInterior"
		)

	if _capture_name != "":
		_setup_capture(_capture_name)


func _run_same_unit_portal_logic_only_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	for portal in _portal_nodes:
		_expect(failures, portal != null and portal.has_method("is_logic_only"), "%s missing logic-only API" % portal.name)
		if portal != null and portal.has_method("is_logic_only"):
			_expect(failures, portal.is_logic_only(), "%s is not LOGIC_ONLY" % portal.name)
			_expect(failures, not portal.has_camera_control(), "%s should not own camera control" % portal.name)
	_force_active_room(&"RearDormCorridor")
	_set_player_position(Vector3(-0.20, 0.08, -0.55))
	var shot_before: StringName = _director.active_shot_id if _director != null else &""
	await get_tree().process_frame
	_set_player_position(Vector3(0.48, 0.08, 1.75))
	await get_tree().create_timer(0.45).timeout
	_expect(failures, _director != null and _director.camera_owner == "Shot", "logic-only portal took camera owner")
	_expect(failures, _director != null and _director.active_portal == null, "logic-only portal remained active in director")
	_expect(failures, _director != null and _director.active_shot_id == shot_before, "logic-only portal changed active shot")
	_finish_static_test("same_unit_portal_logic_only_test", failures)


func _run_interior_camera_policy_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _camera_rig != null, "missing camera rig")
	if _camera_rig != null:
		_expect(failures, _camera_rig.camera_policy == CAMERA_RIG_SCRIPT.CHARACTER_FOLLOW_INTERIOR, "prologue camera policy is not CHARACTER_FOLLOW_INTERIOR")
		_expect(failures, not _camera_rig.manual_pan_allowed(), "manual pan should be disabled in interior policy")
		var before := _camera_rig.pan_offset
		_camera_rig.add_pan(Vector3(2.0, 0.0, 1.0))
		await get_tree().create_timer(0.12).timeout
		_expect(failures, _camera_rig.pan_offset.distance_to(before) <= 0.03, "interior policy accepted manual pan")
		_camera_rig.pan_offset = Vector3(1.2, 0.0, 0.0)
		await get_tree().create_timer(0.55).timeout
		_expect(failures, _camera_rig.pan_offset.length() <= 0.12, "interior policy did not return pan toward zero")
	_finish_static_test("interior_camera_policy_test", failures)


func _run_dynamic_occlusion_rotation_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"SmallGarden")
	_set_player_position(Vector3(1.70, 0.08, 5.20))
	var near_canopy := find_child("Garden_StarfruitTree_NearCanopy", true, false) as Node3D
	var low_branches := find_child("Garden_StarfruitTree_LowBranches", true, false) as Node3D
	_expect(failures, near_canopy != null and near_canopy.is_in_group(&"camera_occluder"), "near canopy missing camera occluder group")
	_expect(failures, low_branches != null and low_branches.is_in_group(&"camera_occluder"), "low branches missing camera occluder group")
	for yaw in [18.0, 42.0, 82.0]:
		if _camera_rig != null:
			_camera_rig.target_yaw_degrees = yaw
			_camera_rig.yaw_degrees = yaw
		await get_tree().create_timer(0.22).timeout
		_expect(failures, _director != null and _director.occluder_count > 0, "no dynamic occluder detected after yaw %.1f" % yaw)
		_expect(failures, not _current_cutaway_walls_hidden(), "cutaway wall was hard hidden after yaw %.1f" % yaw)
	_finish_static_test("dynamic_occlusion_rotation_test", failures)


func _run_adjacent_preview_disabled_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null or room.visibility_groups == null:
			continue
		for group_name in ["PreviousAdjacent", "NextAdjacent"]:
			var group := room.visibility_groups.get_node_or_null(group_name) as Node3D
			_expect(failures, group == null, "%s still exposes obsolete %s group" % [room.name, group_name])
	for obsolete_name in [
		"GardenExitPreview_Floor",
		"EntranceDoorframePreview",
		"CrossroadPreviewFloor",
		"HallFirstLayerFloor",
		"FurnaceCornerPreview",
		"EntrancePortalPreview"
	]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete preview node still exists: %s" % obsolete_name)
	_finish_static_test("adjacent_preview_disabled_test", failures)


func _run_door_interaction_collision_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _ear_room_door != null, "missing ear room door")
	if _ear_room_door == null:
		_finish_static_test("door_interaction_collision_test", failures)
		return
	var collision_shape := _ear_room_door.find_child("CollisionShape3D", true, false) as CollisionShape3D
	_ear_room_door.close(true)
	_set_player_position(Vector3(-8.60, 0.08, -2.86))
	await get_tree().create_timer(0.22).timeout
	_expect(failures, bool(_ear_room_door.call("is_closed")), "door auto-opened on proximity")
	_expect(failures, collision_shape != null and not collision_shape.disabled, "closed door collision disabled")
	_expect(failures, _ear_room_door_prompt != null and _ear_room_door_prompt.visible, "door prompt not visible near closed door")
	_try_interaction()
	await get_tree().process_frame
	_expect(failures, collision_shape != null and not collision_shape.disabled, "opening door disabled collision immediately")
	await get_tree().create_timer(0.52).timeout
	_expect(failures, bool(_ear_room_door.call("is_open")), "door did not open after interaction")
	_expect(failures, collision_shape != null and collision_shape.disabled, "open door collision still enabled")
	_finish_static_test("door_interaction_collision_test", failures)


func _run_lighting_continuity_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"EarRoom")
	await get_tree().create_timer(0.25).timeout
	var before := _room_light_energy(&"SmallGarden")
	_force_active_room(&"RearDormCorridor")
	await get_tree().create_timer(0.25).timeout
	var after := _room_light_energy(&"SmallGarden")
	_expect(failures, before > 0.05 and after > 0.05, "continuous lighting left adjacent room black")
	_expect(failures, absf(after - before) <= 0.45, "continuous lighting jumped too hard")
	_finish_static_test("lighting_continuity_test", failures)


func _run_spatial_connection_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _room_by_id(&"EarRoom") != null, "missing EarRoom")
	_expect(failures, _room_by_id(&"RearDormCorridor") != null, "missing RearDormCorridor")
	_expect(failures, _room_by_id(&"SmallGarden") != null, "missing SmallGarden")
	_expect(failures, _room_by_id(&"CremationHallInterior") != null, "missing CremationHallInterior")
	var markers := [
		["Exit_EarRoom_ToCorridor", "Spawn_Corridor_FromEarRoom", 1.45],
		["Exit_Corridor_ToGarden", "Spawn_Garden_FromCorridor", 1.10],
		["Exit_Garden_ToCrossroad", "Spawn_Crossroad_FromGarden", 1.05],
		["Exit_Crossroad_ToCremationEntrance", "Spawn_CremationEntrance_FromCrossroad", 1.10],
		["Exit_CremationEntrance_ToHall", "Spawn_Hall_FromEntrance", 1.10]
	]
	for pair in markers:
		var a := find_child(String(pair[0]), true, false) as Marker3D
		var b := find_child(String(pair[1]), true, false) as Marker3D
		_expect(failures, a != null and b != null, "missing spatial markers %s/%s" % [pair[0], pair[1]])
		if a != null and b != null:
			var distance := a.global_position.distance_to(b.global_position)
			_expect(failures, distance <= float(pair[2]), "spatial connection too far %s/%s distance=%.2f limit=%.2f" % [pair[0], pair[1], distance, float(pair[2])])
	_finish_static_test("spatial_connection_test", failures)


func _run_scale_clearance_test() -> void:
	var failures: Array[String] = []
	_expect(failures, absf(REFERENCE_HUMAN_HEIGHT - 1.75) <= 0.01, "reference human must be 1.75 m")
	_expect(failures, PLAYER_HEIGHT >= 1.65 and PLAYER_HEIGHT <= 1.80, "player height must stay in human reference range")
	_expect(failures, PLAYER_RADIUS * 2.0 >= 0.65 and PLAYER_RADIUS * 2.0 <= 0.80, "player collision diameter must be 0.65-0.80 m")
	_expect_room_size(failures, &"EarRoom", Vector2(3.2, 3.8), Vector2(3.8, 4.8))
	_expect_room_size(failures, &"RearDormCorridor", Vector2(10.0, 1.50), Vector2(13.0, 2.00))
	_expect_room_size(failures, &"SmallGarden", Vector2(7.50, 8.00), Vector2(10.00, 12.00))
	_expect_room_size(failures, &"Crossroad", Vector2(2.20, 2.20), Vector2(3.40, 3.40))
	_expect_room_size(failures, &"CremationHallEntrance", Vector2(2.00, 2.00), Vector2(3.80, 3.80))
	_expect_room_size(failures, &"CremationHallInterior", Vector2(8.00, 9.00), Vector2(11.00, 13.00))
	_expect_box_size(failures, "CremationHall_FurnaceBody", Vector3(1.80, 2.20, 2.50), Vector3(2.50, 3.00, 3.50))
	_expect_box_size(failures, "CremationHall_MortuaryTable", Vector3(2.00, 0.75, 0.70), Vector3(2.20, 0.90, 0.85))
	_expect_box_size(failures, "CremationHall_WorkTable", Vector3(1.40, 0.80, 0.60), Vector3(2.20, 0.95, 0.80))
	_expect(failures, _mesh_radius("Garden_StarfruitTree_Trunk") * 2.0 >= 0.35 and _mesh_radius("Garden_StarfruitTree_Trunk") * 2.0 <= 0.55, "starfruit trunk diameter must be 0.35-0.55 m")
	_expect(failures, _scale_debug_root != null and not _scale_debug_root.visible, "ScaleDebug must be hidden in normal mode")
	_finish_static_test("scale_clearance_test", failures)


func _run_door_clearance_test() -> void:
	var failures: Array[String] = []
	var door_widths := {
		"EarRoom_ToCorridor": 1.08,
		"Corridor_ToGarden": 1.85,
		"Garden_ToCrossroad": 1.70,
		"Crossroad_ToCremationEntrance": 1.55,
		"CremationEntrance_ToHall": 1.50
	}
	for key in door_widths.keys():
		var width: float = door_widths[key]
		var minimum := 1.20 if key == "CremationEntrance_ToHall" else 0.90
		_expect(failures, width >= minimum, "%s width %.2f below minimum %.2f" % [key, width, minimum])
		_expect(failures, width <= 1.70 if minimum > 1.0 else width <= 2.05, "%s width %.2f is oversized for this graybox" % [key, width])
	var portal_targets := {
		&"Portal_EarRoom_Corridor": 1.08,
		&"Portal_Corridor_Garden": 1.85,
		&"Portal_Garden_Crossroad": 1.70,
		&"Portal_Crossroad_CremationEntrance": 1.55,
		&"Portal_CremationEntrance_Hall": 1.50
	}
	for portal_id in portal_targets.keys():
		var portal = _portal_by_id(portal_id)
		_expect(failures, portal != null, "missing portal %s" % portal_id)
		if portal != null:
			_expect(failures, portal.portal_width >= float(portal_targets[portal_id]) - 0.08, "%s portal width too narrow" % portal_id)
			_expect(failures, portal.settle_distance >= 0.70 and portal.blend_distance > portal.settle_distance, "%s hysteresis distances invalid" % portal_id)
	_finish_static_test("door_clearance_test", failures)


func _run_interaction_clearance_test() -> void:
	var failures: Array[String] = []
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null:
			continue
		var markers := room.get_node_or_null("InteractionMarkers") as Node3D
		if markers == null:
			continue
		for marker_node in markers.get_children():
			var marker := marker_node as Marker3D
			if marker == null:
				continue
			_expect(failures, _marker_inside_room(room, marker, 0.45), "%s/%s sits outside usable room bounds" % [room.name, marker.name])
	_expect(failures, _find_marker(&"SmallGarden", "CarambolaTreeMarker") != null, "missing garden tree marker")
	_expect(failures, _find_marker(&"CremationHallInterior", "FurnaceMarker") != null, "missing furnace marker")
	_expect(failures, _find_marker(&"CremationHallInterior", "BodyTableMarker") != null, "missing mortuary table marker")
	_finish_static_test("interaction_clearance_test", failures)


func _run_wall_expansion_state_test() -> void:
	var failures: Array[String] = []
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null:
			continue
		_expect(failures, not room.main_walls.is_empty(), "%s has no main wall group" % room.name)
		_expect(failures, not room.cutaway_walls.is_empty(), "%s has no cutaway wall group" % room.name)
		_expect(failures, not room.transition_walls.is_empty(), "%s has no transition wall group" % room.name)
		_force_active_room(room.room_id)
		if _director != null:
			_director.set_active_room(room.room_id, true)
		_expect_path_visibility(failures, room, room.main_walls, true, "%s main wall hidden in current state" % room.name)
		_expect_path_visibility(failures, room, room.transition_walls, true, "%s transition wall hidden in current state" % room.name)
		_expect_path_visibility(failures, room, room.cutaway_walls, true, "%s cutaway wall was hard hidden in current state" % room.name)
	var crossroad := _room_by_id(&"Crossroad")
	var entrance := _room_by_id(&"CremationHallEntrance")
	_expect(failures, crossroad != null and entrance != null, "missing crossroad or cremation entrance room")
	if crossroad != null and entrance != null:
		_expect(failures, crossroad.default_shot_id == &"Shot_CremationApproach", "Crossroad must use Shot_CremationApproach")
		_expect(failures, entrance.default_shot_id == &"Shot_CremationApproach", "CremationEntrance must use Shot_CremationApproach")
	var approach_portal = _portal_by_id(&"Portal_Crossroad_CremationEntrance")
	_expect(failures, approach_portal != null and approach_portal.shot_a_id == approach_portal.shot_b_id, "Crossroad/Entrance portal must keep the same shot")
	_finish_static_test("wall_expansion_state_test", failures)


func _run_camera_controls_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _camera_rig != null and _camera_rig.camera != null, "missing camera rig or Camera3D")
	if _camera_rig == null:
		_finish_static_test("camera_controls_test", failures)
		return
	var original = _camera_rig.capture_state()
	_camera_rig.rotate_yaw(16.0)
	_camera_rig.zoom_by(-1.2)
	_camera_rig.add_pan(Vector3(2.4, 0.0, 1.2))
	await get_tree().create_timer(0.35).timeout
	_expect(failures, absf(_camera_rig.target_yaw_degrees - (original.yaw + 16.0)) <= 0.15, "yaw rotation target not applied")
	_expect(failures, _camera_rig.target_camera_size < original.zoom, "zoom target did not move closer")
	_expect(failures, _camera_rig.pan_offset.length() <= 0.08, "interior camera accepted manual pan")
	_camera_rig.recenter(0.20)
	await get_tree().create_timer(0.35).timeout
	_expect(failures, _camera_rig.pan_offset.length() <= 0.08, "recenter did not clear pan")
	_camera_rig.restore_state(original, 0.25)
	await get_tree().create_timer(0.35).timeout
	_expect(failures, absf(_camera_rig.target_yaw_degrees - original.yaw) <= 0.15, "camera state yaw did not restore")
	_expect(failures, absf(_camera_rig.target_camera_size - original.zoom) <= 0.15, "camera state zoom did not restore")
	_finish_static_test("camera_controls_test", failures)


func _run_dialogue_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"RearDormCorridor")
	_set_player_position(Vector3(-1.15, 0.08, -1.36))
	_start_xiao_wu_dialogue()
	await get_tree().create_timer(0.35).timeout
	_expect(failures, _dialogue_manager != null and _dialogue_manager.active, "formal dialogue did not become active")
	_expect(failures, _director != null and _director.presentation_mode == "Dialogue", "director did not enter dialogue mode")
	_expect(failures, _player != null and not _player.input_enabled, "player input was not locked during dialogue")
	if _dialogue_manager != null:
		_dialogue_manager.finish_dialogue()
	await get_tree().create_timer(0.85).timeout
	_expect(failures, _dialogue_manager != null and not _dialogue_manager.active, "formal dialogue did not finish")
	_expect(failures, _player != null and _player.input_enabled, "player input was not restored after dialogue")
	_force_active_room(&"CremationHallInterior")
	_set_player_position(Vector3(17.10, 0.08, 2.70))
	if _dialogue_manager != null:
		_dialogue_manager.begin_invisible_voice(
			&"test_voice",
			[{"text": "杨桃。", "speed": 80.0, "hold": 0.15}],
			_dialogue_anchor(&"FurnaceDoor_Voice"),
			false,
			true
		)
	await get_tree().create_timer(0.20).timeout
	_expect(failures, _dialogue_manager != null and _dialogue_manager.active, "invisible voice dialogue did not become active")
	if _dialogue_manager != null:
		_expect(failures, not _dialogue_manager._avatar.visible, "invisible voice should hide portrait")
		_expect(failures, not _dialogue_manager._name_label.visible, "invisible voice should hide speaker name")
		_dialogue_manager.finish_dialogue()
	await get_tree().create_timer(0.75).timeout
	_finish_static_test("dialogue_test", failures)


func _run_transition_overlay_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _transition_overlay != null, "missing TransitionOverlay")
	if _transition_overlay == null:
		_finish_static_test("transition_overlay_test", failures)
		return
	await _transition_overlay.fade_to_black(0.05)
	_expect(failures, _transition_overlay.is_black(), "fade_to_black did not reach black")
	await _transition_overlay.fade_from_black(0.05)
	_expect(failures, _transition_overlay.alpha() <= 0.04, "fade_from_black did not clear overlay")
	await _transition_overlay.dip_to_black(0.04, 0.02, 0.05)
	_expect(failures, _transition_overlay.alpha() <= 0.04, "dip_to_black did not restore clear overlay")
	_finish_static_test("transition_overlay_test", failures)


func _run_furnace_event_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"CremationHallInterior")
	_set_player_position(Vector3(17.10, 0.08, 2.70))
	_start_furnace_sequence()
	var elapsed := 0.0
	while _furnace_sequence_running and elapsed < 9.0:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1
	_expect(failures, not _furnace_sequence_running, "furnace event did not finish")
	_expect(failures, _hall_after_accident, "furnace event did not switch to accident state")
	_expect(failures, _transition_overlay != null and _transition_overlay.alpha() <= 0.05, "furnace event left black overlay visible")
	_expect(failures, _dialogue_manager != null and not _dialogue_manager.active, "furnace event left dialogue active")
	_expect(failures, _player != null and _player.input_enabled, "furnace event did not restore player input")
	_finish_static_test("furnace_event_test", failures)


func _run_ear_room_corridor_continuity_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"EarRoom")
	await get_tree().process_frame
	var ear := _room_by_id(&"EarRoom")
	var corridor := _room_by_id(&"RearDormCorridor")
	_expect(failures, ear != null and corridor != null, "missing ear room or rear corridor")
	if ear != null and corridor != null:
		_expect(failures, ear.spatial_unit_id == corridor.spatial_unit_id, "ear room and corridor must share spatial unit A")
		_expect(failures, _room_visuals_visible(ear), "ear room visuals hidden")
		_expect(failures, _room_visuals_visible(corridor), "rear corridor visuals hidden behind door")
	var exit_marker := _find_marker(&"EarRoom", "Exit_EarRoom_ToCorridor")
	var corridor_return := _find_marker(&"RearDormCorridor", "Exit_Corridor_ToEarRoom")
	_expect(failures, exit_marker != null and corridor_return != null, "missing ear/corridor continuity markers")
	if exit_marker != null and corridor_return != null:
		_expect(failures, exit_marker.global_position.distance_to(corridor_return.global_position) <= 0.55, "ear room and corridor doorway coordinates are not continuous")
	if _ear_room_door != null and _ear_room_door.has_method("open"):
		_ear_room_door.open(true)
		_expect(failures, bool(_ear_room_door.call("is_open")), "ear room door did not open")
		_expect(failures, _room_visuals_visible(corridor), "corridor disappeared when ear room door opened")
	_finish_static_test("ear_room_corridor_continuity_test", failures)


func _run_garden_porch_continuity_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"SmallGarden")
	await get_tree().process_frame
	var garden := _room_by_id(&"SmallGarden")
	var crossroad := _room_by_id(&"Crossroad")
	var entrance := _room_by_id(&"CremationHallEntrance")
	_expect(failures, garden != null and crossroad != null and entrance != null, "missing garden/crossroad/porch rooms")
	if garden != null and crossroad != null and entrance != null:
		_expect(failures, garden.spatial_unit_id == crossroad.spatial_unit_id and crossroad.spatial_unit_id == entrance.spatial_unit_id, "garden, crossroad, and porch must share spatial unit B")
		_expect(failures, _room_visuals_visible(garden), "garden visuals hidden")
		_expect(failures, _room_visuals_visible(crossroad), "crossroad visuals hidden")
		_expect(failures, _room_visuals_visible(entrance), "porch visuals hidden")
	var garden_exit := _find_marker(&"SmallGarden", "Exit_Garden_ToCrossroad")
	var crossroad_spawn := _find_marker(&"Crossroad", "Spawn_Crossroad_FromGarden")
	var crossroad_exit := _find_marker(&"Crossroad", "Exit_Crossroad_ToCremationEntrance")
	var entrance_spawn := _find_marker(&"CremationHallEntrance", "Spawn_CremationEntrance_FromCrossroad")
	_expect(failures, garden_exit != null and crossroad_spawn != null, "missing garden/crossroad markers")
	_expect(failures, crossroad_exit != null and entrance_spawn != null, "missing crossroad/porch markers")
	if garden_exit != null and crossroad_spawn != null:
		_expect(failures, garden_exit.global_position.distance_to(crossroad_spawn.global_position) <= 0.85, "garden to crossroad path is not continuous")
	if crossroad_exit != null and entrance_spawn != null:
		_expect(failures, crossroad_exit.global_position.distance_to(entrance_spawn.global_position) <= 0.95, "crossroad to porch path is not continuous")
	for obsolete_name in ["Garden_StoneFloor", "Crossroad_TurnFloor", "Crossroad_GardenToPorch_ContinuousPaving", "CremationEntrance_CrossroadPavingOverlap"]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete room-platform node still exists: %s" % obsolete_name)
	for required_name in ["Courtyard_LowBasin_TreePaving", "Courtyard_Dogleg_TurnPaving", "Courtyard_Dogleg_PorchMouthSlab", "CremationBuilding_PorchApron_Integrated"]:
		_expect(failures, _node3d_exists(required_name), "missing courtyard/porch structure node %s" % required_name)
	_finish_static_test("garden_porch_continuity_test", failures)


func _run_cremation_hall_spatial_unit_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"CremationHallEntrance")
	await get_tree().process_frame
	var entrance := _room_by_id(&"CremationHallEntrance")
	var hall := _room_by_id(&"CremationHallInterior")
	_expect(failures, entrance != null and hall != null, "missing entrance or hall room")
	if entrance != null and hall != null:
		_expect(failures, _room_visuals_visible(entrance), "entrance visuals hidden")
		_expect(failures, _room_visuals_visible(hall), "hall visuals hidden from entrance")
	var entrance_exit := _find_marker(&"CremationHallEntrance", "Exit_CremationEntrance_ToHall")
	var hall_spawn := _find_marker(&"CremationHallInterior", "Spawn_Hall_FromEntrance")
	_expect(failures, entrance_exit != null and hall_spawn != null, "missing entrance/hall markers")
	if entrance_exit != null and hall_spawn != null:
		_expect(failures, entrance_exit.global_position.distance_to(hall_spawn.global_position) <= 0.85, "entrance and hall coordinates are not continuous")
	for obsolete_name in ["CremationHall_Floor", "CremationHall_EntryBufferFloor", "CremationHall_SideWorkBandFloor", "CremationEntrance_PorchFloor"]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete cremation platform node still exists: %s" % obsolete_name)
	for node_name in ["CremationBuilding_EntryBufferSlab", "CremationBuilding_WorkBayCentralSlab", "CremationBuilding_FurnaceLaneSlab", "CremationBuilding_SideEquipmentPlatform", "CremationHall_WristbandRegister", "CremationHall_MortuaryTable", "CremationHall_FurnaceBody", "CremationHall_WorkTable", "CremationHall_ControlEquipment"]:
		_expect(failures, _node3d_exists(node_name), "missing hall spatial unit node %s" % node_name)
	_expect(failures, _find_marker(&"CremationHallInterior", "WristbandRegisterMarker") != null, "missing wristband/register interaction marker")
	_finish_static_test("cremation_hall_spatial_unit_test", failures)


func _run_architecture_layer_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _architecture_root != null and _architecture_root.name == "Architecture", "missing Architecture root")
	_expect(failures, _zones_root != null and _zones_root.name == "Zones", "missing Zones root")
	for unit_name in ["Unit_A_DormWing", "Unit_B_CourtyardApproach", "Unit_C_CremationBuilding", "SharedThresholds"]:
		_expect(failures, _architecture_root != null and _architecture_root.get_node_or_null(unit_name) != null, "missing architecture unit %s" % unit_name)
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null:
			continue
		_expect(failures, String(room.name).ends_with("Zone"), "%s is not named as a logical Zone" % room.name)
		for group_path in ["Visuals/Floor", "Visuals/MainWalls", "Visuals/TransitionWalls"]:
			var group := room.get_node_or_null(group_path)
			_expect(failures, group != null and not _node_has_mesh_instance(group), "%s still owns structural meshes in %s" % [room.name, group_path])
	_finish_static_test("architecture_layer_test", failures)


func _run_unit_a_structure_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	for obsolete_name in ["EarRoom_DoorFrame_LeftPier", "EarRoom_DoorFrame_RightPier", "RearCorridor_EarRoomDoorLanding", "RearCorridor_EarRoomDoorFrame", "RearCorridor_DormWall_Left", "RearCorridor_DormWall_Mid", "RearCorridor_DormWall_Right", "DormWing_SharedRearWall_LeftRun", "DormWing_SharedRearWall_RightRun"]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete duplicate Unit A node still exists: %s" % obsolete_name)
	for required_name in ["DormWing_ContinuousCorridorWall_LeftRun", "DormWing_ContinuousCorridorWall_RightRun", "DormWing_EarRoomDoorFrame_LeftJamb", "DormWing_EarRoomDoorFrame_RightJamb", "DormWing_EarRoomDoor_Lintel", "DormWing_EarRoomDoor_Threshold", "DormWing_EarRoomFloor_ContinuousPlankField", "DormWing_RearCorridor_Floor_ContinuousSidePassage"]:
		_expect(failures, _node3d_exists(required_name), "missing Unit A structural node %s" % required_name)
	_expect(failures, _ear_room_door != null, "missing ear room DoorRoot")
	if _ear_room_door != null:
		var pivot := _ear_room_door.get_node_or_null("DoorPivot") as Node3D
		var leaf := _ear_room_door.find_child("DoorLeafMesh", true, false) as MeshInstance3D
		var collision := _ear_room_door.find_child("DoorCollision", true, false) as StaticBody3D
		_expect(failures, pivot != null, "DoorPivot missing")
		_expect(failures, leaf != null and leaf.get_parent() == pivot, "DoorLeafMesh is not child of DoorPivot")
		_expect(failures, collision != null and collision.get_parent() == pivot, "DoorCollision is not child of DoorPivot")
		if pivot != null:
			_expect(failures, pivot.position.distance_to(Vector3.ZERO) <= 0.01, "DoorPivot must sit at DoorRoot hinge origin")
	_finish_static_test("unit_a_structure_test", failures)


func _run_unit_b_structure_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	for obsolete_name in ["Garden_StoneFloor", "Crossroad_TurnFloor", "Crossroad_GardenToPorch_ContinuousPaving", "GardenExitPreview_Floor", "EntranceDoorframePreview"]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete Unit B platform/preview remains: %s" % obsolete_name)
	for required_name in ["Courtyard_CorridorWalkoutApron", "Courtyard_LowBasin_TreePaving", "Courtyard_WestDrainEdgeFloor", "Courtyard_Dogleg_TurnPaving", "Courtyard_Dogleg_OfficeCornerWall_Far", "Courtyard_Dogleg_PorchMouthSlab"]:
		_expect(failures, _node3d_exists(required_name), "missing Unit B courtyard structure %s" % required_name)
	_finish_static_test("unit_b_structure_test", failures)


func _run_unit_c_structure_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	for obsolete_name in ["CremationEntrance_PorchFloor", "CremationEntrance_CrossroadPavingOverlap", "CremationHall_Floor", "CremationHall_EntryBufferFloor", "CremationHall_SideWorkBandFloor", "HallFirstLayerFloor", "FurnaceCornerPreview"]:
		_expect(failures, not _node3d_exists(obsolete_name), "obsolete Unit C platform/preview remains: %s" % obsolete_name)
	for required_name in ["CremationBuilding_PorchApron_Integrated", "CremationBuilding_HallDoor_LeftJamb", "CremationBuilding_EntryBufferSlab", "CremationBuilding_WorkBayCentralSlab", "CremationBuilding_FurnaceLaneSlab", "CremationHall_FurnaceFunctionalWall"]:
		_expect(failures, _node3d_exists(required_name), "missing Unit C structural node %s" % required_name)
	var entrance_exit := _find_marker(&"CremationHallEntrance", "Exit_CremationEntrance_ToHall")
	var hall_spawn := _find_marker(&"CremationHallInterior", "Spawn_Hall_FromEntrance")
	if entrance_exit != null and hall_spawn != null:
		_expect(failures, entrance_exit.global_position.distance_to(hall_spawn.global_position) <= 0.85, "Unit C doorway is not continuous")
	_finish_static_test("unit_c_structure_test", failures)


func _run_camera_focus_preserve_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"SmallGarden")
	_set_player_position(Vector3(6.35, 0.08, 3.45))
	await get_tree().create_timer(0.20).timeout
	if _camera_rig == null:
		_finish_static_test("camera_focus_preserve_test", ["missing camera rig"])
		return
	_camera_rig.rotate_yaw(18.0)
	_camera_rig.zoom_by(-0.75)
	await get_tree().create_timer(0.20).timeout
	var before = _camera_rig.capture_state()
	_force_active_room(&"Crossroad")
	await get_tree().create_timer(0.30).timeout
	var after = _camera_rig.capture_state()
	_expect(failures, absf(after.yaw - before.yaw) <= 0.20, "logic zone changed yaw")
	_expect(failures, absf(after.zoom - before.zoom) <= 0.20, "logic zone changed zoom")
	_expect(failures, after.camera_position.distance_to(before.camera_position) < 6.0, "logic zone caused camera discontinuity")
	_finish_static_test("camera_focus_preserve_test", failures)


func _run_cutaway_material_cache_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"SmallGarden")
	_set_player_position(Vector3(1.70, 0.08, 5.20))
	if _camera_rig != null:
		_camera_rig.target_yaw_degrees = 18.0
		_camera_rig.yaw_degrees = 18.0
	await get_tree().create_timer(0.35).timeout
	var first_cache: Dictionary = _director.get("_fade_material_cache") if _director != null else {}
	var first_size := first_cache.size()
	await get_tree().create_timer(0.35).timeout
	var second_cache: Dictionary = _director.get("_fade_material_cache") if _director != null else {}
	_expect(failures, _director != null and _director.occluder_count > 0, "no cutaway occluder faded")
	_expect(failures, second_cache.size() == first_size, "fade material cache changed while fading same occluders")
	var threshold := find_child("DormWing_EarRoomDoor_Threshold", true, false)
	_expect(failures, threshold != null and threshold.is_in_group(&"structural_always_visible"), "door threshold is not structural always visible")
	_finish_static_test("cutaway_material_cache_test", failures)


func _run_light_ratio_immediate_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	var room := _room_by_id(&"SmallGarden")
	_expect(failures, room != null, "missing SmallGarden room")
	if room != null:
		var light := room.find_child("RoomKeyLight", true, false) as Light3D
		_expect(failures, light != null, "missing room key light")
		if light != null:
			room.set_light_ratio(1.0, 0.0)
			var base := light.light_energy
			room.set_light_ratio(0.37, 0.0)
			await get_tree().process_frame
			_expect(failures, absf(light.light_energy - base * 0.37) <= 0.02, "immediate light ratio did not apply")
			_expect(failures, room.lights != null and room.lights.visible, "lights root was hidden by ratio")
	_finish_static_test("light_ratio_immediate_test", failures)


func _run_portal_no_whole_room_visibility_switch_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _director != null and bool(_director.get("continuous_spatial_units")), "continuous spatial unit mode is not enabled")
	for room_node in _rooms_root.get_children():
		var room := room_node as DioramaRoom
		if room == null:
			continue
		_force_active_room(room.room_id)
		await get_tree().process_frame
		for candidate_node in _rooms_root.get_children():
			var candidate := candidate_node as DioramaRoom
			if candidate != null:
				_expect(failures, _room_visuals_visible(candidate), "%s visuals were hidden when %s became current" % [candidate.name, room.name])
	_finish_static_test("portal_no_whole_room_visibility_switch_test", failures)


func _run_camera_state_across_threshold_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"EarRoom")
	_set_player_position(Vector3(-8.60, 0.08, -3.05))
	if _camera_rig == null:
		_finish_static_test("camera_state_across_threshold_test", ["missing camera rig"])
		return
	_camera_rig.rotate_yaw(14.0)
	_camera_rig.zoom_by(-0.80)
	_camera_rig.add_pan(Vector3(1.30, 0.0, 0.55))
	await get_tree().create_timer(0.20).timeout
	var yaw_before := _camera_rig.target_yaw_degrees
	var zoom_before := _camera_rig.target_camera_size
	var pan_before := _camera_rig.pan_offset
	_force_active_room(&"RearDormCorridor")
	_set_player_position(Vector3(-8.60, 0.08, -1.15))
	await get_tree().create_timer(0.30).timeout
	_expect(failures, absf(_camera_rig.target_yaw_degrees - yaw_before) <= 0.15, "camera yaw reset across threshold")
	_expect(failures, absf(_camera_rig.target_camera_size - zoom_before) <= 0.15, "camera zoom reset across threshold")
	_expect(failures, _camera_rig.pan_offset.distance_to(pan_before) <= 0.10, "camera pan reset across threshold")
	_finish_static_test("camera_state_across_threshold_test", failures)


func _run_single_active_camera_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	var total := _count_cameras(self)
	var active := _count_current_cameras(self)
	_expect(failures, total == 1, "expected exactly one Camera3D, found %d" % total)
	_expect(failures, active == 1, "expected exactly one current Camera3D, found %d" % active)
	_finish_static_test("single_active_camera_test", failures)


func _run_door_state_and_visibility_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_expect(failures, _ear_room_door != null, "missing ear room door state node")
	if _ear_room_door != null:
		var collision_shape := _ear_room_door.find_child("CollisionShape3D", true, false) as CollisionShape3D
		_ear_room_door.close(true)
		_expect(failures, bool(_ear_room_door.call("is_closed")), "door did not enter closed state")
		_expect(failures, collision_shape != null and not collision_shape.disabled, "closed door collision is not enabled")
		_ear_room_door.open(true)
		_expect(failures, bool(_ear_room_door.call("is_open")), "door did not enter open state")
		_expect(failures, collision_shape != null and collision_shape.disabled, "open door collision is still enabled")
		_expect(failures, _room_visuals_visible(_room_by_id(&"EarRoom")), "ear room hidden during door state test")
		_expect(failures, _room_visuals_visible(_room_by_id(&"RearDormCorridor")), "corridor hidden during door state test")
		_ear_room_door.lock()
		_expect(failures, _ear_room_door.get("door_state") == DOOR_STATE_SCRIPT.LOCKED, "door did not enter locked state")
		_ear_room_door.unlock(true)
	_finish_static_test("door_state_and_visibility_test", failures)


func _run_occlusion_rotation_regression_test() -> void:
	var failures: Array[String] = []
	await get_tree().process_frame
	_force_active_room(&"SmallGarden")
	var garden := _room_by_id(&"SmallGarden")
	_expect(failures, garden != null, "missing garden room")
	for yaw in [18.0, 42.0, 82.0]:
		if _camera_rig != null:
			_camera_rig.target_yaw_degrees = yaw
			_camera_rig.yaw_degrees = yaw
		if _director != null:
			_director.set_active_room(&"SmallGarden", true)
		await get_tree().process_frame
		_expect(failures, not _current_cutaway_walls_hidden(), "garden cutaway walls were hard hidden after yaw %.1f" % yaw)
		if garden != null:
			_expect_path_visibility(failures, garden, garden.main_walls, true, "garden main wall hidden after yaw %.1f" % yaw)
			_expect_path_visibility(failures, garden, garden.transition_walls, true, "garden transition wall hidden after yaw %.1f" % yaw)
	var near_canopy := find_child("Garden_StarfruitTree_NearCanopy", true, false) as Node3D
	var low_branches := find_child("Garden_StarfruitTree_LowBranches", true, false) as Node3D
	_expect(failures, near_canopy != null and near_canopy.is_in_group(&"camera_occluder"), "near canopy missing camera_occluder group")
	_expect(failures, low_branches != null and low_branches.is_in_group(&"camera_occluder"), "low branches missing camera_occluder group")
	_finish_static_test("occlusion_rotation_regression_test", failures)


func _room_visuals_visible(room: DioramaRoom) -> bool:
	return room != null and room.visuals != null and room.visuals.visible


func _node_has_mesh_instance(root: Node) -> bool:
	if root is MeshInstance3D:
		return true
	for child in root.get_children():
		if _node_has_mesh_instance(child):
			return true
	return false


func _room_light_energy(room_id: StringName) -> float:
	var room := _room_by_id(room_id)
	if room == null:
		return 0.0
	var light := room.find_child("RoomKeyLight", true, false) as Light3D
	return light.light_energy if light != null else 0.0


func _node3d_exists(node_name: String) -> bool:
	return find_child(node_name, true, false) is Node3D


func _count_cameras(root: Node) -> int:
	var count := 0
	if root is Camera3D:
		count += 1
	for child in root.get_children():
		count += _count_cameras(child)
	return count


func _count_current_cameras(root: Node) -> int:
	var count := 0
	if root is Camera3D and (root as Camera3D).current:
		count += 1
	for child in root.get_children():
		count += _count_current_cameras(child)
	return count


func _expect(failures: Array[String], condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _expect_room_size(failures: Array[String], room_id: StringName, min_size: Vector2, max_size: Vector2) -> void:
	var room := _room_by_id(room_id)
	_expect(failures, room != null, "missing room %s" % room_id)
	if room == null:
		return
	var size := room.room_size
	_expect(failures, size.x >= min_size.x and size.x <= max_size.x and size.y >= min_size.y and size.y <= max_size.y, "%s size %.2f x %.2f outside target" % [room_id, size.x, size.y])


func _expect_box_size(failures: Array[String], node_name: String, min_size: Vector3, max_size: Vector3) -> void:
	var node := find_child(node_name, true, false) as MeshInstance3D
	_expect(failures, node != null, "missing box node %s" % node_name)
	if node == null or not (node.mesh is BoxMesh):
		return
	var size := (node.mesh as BoxMesh).size
	_expect(failures, size.x >= min_size.x and size.x <= max_size.x and size.y >= min_size.y and size.y <= max_size.y and size.z >= min_size.z and size.z <= max_size.z, "%s size %s outside target" % [node_name, size])


func _mesh_radius(node_name: String) -> float:
	var node := find_child(node_name, true, false) as MeshInstance3D
	if node == null:
		return 0.0
	if node.mesh is CylinderMesh:
		return (node.mesh as CylinderMesh).bottom_radius
	if node.mesh is CapsuleMesh:
		return (node.mesh as CapsuleMesh).radius
	return 0.0


func _marker_inside_room(room: DioramaRoom, marker: Marker3D, margin: float) -> bool:
	if room.center == null:
		return false
	var center := room.center.global_position
	var pos := marker.global_position
	var half := room.room_size * 0.5
	return absf(pos.x - center.x) <= half.x + margin and absf(pos.z - center.z) <= half.y + margin


func _expect_path_visibility(failures: Array[String], room: DioramaRoom, paths: Array[NodePath], expected_visible: bool, message: String) -> void:
	for path in paths:
		var node := room.get_node_or_null(path) as Node3D
		_expect(failures, node != null, "%s missing path %s" % [room.name, path])
		if node != null:
			_expect(failures, node.visible == expected_visible, "%s: %s" % [message, path])


func _finish_static_test(test_name: String, failures: Array[String]) -> void:
	if failures.is_empty():
		print("AUTO_STATIC_TEST_PASS name=", test_name)
		get_tree().quit(0)
		return
	for failure in failures:
		print("AUTO_STATIC_TEST_FAIL name=", test_name, " reason=", failure)
	get_tree().quit(1)


func _update_automation(delta: float) -> void:
	if _auto_unit_a_reference_video:
		_update_unit_a_reference_video(delta)
	if _auto_right:
		_update_auto_right(delta)
	if _auto_route:
		_update_auto_route(delta)
	if _auto_test:
		_update_auto_test(delta)
	if _auto_portal_test:
		_update_auto_portal_test(delta)
	if _auto_sequence_index >= 0:
		_update_sequence_test(delta)
	if _capture_frames_remaining >= 0:
		_update_capture()


func _update_auto_right(delta: float) -> void:
	_auto_right_elapsed += delta
	if _player.global_position.y < -0.5:
		print("AUTO_RIGHT_FAIL y=", _player.global_position.y, " position=", _player.global_position)
		get_tree().quit(1)
	elif _auto_right_elapsed >= _auto_right_seconds:
		print("AUTO_RIGHT_PASS seconds=", _auto_right_elapsed, " min_y=", _minimum_player_y, " position=", _player.global_position)
		get_tree().quit(0)


func _start_unit_a_reference_video() -> void:
	_auto_unit_a_reference_elapsed = 0.0
	_auto_unit_a_reference_phase = 0
	_auto_unit_a_reference_index = 0
	_auto_unit_a_reference_waypoints = [
		Vector3(-8.78, 0.08, -4.82),
		Vector3(-8.66, 0.08, -3.34),
		Vector3(-8.60, 0.08, -2.50),
		Vector3(-8.58, 0.08, -1.46),
		Vector3(-7.66, 0.08, -1.26),
		Vector3(-6.84, 0.08, -1.20)
	]
	if _ear_room_door != null and _ear_room_door.has_method("close"):
		_ear_room_door.close(true)
	if _ear_room_door_prompt != null:
		_ear_room_door_prompt.visible = false
	_player.speed = _auto_speed_override if _auto_speed_override > 0.0 else 1.18
	_set_player_position(_auto_unit_a_reference_waypoints[0])
	_force_active_room(&"EarRoom")
	if _camera_rig != null:
		_camera_rig.camera_size = 9.2
		_camera_rig.target_camera_size = 9.2
		_camera_rig.camera_distance = 16.0
		_camera_rig.follow_player(_player, true)
	_player.clear_forced_move_direction()
	print("UNIT_A_REFERENCE_VIDEO_START")


func _update_unit_a_reference_video(delta: float) -> void:
	_auto_unit_a_reference_elapsed += delta
	if _auto_unit_a_reference_elapsed < 1.15:
		_player.clear_forced_move_direction()
		return
	if _auto_unit_a_reference_phase == 0:
		if _ear_room_door != null and _ear_room_door.has_method("open"):
			_ear_room_door.open(false)
		_auto_unit_a_reference_phase = 1
		_player.clear_forced_move_direction()
		return
	if _auto_unit_a_reference_elapsed < 2.05:
		_player.clear_forced_move_direction()
		return

	if _auto_unit_a_reference_index >= _auto_unit_a_reference_waypoints.size() - 1:
		_player.clear_forced_move_direction()
		if _auto_unit_a_reference_elapsed >= 12.2:
			print("UNIT_A_REFERENCE_VIDEO_DONE position=", _player.global_position)
			get_tree().quit(0)
		return

	var target := _auto_unit_a_reference_waypoints[_auto_unit_a_reference_index + 1]
	var to_target := target - _player.global_position
	to_target.y = 0.0
	if to_target.length() < 0.20:
		_auto_unit_a_reference_index += 1
		_player.clear_forced_move_direction()
		return
	_player.set_forced_move_direction(to_target.normalized())


func _start_auto_route() -> void:
	_open_ear_room_door_for_automation()
	_auto_route_waypoints = [
		Vector3(-8.65, 0.08, -4.95),
		Vector3(-8.60, 0.08, -2.42),
		Vector3(-8.60, 0.08, -1.20),
		Vector3(-5.00, 0.08, -1.00),
		Vector3(-2.20, 0.08, -0.62),
		Vector3(-2.20, 0.08, -1.10),
		Vector3(-0.25, 0.08, -1.10),
		Vector3(0.22, 0.08, 0.66),
		Vector3(1.20, 0.08, 1.70),
		Vector3(2.40, 0.08, 2.55),
		Vector3(4.80, 0.08, 3.35),
		Vector3(6.80, 0.08, 3.45),
		Vector3(8.05, 0.08, 3.45),
		Vector3(9.60, 0.08, 3.05),
		Vector3(11.66, 0.08, 3.05),
		Vector3(12.85, 0.08, 3.05),
		Vector3(14.35, 0.08, 4.70),
		Vector3(16.40, 0.08, 3.10),
		Vector3(17.55, 0.08, 2.70)
	]
	_set_player_position(_auto_route_waypoints[0])
	_force_active_room(&"EarRoom")
	_auto_route_index = 1
	_auto_route_wait = 0.70
	_player.speed = _auto_speed_override if _auto_speed_override > 0.0 else 2.05
	print("AUTO_ROUTE_START waypoints=", _auto_route_waypoints.size())


func _update_auto_route(delta: float) -> void:
	if _player.global_position.y < -0.5:
		print("AUTO_ROUTE_FAIL dropped min_y=", _minimum_player_y, " position=", _player.global_position, " waypoint=", _auto_route_index)
		get_tree().quit(1)
		return
	if _auto_route_index >= _auto_route_waypoints.size():
		_player.clear_forced_move_direction()
		return
	if _auto_route_wait > 0.0:
		_auto_route_wait -= delta
		_player.clear_forced_move_direction()
		return
	var target := _auto_route_waypoints[_auto_route_index]
	var delta_to_target := target - _player.global_position
	delta_to_target.y = 0.0
	if delta_to_target.length() < 0.28:
		print("AUTO_ROUTE_WAYPOINT_REACHED index=", _auto_route_index, " position=", _player.global_position)
		_auto_route_index += 1
		_auto_route_wait = 0.42
		_player.clear_forced_move_direction()
		if _auto_route_index >= _auto_route_waypoints.size():
			print("AUTO_ROUTE_REACHED_END min_y=", _minimum_player_y, " position=", _player.global_position)
			_set_hall_accident_state(true)
		return
	_player.set_forced_move_direction(delta_to_target.normalized())


func _start_auto_test() -> void:
	_open_ear_room_door_for_automation()
	_auto_test_cases = [
		{"room": &"EarRoom", "spawn": "Spawn_EarRoom_FromCorridor", "target": "Exit_EarRoom_ToCorridor"},
		{"room": &"RearDormCorridor", "spawn": "Spawn_Corridor_FromEarRoom", "target": "Exit_Corridor_ToGarden", "waypoints": [Vector3(-2.20, 0.08, -0.62), Vector3(0.08, 0.08, -0.22)]},
		{"room": &"SmallGarden", "spawn": "Spawn_Garden_FromCorridor", "target": "Exit_Garden_ToCrossroad", "waypoints": [Vector3(1.35, 0.08, 1.75), Vector3(4.80, 0.08, 3.45), Vector3(6.20, 0.08, 3.45)]},
		{"room": &"Crossroad", "spawn": "Spawn_Crossroad_FromGarden", "target": "Exit_Crossroad_ToCremationEntrance", "waypoints": [Vector3(7.85, 0.08, 3.45), Vector3(8.70, 0.08, 3.20)]},
		{"room": &"CremationHallEntrance", "spawn": "Spawn_CremationEntrance_FromCrossroad", "target": "Exit_CremationEntrance_ToHall", "waypoints": [Vector3(10.25, 0.08, 3.05)]},
		{"room": &"CremationHallInterior", "spawn": "Spawn_Hall_FromEntrance", "target": "Exit_Hall_ToEntrance", "waypoints": [Vector3(14.35, 0.08, 4.70), Vector3(17.20, 0.08, 2.70), Vector3(14.20, 0.08, 5.80)]}
	]
	_auto_test_index = -1
	_auto_test_failed = false
	_advance_auto_test()


func _advance_auto_test() -> void:
	_auto_test_index += 1
	if _auto_test_index >= _auto_test_cases.size():
		_player.clear_forced_move_direction()
		print("AUTO_SPAWN_EXIT_TEST_PASS cases=", _auto_test_cases.size(), " min_y=", _minimum_player_y)
		get_tree().quit(0)
		return

	var test_case: Dictionary = _auto_test_cases[_auto_test_index]
	_auto_test_room = test_case["room"]
	var spawn := _find_marker(_auto_test_room, String(test_case["spawn"]))
	var target := _find_marker(_auto_test_room, String(test_case["target"]))
	if spawn == null or target == null:
		print("AUTO_SPAWN_EXIT_TEST_FAIL missing marker case=", _auto_test_index)
		get_tree().quit(1)
		return
	_set_player_position(spawn.global_position)
	_force_active_room(_auto_test_room)
	_auto_test_target = target.global_position
	_auto_test_path.clear()
	if test_case.has("waypoints"):
		for point in test_case["waypoints"]:
			_auto_test_path.append(point)
	_auto_test_path.append(_auto_test_target)
	_auto_test_path_index = 0
	_auto_test_target = _auto_test_path[_auto_test_path_index]
	_auto_test_elapsed = 0.0
	_auto_test_stuck_time = 0.0
	_auto_test_best_distance = INF
	print("AUTO_SPAWN_EXIT_CASE_START room=", _auto_test_room, " spawn=", spawn.name, " target=", target.name)


func _update_auto_test(delta: float) -> void:
	if _auto_test_failed or _auto_test_index < 0 or _auto_test_index >= _auto_test_cases.size():
		return
	_auto_test_elapsed += delta
	if _player.global_position.y < -0.5:
		_auto_test_failed = true
		print("AUTO_SPAWN_EXIT_TEST_FAIL dropped room=", _auto_test_room, " y=", _player.global_position.y, " position=", _player.global_position)
		get_tree().quit(1)
		return
	var to_target := _auto_test_target - _player.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.32:
		if _auto_test_path_index < _auto_test_path.size() - 1:
			_auto_test_path_index += 1
			_auto_test_target = _auto_test_path[_auto_test_path_index]
			_auto_test_stuck_time = 0.0
			_auto_test_best_distance = INF
			return
		print("AUTO_SPAWN_EXIT_CASE_PASS room=", _auto_test_room, " time=", _auto_test_elapsed)
		_advance_auto_test()
		return
	if distance < _auto_test_best_distance - 0.04:
		_auto_test_best_distance = distance
		_auto_test_stuck_time = 0.0
	else:
		_auto_test_stuck_time += delta
	if _auto_test_stuck_time > 2.0 or _auto_test_elapsed > 12.0:
		_auto_test_failed = true
		print("AUTO_SPAWN_EXIT_TEST_FAIL stuck room=", _auto_test_room, " distance=", distance, " elapsed=", _auto_test_elapsed, " position=", _player.global_position, " target=", _auto_test_target, " path_index=", _auto_test_path_index)
		get_tree().quit(1)
		return
	_player.set_forced_move_direction(to_target.normalized())


func _start_auto_portal_test() -> void:
	_open_ear_room_door_for_automation()
	_auto_portal_cases.clear()
	for repeat in range(3):
		_append_portal_case(&"EarRoom", Vector3(-8.60, 0.08, -3.75), Vector3(-8.60, 0.08, -1.15), &"RearDormCorridor", &"Portal_EarRoom_Corridor", &"Shot_RearCorridor", repeat)
		_append_portal_case(&"RearDormCorridor", Vector3(-8.60, 0.08, -1.15), Vector3(-8.60, 0.08, -3.75), &"EarRoom", &"Portal_EarRoom_Corridor", &"Shot_EarRoom", repeat)
		_append_portal_case(&"RearDormCorridor", Vector3(-0.28, 0.08, -0.55), Vector3(0.55, 0.08, 1.75), &"SmallGarden", &"Portal_Corridor_Garden", &"Shot_SmallGarden", repeat)
		_append_portal_case(&"SmallGarden", Vector3(0.55, 0.08, 1.75), Vector3(0.05, 0.08, -0.65), &"RearDormCorridor", &"Portal_Corridor_Garden", &"Shot_RearCorridor", repeat)
		_append_portal_case(&"SmallGarden", Vector3(5.85, 0.08, 3.45), Vector3(8.45, 0.08, 3.45), &"Crossroad", &"Portal_Garden_Crossroad", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"Crossroad", Vector3(8.45, 0.08, 3.45), Vector3(5.85, 0.08, 3.45), &"SmallGarden", &"Portal_Garden_Crossroad", &"Shot_SmallGarden", repeat)
		_append_portal_case(&"Crossroad", Vector3(8.20, 0.08, 3.25), Vector3(10.62, 0.08, 3.05), &"CremationHallEntrance", &"Portal_Crossroad_CremationEntrance", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"CremationHallEntrance", Vector3(10.62, 0.08, 3.05), Vector3(8.20, 0.08, 3.25), &"Crossroad", &"Portal_Crossroad_CremationEntrance", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"CremationHallEntrance", Vector3(10.55, 0.08, 3.05), Vector3(12.85, 0.08, 3.05), &"CremationHallInterior", &"Portal_CremationEntrance_Hall", &"Shot_CremationHall", repeat)
		_append_portal_case(&"CremationHallInterior", Vector3(12.85, 0.08, 3.05), Vector3(10.55, 0.08, 3.05), &"CremationHallEntrance", &"Portal_CremationEntrance_Hall", &"Shot_CremationApproach", repeat)
	for repeat in range(10):
		if repeat % 2 == 0:
			_append_portal_case(&"RearDormCorridor", Vector3(-0.18, 0.08, -0.55), Vector3(0.48, 0.08, 1.75), &"SmallGarden", &"Portal_Corridor_Garden", &"Shot_SmallGarden", repeat)
		else:
			_append_portal_case(&"SmallGarden", Vector3(0.48, 0.08, 1.75), Vector3(-0.18, 0.08, -0.65), &"RearDormCorridor", &"Portal_Corridor_Garden", &"Shot_RearCorridor", repeat)
	_auto_portal_index = -1
	_auto_portal_failed = false
	_player.speed = 2.25
	_advance_auto_portal_test()


func _append_portal_case(start_room: StringName, start: Vector3, target: Vector3, expected_room: StringName, expected_portal: StringName, expected_shot: StringName, repeat_index: int) -> void:
	_auto_portal_cases.append({
		"start_room": start_room,
		"start": start,
		"target": target,
		"expected_room": expected_room,
		"expected_portal": expected_portal,
		"expected_shot": expected_shot,
		"repeat": repeat_index
	})


func _advance_auto_portal_test() -> void:
	_auto_portal_index += 1
	if _auto_portal_index >= _auto_portal_cases.size():
		_player.clear_forced_move_direction()
		print("AUTO_PORTAL_TEST_PASS cases=", _auto_portal_cases.size(), " min_y=", _minimum_player_y)
		get_tree().quit(0)
		return

	var test_case: Dictionary = _auto_portal_cases[_auto_portal_index]
	_auto_portal_target = test_case["target"]
	_auto_portal_expected_room = test_case["expected_room"]
	_auto_portal_expected_portal = test_case["expected_portal"]
	_auto_portal_expected_shot = test_case["expected_shot"]
	if _director != null and bool(_director.get("continuous_spatial_units")):
		_auto_portal_expected_shot = &"CharacterFollowInterior"
	var expected_portal_node = _portal_by_id(_auto_portal_expected_portal)
	if expected_portal_node != null and _auto_portal_expected_room == expected_portal_node.room_b_id:
		_auto_portal_expected_state = &"SETTLED_B"
		_auto_portal_expected_blend = 1.0
	else:
		_auto_portal_expected_state = &"SETTLED_A"
		_auto_portal_expected_blend = 0.0
	_auto_portal_elapsed = 0.0
	_auto_portal_verify_wait = 0.0
	_auto_portal_stuck_time = 0.0
	_auto_portal_best_distance = INF
	_set_player_position(test_case["start"])
	_force_active_room(test_case["start_room"])
	if _manager != null:
		_manager.current_portal_id = &""
		_manager.last_settled_portal_id = &""
	_player.clear_forced_move_direction()
	_reset_test_metrics()
	print("AUTO_PORTAL_CASE_START index=", _auto_portal_index, " repeat=", test_case.get("repeat", 0), " expected_room=", _auto_portal_expected_room, " expected_portal=", _auto_portal_expected_portal, " expected_shot=", _auto_portal_expected_shot, " expected_state=", _auto_portal_expected_state)


func _update_auto_portal_test(delta: float) -> void:
	if _auto_portal_failed or _auto_portal_index < 0 or _auto_portal_index >= _auto_portal_cases.size():
		return
	if not _update_test_metrics(delta):
		_auto_portal_failed = true
		print("AUTO_PORTAL_TEST_FAIL room_flip_rate index=", _auto_portal_index, " flips_last_second=", _test_metric_room_flip_times.size())
		get_tree().quit(1)
		return
	_auto_portal_elapsed += delta
	if _player.global_position.y < -0.5:
		_auto_portal_failed = true
		print("AUTO_PORTAL_TEST_FAIL dropped index=", _auto_portal_index, " y=", _player.global_position.y, " position=", _player.global_position)
		get_tree().quit(1)
		return

	var to_target := _auto_portal_target - _player.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.26:
		_player.clear_forced_move_direction()
		_auto_portal_verify_wait += delta
		if _auto_portal_verify_wait < 0.35:
			return
		var actual_room := _manager.current_room.room_id if _manager != null and _manager.current_room != null else &""
		var actual_portal := _manager.last_settled_portal_id if _manager != null else &""
		var actual_shot: StringName = _director.active_shot_id if _director != null else &""
		var portal_node = _portal_by_id(_auto_portal_expected_portal)
		var actual_state: StringName = portal_node.state if portal_node != null else &""
		var actual_blend: float = portal_node.blend_t if portal_node != null else -1.0
		var state_ok := actual_state == _auto_portal_expected_state
		var blend_ok := absf(actual_blend - _auto_portal_expected_blend) <= 0.05
		var camera_settled_ok: bool = _director == null or (_director.camera_owner == "Shot" and not _director.camera_transition_active and _director.active_portal == null)
		if actual_room != _auto_portal_expected_room or actual_portal != _auto_portal_expected_portal or actual_shot != _auto_portal_expected_shot or not state_ok or not blend_ok or not camera_settled_ok:
			_auto_portal_failed = true
			print("AUTO_PORTAL_TEST_FAIL mismatch index=", _auto_portal_index, " expected_room=", _auto_portal_expected_room, " actual_room=", actual_room, " expected_portal=", _auto_portal_expected_portal, " actual_portal=", actual_portal, " expected_shot=", _auto_portal_expected_shot, " actual_shot=", actual_shot, " expected_state=", _auto_portal_expected_state, " actual_state=", actual_state, " expected_blend=", _auto_portal_expected_blend, " actual_blend=", actual_blend, " camera_owner=", _director.camera_owner if _director != null else "None", " camera_transition_active=", _director.camera_transition_active if _director != null else false, " active_portal=", _director.active_portal.portal_id if _director != null and _director.active_portal != null else &"")
			get_tree().quit(1)
			return
		print("AUTO_PORTAL_CASE_PASS index=", _auto_portal_index, " room=", actual_room, " portal=", actual_portal, " shot=", actual_shot, " state=", actual_state, " blend=", actual_blend)
		_advance_auto_portal_test()
		return

	if distance < _auto_portal_best_distance - 0.04:
		_auto_portal_best_distance = distance
		_auto_portal_stuck_time = 0.0
	else:
		_auto_portal_stuck_time += delta
	if _auto_portal_stuck_time > 1.7 or _auto_portal_elapsed > 8.0:
		_auto_portal_failed = true
		print("AUTO_PORTAL_TEST_FAIL stuck index=", _auto_portal_index, " distance=", distance, " position=", _player.global_position, " target=", _auto_portal_target)
		get_tree().quit(1)
		return
	_player.set_forced_move_direction(to_target.normalized())


func _start_sequence_test(test_name: String, waypoints: Array, start_room: StringName, expected_room: StringName, expected_shot: StringName) -> void:
	_open_ear_room_door_for_automation()
	_auto_sequence_name = test_name
	_auto_sequence_waypoints.clear()
	for point in waypoints:
		_auto_sequence_waypoints.append(point)
	if _auto_sequence_waypoints.size() < 2:
		print("AUTO_SEQUENCE_TEST_FAIL name=", _auto_sequence_name, " reason=not_enough_waypoints")
		get_tree().quit(1)
		return

	_auto_sequence_index = 1
	_auto_sequence_wait = 0.55
	_auto_sequence_finish_wait = -1.0
	_auto_sequence_elapsed = 0.0
	_auto_sequence_stuck_time = 0.0
	_auto_sequence_best_distance = INF
	_auto_sequence_failed = false
	_auto_sequence_expected_room = expected_room
	_auto_sequence_expected_shot = expected_shot
	if _director != null and bool(_director.get("continuous_spatial_units")):
		_auto_sequence_expected_shot = &"CharacterFollowInterior"
	_auto_sequence_seen_occluder = false
	_auto_sequence_min_tree_alpha = 1.0
	_auto_sequence_tree_restored = false
	_auto_sequence_max_camera_step = 0.0
	_auto_sequence_has_camera_position = false
	_player.speed = _auto_speed_override if _auto_speed_override > 0.0 else 2.10
	_set_player_position(_auto_sequence_waypoints[0])
	_force_active_room(start_room)
	_reset_test_metrics()
	_player.clear_forced_move_direction()
	print("AUTO_SEQUENCE_TEST_START name=", _auto_sequence_name, " waypoints=", _auto_sequence_waypoints.size(), " expected_room=", _auto_sequence_expected_room, " expected_shot=", _auto_sequence_expected_shot)


func _update_sequence_test(delta: float) -> void:
	if _auto_sequence_failed or _auto_sequence_index < 0:
		return
	if not _update_test_metrics(delta):
		_fail_sequence_test("room_flip_rate flips_last_second=%d" % _test_metric_room_flip_times.size())
		return
	_auto_sequence_elapsed += delta
	_update_sequence_camera_metrics()
	if _auto_sequence_name == "tree_occlusion_test":
		_update_tree_occlusion_metrics()

	if _player.global_position.y < -0.5:
		_fail_sequence_test("dropped y=%.3f position=%s" % [_player.global_position.y, _player.global_position])
		return
	if _auto_sequence_name == "wall_visibility_test" and _current_cutaway_walls_hidden():
		_fail_sequence_test("current_cutaway_wall_hard_hidden_during_path")
		return

	if _auto_sequence_finish_wait >= 0.0:
		_player.clear_forced_move_direction()
		_auto_sequence_finish_wait -= delta
		if _auto_sequence_finish_wait <= 0.0:
			_validate_sequence_test()
		return

	if _auto_sequence_wait > 0.0:
		_auto_sequence_wait -= delta
		_player.clear_forced_move_direction()
		return

	var target := _auto_sequence_waypoints[_auto_sequence_index]
	var to_target := target - _player.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.30:
		print("AUTO_SEQUENCE_WAYPOINT name=", _auto_sequence_name, " index=", _auto_sequence_index, " position=", _player.global_position)
		_auto_sequence_index += 1
		_auto_sequence_stuck_time = 0.0
		_auto_sequence_best_distance = INF
		_player.clear_forced_move_direction()
		if _auto_sequence_index >= _auto_sequence_waypoints.size():
			_auto_sequence_finish_wait = 0.90
			return
		_auto_sequence_wait = 0.18
		return

	if distance < _auto_sequence_best_distance - 0.04:
		_auto_sequence_best_distance = distance
		_auto_sequence_stuck_time = 0.0
	else:
		_auto_sequence_stuck_time += delta
	if _auto_sequence_stuck_time > 2.0 or _auto_sequence_elapsed > _auto_sequence_timeout:
		_fail_sequence_test("stuck distance=%.3f elapsed=%.3f position=%s target=%s index=%d" % [distance, _auto_sequence_elapsed, _player.global_position, target, _auto_sequence_index])
		return
	_player.set_forced_move_direction(to_target.normalized())


func _validate_sequence_test() -> void:
	var actual_room := _manager.current_room.room_id if _manager != null and _manager.current_room != null else &""
	var actual_shot: StringName = _director.active_shot_id if _director != null else &""
	if actual_room != _auto_sequence_expected_room or actual_shot != _auto_sequence_expected_shot:
		_fail_sequence_test("mismatch expected_room=%s actual_room=%s expected_shot=%s actual_shot=%s" % [_auto_sequence_expected_room, actual_room, _auto_sequence_expected_shot, actual_shot])
		return
	if _auto_sequence_max_camera_step > 1.20:
		_fail_sequence_test("camera_jump max_step=%.3f" % _auto_sequence_max_camera_step)
		return

	if _auto_sequence_name == "corridor_garden_return_test":
		var garden := _room_by_id(&"SmallGarden")
		var garden_visibility := String(garden.get_meta(&"visibility_state", "Unknown")) if garden != null else "Missing"
		if garden_visibility != "Continuous":
			_fail_sequence_test("garden_visibility expected=Continuous actual=%s" % garden_visibility)
			return

	if _auto_sequence_name == "tree_occlusion_test":
		if not _auto_sequence_seen_occluder:
			_fail_sequence_test("tree_occluder_not_detected")
			return
		if _auto_sequence_min_tree_alpha > 0.55:
			_fail_sequence_test("tree_alpha_not_reduced min_alpha=%.3f" % _auto_sequence_min_tree_alpha)
			return
		if not _auto_sequence_tree_restored:
			_fail_sequence_test("tree_alpha_not_restored final_alpha=%.3f" % minf(_node_min_alpha_by_name("NearCanopy"), _node_min_alpha_by_name("LowBranches")))
			return
		if not _tree_collision_exists():
			_fail_sequence_test("tree_collision_missing")
			return

	if _auto_sequence_name == "wall_visibility_test":
		if _current_cutaway_walls_hidden():
			_fail_sequence_test("current_cutaway_wall_hard_hidden")
			return

	print("AUTO_SEQUENCE_TEST_PASS name=", _auto_sequence_name, " final_room=", actual_room, " final_shot=", actual_shot, " max_camera_step=", _auto_sequence_max_camera_step, " room_flips=", _test_metric_room_flip_times.size(), " seen_occluder=", _auto_sequence_seen_occluder, " min_tree_alpha=", _auto_sequence_min_tree_alpha)
	_player.clear_forced_move_direction()
	get_tree().quit(0)


func _fail_sequence_test(reason: String) -> void:
	_auto_sequence_failed = true
	_player.clear_forced_move_direction()
	print("AUTO_SEQUENCE_TEST_FAIL name=", _auto_sequence_name, " reason=", reason, " position=", _player.global_position)
	get_tree().quit(1)


func _reset_test_metrics() -> void:
	_test_metric_elapsed = 0.0
	_test_metric_last_room = _manager.current_room.room_id if _manager != null and _manager.current_room != null else &""
	_test_metric_room_flip_times.clear()


func _update_test_metrics(delta: float) -> bool:
	_test_metric_elapsed += delta
	if _director != null and _director.current_room_count > 1:
		return false
	var room_id := _manager.current_room.room_id if _manager != null and _manager.current_room != null else &""
	if _test_metric_last_room == &"":
		_test_metric_last_room = room_id
	elif room_id != &"" and room_id != _test_metric_last_room:
		_test_metric_last_room = room_id
		_test_metric_room_flip_times.append(_test_metric_elapsed)
	var cutoff := _test_metric_elapsed - 1.0
	while not _test_metric_room_flip_times.is_empty() and _test_metric_room_flip_times[0] < cutoff:
		_test_metric_room_flip_times.pop_front()
	return _test_metric_room_flip_times.size() <= 2


func _update_sequence_camera_metrics() -> void:
	if _camera_rig == null:
		return
	if not _auto_sequence_has_camera_position:
		_auto_sequence_last_camera_position = _camera_rig.global_position
		_auto_sequence_has_camera_position = true
		return
	var step := _camera_rig.global_position.distance_to(_auto_sequence_last_camera_position)
	_auto_sequence_max_camera_step = maxf(_auto_sequence_max_camera_step, step)
	_auto_sequence_last_camera_position = _camera_rig.global_position


func _update_tree_occlusion_metrics() -> void:
	if _director != null and _director.occluder_count > 0:
		for occluder_name in _director.occluder_names:
			if occluder_name.contains("NearCanopy") or occluder_name.contains("LowBranches"):
				_auto_sequence_seen_occluder = true
	var alpha := minf(_node_min_alpha_by_name("NearCanopy"), _node_min_alpha_by_name("LowBranches"))
	_auto_sequence_min_tree_alpha = minf(_auto_sequence_min_tree_alpha, alpha)
	if _auto_sequence_seen_occluder and alpha > 0.82:
		_auto_sequence_tree_restored = true


func _node_min_alpha_by_name(node_name: String) -> float:
	for room in _rooms_root.get_children():
		var node := room.find_child(node_name, true, false)
		if node == null:
			node = room.find_child("*%s*" % node_name, true, false)
		if node != null:
			return _mesh_min_alpha(node)
	return 1.0


func _mesh_min_alpha(node: Node) -> float:
	var result := 1.0
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var material := mesh.material_override
		if material is StandardMaterial3D:
			result = minf(result, (material as StandardMaterial3D).albedo_color.a)
	for child in node.get_children():
		result = minf(result, _mesh_min_alpha(child))
	return result


func _tree_collision_exists() -> bool:
	var garden := _room_by_id(&"SmallGarden")
	return garden != null and garden.find_child("*TreeCollision*", true, false) != null


func _current_cutaway_walls_hidden() -> bool:
	var room: DioramaRoom = null
	if _director != null and _director.visibility_owner_id != &"":
		room = _room_by_id(_director.visibility_owner_id)
	if room == null and _manager != null:
		room = _manager.current_room
	if room == null:
		return false
	for path in room.cutaway_walls:
		var node := room.get_node_or_null(path) as Node3D
		if node != null and node.visible:
			return false
	return true


func _room_by_id(room_id: StringName) -> DioramaRoom:
	if not _rooms_by_id.has(String(room_id)):
		return null
	return _rooms_by_id[String(room_id)] as DioramaRoom


func _find_marker(room_id: StringName, marker_name: String) -> Marker3D:
	if not _rooms_by_id.has(String(room_id)):
		return null
	var room := _rooms_by_id[String(room_id)] as DioramaRoom
	var marker := room.find_child(marker_name, true, false) as Marker3D
	return marker


func _portal_by_id(portal_id: StringName):
	for portal in _portal_nodes:
		if portal != null and is_instance_valid(portal) and portal.portal_id == portal_id:
			return portal
	return null


func _setup_capture(capture_name: String) -> void:
	var preset := _capture_preset(capture_name)
	if preset.is_empty():
		print("CAPTURE_FAIL unknown=", capture_name)
		get_tree().quit(1)
		return
	_set_player_position(preset["player"])
	if bool(preset.get("accident", false)):
		_set_hall_accident_state(true)
	else:
		_set_hall_accident_state(false)
	if bool(preset.get("door_open", false)):
		_open_ear_room_door_for_automation()
	_force_active_room(preset["room"])
	if bool(preset.get("overview", false)) and _director != null:
		_director.set_overview_enabled(true)
	if bool(preset.get("boundary", false)):
		_show_boundaries = true
		if _boundary_debug_root != null:
			_boundary_debug_root.visible = true
	if bool(preset.get("collision", false)):
		_show_collision_debug = true
		_collision_debug_root.visible = true
	if bool(preset.get("shot_debug", false)):
		_show_shot_debug = true
		if _shot_debug_root != null:
			_shot_debug_root.visible = true
	if bool(preset.get("occlusion", false)):
		_show_occlusion_debug = true
	if bool(preset.get("scale", false)):
		_show_scale_debug = true
		if _scale_debug_root != null:
			_scale_debug_root.visible = true
	_capture_frames_remaining = 36


func _update_capture() -> void:
	_capture_frames_remaining -= 1
	if _capture_frames_remaining > 0:
		return
	if _capture_dir == "":
		_capture_dir = "user://captures"
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var texture := get_viewport().get_texture()
	if texture == null:
		print("CAPTURE_FAIL no_viewport_texture name=", _capture_name)
		get_tree().quit(1)
		return
	var image := texture.get_image()
	if image == null:
		print("CAPTURE_FAIL no_viewport_image name=", _capture_name)
		get_tree().quit(1)
		return
	var path := _capture_dir.path_join("%s.png" % _capture_name)
	var error := image.save_png(path)
	if error == OK:
		print("CAPTURE_SAVED ", path)
	else:
		print("CAPTURE_FAIL save_error=", error, " path=", path)
	get_tree().quit(0 if error == OK else 1)


func _capture_preset(capture_name: String) -> Dictionary:
	var presets := {
		"00_earroom_start": {"player": PLAYER_START, "room": &"EarRoom"},
		"01_earroom_approaching_doorway": {"player": Vector3(-8.60, 0.08, -3.05), "room": &"EarRoom"},
		"02_crossing_earroom_to_corridor": {"player": Vector3(-8.60, 0.08, -2.45), "room": &"EarRoom", "boundary": true},
		"03_corridor_approaching_garden": {"player": Vector3(-0.26, 0.08, -0.20), "room": &"RearDormCorridor"},
		"04_crossing_corridor_to_garden": {"player": Vector3(0.16, 0.08, 0.50), "room": &"RearDormCorridor", "boundary": true},
		"05_garden_settled": {"player": Vector3(3.72, 0.08, 3.28), "room": &"SmallGarden"},
		"06_garden_returning_to_corridor": {"player": Vector3(0.35, 0.08, 1.02), "room": &"SmallGarden"},
		"07_tree_canopy_faded": {"player": Vector3(1.70, 0.08, 5.20), "room": &"SmallGarden", "occlusion": true},
		"08_crossroad_player_visible": {"player": Vector3(7.05, 0.08, 3.05), "room": &"Crossroad"},
		"09_cremation_entrance_visible": {"player": Vector3(10.55, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"10_cremation_hall_full_shot": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior", "accident": true},
		"11_portal_debug": {"player": Vector3(0.16, 0.08, 0.50), "room": &"RearDormCorridor", "boundary": true},
		"12_collision_debug": {"player": Vector3(0.38, 0.08, 0.65), "room": &"SmallGarden", "boundary": true, "collision": true},
		"13_shot_anchor_deadzone_debug": {"player": Vector3(3.72, 0.08, 3.28), "room": &"SmallGarden", "shot_debug": true},
		"14_editor_overview": {"player": Vector3(3.0, 0.08, 3.7), "room": &"SmallGarden", "overview": true, "boundary": true},
		"Scale_EarRoom": {"player": Vector3(-8.75, 0.08, -4.15), "room": &"EarRoom", "scale": true},
		"Scale_RearDormCorridor": {"player": Vector3(-3.80, 0.08, -0.82), "room": &"RearDormCorridor", "scale": true},
		"Scale_SmallGarden": {"player": Vector3(4.85, 0.08, 6.85), "room": &"SmallGarden", "scale": true},
		"Scale_Crossroad": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad", "scale": true},
		"Scale_CremationEntrance": {"player": Vector3(10.25, 0.08, 3.05), "room": &"CremationHallEntrance", "scale": true},
		"Scale_CremationHall": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior", "scale": true},
		"EarRoom_Scale_Before_After": {"player": Vector3(-8.75, 0.08, -4.15), "room": &"EarRoom", "scale": true},
		"RearCorridor_Scale_Before_After": {"player": Vector3(-3.80, 0.08, -0.82), "room": &"RearDormCorridor", "scale": true},
		"SmallGarden_Scale_Before_After": {"player": Vector3(4.85, 0.08, 6.85), "room": &"SmallGarden", "scale": true},
		"Crossroad_Scale_Before_After": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad", "scale": true},
		"CremationEntrance_Scale_Before_After": {"player": Vector3(10.25, 0.08, 3.05), "room": &"CremationHallEntrance", "scale": true},
		"CremationHall_Scale_Before_After": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior", "scale": true},
		"Cleanup_EarRoom_After": {"player": Vector3(-8.60, 0.08, -3.70), "room": &"EarRoom"},
		"Cleanup_RearCorridor_After": {"player": Vector3(-3.80, 0.08, -0.82), "room": &"RearDormCorridor"},
		"Cleanup_SmallGarden_After": {"player": Vector3(4.85, 0.08, 6.85), "room": &"SmallGarden"},
		"Cleanup_Crossroad_After": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad"},
		"Cleanup_CremationEntrance_After": {"player": Vector3(10.25, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"Cleanup_CremationHall_After": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior"},
		"Wall_01_EarRoom_FormalExpansion": {"player": Vector3(-8.60, 0.08, -3.70), "room": &"EarRoom"},
		"Wall_02_EarRoom_ToCorridor_Crossing": {"player": Vector3(-8.60, 0.08, -2.45), "room": &"EarRoom", "boundary": true},
		"Wall_03_Corridor_FormalExpansion": {"player": Vector3(-3.80, 0.08, -0.82), "room": &"RearDormCorridor"},
		"Wall_04_Corridor_ToGarden_Preview": {"player": Vector3(-0.20, 0.08, -0.65), "room": &"RearDormCorridor"},
		"Wall_05_SmallGarden_ReturnAndExit": {"player": Vector3(4.60, 0.08, 3.45), "room": &"SmallGarden"},
		"Wall_06_Crossroad_TurnWall": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad"},
		"Wall_07_CremationApproach_SharedShot": {"player": Vector3(9.60, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"Wall_08_Entrance_HallPreview": {"player": Vector3(11.25, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"Wall_09_CremationHall_FormalExpansion": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior"},
		"Wall_10_ReverseReturn_State": {"player": Vector3(10.55, 0.08, 3.05), "room": &"CremationHallEntrance", "boundary": true},
		"Wall_11_WallGroup_Debug": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad", "overview": true, "boundary": true},
		"Wall_12_BoundaryCollision_Independent": {"player": Vector3(10.25, 0.08, 3.05), "room": &"CremationHallEntrance", "collision": true, "boundary": true},
		"SCALE_PLAN_TOP_VIEW": {"player": Vector3(3.00, 0.08, 3.70), "room": &"SmallGarden", "overview": true, "scale": true},
		"StarfruitTree_Fade": {"player": Vector3(1.70, 0.08, 5.20), "room": &"SmallGarden", "occlusion": true},
		"Crossroad_PlayerFullVisible": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad"},
		"CremationEntrance_PorchComplete": {"player": Vector3(10.55, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"CremationHall_FurnaceAssembly": {"player": Vector3(17.55, 0.08, 2.70), "room": &"CremationHallInterior"},
		"Portal_Debug": {"player": Vector3(9.50, 0.08, 3.05), "room": &"Crossroad", "boundary": true},
		"Collision_Debug": {"player": Vector3(10.25, 0.08, 3.05), "room": &"CremationHallEntrance", "collision": true, "boundary": true},
		"Shot_DeadZone_Debug": {"player": Vector3(4.85, 0.08, 6.85), "room": &"SmallGarden", "shot_debug": true},
		"Editor_Overview": {"player": Vector3(3.00, 0.08, 3.70), "room": &"SmallGarden", "overview": true, "boundary": true},
		"NormalMode_NoDebug": {"player": Vector3(4.85, 0.08, 6.85), "room": &"SmallGarden"}
		,
		"V53_A_DoorClosed": {"player": Vector3(-8.60, 0.08, -3.05), "room": &"EarRoom"},
		"V53_A_DoorOpen": {"player": Vector3(-8.60, 0.08, -2.45), "room": &"EarRoom", "door_open": true},
		"V53_A_CorridorBack": {"player": Vector3(-8.60, 0.08, -1.18), "room": &"RearDormCorridor", "door_open": true},
		"V53_B_CourtyardCenter": {"player": Vector3(3.72, 0.08, 3.28), "room": &"SmallGarden"},
		"V53_B_DoglegToPorch": {"player": Vector3(8.05, 0.08, 3.45), "room": &"Crossroad"},
		"V53_C_PorchFacade": {"player": Vector3(10.55, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"V53_C_HallWorkBay": {"player": Vector3(15.40, 0.08, 4.80), "room": &"CremationHallInterior"},
		"V53_C_FurnaceLane": {"player": Vector3(17.55, 0.08, 2.70), "room": &"CremationHallInterior"}
	}
	return presets.get(capture_name, {})
