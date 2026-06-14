extends Node3D

const ROOM_SCRIPT := preload("res://scripts/diorama_room.gd")
const PLAYER_SCRIPT := preload("res://scripts/diorama_player.gd")
const CAMERA_RIG_SCRIPT := preload("res://scripts/diorama_camera_rig.gd")
const ROOM_MANAGER_SCRIPT := preload("res://scripts/diorama_room_manager.gd")
const DIRECTOR_SCRIPT := preload("res://scripts/shot_director.gd")
const PORTAL_SCRIPT := preload("res://scripts/room_portal_3d.gd")
const SHOT_SCRIPT := preload("res://scripts/camera_shot_profile.gd")

const FLOOR_THICKNESS := 0.16
const WALL_THICKNESS := 0.24
const LOW_WALL_HEIGHT := 0.86
const ROOM_WALL_HEIGHT := 2.35
const HALL_WALL_HEIGHT := 3.05
const PLAYER_START := Vector3(-8.65, 0.08, -4.95)

var _mat_cache: Dictionary = {}
var _rooms_root: Node3D
var _portals_root: Node3D
var _player: DioramaPlayer
var _camera_rig: DioramaCameraRig
var _manager: DioramaRoomManager
var _director
var _debug_label: Label
var _collision_debug_root: Node3D
var _boundary_debug_root: Node3D
var _shot_debug_root: Node3D
var _hall_before_state: Node3D
var _hall_after_state: Node3D
var _hall_after_accident := false
var _show_boundaries := false
var _show_collision_debug := false
var _show_shot_debug := false
var _show_occlusion_debug := false
var _last_safe_position := PLAYER_START
var _minimum_player_y := 999.0
var _marker_nodes: Array[Marker3D] = []
var _threshold_markers: Array[Marker3D] = []
var _portal_nodes: Array[Node] = []
var _rooms_by_id: Dictionary = {}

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
var _auto_garden_return_video := false
var _auto_speed_override := -1.0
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
	_update_automation(delta)
	_reapply_hall_state_when_current()
	_update_debug_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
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

	_rooms_root = Node3D.new()
	_rooms_root.name = "Rooms"
	add_child(_rooms_root)

	_portals_root = Node3D.new()
	_portals_root.name = "Portals"
	add_child(_portals_root)

	_build_ear_room()
	_build_rear_dorm_corridor()
	_build_small_garden()
	_build_crossroad()
	_build_cremation_hall_entrance()
	_build_cremation_hall_interior()
	_build_portals()
	_build_shot_debug_visuals()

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

	_director = DIRECTOR_SCRIPT.new()
	_director.name = "ShotDirector"
	_director.rooms_root = _rooms_root
	_director.room_manager = _manager
	_director.camera_rig = _camera_rig
	_director.player = _player
	add_child(_director)

	_debug_label = _make_debug_ui()
	_set_hall_accident_state(false)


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
	room.name = room_name
	room.room_id = StringName(room_name)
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
	visibility.add_child(_make_group("PreviousAdjacent"))
	visibility.add_child(_make_group("NextAdjacent"))
	room.add_child(visibility)

	_rooms_root.add_child(room)
	_rooms_by_id[room_name] = room
	return room


func _make_group(group_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	return group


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
	profile.room_center_weight = center_weight
	profile.dead_zone_width = dead_zone.x
	profile.dead_zone_height = dead_zone.y
	profile.forward_look_ahead = lookahead_distance
	room.shot_profiles.append(profile)
	return profile


func _build_ear_room() -> void:
	var room := _create_room(
		"EarRoom",
		Vector3(-8.6, 0.0, -4.75),
		Vector2(4.4, 4.0),
		true,
		5.4,
		0.55,
		Vector3(0.05, 0.0, 0.05),
		12.2,
		0.50,
		&"",
		&"RearDormCorridor",
		5.2,
		1.05
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "Floor", Vector3(4.4, FLOOR_THICKNESS, 4.0), Vector3(-8.6, -0.08, -4.75), Color(0.64, 0.65, 0.62), false)
	var west := _add_box(walls, wall_collision, "WestWall", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 4.0), Vector3(-10.8, ROOM_WALL_HEIGHT * 0.5, -4.75), Color(0.72, 0.73, 0.70))
	var north := _add_box(walls, wall_collision, "NorthWall", Vector3(4.4, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-8.6, ROOM_WALL_HEIGHT * 0.5, -6.75), Color(0.72, 0.73, 0.70))
	var east := _add_box(walls, wall_collision, "EastWall", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 4.0), Vector3(-6.4, ROOM_WALL_HEIGHT * 0.5, -4.75), Color(0.72, 0.73, 0.70))
	var south_l := _add_box(transition, wall_collision, "SouthDoorWestJamb", Vector3(1.18, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-9.81, ROOM_WALL_HEIGHT * 0.5, -2.75), Color(0.72, 0.73, 0.70))
	var south_r := _add_box(transition, wall_collision, "SouthDoorEastJamb", Vector3(1.18, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-7.39, ROOM_WALL_HEIGHT * 0.5, -2.75), Color(0.72, 0.73, 0.70))
	_add_box(transition, null, "DoorLintel_ToCorridor", Vector3(1.42, 0.34, WALL_THICKNESS), Vector3(-8.60, 2.18, -2.75), Color(0.64, 0.65, 0.61), false)
	_add_box(transition, floor_collision, "DoorThreshold_ToCorridor", Vector3(1.42, FLOOR_THICKNESS, 0.84), Vector3(-8.60, -0.08, -2.55), Color(0.49, 0.51, 0.48), false)

	_add_box(props, prop_collision, "SingleBed", Vector3(1.92, 0.45, 0.86), Vector3(-9.65, 0.22, -5.62), Color(0.77, 0.76, 0.70))
	_add_box(props, null, "BedPillow", Vector3(0.55, 0.18, 0.48), Vector3(-10.12, 0.56, -5.62), Color(0.83, 0.82, 0.77), false)
	_add_box(props, prop_collision, "WorkDesk", Vector3(1.08, 0.48, 0.72), Vector3(-7.20, 0.24, -5.40), Color(0.58, 0.55, 0.48))
	_add_box(props, prop_collision, "Chair", Vector3(0.40, 0.46, 0.40), Vector3(-7.20, 0.23, -4.80), Color(0.52, 0.50, 0.44))
	_add_box(props, null, "WallNoticeBoard", Vector3(1.15, 0.70, 0.06), Vector3(-8.62, 1.25, -6.62), Color(0.44, 0.46, 0.42), false)
	_add_box(props, null, "ShoesByBed", Vector3(0.44, 0.10, 0.28), Vector3(-10.16, 0.05, -4.70), Color(0.38, 0.37, 0.33), false)

	room.main_walls = [room.get_path_to(north)]
	room.cutaway_walls = [room.get_path_to(west), room.get_path_to(east), room.get_path_to(south_l), room.get_path_to(south_r)]
	room.transition_walls = []
	room.default_shot_id = &"Shot_EarRoom"
	_add_shot_profile(room, &"Shot_EarRoom", 5.4, 0.55, Vector3(0.05, 0.0, -0.04), 12.2, 0.48, Vector2(0.46, 0.36), 0.60)

	_add_marker(room, "SpawnPoints", "Spawn_EarRoom_FromCorridor", PLAYER_START)
	_add_marker(room, "Exits", "Exit_EarRoom_ToCorridor", Vector3(-8.60, 0.08, -2.45))
	_add_transition(room, "EarRoom_ToCorridor", Vector3(-8.60, 0.08, -3.05), Vector3(-8.60, 0.08, -2.56), Vector3(-8.60, 0.08, -2.05))
	_add_marker(room, "InteractionMarkers", "BedMarker", Vector3(-9.55, 0.08, -5.20))
	_add_marker(room, "InteractionMarkers", "DeskMarker", Vector3(-7.20, 0.08, -5.03))
	_add_adjacent_boxes(room, "NextAdjacent", [
		{"name": "CorridorDoorPreviewFloor", "size": Vector3(1.25, 0.05, 1.05), "pos": Vector3(-8.60, 0.02, -2.02), "color": Color(0.50, 0.52, 0.49)},
		{"name": "CorridorDoorPreviewWall", "size": Vector3(1.85, 1.0, 0.10), "pos": Vector3(-8.60, 0.50, -1.55), "color": Color(0.55, 0.57, 0.54)}
	])


func _build_rear_dorm_corridor() -> void:
	var room := _create_room(
		"RearDormCorridor",
		Vector3(-4.6, 0.0, -1.0),
		Vector2(11.6, 2.5),
		false,
		7.4,
		0.65,
		Vector3(0.25, 0.0, 0.0),
		15.5,
		0.55,
		&"EarRoom",
		&"SmallGarden",
		8.0,
		0.92
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "Floor", Vector3(11.6, FLOOR_THICKNESS, 2.5), Vector3(-4.6, -0.08, -1.0), Color(0.62, 0.63, 0.60), false)
	_add_box(floor, floor_collision, "EarRoomDoorLanding", Vector3(1.30, FLOOR_THICKNESS, 0.95), Vector3(-8.60, -0.08, -2.08), Color(0.59, 0.61, 0.58), false)
	_add_box(floor, floor_collision, "GardenGateLanding", Vector3(1.95, FLOOR_THICKNESS, 1.42), Vector3(0.08, -0.08, 0.12), Color(0.59, 0.61, 0.58), false)

	var north_left := _add_box(walls, wall_collision, "NorthDormWall_Left", Vector3(1.52, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-9.64, ROOM_WALL_HEIGHT * 0.5, -2.25), Color(0.70, 0.71, 0.68))
	var north_mid := _add_box(walls, wall_collision, "NorthDormWall_Mid", Vector3(4.10, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-5.55, ROOM_WALL_HEIGHT * 0.5, -2.25), Color(0.70, 0.71, 0.68))
	var north_right := _add_box(walls, wall_collision, "NorthDormWall_Right", Vector3(3.05, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-1.20, ROOM_WALL_HEIGHT * 0.5, -2.25), Color(0.70, 0.71, 0.68))
	var south_left := _add_box(walls, wall_collision, "OuterRailing_Left", Vector3(5.05, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(-7.45, LOW_WALL_HEIGHT * 0.5, 0.25), Color(0.58, 0.61, 0.58))
	var south_mid := _add_box(walls, wall_collision, "OuterRailing_Mid", Vector3(3.00, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(-2.15, LOW_WALL_HEIGHT * 0.5, 0.25), Color(0.58, 0.61, 0.58))
	var west := _add_box(walls, wall_collision, "WestEndWall", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 2.5), Vector3(-10.40, ROOM_WALL_HEIGHT * 0.5, -1.0), Color(0.70, 0.71, 0.68))
	_add_hidden_collision(hidden_collision, "EastEndHiddenBoundary", Vector3(WALL_THICKNESS, 1.8, 1.82), Vector3(1.20, 0.90, -1.12))
	_add_box(transition, null, "EarRoomDoorFrame", Vector3(1.58, 1.45, 0.12), Vector3(-8.60, 0.72, -2.10), Color(0.50, 0.52, 0.49), false)
	_add_box(transition, null, "GardenGateFrame", Vector3(2.05, 1.40, 0.14), Vector3(0.08, 0.70, 0.38), Color(0.54, 0.56, 0.53), false)

	for i in range(4):
		var x := -7.85 + float(i) * 2.35
		_add_box(props, null, "HighWindow_%d" % i, Vector3(0.98, 0.36, 0.06), Vector3(x, 1.55, -2.12), Color(0.42, 0.45, 0.45), false)
	_add_box(props, null, "Radiator", Vector3(0.94, 0.62, 0.16), Vector3(-4.40, 0.36, -2.05), Color(0.55, 0.56, 0.53), false)
	_add_box(props, null, "DutyBoard", Vector3(1.25, 0.72, 0.08), Vector3(-2.95, 1.08, -2.10), Color(0.43, 0.47, 0.43), false)
	_add_box(props, prop_collision, "NarrowLedgerTable", Vector3(1.15, 0.46, 0.58), Vector3(-1.15, 0.23, -1.78), Color(0.56, 0.54, 0.48))
	_add_capsule(props, "CorridorNPC", Vector3(-6.40, 0.05, -0.70), Color(0.72, 0.72, 0.68), 0.18, 0.92)

	room.main_walls = [room.get_path_to(north_left), room.get_path_to(north_mid), room.get_path_to(north_right)]
	room.cutaway_walls = [room.get_path_to(south_left), room.get_path_to(south_mid)]
	room.transition_walls = [room.get_path_to(west)]
	room.default_shot_id = &"Shot_RearCorridor"
	_add_shot_profile(room, &"Shot_RearCorridor", 7.4, 0.65, Vector3(0.05, 0.0, -0.02), 15.5, 0.52, Vector2(0.68, 0.40), 1.40)

	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromEarRoom", Vector3(-8.60, 0.08, -1.12))
	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromGarden", Vector3(0.15, 0.08, -0.35))
	_add_marker(room, "Exits", "Exit_Corridor_ToEarRoom", Vector3(-8.60, 0.08, -2.05))
	_add_marker(room, "Exits", "Exit_Corridor_ToGarden", Vector3(0.08, 0.08, 0.38))
	_add_transition(room, "Corridor_ToGarden", Vector3(-0.25, 0.08, -0.18), Vector3(0.08, 0.08, 0.28), Vector3(0.38, 0.08, 0.76))
	_add_marker(room, "InteractionMarkers", "DutyBoardMarker", Vector3(-2.95, 0.08, -1.72))
	_add_marker(room, "InteractionMarkers", "LedgerMarker", Vector3(-1.15, 0.08, -1.42))
	_add_adjacent_boxes(room, "PreviousAdjacent", [
		{"name": "EarRoomDoorPreview", "size": Vector3(1.28, 1.0, 0.08), "pos": Vector3(-8.60, 0.50, -2.70), "color": Color(0.56, 0.57, 0.53)},
		{"name": "EarRoomFloorPreview", "size": Vector3(1.36, 0.05, 1.05), "pos": Vector3(-8.60, 0.02, -2.88), "color": Color(0.57, 0.59, 0.56)}
	])
	_add_adjacent_boxes(room, "NextAdjacent", [
		{"name": "GardenGatePreviewFloor", "size": Vector3(2.0, 0.05, 1.18), "pos": Vector3(0.25, 0.02, 0.78), "color": Color(0.54, 0.58, 0.52)},
		{"name": "GardenTreeCrownPreview", "size": Vector3(1.5, 0.50, 1.2), "pos": Vector3(1.40, 1.55, 1.68), "color": Color(0.68, 0.72, 0.65)}
	])


func _build_small_garden() -> void:
	var room := _create_room(
		"SmallGarden",
		Vector3(2.85, 0.0, 3.85),
		Vector2(8.0, 7.1),
		false,
		8.8,
		0.80,
		Vector3(0.05, 0.0, 0.28),
		18.4,
		0.64,
		&"RearDormCorridor",
		&"Crossroad",
		10.0,
		1.03
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var deco := _group(room, "Visuals/DecorativeElements")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	_add_box(floor, floor_collision, "StoneFloor", Vector3(8.0, FLOOR_THICKNESS, 7.1), Vector3(2.85, -0.08, 3.85), Color(0.60, 0.63, 0.58), false)
	_add_box(floor, floor_collision, "CorridorGardenStep_Outer", Vector3(1.95, FLOOR_THICKNESS, 0.48), Vector3(0.15, -0.08, 0.68), Color(0.50, 0.52, 0.49), false)
	_add_box(floor, floor_collision, "CorridorGardenStep_Inner", Vector3(1.65, FLOOR_THICKNESS, 0.44), Vector3(0.35, -0.08, 1.02), Color(0.52, 0.54, 0.50), false)

	var north_left := _add_box(walls, wall_collision, "NorthLowWall_Left", Vector3(0.42, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(-0.94, LOW_WALL_HEIGHT * 0.5, 0.30), Color(0.56, 0.59, 0.55))
	var north_right := _add_box(walls, wall_collision, "NorthLowWall_Right", Vector3(4.45, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(4.38, LOW_WALL_HEIGHT * 0.5, 0.30), Color(0.56, 0.59, 0.55))
	var west_south := _add_box(walls, wall_collision, "WestLowWall_South", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 5.5), Vector3(-1.15, LOW_WALL_HEIGHT * 0.5, 4.45), Color(0.56, 0.59, 0.55))
	var south := _add_box(walls, wall_collision, "SouthLowWall", Vector3(8.0, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(2.85, LOW_WALL_HEIGHT * 0.5, 7.40), Color(0.56, 0.59, 0.55))
	var east_n := _add_box(walls, wall_collision, "EastLowWall_North", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 2.05), Vector3(6.85, LOW_WALL_HEIGHT * 0.5, 1.32), Color(0.56, 0.59, 0.55))
	var east_s := _add_box(walls, wall_collision, "EastLowWall_South", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 2.15), Vector3(6.85, LOW_WALL_HEIGHT * 0.5, 6.32), Color(0.56, 0.59, 0.55))
	_add_hidden_collision(hidden_collision, "GardenEastHiddenGateRail", Vector3(WALL_THICKNESS, 1.0, 0.80), Vector3(6.92, 0.50, 4.95))
	_add_box(transition, null, "GardenGatePosts", Vector3(2.05, 1.18, 0.16), Vector3(0.20, 0.59, 0.45), Color(0.54, 0.56, 0.52), false)
	_add_box(transition, null, "CrossroadGateThreshold", Vector3(0.58, 0.08, 1.70), Vector3(6.62, 0.04, 3.45), Color(0.48, 0.50, 0.47), false)

	_add_box(props, prop_collision, "TreePlanterBase", Vector3(1.78, 0.34, 1.78), Vector3(3.12, 0.17, 4.78), Color(0.51, 0.54, 0.50))
	var tree := _make_group("StarfruitTree")
	deco.add_child(tree)
	_add_cylinder(tree, null, "Trunk", 0.28, 1.96, Vector3(3.12, 1.02, 4.78), Color(0.52, 0.50, 0.44))
	var far_canopy := _add_sphere(tree, "FarCanopy", Vector3(3.42, 2.66, 5.02), Vector3(1.58, 0.82, 1.42), Color(0.75, 0.78, 0.72))
	var near_canopy := _add_sphere(tree, "NearCanopy", Vector3(2.42, 2.36, 4.42), Vector3(1.26, 0.68, 1.10), Color(0.71, 0.75, 0.68))
	var low_branches := _add_sphere(tree, "LowBranches", Vector3(2.08, 1.72, 4.10), Vector3(0.86, 0.38, 0.78), Color(0.69, 0.73, 0.66))
	near_canopy.add_to_group(&"camera_occluder")
	low_branches.add_to_group(&"camera_occluder")
	_add_collision_body(prop_collision, "TreeCollision", Vector3(1.55, 1.32, 1.55), Vector3(3.12, 0.66, 4.78), Color(0.92, 0.28, 0.20, 0.24))
	_add_box(props, prop_collision, "Bench", Vector3(1.55, 0.36, 0.42), Vector3(1.05, 0.18, 6.28), Color(0.55, 0.53, 0.46))
	_add_box(props, prop_collision, "PlanterWest", Vector3(0.66, 0.42, 2.85), Vector3(-0.55, 0.21, 3.70), Color(0.44, 0.52, 0.45))
	_add_box(props, prop_collision, "PlanterEast", Vector3(0.66, 0.42, 2.30), Vector3(6.12, 0.21, 5.86), Color(0.44, 0.52, 0.45))
	_add_box(props, null, "OfficeLockedDoorHint", Vector3(0.08, 1.18, 0.92), Vector3(6.74, 0.59, 1.05), Color(0.38, 0.40, 0.38), false)

	room.main_walls = [room.get_path_to(north_left), room.get_path_to(north_right), room.get_path_to(east_n)]
	room.cutaway_walls = [room.get_path_to(south), room.get_path_to(west_south)]
	room.transition_walls = [room.get_path_to(east_s)]
	room.occlusion_fade_paths = [room.get_path_to(near_canopy), room.get_path_to(low_branches)]
	room.occlusion_fade_radius = 2.65
	room.occlusion_fade_alpha = 0.30
	room.default_shot_id = &"Shot_SmallGarden"
	_add_shot_profile(room, &"Shot_SmallGarden", 8.8, 0.80, Vector3(0.02, 0.0, 0.18), 18.0, 0.58, Vector2(0.72, 0.54), 1.00)

	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCorridor", Vector3(0.45, 0.08, 1.25))
	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCrossroad", Vector3(6.15, 0.08, 3.45))
	_add_marker(room, "Exits", "Exit_Garden_ToCorridor", Vector3(0.28, 0.08, 0.68))
	_add_marker(room, "Exits", "Exit_Garden_ToCrossroad", Vector3(6.65, 0.08, 3.45))
	_add_transition(room, "Garden_ToCrossroad", Vector3(5.65, 0.08, 3.45), Vector3(6.55, 0.08, 3.45), Vector3(7.10, 0.08, 3.20))
	_add_marker(room, "InteractionMarkers", "CarambolaTreeMarker", Vector3(2.90, 0.08, 4.45))
	_add_marker(room, "InteractionMarkers", "BenchMarker", Vector3(1.05, 0.08, 6.28))
	_add_marker(room, "InteractionMarkers", "LockedOfficeMarker", Vector3(6.45, 0.08, 1.05))
	_add_adjacent_boxes(room, "PreviousAdjacent", [
		{"name": "CorridorGatePreview", "size": Vector3(1.9, 1.0, 0.10), "pos": Vector3(0.18, 0.50, 0.26), "color": Color(0.55, 0.57, 0.54)},
		{"name": "CorridorFloorPreview", "size": Vector3(1.9, 0.05, 0.86), "pos": Vector3(0.18, 0.02, -0.08), "color": Color(0.55, 0.57, 0.54)}
	])
	_add_adjacent_boxes(room, "NextAdjacent", [
		{"name": "CrossroadMouthPreview", "size": Vector3(1.10, 0.05, 1.7), "pos": Vector3(6.95, 0.02, 3.45), "color": Color(0.52, 0.54, 0.50)},
		{"name": "CrossroadShortWallPreview", "size": Vector3(0.20, 0.85, 1.9), "pos": Vector3(7.38, 0.42, 3.45), "color": Color(0.52, 0.55, 0.52)}
	])


func _build_crossroad() -> void:
	var room := _create_room(
		"Crossroad",
		Vector3(7.05, 0.0, 3.05),
		Vector2(2.9, 3.5),
		false,
		6.0,
		0.55,
		Vector3(0.15, 0.0, 0.0),
		14.0,
		0.58,
		&"SmallGarden",
		&"CremationHallEntrance",
		6.4,
		0.90
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")

	_add_box(floor, floor_collision, "Floor", Vector3(2.9, FLOOR_THICKNESS, 3.5), Vector3(7.05, -0.08, 3.05), Color(0.58, 0.60, 0.56), false)
	var north := _add_box(walls, wall_collision, "NorthShortWall", Vector3(2.9, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(7.05, LOW_WALL_HEIGHT * 0.5, 1.30), Color(0.52, 0.55, 0.52))
	var south := _add_box(walls, wall_collision, "SouthShortWall", Vector3(2.9, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(7.05, LOW_WALL_HEIGHT * 0.5, 4.80), Color(0.52, 0.55, 0.52))
	var pinch_n := _add_box(transition, wall_collision, "CremationPinchNorth", Vector3(0.32, 1.28, 0.92), Vector3(8.35, 0.64, 1.95), Color(0.58, 0.60, 0.56))
	var pinch_s := _add_box(transition, wall_collision, "CremationPinchSouth", Vector3(0.32, 1.28, 0.92), Vector3(8.35, 0.64, 4.15), Color(0.58, 0.60, 0.56))
	_add_box(props, null, "FloorDrainExtension", Vector3(2.28, 0.05, 0.14), Vector3(7.05, 0.03, 4.35), Color(0.30, 0.35, 0.33), false)
	_add_box(props, null, "WorkAreaSignBoard", Vector3(0.86, 0.62, 0.08), Vector3(7.85, 0.95, 1.52), Color(0.44, 0.45, 0.40), false)

	room.main_walls = [room.get_path_to(north), room.get_path_to(pinch_n)]
	room.cutaway_walls = [room.get_path_to(south)]
	room.transition_walls = [room.get_path_to(pinch_s)]
	room.default_shot_id = &"Shot_CremationApproach"
	_add_shot_profile(room, &"Shot_CremationApproach", 6.3, 0.58, Vector3(0.05, 0.0, 0.00), 14.2, 0.54, Vector2(0.52, 0.38), 1.20)

	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromGarden", Vector3(6.10, 0.08, 3.45))
	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromCremationEntrance", Vector3(8.00, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_Crossroad_ToGarden", Vector3(5.72, 0.08, 3.45))
	_add_marker(room, "Exits", "Exit_Crossroad_ToCremationEntrance", Vector3(8.30, 0.08, 3.05))
	_add_transition(room, "Crossroad_ToCremationEntrance", Vector3(7.72, 0.08, 3.05), Vector3(8.35, 0.08, 3.05), Vector3(8.85, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "WorkAreaSignMarker", Vector3(7.85, 0.08, 1.80))
	_add_adjacent_boxes(room, "PreviousAdjacent", [
		{"name": "GardenExitPreview", "size": Vector3(1.25, 0.05, 1.55), "pos": Vector3(5.84, 0.02, 3.55), "color": Color(0.52, 0.57, 0.50)},
		{"name": "GardenTreeEdgePreview", "size": Vector3(1.0, 0.45, 1.0), "pos": Vector3(5.12, 1.40, 4.20), "color": Color(0.66, 0.70, 0.63)}
	])
	_add_adjacent_boxes(room, "NextAdjacent", [
		{"name": "EntranceFramePreview", "size": Vector3(0.36, 1.35, 1.65), "pos": Vector3(8.78, 0.68, 3.05), "color": Color(0.58, 0.60, 0.56)},
		{"name": "EntranceFloorPreview", "size": Vector3(1.00, 0.05, 1.70), "pos": Vector3(8.80, 0.02, 3.05), "color": Color(0.56, 0.58, 0.54)}
	])


func _build_cremation_hall_entrance() -> void:
	var room := _create_room(
		"CremationHallEntrance",
		Vector3(9.05, 0.0, 3.05),
		Vector2(3.0, 3.5),
		false,
		6.3,
		0.60,
		Vector3(0.18, 0.0, 0.0),
		14.8,
		0.55,
		&"Crossroad",
		&"CremationHallInterior",
		6.8,
		0.98
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")
	var hidden_collision := _group(room, "Collisions/HiddenBoundaryCollisions")

	_add_box(floor, floor_collision, "Floor", Vector3(3.0, FLOOR_THICKNESS, 3.5), Vector3(9.05, -0.08, 3.05), Color(0.57, 0.58, 0.55), false)
	_add_box(floor, floor_collision, "DoorThreshold_ToHall", Vector3(0.72, FLOOR_THICKNESS, 1.72), Vector3(10.30, -0.08, 3.05), Color(0.47, 0.49, 0.46), false)
	var north := _add_box(walls, wall_collision, "NorthAnteroomWall", Vector3(2.82, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(9.05, ROOM_WALL_HEIGHT * 0.5, 1.30), Color(0.66, 0.67, 0.63))
	var south := _add_box(walls, wall_collision, "SouthAnteroomWall", Vector3(2.82, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(9.05, ROOM_WALL_HEIGHT * 0.5, 4.80), Color(0.66, 0.67, 0.63))
	var pillar_n := _add_box(transition, wall_collision, "ThickPortalNorthPillar", Vector3(0.36, 2.15, 0.78), Vector3(10.38, 1.07, 1.88), Color(0.62, 0.63, 0.60))
	var pillar_s := _add_box(transition, wall_collision, "ThickPortalSouthPillar", Vector3(0.36, 2.15, 0.78), Vector3(10.38, 1.07, 4.22), Color(0.62, 0.63, 0.60))
	_add_box(transition, null, "PortalLintel", Vector3(0.40, 0.35, 2.72), Vector3(10.38, 2.28, 3.05), Color(0.62, 0.63, 0.60), false)
	_add_box(transition, null, "OuterStep", Vector3(1.15, 0.10, 1.85), Vector3(8.20, 0.05, 3.05), Color(0.48, 0.50, 0.47), false)
	_add_hidden_collision(hidden_collision, "EntranceNorthDropBoundary", Vector3(0.95, 1.4, WALL_THICKNESS), Vector3(7.92, 0.70, 1.30))
	_add_hidden_collision(hidden_collision, "EntranceSouthDropBoundary", Vector3(0.95, 1.4, WALL_THICKNESS), Vector3(7.92, 0.70, 4.80))
	_add_box(props, null, "CremationDoorPlaque", Vector3(0.08, 0.44, 0.80), Vector3(10.18, 1.24, 1.55), Color(0.42, 0.43, 0.38), false)

	room.main_walls = [room.get_path_to(north), room.get_path_to(pillar_n)]
	room.cutaway_walls = [room.get_path_to(south)]
	room.transition_walls = [room.get_path_to(pillar_s)]
	room.default_shot_id = &"Shot_CremationApproach"
	_add_shot_profile(room, &"Shot_CremationApproach", 6.3, 0.58, Vector3(0.16, 0.0, 0.00), 14.4, 0.54, Vector2(0.52, 0.38), 1.20)

	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromCrossroad", Vector3(8.65, 0.08, 3.05))
	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromHall", Vector3(10.05, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_CremationEntrance_ToCrossroad", Vector3(7.75, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_CremationEntrance_ToHall", Vector3(10.40, 0.08, 3.05))
	_add_transition(room, "CremationEntrance_ToHall", Vector3(9.82, 0.08, 3.05), Vector3(10.38, 0.08, 3.05), Vector3(10.92, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "CremationDoorPlaqueMarker", Vector3(10.15, 0.08, 1.70))
	_add_adjacent_boxes(room, "PreviousAdjacent", [
		{"name": "CrossroadPreviewFloor", "size": Vector3(1.10, 0.05, 1.65), "pos": Vector3(7.95, 0.02, 3.05), "color": Color(0.52, 0.54, 0.50)}
	])
	_add_adjacent_boxes(room, "NextAdjacent", [
		{"name": "HallFirstLayerFloor", "size": Vector3(1.40, 0.05, 2.05), "pos": Vector3(10.95, 0.02, 3.05), "color": Color(0.55, 0.56, 0.53)},
		{"name": "FurnaceCornerPreview", "size": Vector3(0.88, 1.16, 0.75), "pos": Vector3(11.60, 0.58, 1.86), "color": Color(0.56, 0.57, 0.54)}
	])


func _build_cremation_hall_interior() -> void:
	var room := _create_room(
		"CremationHallInterior",
		Vector3(13.25, 0.0, 3.05),
		Vector2(8.2, 6.9),
		false,
		8.4,
		0.75,
		Vector3(0.12, 0.0, 0.10),
		18.2,
		0.58,
		&"CremationHallEntrance",
		&"",
		10.5,
		1.13
	)
	var floor := _group(room, "Visuals/Floor")
	var walls := _group(room, "Visuals/MainWalls")
	var transition := _group(room, "Visuals/TransitionWalls")
	var props := _group(room, "Visuals/Props")
	var deco := _group(room, "Visuals/DecorativeElements")
	var floor_collision := _group(room, "Collisions/FloorCollision")
	var wall_collision := _group(room, "Collisions/VisibleWallCollisions")
	var prop_collision := _group(room, "Collisions/PropCollisions")

	var shared := _make_group("Shared")
	var before := _make_group("BeforeState")
	var after := _make_group("AfterState")
	room.add_child(shared)
	room.add_child(before)
	room.add_child(after)
	_hall_before_state = before
	_hall_after_state = after

	_add_box(floor, floor_collision, "Floor", Vector3(8.2, FLOOR_THICKNESS, 6.9), Vector3(13.25, -0.08, 3.05), Color(0.56, 0.57, 0.54), false)
	var north := _add_box(walls, wall_collision, "NorthWall", Vector3(8.2, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(13.25, HALL_WALL_HEIGHT * 0.5, -0.40), Color(0.69, 0.70, 0.67))
	var south := _add_box(walls, wall_collision, "SouthWall", Vector3(8.2, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(13.25, HALL_WALL_HEIGHT * 0.5, 6.50), Color(0.69, 0.70, 0.67))
	var east := _add_box(walls, wall_collision, "EastWall", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 6.9), Vector3(17.35, HALL_WALL_HEIGHT * 0.5, 3.05), Color(0.69, 0.70, 0.67))
	var west_n := _add_box(transition, wall_collision, "WestWall_NorthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 2.00), Vector3(9.15, HALL_WALL_HEIGHT * 0.5, 0.70), Color(0.69, 0.70, 0.67))
	var west_s := _add_box(transition, wall_collision, "WestWall_SouthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 2.05), Vector3(9.15, HALL_WALL_HEIGHT * 0.5, 5.48), Color(0.69, 0.70, 0.67))
	_add_box(transition, null, "EntranceDoorFrame", Vector3(0.18, 1.72, 2.48), Vector3(9.32, 0.86, 3.05), Color(0.52, 0.53, 0.50), false)

	_add_box(shared, null, "DrainageChannel", Vector3(5.75, 0.06, 0.18), Vector3(13.20, 0.03, 5.62), Color(0.28, 0.34, 0.32), false)
	_add_box(shared, prop_collision, "BodyTable", Vector3(2.36, 0.52, 0.92), Vector3(12.25, 0.26, 3.85), Color(0.54, 0.54, 0.49))
	_add_box(shared, prop_collision, "FurnaceBody", Vector3(2.15, 1.80, 1.58), Vector3(14.55, 0.90, 1.25), Color(0.58, 0.59, 0.56))
	_add_box(shared, null, "FurnaceDoorDarkOpening", Vector3(0.92, 0.82, 0.10), Vector3(14.55, 0.80, 2.08), Color(0.22, 0.23, 0.21), false)
	_add_cylinder(shared, null, "FurnaceChimney", 0.20, 1.35, Vector3(14.55, 2.55, 1.25), Color(0.50, 0.51, 0.48))
	_add_box(shared, prop_collision, "PipeMachine", Vector3(1.20, 0.92, 0.78), Vector3(12.20, 0.46, 0.88), Color(0.55, 0.56, 0.52))
	_add_box(shared, prop_collision, "WorkTable", Vector3(1.45, 0.58, 0.72), Vector3(11.10, 0.29, 5.35), Color(0.52, 0.50, 0.44))
	_add_box(shared, null, "ControlPanel", Vector3(0.09, 0.86, 0.92), Vector3(17.22, 1.02, 1.88), Color(0.42, 0.44, 0.40), false)
	_add_capsule(shared, "LaoZhangNPC", Vector3(11.10, 0.05, 2.15), Color(0.70, 0.70, 0.66), 0.18, 0.92)

	_add_box(before, null, "CoveredBody", Vector3(1.62, 0.25, 0.48), Vector3(12.25, 0.74, 3.85), Color(0.82, 0.82, 0.78), false)
	_add_box(before, null, "FurnaceDoorClosed", Vector3(1.10, 0.82, 0.12), Vector3(14.55, 0.80, 2.14), Color(0.24, 0.25, 0.23), false)
	_add_box(before, null, "NormalRoofPanel", Vector3(3.80, 0.12, 0.42), Vector3(13.65, 3.18, 3.05), Color(0.62, 0.64, 0.61), false)

	_add_box(after, null, "WhiteClothFallen", Vector3(1.48, 0.05, 0.82), Vector3(11.65, 0.03, 4.72), Color(0.82, 0.82, 0.78), false)
	_add_box(after, null, "FurnaceDoorOpen", Vector3(0.42, 0.82, 0.12), Vector3(14.00, 0.80, 2.20), Color(0.18, 0.19, 0.17), false)
	_add_box(after, null, "BrokenRoofPanel", Vector3(1.72, 0.12, 0.96), Vector3(13.10, 3.18, 4.60), Color(0.40, 0.42, 0.39), false)
	_add_box(after, null, "RainLeakArea", Vector3(1.25, 0.04, 1.10), Vector3(13.10, 0.02, 4.60), Color(0.34, 0.42, 0.42), false)
	_add_sphere(deco, "SteamMarker", Vector3(14.12, 1.55, 2.35), Vector3(0.46, 0.70, 0.32), Color(0.65, 0.68, 0.66))
	var accident_light := OmniLight3D.new()
	accident_light.name = "AccidentColdLeakLight"
	accident_light.position = Vector3(13.10, 2.75, 4.60)
	accident_light.omni_range = 4.0
	accident_light.light_energy = 0.0
	accident_light.light_color = Color(0.62, 0.75, 0.82)
	after.add_child(accident_light)

	room.main_walls = [room.get_path_to(north), room.get_path_to(east)]
	room.cutaway_walls = [room.get_path_to(south)]
	room.transition_walls = [room.get_path_to(west_n), room.get_path_to(west_s)]
	room.default_shot_id = &"Shot_CremationHall"
	_add_shot_profile(room, &"Shot_CremationHall", 8.4, 0.75, Vector3(-0.08, 0.0, 0.06), 18.2, 0.56, Vector2(0.64, 0.48), 0.80)

	_add_marker(room, "SpawnPoints", "Spawn_Hall_FromEntrance", Vector3(10.05, 0.08, 3.05))
	_add_marker(room, "Exits", "Exit_Hall_ToEntrance", Vector3(9.35, 0.08, 3.05))
	_add_marker(room, "InteractionMarkers", "FurnaceMarker", Vector3(14.55, 0.08, 2.38))
	_add_marker(room, "InteractionMarkers", "BodyTableMarker", Vector3(12.25, 0.08, 3.85))
	_add_marker(room, "InteractionMarkers", "Trigger_FurnaceAccident", Vector3(14.10, 0.08, 2.85))
	_add_marker(room, "InteractionMarkers", "DrainageMarker", Vector3(13.20, 0.08, 5.62))
	_add_adjacent_boxes(room, "PreviousAdjacent", [
		{"name": "EntrancePortalPreview", "size": Vector3(0.42, 1.55, 2.12), "pos": Vector3(9.22, 0.78, 3.05), "color": Color(0.58, 0.59, 0.56)},
		{"name": "EntranceFloorPreview", "size": Vector3(1.25, 0.05, 1.84), "pos": Vector3(9.05, 0.02, 3.05), "color": Color(0.55, 0.56, 0.53)}
	])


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


func _build_portals() -> void:
	_add_portal("Portal_EarRoom_Corridor", &"EarRoom", &"RearDormCorridor", &"Shot_EarRoom", &"Shot_RearCorridor", Vector3(-8.60, 0.76, -2.45), Vector3(0.0, 0.0, 1.0), Vector3(1.42, 1.52, 2.20))
	_add_portal("Portal_Corridor_Garden", &"RearDormCorridor", &"SmallGarden", &"Shot_RearCorridor", &"Shot_SmallGarden", Vector3(0.16, 0.76, 0.50), Vector3(0.0, 0.0, 1.0), Vector3(2.10, 1.52, 2.50))
	_add_portal("Portal_Garden_Crossroad", &"SmallGarden", &"Crossroad", &"Shot_SmallGarden", &"Shot_CremationApproach", Vector3(6.45, 0.76, 3.45), Vector3(1.0, 0.0, 0.0), Vector3(2.45, 1.52, 1.75))
	_add_portal("Portal_Crossroad_CremationEntrance", &"Crossroad", &"CremationHallEntrance", &"Shot_CremationApproach", &"Shot_CremationApproach", Vector3(8.35, 0.76, 3.05), Vector3(1.0, 0.0, 0.0), Vector3(2.25, 1.52, 1.75))
	_add_portal("Portal_CremationEntrance_Hall", &"CremationHallEntrance", &"CremationHallInterior", &"Shot_CremationApproach", &"Shot_CremationHall", Vector3(10.38, 0.76, 3.05), Vector3(1.0, 0.0, 0.0), Vector3(2.45, 1.52, 1.95))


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
	visual_parent.add_child(visual)

	if collision_parent != null:
		_add_collision_body(collision_parent, "%s_Collision" % node_name, size, pos, Color(0.92, 0.28, 0.20, 0.24))

	return visual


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


func _add_adjacent_boxes(room: DioramaRoom, group_name: String, specs: Array) -> void:
	var parent := room.get_node("VisibilityGroups/%s" % group_name) as Node3D
	for spec in specs:
		var visual := MeshInstance3D.new()
		visual.name = String(spec["name"])
		var mesh := BoxMesh.new()
		mesh.size = spec["size"]
		visual.mesh = mesh
		visual.position = spec["pos"]
		visual.material_override = _standard_material(spec["color"])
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
	shape.radius = 0.22
	shape.height = 0.92
	collision.shape = shape
	collision.position = Vector3(0.0, 0.46, 0.0)
	player.add_child(collision)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Body"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.18
	mesh.height = 0.88
	mesh_instance.mesh = mesh
	mesh_instance.position = Vector3(0.0, 0.48, 0.0)
	mesh_instance.material_override = _standard_material(Color(0.76, 0.74, 0.68))
	player.add_child(mesh_instance)

	var fill_light := OmniLight3D.new()
	fill_light.name = "PlayerSoftFill"
	fill_light.position = Vector3(0.0, 1.05, -0.18)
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
	rig.fixed_rotation_degrees = Vector3(-38.0, 45.0, 0.0)
	rig.camera_distance = 12.2
	rig.follow_smoothing = 0.24
	rig.camera_size = 5.4

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 5.4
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
	var room_name := "None"
	var previous := "None"
	var next := "None"
	var portal := "None"
	var portal_state := "None"
	var portal_room_a := "None"
	var portal_room_b := "None"
	var signed_distance := 0.0
	var blend_t := 0.0
	var visibility := "Hidden"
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
	var camera_profile := "None"
	var camera_size := 0.0
	var shot_profile := "None"
	var move_direction := "Idle"
	var lookahead := Vector3.ZERO
	var dead_zone := "Idle"
	var camera_owner := "None"
	var occluders := "None"
	if _director != null and _director.active_room != null:
		camera_profile = String(_director.active_room.room_id)
		camera_size = _director.active_room.get_camera_size()
		shot_profile = String(_director.active_shot_id)
		move_direction = _director.movement_direction
		lookahead = _director.lookahead_offset
		dead_zone = _director.dead_zone_state
		camera_owner = _director.camera_owner
		occluders = ",".join(_director.occluder_names) if _director.occluder_count > 0 else "None"
	var pos := _player.global_position
	var hall_state := "AfterState" if _hall_after_accident else "BeforeState"
	_debug_label.text = "Current Room: %s\nActive Shot: %s\nActive Portal: %s\nPortal State: %s\nRoom A: %s\nRoom B: %s\nSigned Distance: %.2f\nBlend T: %.2f\nCamera Size: %.2f\nPlayer Position: %.2f, %.2f, %.2f\nPrevious Neighbor: %s\nNext Neighbor: %s\nVisibility State: %s\nMovement Direction: %s\nLook Ahead Offset: %.2f, %.2f, %.2f\nDead Zone State: %s\nCamera Owner: %s\nOccluder Count: %d\nOccluder Names: %s\nNearest Threshold: %s\nCremationHall State: %s\nF5 Boundary  F6 Accident  F7 Collision  F8 Shot/DeadZone  F9 Overview  F10 Occlusion" % [
		room_name,
		shot_profile,
		portal,
		portal_state,
		portal_room_a,
		portal_room_b,
		signed_distance,
		blend_t,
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


func _set_player_position(pos: Vector3) -> void:
	if _player == null:
		return
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_last_safe_position = pos
	for portal in _portal_nodes:
		if portal != null and is_instance_valid(portal) and portal.has_method("sync_to_player"):
			portal.sync_to_player()


func _force_active_room(room_id: StringName) -> void:
	if _manager != null:
		_manager.activate_room_by_id(room_id, true)
	if _director != null:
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
	_auto_garden_return_video = OS.get_environment("MIRROR_LOVER_GARDEN_RETURN_VIDEO") == "1"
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
				Vector3(-1.20, 0.08, -0.92),
				Vector3(0.22, 0.08, 0.66),
				Vector3(1.20, 0.08, 1.70),
				Vector3(2.40, 0.08, 2.55),
				Vector3(4.80, 0.08, 3.35),
				Vector3(6.15, 0.08, 3.45),
				Vector3(7.20, 0.08, 3.05),
				Vector3(8.70, 0.08, 3.05),
				Vector3(10.35, 0.08, 3.05),
				Vector3(10.95, 0.08, 2.55),
				Vector3(12.55, 0.08, 2.50),
				Vector3(14.25, 0.08, 2.55)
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
				Vector3(-1.20, 0.08, -0.90),
				Vector3(0.26, 0.08, 0.66),
				Vector3(1.15, 0.08, 1.68),
				Vector3(5.28, 0.08, 3.45),
				Vector3(7.64, 0.08, 3.45),
				Vector3(8.05, 0.08, 3.05),
				Vector3(9.42, 0.08, 3.05),
				Vector3(11.45, 0.08, 3.05)
			],
			&"EarRoom",
			&"CremationHallInterior",
			&"Shot_CremationHall"
		)

	if _capture_name != "":
		_setup_capture(_capture_name)


func _update_automation(delta: float) -> void:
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


func _start_auto_route() -> void:
	_auto_route_waypoints = [
		Vector3(-8.65, 0.08, -4.95),
		Vector3(-8.60, 0.08, -2.42),
		Vector3(-8.60, 0.08, -1.20),
		Vector3(-5.00, 0.08, -1.00),
		Vector3(-1.20, 0.08, -0.92),
		Vector3(0.22, 0.08, 0.66),
		Vector3(1.20, 0.08, 1.70),
		Vector3(2.40, 0.08, 2.55),
		Vector3(4.80, 0.08, 3.35),
		Vector3(6.15, 0.08, 3.45),
		Vector3(7.20, 0.08, 3.05),
		Vector3(8.70, 0.08, 3.05),
		Vector3(10.35, 0.08, 3.05),
		Vector3(10.95, 0.08, 2.55),
		Vector3(12.55, 0.08, 2.50),
		Vector3(14.25, 0.08, 2.55)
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
	_auto_test_cases = [
		{"room": &"EarRoom", "spawn": "Spawn_EarRoom_FromCorridor", "target": "Exit_EarRoom_ToCorridor"},
		{"room": &"RearDormCorridor", "spawn": "Spawn_Corridor_FromEarRoom", "target": "Exit_Corridor_ToGarden", "waypoints": [Vector3(-2.20, 0.08, -0.62), Vector3(0.08, 0.08, -0.22)]},
		{"room": &"SmallGarden", "spawn": "Spawn_Garden_FromCorridor", "target": "Exit_Garden_ToCrossroad", "waypoints": [Vector3(1.35, 0.08, 1.75), Vector3(4.80, 0.08, 3.45)]},
		{"room": &"Crossroad", "spawn": "Spawn_Crossroad_FromGarden", "target": "Exit_Crossroad_ToCremationEntrance"},
		{"room": &"CremationHallEntrance", "spawn": "Spawn_CremationEntrance_FromCrossroad", "target": "Exit_CremationEntrance_ToHall"},
		{"room": &"CremationHallInterior", "spawn": "Spawn_Hall_FromEntrance", "target": "Exit_Hall_ToEntrance"}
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
	_auto_portal_cases.clear()
	for repeat in range(3):
		_append_portal_case(&"EarRoom", Vector3(-8.60, 0.08, -3.75), Vector3(-8.60, 0.08, -1.15), &"RearDormCorridor", &"Portal_EarRoom_Corridor", &"Shot_RearCorridor", repeat)
		_append_portal_case(&"RearDormCorridor", Vector3(-8.60, 0.08, -1.15), Vector3(-8.60, 0.08, -3.75), &"EarRoom", &"Portal_EarRoom_Corridor", &"Shot_EarRoom", repeat)
		_append_portal_case(&"RearDormCorridor", Vector3(-0.28, 0.08, -0.55), Vector3(0.55, 0.08, 1.75), &"SmallGarden", &"Portal_Corridor_Garden", &"Shot_SmallGarden", repeat)
		_append_portal_case(&"SmallGarden", Vector3(0.55, 0.08, 1.75), Vector3(0.05, 0.08, -0.65), &"RearDormCorridor", &"Portal_Corridor_Garden", &"Shot_RearCorridor", repeat)
		_append_portal_case(&"SmallGarden", Vector3(5.30, 0.08, 3.45), Vector3(7.62, 0.08, 3.45), &"Crossroad", &"Portal_Garden_Crossroad", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"Crossroad", Vector3(7.62, 0.08, 3.45), Vector3(5.30, 0.08, 3.45), &"SmallGarden", &"Portal_Garden_Crossroad", &"Shot_SmallGarden", repeat)
		_append_portal_case(&"Crossroad", Vector3(7.25, 0.08, 3.05), Vector3(9.40, 0.08, 3.05), &"CremationHallEntrance", &"Portal_Crossroad_CremationEntrance", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"CremationHallEntrance", Vector3(9.40, 0.08, 3.05), Vector3(7.25, 0.08, 3.05), &"Crossroad", &"Portal_Crossroad_CremationEntrance", &"Shot_CremationApproach", repeat)
		_append_portal_case(&"CremationHallEntrance", Vector3(9.52, 0.08, 3.05), Vector3(11.50, 0.08, 3.05), &"CremationHallInterior", &"Portal_CremationEntrance_Hall", &"Shot_CremationHall", repeat)
		_append_portal_case(&"CremationHallInterior", Vector3(11.50, 0.08, 3.05), Vector3(9.25, 0.08, 3.05), &"CremationHallEntrance", &"Portal_CremationEntrance_Hall", &"Shot_CremationApproach", repeat)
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
		if actual_room != _auto_portal_expected_room or actual_portal != _auto_portal_expected_portal or actual_shot != _auto_portal_expected_shot or not state_ok or not blend_ok:
			_auto_portal_failed = true
			print("AUTO_PORTAL_TEST_FAIL mismatch index=", _auto_portal_index, " expected_room=", _auto_portal_expected_room, " actual_room=", actual_room, " expected_portal=", _auto_portal_expected_portal, " actual_portal=", actual_portal, " expected_shot=", _auto_portal_expected_shot, " actual_shot=", actual_shot, " expected_state=", _auto_portal_expected_state, " actual_state=", actual_state, " expected_blend=", _auto_portal_expected_blend, " actual_blend=", actual_blend)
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
	if _auto_sequence_name == "wall_visibility_test" and not _current_cutaway_walls_hidden():
		_fail_sequence_test("current_cutaway_wall_visible_during_path")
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
		if garden_visibility != "Adjacent":
			_fail_sequence_test("garden_visibility expected=Adjacent actual=%s" % garden_visibility)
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
		if not _current_cutaway_walls_hidden():
			_fail_sequence_test("current_cutaway_wall_visible")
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
	return garden != null and garden.find_child("TreeCollision", true, false) != null


func _current_cutaway_walls_hidden() -> bool:
	if _manager == null or _manager.current_room == null:
		return false
	var room := _manager.current_room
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
	_capture_frames_remaining = 36


func _update_capture() -> void:
	_capture_frames_remaining -= 1
	if _capture_frames_remaining > 0:
		return
	if _capture_dir == "":
		_capture_dir = "user://captures"
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var image := get_viewport().get_texture().get_image()
	var path := _capture_dir.path_join("%s.png" % _capture_name)
	var error := image.save_png(path)
	if error == OK:
		print("CAPTURE_SAVED ", path)
	else:
		print("CAPTURE_FAIL save_error=", error, " path=", path)
	get_tree().quit(0 if error == OK else 1)


func _capture_preset(capture_name: String) -> Dictionary:
	var presets := {
		"01_earroom_approaching_doorway": {"player": Vector3(-8.60, 0.08, -3.05), "room": &"EarRoom"},
		"02_crossing_earroom_to_corridor": {"player": Vector3(-8.60, 0.08, -2.45), "room": &"EarRoom", "boundary": true},
		"03_corridor_approaching_garden": {"player": Vector3(-0.26, 0.08, -0.20), "room": &"RearDormCorridor"},
		"04_crossing_corridor_to_garden": {"player": Vector3(0.16, 0.08, 0.50), "room": &"RearDormCorridor", "boundary": true},
		"05_garden_settled": {"player": Vector3(3.72, 0.08, 3.28), "room": &"SmallGarden"},
		"06_garden_returning_to_corridor": {"player": Vector3(0.35, 0.08, 1.02), "room": &"SmallGarden"},
		"07_tree_canopy_faded": {"player": Vector3(1.70, 0.08, 5.20), "room": &"SmallGarden", "occlusion": true},
		"08_crossroad_player_visible": {"player": Vector3(7.05, 0.08, 3.05), "room": &"Crossroad"},
		"09_cremation_entrance_visible": {"player": Vector3(9.52, 0.08, 3.05), "room": &"CremationHallEntrance"},
		"10_cremation_hall_full_shot": {"player": Vector3(13.10, 0.08, 3.85), "room": &"CremationHallInterior", "accident": true},
		"11_portal_debug": {"player": Vector3(0.16, 0.08, 0.50), "room": &"RearDormCorridor", "boundary": true},
		"12_collision_debug": {"player": Vector3(0.38, 0.08, 0.65), "room": &"SmallGarden", "boundary": true, "collision": true},
		"13_shot_anchor_deadzone_debug": {"player": Vector3(3.72, 0.08, 3.28), "room": &"SmallGarden", "shot_debug": true},
		"14_editor_overview": {"player": Vector3(3.0, 0.08, 3.7), "room": &"SmallGarden", "overview": true, "boundary": true}
	}
	return presets.get(capture_name, {})
