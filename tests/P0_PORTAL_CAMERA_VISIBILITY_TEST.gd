class_name P0PortalCameraVisibilityTest
extends SceneTree

const STAGE_SCENE := "res://scenes/diorama_stage.tscn"

var _stage: Node
var _frame := 0
var _failures: Array[String] = []
var _shared_shot_duration := 0.0
var _result_path := ""


func _init() -> void:
	_result_path = ProjectSettings.globalize_path("res://review/P0_RUNTIME_RESULT.txt")
	_write_result("START")
	print("P0_PORTAL_CAMERA_VISIBILITY_TEST_START")
	_stage = load(STAGE_SCENE).instantiate()
	root.add_child(_stage)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		4:
			_reset_at(&"RearDormCorridor", Vector3(0.16, 0.08, -1.20))
		8:
			_move_player(Vector3(0.16, 0.08, -0.62))
		44:
			_check_approach_does_not_commit()
		48:
			_move_player(Vector3(0.16, 0.08, -0.20))
		56:
			_move_player(Vector3(0.16, 0.08, 0.65))
		64:
			_move_player(Vector3(0.16, 0.08, 1.62))
		135:
			_check_forward_settled()
		140:
			_move_player(Vector3(0.16, 0.08, 1.55))
		148:
			_move_player(Vector3(0.16, 0.08, 0.42))
		156:
			_move_player(Vector3(0.16, 0.08, -0.72))
		260:
			_check_reverse_settled()
		266:
			_reset_at(&"RearDormCorridor", Vector3(0.16, 0.08, -1.20))
		270:
			_move_player(Vector3(0.16, 0.08, -0.62))
		282:
			_move_player(Vector3(-2.00, 0.08, -0.62))
		344:
			_check_outside_aperture_canceled()
		350:
			_reset_at(&"Crossroad", Vector3(8.20, 0.08, 3.05))
		356:
			_move_player(Vector3(8.82, 0.08, 3.05))
		366:
			_shared_shot_duration = _director().camera_transition_duration
			_move_player(Vector3(9.72, 0.08, 3.05))
		376:
			_move_player(Vector3(10.70, 0.08, 3.05))
		428:
			_check_shared_shot_settled()
		455:
			_finish()
	return false


func _check_approach_does_not_commit() -> void:
	var portal = _portal(&"Portal_Corridor_Garden")
	_expect(portal != null and portal.is_engaged(), "approach should engage portal")
	_expect(_manager().current_room.room_id == &"RearDormCorridor", "approach must not switch current room")
	_expect(_director().camera_transition_t <= 0.18, "approach preview must stay near 15 percent")
	_expect(_director().camera_transition_phase == &"APPROACH_PREVIEW", "approach should remain APPROACH_PREVIEW")
	_expect(_director().shared_transition_visuals_id() == &"Portal_Corridor_Garden", "approach should show only shared portal visuals")
	_expect(_director().current_room_count <= 1, "approach must not create two Current rooms")


func _check_forward_settled() -> void:
	var portal = _portal(&"Portal_Corridor_Garden")
	_expect(portal.state == RoomPortal3D.SETTLED_B, "forward crossing should settle at B")
	_expect(_manager().current_room.room_id == &"SmallGarden", "forward crossing should switch to SmallGarden")
	_expect(_director().camera_owner == "Shot", "camera owner should return to Shot after settle")
	_expect(not _director().camera_transition_active, "camera transition should finish after settle")
	_expect(_director().active_portal == null, "active portal should be cleared after settle")
	_expect(_director().shared_transition_visuals_id() == &"", "shared portal visuals should hide after settle")
	_expect(_director().current_room_count == 1, "settled state should have exactly one Current room")


func _check_reverse_settled() -> void:
	var portal = _portal(&"Portal_Corridor_Garden")
	_expect(portal.state == RoomPortal3D.SETTLED_A, "reverse crossing should settle at A")
	_expect(_manager().current_room.room_id == &"RearDormCorridor", "reverse crossing should switch to RearDormCorridor")
	_expect(_director().camera_owner == "Shot", "camera owner should return to Shot after reverse settle, got %s" % _director().camera_owner)
	_expect(not _director().camera_transition_active, "reverse camera transition should finish, t=%.3f target=%.3f phase=%s" % [_director().camera_transition_t, _director().camera_transition_target_t(), String(_director().camera_transition_phase)])
	_expect(_director().active_portal == null, "active portal should clear after reverse settle, got %s" % (_director().active_portal.portal_id if _director().active_portal != null else &"None"))


func _check_outside_aperture_canceled() -> void:
	var portal = _portal(&"Portal_Corridor_Garden")
	_expect(portal.state == RoomPortal3D.SETTLED_A, "outside aperture should return to SETTLED_A")
	_expect(not portal.is_engaged(), "outside aperture should cancel engagement")
	_expect(_manager().current_cancel_reason == RoomPortal3D.CANCEL_OUTSIDE_APERTURE, "manager should record OUTSIDE_APERTURE")
	_expect(_director().portal_cancel_reason == RoomPortal3D.CANCEL_OUTSIDE_APERTURE, "director should record OUTSIDE_APERTURE")
	_expect(_manager().current_room.room_id == &"RearDormCorridor", "outside aperture cancel should keep original room, got %s" % String(_manager().current_room.room_id))
	_expect(_director().camera_owner == "Shot", "camera should return to Shot after cancel, got %s phase=%s active=%s" % [_director().camera_owner, String(_director().camera_transition_phase), str(_director().camera_transition_active)])


func _check_shared_shot_settled() -> void:
	var portal = _portal(&"Portal_Crossroad_CremationEntrance")
	_expect(_shared_shot_duration <= 0.45, "same-shot portal should use a short transition duration")
	_expect(portal.state == RoomPortal3D.SETTLED_B, "same-shot portal should settle at B")
	_expect(_manager().current_room.room_id == &"CremationHallEntrance", "same-shot portal should switch to entrance")
	_expect(_director().active_portal == null, "same-shot portal should clear active portal")
	_expect(not _director().camera_transition_active, "same-shot portal should not start a second animation")


func _reset_at(room_id: StringName, pos: Vector3) -> void:
	_stage._set_player_position(pos)
	_stage._force_active_room(room_id)


func _move_player(pos: Vector3) -> void:
	var player := _stage.get("_player") as CharacterBody3D
	player.global_position = pos
	player.velocity = Vector3.ZERO


func _portal(portal_id: StringName):
	return _stage._portal_by_id(portal_id)


func _manager():
	return _stage.get("_manager")


func _director():
	return _stage.get("_director")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		_write_result("PASS")
		print("P0_PORTAL_CAMERA_VISIBILITY_TEST_PASS")
		quit(0)
	else:
		_write_result("FAIL\n" + "\n".join(_failures))
		for failure in _failures:
			printerr("P0_PORTAL_CAMERA_VISIBILITY_TEST_FAIL ", failure)
		quit(1)


func _write_result(text: String) -> void:
	if _result_path == "":
		return
	var file := FileAccess.open(_result_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
