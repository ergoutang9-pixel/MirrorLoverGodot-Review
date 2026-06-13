class_name DioramaRoomManager
extends Node

@export var player: Node3D
@export var camera_rig: DioramaCameraRig
@export var rooms_root: Node
@export var world_environment: WorldEnvironment
@export var player_light_layer_index := 19

var current_room: DioramaRoom
var _rooms: Array[DioramaRoom] = []
var _switch_cooldown := 0.0


func _ready() -> void:
	_setup_void()
	_collect_zones()
	_apply_room_light_layers()
	_apply_player_light_layers()
	_connect_zones()
	_activate_start_zone()
	if camera_rig != null and player != null:
		camera_rig.follow_player(player, true)


func _process(delta: float) -> void:
	_switch_cooldown = maxf(_switch_cooldown - delta, 0.0)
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
	if rooms_root == null:
		return

	for node in rooms_root.get_children():
		var room := node as DioramaRoom
		if room != null:
			_rooms.append(room)


func _connect_zones() -> void:
	for room in _rooms:
		room.trigger.monitoring = true
		room.trigger.monitorable = true
		if not room.trigger.body_entered.is_connected(_on_zone_entered):
			room.trigger.body_entered.connect(_on_zone_entered.bind(room))
		if not room.trigger.body_exited.is_connected(_on_zone_exited):
			room.trigger.body_exited.connect(_on_zone_exited.bind(room))


func _activate_start_zone() -> void:
	for room in _rooms:
		if room.active_on_start:
			_activate_zone(room, true)
			return

	if not _rooms.is_empty():
		_activate_zone(_rooms[0], true)


func _on_zone_entered(body: Node3D, room: DioramaRoom) -> void:
	if body != player:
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
	var zone := _zone_containing_player()
	if zone != null:
		_activate_zone(zone, false)


func _zone_containing_player() -> DioramaRoom:
	if player == null:
		return null

	var best_room: DioramaRoom = null
	var best_distance := INF
	for room in _rooms:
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
	current_room = room
	_switch_cooldown = 0.12
	for candidate in _rooms:
		candidate.set_active(candidate == room, 0.0 if immediate else 0.45)

	if camera_rig != null and player != null:
		camera_rig.set_room_context(room, immediate)
		camera_rig.follow_player(player, immediate)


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
