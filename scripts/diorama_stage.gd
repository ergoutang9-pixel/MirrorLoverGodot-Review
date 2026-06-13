extends Node3D

const ROOM_SCRIPT := preload("res://scripts/diorama_room.gd")
const PLAYER_SCRIPT := preload("res://scripts/diorama_player.gd")
const CAMERA_RIG_SCRIPT := preload("res://scripts/diorama_camera_rig.gd")
const ROOM_MANAGER_SCRIPT := preload("res://scripts/diorama_room_manager.gd")

const FLOOR_Y := 0.0
const FLOOR_THICKNESS := 0.16
const LOW_WALL_HEIGHT := 0.82
const ROOM_WALL_HEIGHT := 2.25
const HALL_WALL_HEIGHT := 3.10
const WALL_THICKNESS := 0.24

var _mat_cache: Dictionary = {}
var _rooms_root: Node3D
var _player: DioramaPlayer
var _camera_rig: DioramaCameraRig
var _manager: DioramaRoomManager
var _debug_label: Label
var _marker_nodes: Array[Marker3D] = []
var _hall_before_state: Node3D
var _hall_after_state: Node3D
var _hall_after_accident := false


func _ready() -> void:
	if has_node("Rooms"):
		return
	_build_stage()


func _process(_delta: float) -> void:
	_update_debug_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F6:
			_set_hall_accident_state(not _hall_after_accident)
			get_viewport().set_input_as_handled()


func _build_stage() -> void:
	add_child(_make_world_environment())

	_rooms_root = Node3D.new()
	_rooms_root.name = "Rooms"
	add_child(_rooms_root)

	_build_ear_room()
	_build_rear_dorm_corridor()
	_build_small_garden()
	_build_crossroad()
	_build_cremation_hall_entrance()
	_build_cremation_hall_interior()

	_player = _make_player()
	add_child(_player)

	_camera_rig = _make_camera_rig()
	add_child(_camera_rig)

	_manager = ROOM_MANAGER_SCRIPT.new() as DioramaRoomManager
	_manager.name = "ZoneManager"
	_manager.player = _player
	_manager.camera_rig = _camera_rig
	_manager.rooms_root = _rooms_root
	_manager.world_environment = get_node("WorldEnvironment") as WorldEnvironment
	add_child(_manager)

	_debug_label = _make_debug_ui()


func _make_world_environment() -> WorldEnvironment:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.016, 0.017)
	env.ambient_light_energy = 0.18
	world_environment.environment = env
	return world_environment


func _create_room(
	room_name: String,
	center: Vector3,
	size: Vector2,
	active_on_start: bool,
	camera_size: float,
	camera_offset: Vector3,
	camera_distance: float,
	camera_center_weight: float,
	light_range: float,
	light_energy: float
) -> DioramaRoom:
	var room := ROOM_SCRIPT.new() as DioramaRoom
	room.name = room_name
	room.room_id = StringName(room_name)
	room.active_on_start = active_on_start
	room.room_size = size
	room.camera_size = camera_size
	room.camera_offset = camera_offset
	room.camera_distance = camera_distance
	room.camera_room_center_weight = camera_center_weight

	var center_marker := Marker3D.new()
	center_marker.name = "Center"
	center_marker.position = center
	room.add_child(center_marker)

	room.add_child(_make_group("Visuals"))
	room.add_child(_make_group("Collisions"))
	room.add_child(_make_group("Props"))
	room.add_child(_make_group("InteractMarkers"))
	room.add_child(_make_group("SpawnPoints"))
	room.add_child(_make_group("Exits"))

	var trigger := Area3D.new()
	trigger.name = "TriggerArea"
	trigger.position = Vector3(center.x, 1.0, center.z)
	var trigger_shape := CollisionShape3D.new()
	trigger_shape.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size.x, 2.4, size.y)
	trigger_shape.shape = box_shape
	trigger.add_child(trigger_shape)
	room.add_child(trigger)

	var lights := Node3D.new()
	lights.name = "Lights"
	var light := OmniLight3D.new()
	light.name = "RoomKeyLight"
	light.position = center + Vector3(-0.8, 4.3, -0.8)
	light.omni_range = light_range
	light.light_energy = light_energy
	light.light_color = Color(0.78, 0.82, 0.76)
	light.shadow_enabled = true
	lights.add_child(light)
	room.add_child(lights)

	_rooms_root.add_child(room)
	return room


func _make_group(group_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	return group


func _build_ear_room() -> void:
	var room := _create_room(
		"EarRoom",
		Vector3(-14.0, FLOOR_Y, 0.0),
		Vector2(4.6, 3.8),
		true,
		6.4,
		Vector3(0.0, 0.0, 0.0),
		13.4,
		0.45,
		5.8,
		1.05
	)
	var visuals := room.get_node("Visuals") as Node3D
	var collisions := room.get_node("Collisions") as Node3D
	var props := room.get_node("Props") as Node3D

	_add_box(visuals, collisions, "Floor", Vector3(4.6, FLOOR_THICKNESS, 3.8), Vector3(-14.0, -0.08, 0.0), Color(0.64, 0.65, 0.62), false)
	_add_box(visuals, collisions, "WestWall", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 3.8), Vector3(-16.3, ROOM_WALL_HEIGHT * 0.5, 0.0), Color(0.72, 0.73, 0.70))
	_add_box(visuals, collisions, "NorthWall", Vector3(4.6, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-14.0, ROOM_WALL_HEIGHT * 0.5, -1.9), Color(0.72, 0.73, 0.70))
	_add_box(visuals, collisions, "SouthWall", Vector3(4.6, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-14.0, ROOM_WALL_HEIGHT * 0.5, 1.9), Color(0.72, 0.73, 0.70))
	_add_box(visuals, collisions, "EastWall_DoorNorthJamb", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 1.15), Vector3(-11.7, ROOM_WALL_HEIGHT * 0.5, -1.325), Color(0.72, 0.73, 0.70))
	_add_box(visuals, collisions, "EastWall_DoorSouthJamb", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 1.15), Vector3(-11.7, ROOM_WALL_HEIGHT * 0.5, 1.325), Color(0.72, 0.73, 0.70))
	_add_box(visuals, null, "EastDoorLintel", Vector3(WALL_THICKNESS, 0.40, 1.50), Vector3(-11.7, 2.25, 0.0), Color(0.66, 0.67, 0.64))
	_add_box(visuals, null, "DoorThreshold_ToCorridor", Vector3(0.84, 0.08, 1.45), Vector3(-11.30, 0.04, 0.0), Color(0.48, 0.50, 0.47), false)

	_add_box(props, collisions, "NarrowBed", Vector3(1.75, 0.42, 0.82), Vector3(-15.25, 0.21, 0.80), Color(0.78, 0.77, 0.70))
	_add_box(props, collisions, "SmallDesk", Vector3(1.05, 0.46, 0.72), Vector3(-13.55, 0.23, -1.02), Color(0.58, 0.55, 0.48))
	_add_box(props, collisions, "Stool", Vector3(0.38, 0.42, 0.38), Vector3(-13.00, 0.21, -1.05), Color(0.52, 0.50, 0.44))
	_add_box(props, null, "MirrorWallPlate", Vector3(0.08, 0.86, 0.70), Vector3(-16.16, 1.20, -0.70), Color(0.42, 0.46, 0.46), false)
	_add_box(props, null, "RaincoatHook", Vector3(0.10, 0.72, 0.36), Vector3(-16.14, 1.20, 0.45), Color(0.45, 0.46, 0.42), false)

	_add_marker(room, "InteractMarkers", "DiaryMarker", Vector3(-13.55, 0.08, -0.95))
	_add_marker(room, "InteractMarkers", "RaincoatMarker", Vector3(-16.05, 0.08, 0.45))
	_add_marker(room, "InteractMarkers", "KeyMarker", Vector3(-13.05, 0.08, -1.15))
	_add_marker(room, "InteractMarkers", "MirrorWallMarker", Vector3(-16.05, 0.08, -0.70))
	_add_marker(room, "Exits", "Exit_EarRoom_ToCorridor", Vector3(-11.30, 0.08, 0.0))
	_add_marker(room, "SpawnPoints", "Spawn_EarRoom_FromCorridor", Vector3(-12.45, 0.08, 0.0))


func _build_rear_dorm_corridor() -> void:
	var room := _create_room(
		"RearDormCorridor",
		Vector3(-4.2, FLOOR_Y, 0.0),
		Vector2(15.2, 3.2),
		false,
		8.8,
		Vector3(0.0, 0.0, 0.0),
		16.6,
		0.52,
		8.8,
		0.92
	)
	var visuals := room.get_node("Visuals") as Node3D
	var collisions := room.get_node("Collisions") as Node3D
	var props := room.get_node("Props") as Node3D

	_add_box(visuals, collisions, "Floor", Vector3(15.2, FLOOR_THICKNESS, 3.2), Vector3(-4.2, -0.08, 0.0), Color(0.62, 0.63, 0.60), false)
	_add_box(visuals, collisions, "NorthDormWall", Vector3(15.2, ROOM_WALL_HEIGHT, WALL_THICKNESS), Vector3(-4.2, ROOM_WALL_HEIGHT * 0.5, -1.6), Color(0.70, 0.71, 0.68))
	_add_box(visuals, collisions, "SouthRail_LeftRun", Vector3(9.0, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(-7.3, LOW_WALL_HEIGHT * 0.5, 1.6), Color(0.58, 0.61, 0.58))
	_add_box(visuals, collisions, "SouthRail_RightRun", Vector3(2.8, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(2.4, LOW_WALL_HEIGHT * 0.5, 1.6), Color(0.58, 0.61, 0.58))
	_add_box(visuals, collisions, "CorridorWestEndReturn_North", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 0.95), Vector3(-11.8, ROOM_WALL_HEIGHT * 0.5, -1.12), Color(0.70, 0.71, 0.68))
	_add_box(visuals, collisions, "CorridorWestEndReturn_South", Vector3(WALL_THICKNESS, ROOM_WALL_HEIGHT, 0.95), Vector3(-11.8, ROOM_WALL_HEIGHT * 0.5, 1.12), Color(0.70, 0.71, 0.68))
	_add_box(visuals, null, "OpenGardenThreshold", Vector3(1.80, 0.08, 0.56), Vector3(4.55, 0.04, 1.42), Color(0.48, 0.50, 0.47), false)

	for i in range(4):
		var x := -8.1 + float(i) * 3.1
		_add_box(visuals, null, "HighWindow_%d" % i, Vector3(1.18, 0.44, 0.06), Vector3(x, 1.62, -1.47), Color(0.42, 0.45, 0.45), false)
		_add_box(visuals, null, "DormFalseDoor_%d" % i, Vector3(0.90, 1.35, 0.08), Vector3(x + 1.05, 0.70, -1.46), Color(0.42, 0.43, 0.40), false)
	_add_box(visuals, null, "EarRoomDoorFrame", Vector3(0.16, 1.40, 1.55), Vector3(-11.35, 0.70, 0.0), Color(0.50, 0.52, 0.49), false)

	_add_box(props, collisions, "HandoffLedgerTable", Vector3(1.35, 0.48, 0.64), Vector3(-2.10, 0.24, -0.92), Color(0.56, 0.54, 0.48))
	_add_box(props, null, "DutyScheduleBoard", Vector3(1.30, 0.86, 0.08), Vector3(-4.80, 1.18, -1.45), Color(0.43, 0.47, 0.43), false)
	_add_box(props, null, "MessageWallPatch", Vector3(1.75, 0.72, 0.08), Vector3(-0.45, 1.05, -1.45), Color(0.46, 0.49, 0.45), false)
	_add_box(props, null, "RaincoatUmbrellaRack", Vector3(0.42, 1.20, 0.42), Vector3(1.30, 0.60, -1.05), Color(0.42, 0.43, 0.38), false)
	_add_capsule(props, "XiaoWuNPC", Vector3(0.35, 0.05, -0.10), Color(0.72, 0.72, 0.68), 0.18, 0.95)

	_add_marker(room, "Exits", "Exit_Corridor_ToEarRoom", Vector3(-11.15, 0.08, 0.0))
	_add_marker(room, "Exits", "Exit_Corridor_ToGarden", Vector3(4.55, 0.08, 1.34))
	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromEarRoom", Vector3(-10.55, 0.08, 0.0))
	_add_marker(room, "SpawnPoints", "Spawn_Corridor_FromGarden", Vector3(3.75, 0.08, 0.65))
	_add_marker(room, "InteractMarkers", "HandoffLedgerMarker", Vector3(-2.10, 0.08, -0.78))
	_add_marker(room, "InteractMarkers", "DutyScheduleMarker", Vector3(-4.80, 0.08, -1.08))
	_add_marker(room, "InteractMarkers", "MessageWallMarker", Vector3(-0.45, 0.08, -1.08))
	_add_marker(room, "InteractMarkers", "RaincoatReminderMarker", Vector3(1.30, 0.08, -0.86))
	_add_marker(room, "InteractMarkers", "XiaoWuSpawn", Vector3(0.35, 0.08, -0.10))


func _build_small_garden() -> void:
	var room := _create_room(
		"SmallGarden",
		Vector3(5.8, FLOOR_Y, 4.2),
		Vector2(8.8, 7.2),
		false,
		10.2,
		Vector3(0.15, 0.0, 0.35),
		18.8,
		0.68,
		10.5,
		1.05
	)
	var visuals := room.get_node("Visuals") as Node3D
	var collisions := room.get_node("Collisions") as Node3D
	var props := room.get_node("Props") as Node3D

	_add_box(visuals, collisions, "Floor", Vector3(8.8, FLOOR_THICKNESS, 7.2), Vector3(5.8, -0.08, 4.2), Color(0.61, 0.64, 0.59), false)
	_add_box(visuals, collisions, "NorthLowWall_Left", Vector3(2.6, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(3.05, LOW_WALL_HEIGHT * 0.5, 0.6), Color(0.56, 0.59, 0.55))
	_add_box(visuals, collisions, "NorthLowWall_Right", Vector3(3.0, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(8.70, LOW_WALL_HEIGHT * 0.5, 0.6), Color(0.56, 0.59, 0.55))
	_add_box(visuals, collisions, "SouthLowWall", Vector3(8.8, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(5.8, LOW_WALL_HEIGHT * 0.5, 7.8), Color(0.56, 0.59, 0.55))
	_add_box(visuals, collisions, "WestLowWall", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 7.2), Vector3(1.4, LOW_WALL_HEIGHT * 0.5, 4.2), Color(0.56, 0.59, 0.55))
	_add_box(visuals, collisions, "EastLowWall_North", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 1.95), Vector3(10.2, LOW_WALL_HEIGHT * 0.5, 1.58), Color(0.56, 0.59, 0.55))
	_add_box(visuals, collisions, "EastLowWall_South", Vector3(WALL_THICKNESS, LOW_WALL_HEIGHT, 1.95), Vector3(10.2, LOW_WALL_HEIGHT * 0.5, 6.82), Color(0.56, 0.59, 0.55))
	_add_box(visuals, null, "CorridorGardenSteps", Vector3(1.65, 0.12, 0.38), Vector3(4.75, 0.06, 0.82), Color(0.50, 0.52, 0.49), false)
	_add_box(visuals, null, "CrossroadThreshold", Vector3(0.52, 0.08, 1.75), Vector3(9.98, 0.04, 4.2), Color(0.48, 0.50, 0.47), false)

	_add_box(props, collisions, "TreePlanterOctagon_BaseA", Vector3(2.25, 0.42, 2.25), Vector3(5.80, 0.21, 4.10), Color(0.51, 0.54, 0.50))
	_add_box(props, collisions, "TreePlanterOctagon_BaseB", Vector3(2.95, 0.34, 1.42), Vector3(5.80, 0.17, 4.10), Color(0.53, 0.56, 0.52))
	_add_cylinder(props, collisions, "CarambolaTree_Trunk", 0.34, 2.25, Vector3(5.80, 1.18, 4.10), Color(0.52, 0.50, 0.44))
	_add_sphere(props, "CarambolaTree_CanopyCore", Vector3(5.80, 2.85, 4.10), Vector3(2.35, 1.20, 2.10), Color(0.76, 0.78, 0.72))
	_add_sphere(props, "CarambolaTree_CanopyWest", Vector3(4.45, 2.55, 4.05), Vector3(1.45, 0.82, 1.35), Color(0.72, 0.75, 0.69))
	_add_sphere(props, "CarambolaTree_CanopyEast", Vector3(7.05, 2.55, 4.20), Vector3(1.55, 0.86, 1.40), Color(0.72, 0.75, 0.69))
	_add_box(props, collisions, "LongBench_North", Vector3(1.65, 0.36, 0.44), Vector3(4.05, 0.18, 2.10), Color(0.55, 0.53, 0.46))
	_add_box(props, collisions, "SmallWaterTrough", Vector3(1.85, 0.24, 0.62), Vector3(8.15, 0.12, 6.50), Color(0.46, 0.54, 0.53))
	_add_box(props, collisions, "PlanterWestStrip", Vector3(0.72, 0.45, 3.20), Vector3(2.05, 0.22, 4.50), Color(0.44, 0.52, 0.45))
	_add_box(props, collisions, "PlanterNorthStrip", Vector3(2.35, 0.40, 0.62), Vector3(7.55, 0.20, 1.18), Color(0.44, 0.52, 0.45))
	_add_box(props, null, "DrainageChannel", Vector3(6.80, 0.06, 0.16), Vector3(5.90, 0.03, 6.95), Color(0.30, 0.36, 0.34), false)
	_add_box(props, null, "OfficeLockedDoorHint", Vector3(0.09, 1.18, 0.92), Vector3(10.08, 0.59, 1.05), Color(0.38, 0.40, 0.38), false)

	_add_marker(room, "Exits", "Exit_Garden_ToCorridor", Vector3(4.75, 0.08, 0.92))
	_add_marker(room, "Exits", "Exit_Garden_ToCrossroad", Vector3(9.85, 0.08, 4.2))
	_add_marker(room, "Exits", "Exit_Garden_ToOfficeLocked", Vector3(10.00, 0.08, 1.05))
	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCorridor", Vector3(4.75, 0.08, 1.55))
	_add_marker(room, "SpawnPoints", "Spawn_Garden_FromCrossroad", Vector3(9.00, 0.08, 4.2))
	_add_marker(room, "InteractMarkers", "CarambolaTreeMarker", Vector3(5.80, 0.08, 4.10))
	_add_marker(room, "InteractMarkers", "GardenBenchMarker", Vector3(4.05, 0.08, 2.10))
	_add_marker(room, "InteractMarkers", "DrainageChannelMarker", Vector3(5.90, 0.08, 6.95))
	_add_marker(room, "InteractMarkers", "WaterTroughMarker", Vector3(8.15, 0.08, 6.50))


func _build_crossroad() -> void:
	var room := _create_room(
		"Crossroad",
		Vector3(11.6, FLOOR_Y, 4.2),
		Vector2(3.2, 3.4),
		false,
		7.4,
		Vector3(0.0, 0.0, 0.15),
		15.2,
		0.58,
		6.2,
		0.90
	)
	var visuals := room.get_node("Visuals") as Node3D
	var collisions := room.get_node("Collisions") as Node3D
	var props := room.get_node("Props") as Node3D

	_add_box(visuals, collisions, "Floor", Vector3(3.2, FLOOR_THICKNESS, 3.4), Vector3(11.6, -0.08, 4.2), Color(0.58, 0.60, 0.56), false)
	_add_box(visuals, collisions, "NorthShortWall", Vector3(3.2, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(11.6, LOW_WALL_HEIGHT * 0.5, 2.5), Color(0.52, 0.55, 0.52))
	_add_box(visuals, collisions, "SouthShortWall", Vector3(3.2, LOW_WALL_HEIGHT, WALL_THICKNESS), Vector3(11.6, LOW_WALL_HEIGHT * 0.5, 5.9), Color(0.52, 0.55, 0.52))
	_add_box(props, null, "DrainageExtension", Vector3(2.65, 0.06, 0.14), Vector3(11.6, 0.03, 5.35), Color(0.30, 0.35, 0.33), false)
	_add_box(props, null, "FootprintInvestigationPatch", Vector3(0.74, 0.035, 0.58), Vector3(11.05, 0.02, 4.72), Color(0.41, 0.42, 0.39), false)
	_add_box(props, null, "WorkAreaSignBoard", Vector3(0.90, 0.65, 0.10), Vector3(12.65, 0.95, 2.72), Color(0.44, 0.45, 0.40), false)

	_add_marker(room, "Exits", "Exit_Crossroad_ToGarden", Vector3(10.15, 0.08, 4.2))
	_add_marker(room, "Exits", "Exit_Crossroad_ToCremationEntrance", Vector3(13.05, 0.08, 4.2))
	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromGarden", Vector3(10.65, 0.08, 4.2))
	_add_marker(room, "SpawnPoints", "Spawn_Crossroad_FromCremationEntrance", Vector3(12.45, 0.08, 4.2))
	_add_marker(room, "InteractMarkers", "FootprintMarker", Vector3(11.05, 0.08, 4.72))
	_add_marker(room, "InteractMarkers", "WorkAreaSignMarker", Vector3(12.65, 0.08, 2.98))


func _build_cremation_hall_entrance() -> void:
	var room := _create_room(
		"CremationHallEntrance",
		Vector3(14.4, FLOOR_Y, 4.2),
		Vector2(3.6, 3.4),
		false,
		7.2,
		Vector3(0.25, 0.0, 0.0),
		15.0,
		0.55,
		6.8,
		0.98
	)
	var visuals := room.get_node("Visuals") as Node3D
	var collisions := room.get_node("Collisions") as Node3D
	var props := room.get_node("Props") as Node3D

	_add_box(visuals, collisions, "Floor", Vector3(3.6, FLOOR_THICKNESS, 3.4), Vector3(14.4, -0.08, 4.2), Color(0.57, 0.58, 0.55), false)
	_add_box(visuals, collisions, "DoorFrameNorthPillar", Vector3(0.32, 1.85, 0.42), Vector3(15.85, 0.92, 3.12), Color(0.62, 0.63, 0.60))
	_add_box(visuals, collisions, "DoorFrameSouthPillar", Vector3(0.32, 1.85, 0.42), Vector3(15.85, 0.92, 5.28), Color(0.62, 0.63, 0.60))
	_add_box(visuals, null, "DoorFrameLintel", Vector3(0.36, 0.32, 2.58), Vector3(15.85, 1.98, 4.2), Color(0.62, 0.63, 0.60), false)
	_add_box(visuals, null, "EntrySteps_Outer", Vector3(1.45, 0.10, 2.15), Vector3(13.40, 0.05, 4.2), Color(0.48, 0.50, 0.47), false)
	_add_box(visuals, null, "EntrySteps_Inner", Vector3(1.10, 0.10, 1.85), Vector3(15.55, 0.05, 4.2), Color(0.50, 0.52, 0.49), false)
	_add_box(props, null, "CremationDoorPlaque", Vector3(0.08, 0.45, 0.86), Vector3(15.68, 1.30, 2.46), Color(0.42, 0.43, 0.38), false)

	_add_marker(room, "Exits", "Exit_CremationEntrance_ToCrossroad", Vector3(13.10, 0.08, 4.2))
	_add_marker(room, "Exits", "Exit_CremationEntrance_ToHall", Vector3(15.95, 0.08, 4.2))
	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromCrossroad", Vector3(13.70, 0.08, 4.2))
	_add_marker(room, "SpawnPoints", "Spawn_CremationEntrance_FromHall", Vector3(15.25, 0.08, 4.2))
	_add_marker(room, "InteractMarkers", "CremationDoorPlaqueMarker", Vector3(15.55, 0.08, 2.46))


func _build_cremation_hall_interior() -> void:
	var room := _create_room(
		"CremationHallInterior",
		Vector3(20.4, FLOOR_Y, 4.2),
		Vector2(9.4, 7.4),
		false,
		9.8,
		Vector3(0.10, 0.0, 0.25),
		18.4,
		0.60,
		10.8,
		1.16
	)

	var shared := _make_group("Shared")
	room.add_child(shared)
	var shared_floor := _make_group("Floor")
	var shared_walls := _make_group("Walls")
	var shared_entrance := _make_group("EntranceDoor")
	var shared_drainage := _make_group("DrainageChannel")
	var shared_collisions := _make_group("Collisions")
	shared.add_child(shared_floor)
	shared.add_child(shared_walls)
	shared.add_child(shared_entrance)
	shared.add_child(shared_drainage)
	shared.add_child(shared_collisions)

	_hall_before_state = _make_group("BeforeState")
	_hall_after_state = _make_group("AfterState")
	room.add_child(_hall_before_state)
	room.add_child(_hall_after_state)

	var props := room.get_node("Props") as Node3D
	var interact_markers := room.get_node("InteractMarkers") as Node3D

	_add_box(shared_floor, shared_collisions, "Floor", Vector3(9.4, FLOOR_THICKNESS, 7.4), Vector3(20.4, -0.08, 4.2), Color(0.56, 0.57, 0.54), false)
	_add_box(shared_walls, shared_collisions, "NorthWall", Vector3(9.4, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(20.4, HALL_WALL_HEIGHT * 0.5, 0.5), Color(0.69, 0.70, 0.67))
	_add_box(shared_walls, shared_collisions, "SouthWall", Vector3(9.4, HALL_WALL_HEIGHT, WALL_THICKNESS), Vector3(20.4, HALL_WALL_HEIGHT * 0.5, 7.9), Color(0.69, 0.70, 0.67))
	_add_box(shared_walls, shared_collisions, "EastWall", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 7.4), Vector3(25.1, HALL_WALL_HEIGHT * 0.5, 4.2), Color(0.69, 0.70, 0.67))
	_add_box(shared_walls, shared_collisions, "WestWall_NorthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 2.30), Vector3(15.7, HALL_WALL_HEIGHT * 0.5, 1.65), Color(0.69, 0.70, 0.67))
	_add_box(shared_walls, shared_collisions, "WestWall_SouthJamb", Vector3(WALL_THICKNESS, HALL_WALL_HEIGHT, 2.30), Vector3(15.7, HALL_WALL_HEIGHT * 0.5, 6.75), Color(0.69, 0.70, 0.67))
	_add_box(shared_entrance, null, "EntranceDoorFrame", Vector3(0.18, 1.68, 2.48), Vector3(15.82, 0.84, 4.2), Color(0.52, 0.53, 0.50), false)
	_add_box(shared_entrance, null, "EntranceThreshold", Vector3(0.58, 0.08, 1.85), Vector3(16.05, 0.04, 4.2), Color(0.46, 0.48, 0.45), false)

	_add_box(shared_drainage, null, "DrainageChannel", Vector3(6.30, 0.06, 0.18), Vector3(20.55, 0.03, 6.35), Color(0.28, 0.34, 0.32), false)
	_add_box(props, shared_collisions, "BodyTableCollision", Vector3(2.35, 0.50, 0.92), Vector3(19.05, 0.25, 4.20), Color(0.54, 0.54, 0.49))
	_add_box(props, shared_collisions, "FurnaceBody_Left", Vector3(1.48, 1.72, 1.22), Vector3(21.05, 0.86, 1.80), Color(0.58, 0.59, 0.56))
	_add_box(props, shared_collisions, "FurnaceBody_Center", Vector3(1.48, 1.72, 1.22), Vector3(22.95, 0.86, 1.80), Color(0.58, 0.59, 0.56))
	_add_box(props, shared_collisions, "FurnaceBody_Right", Vector3(1.48, 1.72, 1.22), Vector3(24.85, 0.86, 1.80), Color(0.58, 0.59, 0.56))
	_add_box(props, null, "FurnaceDoor_Left", Vector3(0.98, 0.72, 0.10), Vector3(21.05, 0.74, 2.43), Color(0.26, 0.27, 0.25), false)
	_add_box(props, null, "FurnaceDoor_Center", Vector3(0.98, 0.72, 0.10), Vector3(22.95, 0.74, 2.43), Color(0.26, 0.27, 0.25), false)
	_add_box(props, null, "FurnaceDoor_Right", Vector3(0.98, 0.72, 0.10), Vector3(24.85, 0.74, 2.43), Color(0.26, 0.27, 0.25), false)
	_add_cylinder(props, null, "FurnaceStack_Left", 0.17, 1.05, Vector3(21.05, 2.37, 1.80), Color(0.50, 0.51, 0.48))
	_add_cylinder(props, null, "FurnaceStack_Center", 0.17, 1.05, Vector3(22.95, 2.37, 1.80), Color(0.50, 0.51, 0.48))
	_add_cylinder(props, null, "FurnaceStack_Right", 0.17, 1.05, Vector3(24.85, 2.37, 1.80), Color(0.50, 0.51, 0.48))
	_add_box(props, shared_collisions, "WorkDesk", Vector3(1.35, 0.62, 0.72), Vector3(17.30, 0.31, 1.40), Color(0.52, 0.50, 0.44))
	_add_box(props, null, "BodyRail", Vector3(3.05, 0.06, 0.26), Vector3(20.35, 0.03, 4.20), Color(0.32, 0.36, 0.34), false)
	_add_box(props, null, "BodyRail_LeftLine", Vector3(3.05, 0.06, 0.07), Vector3(20.35, 0.08, 3.86), Color(0.26, 0.29, 0.27), false)
	_add_box(props, null, "BodyRail_RightLine", Vector3(3.05, 0.06, 0.07), Vector3(20.35, 0.08, 4.54), Color(0.26, 0.29, 0.27), false)
	_add_capsule(props, "LaoZhangNPC", Vector3(17.10, 0.05, 5.55), Color(0.70, 0.70, 0.66), 0.18, 0.95)

	_add_box(_hall_before_state, null, "BodyTable_WithCoveredBody", Vector3(2.35, 0.42, 0.92), Vector3(19.05, 0.52, 4.20), Color(0.76, 0.76, 0.70), false)
	_add_box(_hall_before_state, null, "BodyOnTable", Vector3(1.65, 0.22, 0.45), Vector3(19.05, 0.86, 4.20), Color(0.82, 0.82, 0.78), false)
	_add_box(_hall_before_state, null, "FurnaceDoor_Closed", Vector3(1.18, 0.82, 0.12), Vector3(22.95, 0.82, 2.50), Color(0.24, 0.25, 0.23), false)
	_add_box(_hall_before_state, null, "Roof_Normal", Vector3(5.40, 0.12, 0.32), Vector3(20.25, 3.20, 4.20), Color(0.62, 0.64, 0.61), false)
	var props_normal := _make_group("Props_Normal")
	var lights_normal := _make_group("Lights_Normal")
	_hall_before_state.add_child(props_normal)
	_hall_before_state.add_child(lights_normal)

	_add_box(_hall_after_state, null, "BodyTable_Empty", Vector3(2.35, 0.35, 0.92), Vector3(19.05, 0.50, 4.20), Color(0.62, 0.62, 0.58), false)
	_add_box(_hall_after_state, null, "WhiteCloth_Fallen", Vector3(1.50, 0.05, 0.82), Vector3(18.15, 0.03, 5.10), Color(0.82, 0.82, 0.78), false)
	_add_box(_hall_after_state, null, "FurnaceDoor_Open", Vector3(0.42, 0.82, 0.12), Vector3(22.35, 0.82, 2.35), Color(0.20, 0.21, 0.19), false)
	_add_box(_hall_after_state, null, "Roof_Broken", Vector3(1.75, 0.12, 1.00), Vector3(20.15, 3.20, 5.45), Color(0.40, 0.42, 0.39), false)
	_add_box(_hall_after_state, null, "RainLeak_Area", Vector3(1.35, 0.04, 1.20), Vector3(20.15, 0.02, 5.45), Color(0.34, 0.42, 0.42), false)
	_add_box(_hall_after_state, null, "SteamSmoke_Marker", Vector3(0.70, 1.20, 0.36), Vector3(22.55, 1.35, 2.85), Color(0.66, 0.68, 0.66), false)
	_add_box(_hall_after_state, null, "AshWater_Drainage", Vector3(4.80, 0.05, 0.26), Vector3(20.55, 0.06, 6.35), Color(0.22, 0.27, 0.26), false)
	var lights_accident := _make_group("Lights_Accident")
	_hall_after_state.add_child(lights_accident)

	var accident_light := OmniLight3D.new()
	accident_light.name = "AccidentColdLeakLight"
	accident_light.position = Vector3(20.15, 2.8, 5.45)
	accident_light.omni_range = 4.0
	accident_light.light_energy = 0.0
	accident_light.light_color = Color(0.62, 0.75, 0.82)
	lights_accident.add_child(accident_light)

	_add_marker(room, "Exits", "Exit_Hall_ToEntrance", Vector3(16.15, 0.08, 4.2))
	_add_marker(room, "SpawnPoints", "Spawn_Hall_FromEntrance", Vector3(16.85, 0.08, 4.2))
	_add_marker(room, "InteractMarkers", "TemperatureGauge", Vector3(22.15, 0.08, 2.70))
	_add_marker(room, "InteractMarkers", "VentHandle", Vector3(24.05, 0.08, 2.70))
	_add_marker(room, "InteractMarkers", "BodyOnTableMarker", Vector3(19.05, 0.08, 4.20))
	_add_marker(room, "InteractMarkers", "LaoZhangSpawn", Vector3(17.10, 0.08, 5.55))
	_add_marker(room, "InteractMarkers", "Trigger_FurnaceAccident", Vector3(22.25, 0.08, 3.05))
	_add_marker(room, "InteractMarkers", "DrainageInvestigationMarker", Vector3(20.55, 0.08, 6.35))
	interact_markers.move_child(interact_markers.get_node("Trigger_FurnaceAccident"), 0)

	_set_hall_accident_state(false)


func _add_marker(room: DioramaRoom, group_name: String, marker_name: String, pos: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = pos
	var group := room.get_node(group_name) as Node3D
	group.add_child(marker)
	_marker_nodes.append(marker)
	return marker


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
		var body := StaticBody3D.new()
		body.name = "%s_Collision" % node_name
		body.position = pos
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		collision_parent.add_child(body)

	return visual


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
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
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
	player.position = Vector3(-14.35, 0.08, 0.12)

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
	rig.camera_distance = 14.8
	rig.follow_smoothing = 0.28
	rig.camera_size = 6.4

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 6.4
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
	if _manager != null and _manager.current_room != null:
		room_name = String(_manager.current_room.room_id)
	var pos := _player.global_position
	var hall_state := "AfterAccident" if _hall_after_accident else "BeforeAccident"
	var nearest_marker := _nearest_marker_name(pos)
	_debug_label.text = "Current Room: %s\nPosition: %.2f, %.2f, %.2f\nHall State: %s\nNearest Marker: %s\nF6: Toggle Hall Accident" % [
		room_name,
		pos.x,
		pos.y,
		pos.z,
		hall_state,
		nearest_marker
	]


func _nearest_marker_name(pos: Vector3) -> String:
	var best_name := "None"
	var best_distance := INF
	for marker in _marker_nodes:
		if marker == null or not is_instance_valid(marker):
			continue
		var distance := pos.distance_squared_to(marker.global_position)
		if distance < best_distance:
			best_distance = distance
			best_name = marker.name
	return best_name


func _set_hall_accident_state(after_accident: bool) -> void:
	_hall_after_accident = after_accident
	if _hall_before_state != null:
		_hall_before_state.visible = not _hall_after_accident
	if _hall_after_state != null:
		_hall_after_state.visible = _hall_after_accident
		var accident_light := _hall_after_state.get_node_or_null("Lights_Accident/AccidentColdLeakLight") as OmniLight3D
		if accident_light != null:
			accident_light.light_energy = 0.72 if _hall_after_accident else 0.0


func _standard_material(color: Color) -> StandardMaterial3D:
	var key := "std_%s" % color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	_mat_cache[key] = material
	return material
