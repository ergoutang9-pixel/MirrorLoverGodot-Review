extends Node3D

const ROOM_SCRIPT := preload("res://scripts/diorama_room.gd")
const PLAYER_SCRIPT := preload("res://scripts/diorama_player.gd")
const CAMERA_RIG_SCRIPT := preload("res://scripts/diorama_camera_rig.gd")
const ROOM_MANAGER_SCRIPT := preload("res://scripts/diorama_room_manager.gd")

var _mat_cache: Dictionary = {}


func _ready() -> void:
	if has_node("Rooms"):
		return
	_build_stage()


func _build_stage() -> void:
	var world_environment := _make_world_environment()
	add_child(world_environment)

	var rooms_root := Node3D.new()
	rooms_root.name = "Rooms"
	add_child(rooms_root)

	rooms_root.add_child(_create_zone("EarRoomZone", Vector3(-4.15, 0.60, -6.90), Vector2(4.10, 3.40), true, 5.0, 1.05))
	rooms_root.add_child(_create_zone("RearCorridorZone", Vector3(0.30, 0.60, -5.55), Vector2(11.80, 2.80), false, 7.4, 0.95))
	rooms_root.add_child(_create_zone("CourtyardZone", Vector3(0.0, -0.10, -0.10), Vector2(14.20, 8.10), false, 10.2, 1.00))
	rooms_root.add_child(_create_zone("CremationEntranceZone", Vector3(0.0, 0.25, 4.35), Vector2(6.40, 2.10), false, 6.4, 1.00))
	rooms_root.add_child(_create_zone("CremationHallZone", Vector3(0.0, 0.25, 9.10), Vector2(13.80, 8.80), false, 12.4, 1.12))
	rooms_root.add_child(_create_zone("FurnaceZone", Vector3(0.0, 0.42, 11.55), Vector2(7.80, 4.20), false, 8.0, 1.18))

	var level_geometry := _create_prologue_blockout()
	add_child(level_geometry)

	var player := _make_player()
	add_child(player)

	var camera_rig := _make_camera_rig()
	add_child(camera_rig)

	var manager := ROOM_MANAGER_SCRIPT.new() as DioramaRoomManager
	manager.name = "ZoneManager"
	manager.player = player
	manager.camera_rig = camera_rig
	manager.rooms_root = rooms_root
	manager.world_environment = world_environment
	add_child(manager)


func _make_world_environment() -> WorldEnvironment:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.030, 0.028)
	env.ambient_light_energy = 0.24
	world_environment.environment = env
	return world_environment


func _create_zone(zone_name: String, center: Vector3, size: Vector2, active_on_start: bool, light_range: float, light_energy: float) -> DioramaRoom:
	var zone := ROOM_SCRIPT.new() as DioramaRoom
	zone.name = zone_name
	zone.room_id = StringName(zone_name)
	zone.position = center
	zone.active_on_start = active_on_start
	zone.room_size = size

	var trigger := Area3D.new()
	trigger.name = "TriggerArea"
	var trigger_shape := CollisionShape3D.new()
	trigger_shape.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size.x, 2.9, size.y)
	trigger_shape.shape = box_shape
	trigger_shape.position = Vector3(0.0, 0.92, 0.0)
	trigger.add_child(trigger_shape)
	zone.add_child(trigger)

	var marker := Marker3D.new()
	marker.name = "Center"
	zone.add_child(marker)

	var visuals := Node3D.new()
	visuals.name = "Visuals"
	zone.add_child(visuals)

	var lights := Node3D.new()
	lights.name = "Lights"
	var light := OmniLight3D.new()
	light.name = "ZoneKeyLight"
	light.position = Vector3(-0.8, 4.4, -0.9)
	light.omni_range = light_range
	light.light_energy = light_energy * 1.20
	light.light_color = Color(0.82, 0.88, 0.74)
	light.shadow_enabled = true
	lights.add_child(light)
	zone.add_child(lights)

	return zone


func _create_prologue_blockout() -> Node3D:
	var root := Node3D.new()
	root.name = "PrologueBlockout"
	var level_mask := 0
	for index in range(6):
		level_mask |= 1 << index

	_add_visual_box(root, "ContinuousSiteBase", Vector3(16.6, 0.18, 22.8), Vector3(0.0, -0.80, 1.4), Color(0.075, 0.095, 0.088), level_mask)
	_add_site_light(root, "BlockoutLowFill", Vector3(0.0, 5.0, 1.4), 24.0, 0.42, level_mask)
	_add_site_light(root, "CourtyardReadFill", Vector3(-3.8, 3.4, -0.2), 10.5, 0.34, level_mask)
	_add_site_light(root, "HallReadFill", Vector3(0.0, 5.8, 9.0), 13.0, 0.42, level_mask)
	_add_site_light(root, "FurnaceEndpointFill", Vector3(0.0, 3.4, 12.2), 5.8, 0.26, level_mask)

	_add_walk_box(root, "EarRoomFloor", Vector3(3.80, 0.16, 3.10), Vector3(-4.15, 0.52, -6.90), Color(0.40, 0.49, 0.46), level_mask)
	_add_walk_box(root, "RearCorridorFloor", Vector3(11.60, 0.16, 2.20), Vector3(0.30, 0.52, -5.55), Color(0.36, 0.45, 0.42), level_mask)
	_add_visual_box(root, "CorridorLanding", Vector3(3.60, 0.16, 0.84), Vector3(0.0, 0.52, -4.05), Color(0.34, 0.42, 0.40), level_mask)
	_add_walk_box(root, "CourtyardFloor", Vector3(14.00, 0.16, 7.70), Vector3(0.0, -0.18, -0.05), Color(0.40, 0.50, 0.45), level_mask)
	_add_visual_box(root, "CremationEntryPlatform", Vector3(6.20, 0.16, 1.20), Vector3(0.0, 0.17, 4.30), Color(0.38, 0.43, 0.39), level_mask)
	_add_walk_box(root, "CremationHallFloor", Vector3(13.60, 0.16, 8.40), Vector3(0.0, 0.17, 9.10), Color(0.38, 0.43, 0.39), level_mask)
	_add_visual_box(root, "FurnaceWorkPlatform", Vector3(7.40, 0.26, 3.80), Vector3(0.0, 0.29, 11.10), Color(0.31, 0.36, 0.33), level_mask)

	_add_ramp_collider(root, "CorridorToCourtyardRamp", 3.80, 0.0, -4.45, 0.60, -3.20, -0.10)
	_add_ramp_collider(root, "CourtyardToEntryRamp", 4.20, 0.0, 2.55, -0.10, 4.05, 0.25)
	_add_ramp_collider(root, "EntryFlatWalkSurface", 4.20, 0.0, 4.05, 0.25, 5.25, 0.25)
	_add_ramp_collider(root, "HallWorkPlatformRamp", 3.80, 0.0, 8.10, 0.25, 9.25, 0.42)
	_add_ramp_collider(root, "FurnaceFlatWalkSurface", 3.80, 0.0, 9.25, 0.42, 12.90, 0.42)

	_add_visual_steps(root, level_mask)
	_add_architecture_edges(root, level_mask)
	_add_level_props(root, level_mask)

	return root


func _add_visual_steps(parent: Node3D, layers_mask: int) -> void:
	_add_visual_box(parent, "CorridorStepA", Vector3(3.25, 0.08, 0.22), Vector3(0.0, 0.38, -4.42), Color(0.25, 0.33, 0.31), layers_mask)
	_add_visual_box(parent, "CorridorStepB", Vector3(3.10, 0.08, 0.22), Vector3(0.0, 0.18, -4.08), Color(0.22, 0.29, 0.28), layers_mask)
	_add_visual_box(parent, "CorridorStepC", Vector3(2.95, 0.08, 0.22), Vector3(0.0, -0.02, -3.74), Color(0.19, 0.26, 0.25), layers_mask)
	_add_visual_box(parent, "HallEntryStepA", Vector3(3.45, 0.08, 0.22), Vector3(0.0, 0.02, 3.38), Color(0.22, 0.28, 0.26), layers_mask)
	_add_visual_box(parent, "HallEntryStepB", Vector3(3.25, 0.08, 0.22), Vector3(0.0, 0.14, 3.66), Color(0.24, 0.30, 0.28), layers_mask)
	_add_visual_box(parent, "FurnaceStepA", Vector3(3.30, 0.08, 0.22), Vector3(0.0, 0.29, 8.88), Color(0.17, 0.23, 0.21), layers_mask)
	_add_visual_box(parent, "FurnaceStepB", Vector3(3.10, 0.08, 0.22), Vector3(0.0, 0.36, 9.12), Color(0.19, 0.25, 0.23), layers_mask)


func _add_architecture_edges(parent: Node3D, layers_mask: int) -> void:
	_add_wall_box(parent, "DormitoryNorthWall", Vector3(12.10, 3.00, 0.32), Vector3(-0.25, 2.10, -8.60), Color(0.15, 0.22, 0.21), layers_mask)
	_add_wall_box(parent, "DormitoryWestReturn", Vector3(0.32, 3.00, 3.45), Vector3(-6.15, 2.10, -6.90), Color(0.15, 0.22, 0.21), layers_mask)
	_add_wall_box(parent, "DormitoryEastReturn", Vector3(0.32, 2.55, 2.30), Vector3(6.15, 1.88, -5.80), Color(0.15, 0.22, 0.21), layers_mask)
	_add_visual_box(parent, "EarRoomDoorWallLeft", Vector3(0.65, 1.15, 0.26), Vector3(-5.65, 1.18, -5.35), Color(0.18, 0.25, 0.23), layers_mask)
	_add_visual_box(parent, "EarRoomDoorWallRight", Vector3(0.65, 1.15, 0.26), Vector3(-2.15, 1.18, -5.35), Color(0.18, 0.25, 0.23), layers_mask)
	_add_wall_box(parent, "CorridorRailLeft", Vector3(4.10, 0.82, 0.18), Vector3(-4.15, 1.01, -4.18), Color(0.13, 0.18, 0.17), layers_mask)
	_add_wall_box(parent, "CorridorRailRight", Vector3(4.10, 0.82, 0.18), Vector3(4.15, 1.01, -4.18), Color(0.13, 0.18, 0.17), layers_mask)

	_add_wall_box(parent, "CourtyardWestOldWall", Vector3(0.34, 2.00, 7.70), Vector3(-7.15, 0.90, -0.05), Color(0.11, 0.16, 0.15), layers_mask)
	_add_wall_box(parent, "OfficeBackWall", Vector3(0.36, 3.20, 8.20), Vector3(7.15, 1.50, 0.00), Color(0.13, 0.19, 0.18), layers_mask)
	_add_wall_box(parent, "CourtyardNorthRetainingLeft", Vector3(4.25, 0.70, 0.22), Vector3(-4.75, 0.30, -3.92), Color(0.18, 0.25, 0.23), layers_mask)
	_add_wall_box(parent, "CourtyardNorthRetainingRight", Vector3(4.25, 0.70, 0.22), Vector3(4.75, 0.30, -3.92), Color(0.18, 0.25, 0.23), layers_mask)
	_add_wall_box(parent, "CourtyardSouthRetainingLeft", Vector3(4.30, 0.72, 0.22), Vector3(-5.05, 0.30, 3.82), Color(0.16, 0.22, 0.20), layers_mask)
	_add_wall_box(parent, "CourtyardSouthRetainingRight", Vector3(4.30, 0.72, 0.22), Vector3(5.05, 0.30, 3.82), Color(0.16, 0.22, 0.20), layers_mask)
	_add_visual_box(parent, "OfficeWindowA", Vector3(0.04, 0.55, 0.92), Vector3(6.95, 1.38, -2.55), Color(0.10, 0.16, 0.16), layers_mask)
	_add_visual_box(parent, "OfficeWindowB", Vector3(0.04, 0.55, 0.92), Vector3(6.95, 1.38, 0.00), Color(0.10, 0.16, 0.16), layers_mask)
	_add_visual_box(parent, "OfficeWindowC", Vector3(0.04, 0.55, 0.92), Vector3(6.95, 1.38, 2.55), Color(0.10, 0.16, 0.16), layers_mask)
	_add_visual_box(parent, "OfficeLockedDoor", Vector3(0.05, 1.25, 0.82), Vector3(6.93, 0.58, -3.38), Color(0.08, 0.13, 0.12), layers_mask)
	_add_visual_box(parent, "CourtyardDrain", Vector3(8.60, 0.06, 0.16), Vector3(0.0, -0.05, 1.92), Color(0.06, 0.09, 0.08), layers_mask)
	_add_visual_box(parent, "CourtyardPuddleA", Vector3(1.85, 0.025, 0.90), Vector3(-2.55, -0.085, -0.45), Color(0.16, 0.24, 0.23), layers_mask)
	_add_visual_box(parent, "CourtyardPuddleB", Vector3(1.50, 0.025, 0.72), Vector3(2.95, -0.085, 1.05), Color(0.14, 0.22, 0.21), layers_mask)

	_add_wall_box(parent, "CremationFrontLeft", Vector3(5.10, 5.80, 0.44), Vector3(-4.55, 3.15, 4.92), Color(0.17, 0.23, 0.21), layers_mask)
	_add_wall_box(parent, "CremationFrontRight", Vector3(5.10, 5.80, 0.44), Vector3(4.55, 3.15, 4.92), Color(0.17, 0.23, 0.21), layers_mask)
	_add_wall_box(parent, "CremationDoorLintel", Vector3(3.45, 1.75, 0.44), Vector3(0.0, 5.15, 4.92), Color(0.14, 0.19, 0.18), layers_mask)
	_add_visual_box(parent, "CremationEntryPlatformEdge", Vector3(6.40, 0.10, 0.16), Vector3(0.0, 0.28, 3.78), Color(0.18, 0.25, 0.23), layers_mask)
	_add_visual_box(parent, "CremationDoorColdGuide", Vector3(3.10, 0.08, 0.08), Vector3(0.0, 1.45, 4.58), Color(0.44, 0.58, 0.54), layers_mask)
	_add_site_light(parent, "CremationDoorReadLight", Vector3(0.0, 2.45, 4.45), 5.2, 0.34, layers_mask)
	_add_wall_box(parent, "CremationWestWallFrontCutaway", Vector3(0.42, 2.15, 3.70), Vector3(-7.00, 1.32, 6.80), Color(0.17, 0.23, 0.21), layers_mask)
	_add_wall_box(parent, "CremationWestWallRearMass", Vector3(0.42, 5.80, 5.35), Vector3(-7.00, 3.15, 10.60), Color(0.14, 0.20, 0.19), layers_mask)
	_add_wall_box(parent, "CremationEastWallFrontCutaway", Vector3(0.42, 2.15, 3.70), Vector3(7.00, 1.32, 6.80), Color(0.17, 0.23, 0.21), layers_mask)
	_add_wall_box(parent, "CremationEastWallRearMass", Vector3(0.42, 5.80, 5.35), Vector3(7.00, 3.15, 10.60), Color(0.14, 0.20, 0.19), layers_mask)
	_add_wall_box(parent, "CremationRearWall", Vector3(13.60, 5.80, 0.42), Vector3(0.0, 3.15, 13.50), Color(0.12, 0.17, 0.16), layers_mask)
	_add_visual_box(parent, "FurnaceDoor", Vector3(3.10, 3.15, 0.18), Vector3(0.0, 2.02, 13.08), Color(0.035, 0.045, 0.042), layers_mask)
	_add_visual_box(parent, "FurnaceDoorFrameLeft", Vector3(0.16, 3.35, 0.24), Vector3(-1.68, 2.12, 13.00), Color(0.18, 0.22, 0.20), layers_mask)
	_add_visual_box(parent, "FurnaceDoorFrameRight", Vector3(0.16, 3.35, 0.24), Vector3(1.68, 2.12, 13.00), Color(0.18, 0.22, 0.20), layers_mask)
	_add_visual_box(parent, "FurnaceDoorFrameTop", Vector3(3.52, 0.18, 0.24), Vector3(0.0, 3.82, 13.00), Color(0.18, 0.22, 0.20), layers_mask)
	_add_site_light(parent, "FurnaceDoorReadLight", Vector3(0.0, 2.40, 12.28), 4.2, 0.28, layers_mask)
	_add_visual_box(parent, "HallRoofBeamA", Vector3(11.20, 0.18, 0.22), Vector3(0.0, 5.82, 6.20), Color(0.18, 0.24, 0.23), layers_mask)
	_add_visual_box(parent, "HallRoofBeamB", Vector3(11.20, 0.18, 0.22), Vector3(0.0, 5.82, 9.00), Color(0.18, 0.24, 0.23), layers_mask)
	_add_visual_box(parent, "HallRoofBeamC", Vector3(11.20, 0.18, 0.22), Vector3(0.0, 5.82, 11.80), Color(0.18, 0.24, 0.23), layers_mask)


func _add_level_props(parent: Node3D, layers_mask: int) -> void:
	_add_prop_box(parent, "EarRoomBed", Vector3(1.45, 0.30, 0.82), Vector3(-5.00, 0.77, -7.25), Color(0.57, 0.58, 0.51), layers_mask)
	_add_prop_box(parent, "EarRoomDesk", Vector3(1.24, 0.36, 0.72), Vector3(-3.28, 0.78, -8.05), Color(0.45, 0.34, 0.27), layers_mask)
	_add_prop_box(parent, "HandoffBench", Vector3(1.70, 0.28, 0.36), Vector3(3.50, 0.74, -5.08), Color(0.40, 0.40, 0.34), layers_mask)
	_add_prop_box(parent, "NoticeBoard", Vector3(1.32, 0.72, 0.12), Vector3(1.80, 1.18, -6.72), Color(0.18, 0.26, 0.25), layers_mask)
	_add_prop_box(parent, "DutyLedger", Vector3(0.62, 0.12, 0.40), Vector3(3.90, 0.98, -5.08), Color(0.50, 0.48, 0.40), layers_mask)

	_add_prop_box(parent, "RainPlanterWest", Vector3(1.18, 0.48, 1.18), Vector3(-4.55, 0.14, 0.85), Color(0.23, 0.32, 0.28), layers_mask)
	_add_prop_box(parent, "BrokenPlanterEast", Vector3(1.32, 0.34, 0.86), Vector3(4.55, 0.07, -2.10), Color(0.22, 0.30, 0.26), layers_mask)
	_add_prop_box(parent, "GardenBenchWest", Vector3(1.55, 0.28, 0.38), Vector3(-4.55, 0.04, 2.35), Color(0.40, 0.40, 0.34), layers_mask)
	_add_prop_box(parent, "GardenBenchEast", Vector3(1.55, 0.28, 0.38), Vector3(4.55, 0.04, 2.35), Color(0.40, 0.40, 0.34), layers_mask)

	_add_prop_box(parent, "PreparationTable", Vector3(1.85, 0.40, 0.90), Vector3(-4.10, 0.45, 6.45), Color(0.43, 0.42, 0.35), layers_mask)
	_add_prop_box(parent, "FurnaceLeftBody", Vector3(1.85, 1.20, 1.18), Vector3(-1.85, 1.02, 12.55), Color(0.30, 0.32, 0.29), layers_mask)
	_add_prop_box(parent, "FurnaceRightBody", Vector3(1.85, 1.20, 1.18), Vector3(1.85, 1.02, 12.55), Color(0.30, 0.32, 0.29), layers_mask)
	_add_prop_box(parent, "FurnaceMouthDark", Vector3(3.25, 0.88, 0.16), Vector3(0.0, 1.02, 12.72), Color(0.035, 0.045, 0.042), layers_mask)
	_add_visual_box(parent, "RailBed", Vector3(1.28, 0.035, 7.20), Vector3(0.0, 0.325, 9.25), Color(0.22, 0.27, 0.25), layers_mask)
	_add_prop_box(parent, "RailLeft", Vector3(0.14, 0.10, 7.20), Vector3(-0.50, 0.38, 9.25), Color(0.18, 0.21, 0.19), layers_mask)
	_add_prop_box(parent, "RailRight", Vector3(0.14, 0.10, 7.20), Vector3(0.50, 0.38, 9.25), Color(0.18, 0.21, 0.19), layers_mask)
	_add_prop_box(parent, "TransferCart", Vector3(1.24, 0.28, 0.76), Vector3(0.0, 0.56, 8.05), Color(0.41, 0.39, 0.32), layers_mask)
	_add_prop_box(parent, "ControlConsole", Vector3(0.92, 0.70, 0.42), Vector3(5.10, 0.60, 8.80), Color(0.22, 0.30, 0.29), layers_mask)
	_add_prop_box(parent, "AshServiceBay", Vector3(1.28, 0.20, 1.12), Vector3(5.20, 0.35, 12.25), Color(0.11, 0.14, 0.13), layers_mask)
	_add_prop_box(parent, "AshBin", Vector3(0.62, 0.58, 0.62), Vector3(5.70, 0.54, 11.25), Color(0.27, 0.30, 0.27), layers_mask)
	_add_cylinder_prop(parent, "LeftFurnaceStack", 0.30, 2.95, Vector3(-1.85, 2.78, 12.18), Color(0.18, 0.23, 0.22), layers_mask)
	_add_cylinder_prop(parent, "RightFurnaceStack", 0.30, 2.95, Vector3(1.85, 2.78, 12.18), Color(0.18, 0.23, 0.22), layers_mask)


func _add_walk_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, layers_mask: int) -> void:
	parent.add_child(_solid_box(node_name, size, pos, _standard_material(color), layers_mask))


func _add_wall_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, layers_mask: int) -> void:
	parent.add_child(_solid_box(node_name, size, pos, _wall_material(color), layers_mask))


func _add_visual_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, layers_mask: int) -> void:
	var mesh := _box(node_name, size, pos, _standard_material(color), false)
	mesh.layers = layers_mask
	parent.add_child(mesh)


func _add_prop_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, layers_mask: int) -> void:
	var mesh := _box(node_name, size, pos, _standard_material(color), true)
	mesh.layers = layers_mask
	parent.add_child(mesh)


func _add_cylinder_prop(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, color: Color, layers_mask: int) -> void:
	var mesh := _cylinder(node_name, radius, height, pos, _standard_material(color), true)
	mesh.layers = layers_mask
	parent.add_child(mesh)


func _add_site_light(parent: Node3D, node_name: String, pos: Vector3, light_range: float, energy: float, layers_mask: int) -> void:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.omni_range = light_range
	light.light_energy = energy
	light.light_color = Color(0.62, 0.70, 0.60)
	light.shadow_enabled = false
	light.light_cull_mask = layers_mask
	parent.add_child(light)


func _add_ramp_collider(parent: Node3D, node_name: String, width: float, center_x: float, z_start: float, y_start: float, z_end: float, y_end: float) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 1

	var half_width := width * 0.5
	var left_start := Vector3(center_x - half_width, y_start, z_start)
	var right_start := Vector3(center_x + half_width, y_start, z_start)
	var left_end := Vector3(center_x - half_width, y_end, z_end)
	var right_end := Vector3(center_x + half_width, y_end, z_end)
	var faces := PackedVector3Array([
		left_start, right_start, right_end,
		left_start, right_end, left_end,
		right_end, right_start, left_start,
		left_end, right_end, left_start,
	])

	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _solid_box(node_name: String, size: Vector3, pos: Vector3, material: Material, layers_mask: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1

	var mesh_instance := _box("Mesh", size, Vector3.ZERO, material, false)
	mesh_instance.layers = layers_mask
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body


func _make_player() -> DioramaPlayer:
	var player := PLAYER_SCRIPT.new() as DioramaPlayer
	player.name = "Player"
	player.position = Vector3(-4.45, 0.73, -7.05)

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
	mesh_instance.material_override = _standard_material(Color(0.72, 0.69, 0.62))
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
	rig.camera_distance = 19.4
	rig.follow_smoothing = 0.28
	rig.camera_size = 11.2

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 11.2
	camera.near = 0.05
	camera.far = 80.0
	camera.current = true
	rig.camera = camera
	rig.add_child(camera)

	return rig


func _box(node_name: String, size: Vector3, pos: Vector3, material: Material, casts_shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _cylinder(node_name: String, radius: float, height: float, pos: Vector3, material: Material, casts_shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _standard_material(color: Color) -> StandardMaterial3D:
	var key := "std_%s" % color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	_mat_cache[key] = material
	return material


func _wall_material(color: Color) -> StandardMaterial3D:
	var key := "wall_%s" % color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	_mat_cache[key] = material
	return material
