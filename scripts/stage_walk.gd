extends Node2D

const VIEW_SIZE := Vector2(1280.0, 720.0)
const ISO_X := 0.78
const ISO_Y := 0.39
const ROOM_CENTER := Vector3(260.0, 180.0, 0.0)
const CORRIDOR_CENTER := Vector3(770.0, 165.0, 0.0)
const CORRIDOR_EXIT_ANCHOR := Vector3(926.0, 252.0, 0.0)
const COURTYARD_APPROACH_FOCUS := Vector3(966.0, 356.0, 0.0)
const COURTYARD_THRESHOLD_ANCHOR := Vector3(966.0, 356.0, 0.0)
const COURTYARD_ENTRY_FOCUS := Vector3(1006.0, 562.0, 0.0)
const COURTYARD_FIRST_STEPS_FOCUS := Vector3(1114.0, 758.0, 0.0)
const COURTYARD_CENTER := Vector3(1320.0, 930.0, 0.0)
const COURTYARD_FORK_FOCUS := Vector3(1260.0, 930.0, 0.0)

var time := 0.0
var replay_hint_alpha := 0.0


func _ready() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	if time > 16.8:
		replay_hint_alpha = minf(replay_hint_alpha + delta * 0.7, 1.0)
	else:
		replay_hint_alpha = maxf(replay_hint_alpha - delta * 2.0, 0.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
			time = 0.0
			replay_hint_alpha = 0.0
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if time > 16.6:
			time = 0.0
			replay_hint_alpha = 0.0
			queue_redraw()


func _draw() -> void:
	draw_background()
	draw_world()
	draw_letterbox()
	draw_replay_hint()


func draw_world() -> void:
	var room_focus := iso(ROOM_CENTER)
	var corridor_focus := iso(CORRIDOR_CENTER)
	var courtyard_focus := iso(COURTYARD_CENTER)
	var courtyard_fork_focus := iso(COURTYARD_FORK_FOCUS)
	var courtyard_threshold_focus := iso(COURTYARD_THRESHOLD_ANCHOR)
	var character_pos := character_position()
	var to_corridor := ease_range(5.0, 8.7)
	var courtyard_reveal := ease_range(9.95, 10.7)
	var courtyard_open := ease_range(10.08, 12.85)

	var corridor_scene_focus := room_focus.lerp(corridor_focus, to_corridor)
	var corridor_zoom := lerpf(1.18, 1.04, ease_range(5.2, 8.9))
	var corridor_pan := -corridor_scene_focus + Vector2(0.0, -18.0).lerp(Vector2(-20.0, -8.0), to_corridor)

	var character_focus := iso(Vector3(character_pos.x, character_pos.y, 0.0))
	var courtyard_follow_focus := character_focus.lerp(courtyard_focus, 0.26 * courtyard_open).lerp(courtyard_fork_focus, 0.22 * courtyard_open)
	var courtyard_zoom_normal := 0.68
	var courtyard_pan_normal := -courtyard_follow_focus + Vector2(30.0, -42.0)
	var courtyard_zoom := lerpf(0.78, courtyard_zoom_normal, courtyard_open)
	var corridor_exit_screen := w(CORRIDOR_EXIT_ANCHOR, corridor_pan, corridor_zoom)
	var courtyard_anchor_pan := (corridor_exit_screen - VIEW_SIZE * 0.5) / courtyard_zoom - courtyard_threshold_focus
	var courtyard_pan := courtyard_anchor_pan.lerp(courtyard_pan_normal, courtyard_open)

	var room_visibility := 1.0 - ease_range(6.9, 8.25)
	if room_visibility > 0.01:
		draw_stage_shadow(Vector2(260.0, 180.0), Vector2(620.0, 430.0), Color(0.0, 0.0, 0.0, 0.34 * room_visibility), corridor_pan, corridor_zoom)
		draw_room(corridor_pan, corridor_zoom)
		if room_visibility < 0.99:
			draw_room_fade_mask(corridor_pan, corridor_zoom, 1.0 - room_visibility)

	var corridor_alpha := ease_range(5.45, 6.25) * (1.0 - ease_range(10.45, 11.45))
	if corridor_alpha > 0.0:
		draw_stage_shadow(Vector2(770.0, 168.0), Vector2(680.0, 210.0), Color(0.0, 0.0, 0.0, 0.28 * corridor_alpha), corridor_pan, corridor_zoom)
		draw_corridor(corridor_pan, corridor_zoom, corridor_alpha)
		draw_corridor_exit_glow(corridor_pan, corridor_zoom, ease_range(8.7, 9.65) * (1.0 - ease_range(10.65, 11.25)))

	var courtyard_visibility := courtyard_reveal
	if courtyard_visibility > 0.0:
		draw_stage_shadow(Vector2(1320.0, 930.0), Vector2(1180.0, 840.0), Color(0.0, 0.0, 0.0, 0.32 * courtyard_visibility), courtyard_pan, courtyard_zoom)
		draw_courtyard(courtyard_pan, courtyard_zoom, courtyard_visibility)
		draw_threshold_overlap_haze(corridor_pan, corridor_zoom, courtyard_pan, courtyard_zoom, courtyard_reveal, corridor_alpha)

	if time < 10.05:
		draw_character(character_pos, character_walk_phase(), corridor_pan, corridor_zoom, character_alpha())
	else:
		draw_character(character_pos, character_walk_phase(), courtyard_pan, courtyard_zoom, character_alpha())
	draw_door_foreground(corridor_pan, corridor_zoom)
	draw_air_and_vignette(maxf(maxf(to_corridor, courtyard_reveal), courtyard_open))


func draw_threshold_overlap_haze(corridor_pan: Vector2, corridor_zoom: float, courtyard_pan: Vector2, courtyard_zoom: float, reveal: float, old_alpha: float) -> void:
	var old_ghost := clampf(reveal * old_alpha, 0.0, 1.0)
	var new_ghost := clampf(reveal, 0.0, 1.0)
	if old_ghost > 0.01:
		draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.0, 0.0, 0.0, 0.055 * old_ghost))
		draw_poly([
			w(Vector3(820.0, 224.0, 20.0), corridor_pan, corridor_zoom),
			w(Vector3(1026.0, 224.0, 20.0), corridor_pan, corridor_zoom),
			w(Vector3(1088.0, 326.0, -20.0), corridor_pan, corridor_zoom),
			w(Vector3(894.0, 326.0, -20.0), corridor_pan, corridor_zoom)
		], Color(0.0, 0.0, 0.0, 0.18 * old_ghost))
	if new_ghost > 0.01:
		draw_poly([
			w(Vector3(834.0, 312.0, 4.0), courtyard_pan, courtyard_zoom),
			w(Vector3(1092.0, 312.0, 4.0), courtyard_pan, courtyard_zoom),
			w(Vector3(1116.0, 392.0, -10.0), courtyard_pan, courtyard_zoom),
			w(Vector3(864.0, 392.0, -10.0), courtyard_pan, courtyard_zoom)
		], Color(0.70, 0.78, 0.70, 0.10 * new_ghost))
		draw_line(w(Vector3(842.0, 318.0, 3.0), courtyard_pan, courtyard_zoom), w(Vector3(842.0, 318.0, 88.0), courtyard_pan, courtyard_zoom), Color(0.66, 0.84, 0.72, 0.14 * new_ghost), 3.0 * courtyard_zoom)
		draw_line(w(Vector3(1084.0, 318.0, 3.0), courtyard_pan, courtyard_zoom), w(Vector3(1084.0, 318.0, 88.0), courtyard_pan, courtyard_zoom), Color(0.66, 0.84, 0.72, 0.14 * new_ghost), 3.0 * courtyard_zoom)


func draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.015, 0.016, 0.017))
	for i in range(9):
		var a := float(i) / 8.0
		var tone := lerpf(0.025, 0.006, a)
		var rect := Rect2(Vector2(0.0, a * VIEW_SIZE.y), Vector2(VIEW_SIZE.x, VIEW_SIZE.y / 8.0 + 2.0))
		draw_rect(rect, Color(tone, tone + 0.002, tone + 0.004))


func draw_room(pan: Vector2, zoom: float) -> void:
	var wall_color := Color(0.36, 0.49, 0.47)
	var wall_dark := Color(0.24, 0.34, 0.34)
	var wall_shadow := Color(0.17, 0.23, 0.24)
	var floor_color := Color(0.44, 0.53, 0.51)
	var floor_dark := Color(0.28, 0.34, 0.34)

	draw_poly([
		w(Vector3(0.0, 0.0, 0.0), pan, zoom),
		w(Vector3(520.0, 0.0, 0.0), pan, zoom),
		w(Vector3(520.0, 0.0, 155.0), pan, zoom),
		w(Vector3(0.0, 0.0, 155.0), pan, zoom)
	], wall_color)
	draw_poly([
		w(Vector3(520.0, 0.0, 0.0), pan, zoom),
		w(Vector3(520.0, 108.0, 0.0), pan, zoom),
		w(Vector3(520.0, 108.0, 155.0), pan, zoom),
		w(Vector3(520.0, 0.0, 155.0), pan, zoom)
	], wall_dark)
	draw_poly([
		w(Vector3(520.0, 238.0, 0.0), pan, zoom),
		w(Vector3(520.0, 360.0, 0.0), pan, zoom),
		w(Vector3(520.0, 360.0, 155.0), pan, zoom),
		w(Vector3(520.0, 238.0, 155.0), pan, zoom)
	], wall_dark)
	draw_poly([
		w(Vector3(520.0, 108.0, 0.0), pan, zoom),
		w(Vector3(520.0, 238.0, 0.0), pan, zoom),
		w(Vector3(520.0, 238.0, 155.0), pan, zoom),
		w(Vector3(520.0, 108.0, 155.0), pan, zoom)
	], Color(0.025, 0.03, 0.032))

	var door_light := ease_range(2.9, 4.0)
	if door_light > 0.0:
		draw_poly([
			w(Vector3(519.0, 116.0, 10.0), pan, zoom),
			w(Vector3(519.0, 230.0, 10.0), pan, zoom),
			w(Vector3(519.0, 230.0, 142.0), pan, zoom),
			w(Vector3(519.0, 116.0, 142.0), pan, zoom)
		], Color(0.70, 0.74, 0.67, 0.28 * door_light))

	draw_poly([
		w(Vector3(0.0, 0.0, 0.0), pan, zoom),
		w(Vector3(520.0, 0.0, 0.0), pan, zoom),
		w(Vector3(520.0, 360.0, 0.0), pan, zoom),
		w(Vector3(0.0, 360.0, 0.0), pan, zoom)
	], floor_color)
	draw_floor_grid(Vector2(0.0, 0.0), Vector2(520.0, 360.0), pan, zoom, Color(0.63, 0.70, 0.68, 0.19))
	draw_room_cut_edges(pan, zoom)

	draw_light_patch(Vector3(248.0, 210.0, 0.0), 145.0, 56.0, pan, zoom, Color(0.82, 0.83, 0.73, 0.16))
	draw_box(Vector3(76.0, 82.0, 0.0), Vector2(188.0, 112.0), 22.0, pan, zoom, Color(0.62, 0.65, 0.60), Color(0.37, 0.40, 0.40), Color(0.31, 0.34, 0.34))
	draw_box(Vector3(100.0, 94.0, 23.0), Vector2(138.0, 82.0), 12.0, pan, zoom, Color(0.72, 0.76, 0.72), Color(0.50, 0.54, 0.52), Color(0.45, 0.48, 0.47))
	draw_box(Vector3(106.0, 114.0, 36.0), Vector2(105.0, 48.0), 6.0, pan, zoom, Color(0.63, 0.18, 0.16), Color(0.42, 0.12, 0.11), Color(0.35, 0.10, 0.10))
	draw_box(Vector3(210.0, 100.0, 38.0), Vector2(32.0, 56.0), 5.0, pan, zoom, Color(0.82, 0.80, 0.72), Color(0.58, 0.58, 0.54), Color(0.50, 0.50, 0.47))

	draw_box(Vector3(342.0, 42.0, 0.0), Vector2(78.0, 62.0), 112.0, pan, zoom, Color(0.33, 0.43, 0.42), Color(0.18, 0.25, 0.26), Color(0.22, 0.30, 0.30))
	draw_box(Vector3(326.0, 224.0, 0.0), Vector2(124.0, 72.0), 34.0, pan, zoom, Color(0.45, 0.38, 0.31), Color(0.27, 0.23, 0.20), Color(0.24, 0.20, 0.18))
	draw_box(Vector3(352.0, 245.0, 35.0), Vector2(45.0, 20.0), 8.0, pan, zoom, Color(0.70, 0.66, 0.50), Color(0.45, 0.42, 0.35), Color(0.38, 0.35, 0.30))
	draw_box(Vector3(410.0, 260.0, 0.0), Vector2(44.0, 44.0), 18.0, pan, zoom, Color(0.34, 0.47, 0.45), Color(0.20, 0.29, 0.29), Color(0.18, 0.25, 0.25))
	draw_wall_light(Vector3(502.0, 78.0, 92.0), pan, zoom, 0.45)
	draw_wall_picture(Vector3(206.0, 0.0, 82.0), pan, zoom)

	var edge_color := Color(0.03, 0.035, 0.036, 0.72)
	draw_line(w(Vector3(0.0, 360.0, 0.0), pan, zoom), w(Vector3(520.0, 360.0, 0.0), pan, zoom), edge_color, 5.0)
	draw_line(w(Vector3(0.0, 0.0, 155.0), pan, zoom), w(Vector3(520.0, 0.0, 155.0), pan, zoom), Color(0.65, 0.75, 0.72, 0.14), 3.0)
	draw_poly([
		w(Vector3(0.0, 360.0, 0.0), pan, zoom),
		w(Vector3(520.0, 360.0, 0.0), pan, zoom),
		w(Vector3(520.0, 390.0, -18.0), pan, zoom),
		w(Vector3(0.0, 390.0, -18.0), pan, zoom)
	], floor_dark)
	draw_soft_dark_corner(Vector3(26.0, 326.0, 0.0), pan, zoom, 130.0, 0.28)


func draw_corridor(pan: Vector2, zoom: float, alpha: float) -> void:
	var floor_color := Color(0.46, 0.52, 0.52, alpha)
	var wall_color := Color(0.31, 0.42, 0.43, alpha)
	var wall_dark := Color(0.18, 0.25, 0.27, alpha)

	draw_poly([
		w(Vector3(500.0, 106.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 106.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 240.0, 0.0), pan, zoom),
		w(Vector3(500.0, 240.0, 0.0), pan, zoom)
	], floor_color)
	draw_floor_grid(Vector2(500.0, 106.0), Vector2(550.0, 134.0), pan, zoom, Color(0.72, 0.78, 0.76, 0.15 * alpha))
	draw_corridor_yard_exit(pan, zoom, alpha)

	draw_poly([
		w(Vector3(500.0, 106.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 106.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 106.0, 126.0), pan, zoom),
		w(Vector3(500.0, 106.0, 126.0), pan, zoom)
	], wall_color)
	draw_poly([
		w(Vector3(1050.0, 106.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 240.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 240.0, 126.0), pan, zoom),
		w(Vector3(1050.0, 106.0, 126.0), pan, zoom)
	], wall_dark)

	for x in [620.0, 748.0, 876.0]:
		draw_window(Vector3(x, 106.0, 68.0), pan, zoom, alpha)

	draw_wall_light(Vector3(578.0, 106.0, 78.0), pan, zoom, 0.34 * alpha)
	draw_wall_light(Vector3(906.0, 106.0, 82.0), pan, zoom, 0.28 * alpha)
	draw_box(Vector3(700.0, 202.0, 0.0), Vector2(40.0, 25.0), 16.0, pan, zoom, Color(0.56, 0.56, 0.50, alpha), Color(0.32, 0.33, 0.32, alpha), Color(0.27, 0.28, 0.28, alpha))
	draw_box(Vector3(950.0, 190.0, 0.0), Vector2(54.0, 34.0), 19.0, pan, zoom, Color(0.32, 0.38, 0.38, alpha), Color(0.18, 0.22, 0.23, alpha), Color(0.16, 0.19, 0.20, alpha))

	draw_line(w(Vector3(500.0, 240.0, 0.0), pan, zoom), w(Vector3(1050.0, 240.0, 0.0), pan, zoom), Color(0.02, 0.024, 0.025, 0.56 * alpha), 5.0)
	draw_poly([
		w(Vector3(500.0, 240.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 240.0, 0.0), pan, zoom),
		w(Vector3(1050.0, 270.0, -18.0), pan, zoom),
		w(Vector3(500.0, 270.0, -18.0), pan, zoom)
	], Color(0.20, 0.24, 0.25, 0.85 * alpha))


func draw_corridor_yard_exit(pan: Vector2, zoom: float, alpha: float) -> void:
	draw_box(Vector3(500.0, 232.0, 0.4), Vector2(330.0, 12.0), 14.0, pan, zoom, Color(0.45, 0.52, 0.50, alpha), Color(0.20, 0.26, 0.26, alpha), Color(0.18, 0.24, 0.24, alpha))
	draw_box(Vector3(990.0, 232.0, 0.4), Vector2(60.0, 12.0), 14.0, pan, zoom, Color(0.45, 0.52, 0.50, alpha), Color(0.20, 0.26, 0.26, alpha), Color(0.18, 0.24, 0.24, alpha))
	draw_poly([
		w(Vector3(844.0, 240.0, 0.6), pan, zoom),
		w(Vector3(984.0, 240.0, 0.6), pan, zoom),
		w(Vector3(1046.0, 312.0, -10.0), pan, zoom),
		w(Vector3(906.0, 312.0, -10.0), pan, zoom)
	], Color(0.36, 0.43, 0.42, 0.92 * alpha))
	draw_line(w(Vector3(858.0, 250.0, 0.8), pan, zoom), w(Vector3(1012.0, 292.0, -6.0), pan, zoom), Color(0.68, 0.75, 0.72, 0.12 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(944.0, 240.0, 0.8), pan, zoom), w(Vector3(1028.0, 312.0, -8.0), pan, zoom), Color(0.0, 0.0, 0.0, 0.18 * alpha), 2.0 * zoom)


func draw_room_cut_edges(pan: Vector2, zoom: float) -> void:
	draw_box(Vector3(-11.0, 4.0, 0.4), Vector2(14.0, 356.0), 13.0, pan, zoom, Color(0.50, 0.59, 0.57), Color(0.25, 0.31, 0.31), Color(0.22, 0.28, 0.28))
	draw_box(Vector3(4.0, 350.0, 0.4), Vector2(512.0, 14.0), 13.0, pan, zoom, Color(0.50, 0.59, 0.57), Color(0.23, 0.29, 0.29), Color(0.21, 0.27, 0.27))
	draw_line(w(Vector3(0.0, 0.0, 14.0), pan, zoom), w(Vector3(0.0, 360.0, 14.0), pan, zoom), Color(0.72, 0.80, 0.76, 0.12), 2.0 * zoom)
	draw_line(w(Vector3(0.0, 360.0, 14.0), pan, zoom), w(Vector3(520.0, 360.0, 14.0), pan, zoom), Color(0.72, 0.80, 0.76, 0.12), 2.0 * zoom)


func draw_room_fade_mask(pan: Vector2, zoom: float, alpha: float) -> void:
	var color := Color(0.015, 0.016, 0.017, clampf(alpha, 0.0, 1.0))
	draw_poly([
		w(Vector3(-34.0, -34.0, -24.0), pan, zoom),
		w(Vector3(560.0, -34.0, -24.0), pan, zoom),
		w(Vector3(560.0, 410.0, -24.0), pan, zoom),
		w(Vector3(-34.0, 410.0, -24.0), pan, zoom)
	], color)
	draw_poly([
		w(Vector3(-34.0, -34.0, 0.0), pan, zoom),
		w(Vector3(560.0, -34.0, 0.0), pan, zoom),
		w(Vector3(560.0, 410.0, 190.0), pan, zoom),
		w(Vector3(-34.0, 410.0, 190.0), pan, zoom)
	], Color(0.015, 0.016, 0.017, alpha * 0.72))


func draw_corridor_exit_glow(pan: Vector2, zoom: float, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var mouth := [
		w(Vector3(838.0, 238.0, 0.0), pan, zoom),
		w(Vector3(996.0, 238.0, 0.0), pan, zoom),
		w(Vector3(1060.0, 318.0, -12.0), pan, zoom),
		w(Vector3(904.0, 318.0, -12.0), pan, zoom)
	]
	draw_poly(mouth, Color(0.70, 0.78, 0.70, 0.24 * alpha))
	draw_flat_ellipse(w(Vector3(956.0, 292.0, -8.0), pan, zoom), 115.0 * zoom, 32.0 * zoom, Color(0.58, 0.68, 0.62, 0.15 * alpha))
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.20, 0.28, 0.25, 0.035 * alpha))


func draw_courtyard(pan: Vector2, zoom: float, alpha: float) -> void:
	var floor_color := Color(0.40, 0.49, 0.46, alpha)
	var floor_dark := Color(0.20, 0.27, 0.26, alpha)
	var wall_color := Color(0.30, 0.40, 0.37, alpha)
	var wall_side := Color(0.18, 0.25, 0.24, alpha)

	draw_poly([
		w(Vector3(760.0, 318.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 318.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 1340.0, 0.0), pan, zoom),
		w(Vector3(760.0, 1340.0, 0.0), pan, zoom)
	], floor_color)
	draw_floor_grid(Vector2(760.0, 318.0), Vector2(1120.0, 1022.0), pan, zoom, Color(0.72, 0.79, 0.74, 0.075 * alpha))
	draw_poly([
		w(Vector3(840.0, 430.0, -22.0), pan, zoom),
		w(Vector3(1210.0, 430.0, -18.0), pan, zoom),
		w(Vector3(1420.0, 1018.0, 0.0), pan, zoom),
		w(Vector3(930.0, 1048.0, 0.0), pan, zoom),
		w(Vector3(800.0, 710.0, -10.0), pan, zoom)
	], Color(0.43, 0.52, 0.49, 0.46 * alpha))
	draw_line(w(Vector3(900.0, 520.0, -16.0), pan, zoom), w(Vector3(1376.0, 1006.0, 0.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.08 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(830.0, 720.0, -8.0), pan, zoom), w(Vector3(1350.0, 852.0, -2.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.055 * alpha), 2.0 * zoom)

	draw_poly([
		w(Vector3(760.0, 318.0, 0.0), pan, zoom),
		w(Vector3(842.0, 318.0, 0.0), pan, zoom),
		w(Vector3(842.0, 318.0, 118.0), pan, zoom),
		w(Vector3(760.0, 318.0, 118.0), pan, zoom)
	], wall_color)
	draw_poly([
		w(Vector3(1084.0, 318.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 318.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 318.0, 118.0), pan, zoom),
		w(Vector3(1084.0, 318.0, 118.0), pan, zoom)
	], wall_color)
	draw_poly([
		w(Vector3(1880.0, 318.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 1340.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 1340.0, 118.0), pan, zoom),
		w(Vector3(1880.0, 318.0, 118.0), pan, zoom)
	], wall_side)
	draw_poly([
		w(Vector3(760.0, 770.0, 0.0), pan, zoom),
		w(Vector3(760.0, 1340.0, 0.0), pan, zoom),
		w(Vector3(760.0, 1340.0, 82.0), pan, zoom),
		w(Vector3(760.0, 770.0, 82.0), pan, zoom)
	], Color(0.24, 0.33, 0.31, alpha))

	draw_box(Vector3(760.0, 1324.0, 0.4), Vector2(1120.0, 18.0), 15.0, pan, zoom, Color(0.43, 0.51, 0.47, alpha), Color(0.19, 0.25, 0.24, alpha), Color(0.17, 0.23, 0.22, alpha))
	draw_box(Vector3(1862.0, 318.0, 0.4), Vector2(18.0, 1022.0), 15.0, pan, zoom, Color(0.38, 0.46, 0.43, alpha), Color(0.17, 0.23, 0.22, alpha), Color(0.15, 0.21, 0.20, alpha))
	draw_box(Vector3(760.0, 770.0, 0.4), Vector2(18.0, 570.0), 15.0, pan, zoom, Color(0.38, 0.46, 0.43, alpha), Color(0.17, 0.23, 0.22, alpha), Color(0.15, 0.21, 0.20, alpha))

	draw_poly([
		w(Vector3(842.0, 318.0, 0.6), pan, zoom),
		w(Vector3(1084.0, 318.0, 0.6), pan, zoom),
		w(Vector3(1110.0, 392.0, -8.0), pan, zoom),
		w(Vector3(870.0, 392.0, -8.0), pan, zoom)
	], Color(0.33, 0.40, 0.39, 0.72 * alpha))
	draw_poly([
		w(Vector3(870.0, 392.0, -8.0), pan, zoom),
		w(Vector3(1110.0, 392.0, -8.0), pan, zoom),
		w(Vector3(1134.0, 474.0, -18.0), pan, zoom),
		w(Vector3(894.0, 474.0, -18.0), pan, zoom)
	], Color(0.29, 0.36, 0.35, 0.82 * alpha))
	draw_poly([
		w(Vector3(894.0, 474.0, -18.0), pan, zoom),
		w(Vector3(1134.0, 474.0, -18.0), pan, zoom),
		w(Vector3(1162.0, 562.0, -28.0), pan, zoom),
		w(Vector3(922.0, 562.0, -28.0), pan, zoom)
	], Color(0.25, 0.32, 0.31, 0.84 * alpha))
	draw_poly([
		w(Vector3(922.0, 562.0, -28.0), pan, zoom),
		w(Vector3(1162.0, 562.0, -28.0), pan, zoom),
		w(Vector3(1188.0, 652.0, -32.0), pan, zoom),
		w(Vector3(948.0, 652.0, -32.0), pan, zoom)
	], Color(0.23, 0.30, 0.29, 0.86 * alpha))
	draw_poly([
		w(Vector3(948.0, 652.0, -32.0), pan, zoom),
		w(Vector3(1188.0, 652.0, -32.0), pan, zoom),
		w(Vector3(1214.0, 758.0, -22.0), pan, zoom),
		w(Vector3(974.0, 758.0, -22.0), pan, zoom)
	], Color(0.21, 0.28, 0.27, 0.86 * alpha))
	draw_box(Vector3(820.0, 312.0, 0.8), Vector2(22.0, 52.0), 86.0, pan, zoom, Color(0.35, 0.45, 0.41, alpha), Color(0.16, 0.22, 0.21, alpha), Color(0.14, 0.19, 0.18, alpha))
	draw_box(Vector3(1084.0, 312.0, 0.8), Vector2(22.0, 52.0), 86.0, pan, zoom, Color(0.35, 0.45, 0.41, alpha), Color(0.16, 0.22, 0.21, alpha), Color(0.14, 0.19, 0.18, alpha))
	var threshold_breath := ease_range(10.65, 12.2)
	draw_flat_ellipse(w(Vector3(1006.0, 562.0, -24.0), pan, zoom), 176.0 * zoom, 44.0 * zoom, Color(0.66, 0.75, 0.67, 0.10 * alpha * threshold_breath))
	draw_line(w(Vector3(842.0, 318.0, 1.2), pan, zoom), w(Vector3(1084.0, 318.0, 1.2), pan, zoom), Color(0.80, 0.86, 0.78, 0.14 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(870.0, 392.0, -7.0), pan, zoom), w(Vector3(1110.0, 392.0, -7.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.10 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(894.0, 474.0, -17.0), pan, zoom), w(Vector3(1134.0, 474.0, -17.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.08 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(922.0, 562.0, -27.0), pan, zoom), w(Vector3(1162.0, 562.0, -27.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.07 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(948.0, 652.0, -31.0), pan, zoom), w(Vector3(1188.0, 652.0, -31.0), pan, zoom), Color(0.80, 0.86, 0.78, 0.06 * alpha), 2.0 * zoom)
	draw_line(w(Vector3(900.0, 592.0, 1.4), pan, zoom), w(Vector3(1720.0, 1180.0, 1.4), pan, zoom), Color(0.09, 0.12, 0.12, 0.28 * alpha), 5.0 * zoom)
	draw_line(w(Vector3(820.0, 1120.0, 1.4), pan, zoom), w(Vector3(1760.0, 1110.0, 1.4), pan, zoom), Color(0.78, 0.86, 0.78, 0.06 * alpha), 2.0 * zoom)
	var branch_glow := ease_range(14.45, 15.45)
	var left_branch_reveal := maxf(branch_glow * 0.84, proximity_reveal(Vector2(842.0, 1134.0), 540.0))
	var right_branch_reveal := maxf(branch_glow * 0.84, proximity_reveal(Vector2(1748.0, 1082.0), 560.0))
	draw_branch_destinations(pan, zoom, alpha, left_branch_reveal, right_branch_reveal)
	draw_flat_ellipse(w(Vector3(1260.0, 930.0, 1.4), pan, zoom), 92.0 * zoom, 28.0 * zoom, Color(0.70, 0.76, 0.58, 0.12 * alpha * branch_glow))
	draw_line(w(Vector3(1260.0, 930.0, 1.8), pan, zoom), w(Vector3(1748.0, 1082.0, 1.8), pan, zoom), Color(0.72, 0.76, 0.58, 0.13 * alpha * branch_glow), 4.0 * zoom)
	draw_line(w(Vector3(1260.0, 930.0, 1.8), pan, zoom), w(Vector3(842.0, 1134.0, 1.8), pan, zoom), Color(0.72, 0.76, 0.58, 0.13 * alpha * branch_glow), 4.0 * zoom)

	draw_light_patch(Vector3(1050.0, 680.0, 0.0), 160.0, 54.0, pan, zoom, Color(0.64, 0.72, 0.66, 0.08 * alpha))
	draw_light_patch(Vector3(1550.0, 1020.0, 0.0), 150.0, 48.0, pan, zoom, Color(0.64, 0.72, 0.66, 0.06 * alpha))
	draw_flat_ellipse(w(Vector3(1238.0, 970.0, 1.2), pan, zoom), 178.0 * zoom, 44.0 * zoom, Color(0.12, 0.19, 0.20, 0.34 * alpha))
	draw_flat_ellipse(w(Vector3(1570.0, 760.0, 1.2), pan, zoom), 118.0 * zoom, 30.0 * zoom, Color(0.12, 0.19, 0.20, 0.28 * alpha))

	draw_box(Vector3(1134.0, 700.0, 0.0), Vector2(136.0, 92.0), 20.0, pan, zoom, Color(0.31, 0.38, 0.33, alpha), Color(0.16, 0.22, 0.20, alpha), Color(0.14, 0.19, 0.18, alpha))
	draw_tree(Vector3(1200.0, 750.0, 20.0), pan, zoom, alpha)
	draw_box(Vector3(1450.0, 700.0, 0.0), Vector2(180.0, 34.0), 18.0, pan, zoom, Color(0.42, 0.43, 0.38, alpha), Color(0.22, 0.25, 0.23, alpha), Color(0.19, 0.22, 0.21, alpha))
	draw_box(Vector3(970.0, 1110.0, 0.0), Vector2(170.0, 32.0), 17.0, pan, zoom, Color(0.39, 0.42, 0.38, alpha), Color(0.20, 0.23, 0.22, alpha), Color(0.18, 0.21, 0.20, alpha))
	draw_box(Vector3(1600.0, 1200.0, 0.0), Vector2(58.0, 46.0), 20.0, pan, zoom, Color(0.28, 0.35, 0.33, alpha), Color(0.14, 0.20, 0.19, alpha), Color(0.12, 0.17, 0.16, alpha))
	draw_poly([
		w(Vector3(1879.0, 1006.0, 0.0), pan, zoom),
		w(Vector3(1879.0, 1152.0, 0.0), pan, zoom),
		w(Vector3(1879.0, 1152.0, 98.0), pan, zoom),
		w(Vector3(1879.0, 1006.0, 98.0), pan, zoom)
	], Color(0.022, 0.028, 0.030, 0.78 * alpha * (1.0 - right_branch_reveal * 0.58)))
	draw_line(w(Vector3(1878.0, 1006.0, 98.0), pan, zoom), w(Vector3(1878.0, 1152.0, 98.0), pan, zoom), Color(0.58, 0.68, 0.62, 0.11 * alpha * (1.0 - right_branch_reveal * 0.45)), 2.0 * zoom)
	var next_door_glow := ease_range(14.85, 15.85)
	draw_flat_ellipse(w(Vector3(1748.0, 1082.0, 1.4), pan, zoom), 150.0 * zoom, 42.0 * zoom, Color(0.70, 0.76, 0.58, 0.12 * alpha * next_door_glow))
	draw_poly([
		w(Vector3(760.0, 1052.0, 0.0), pan, zoom),
		w(Vector3(760.0, 1176.0, 0.0), pan, zoom),
		w(Vector3(760.0, 1176.0, 78.0), pan, zoom),
		w(Vector3(760.0, 1052.0, 78.0), pan, zoom)
	], Color(0.018, 0.024, 0.026, 0.74 * alpha * (1.0 - left_branch_reveal * 0.58)))
	draw_flat_ellipse(w(Vector3(842.0, 1134.0, 1.4), pan, zoom), 132.0 * zoom, 36.0 * zoom, Color(0.58, 0.70, 0.62, 0.10 * alpha * next_door_glow))
	draw_wall_light(Vector3(1360.0, 318.0, 76.0), pan, zoom, 0.26 * alpha)
	draw_wall_light(Vector3(1880.0, 940.0, 66.0), pan, zoom, 0.22 * alpha)
	draw_window(Vector3(1124.0, 318.0, 82.0), pan, zoom, alpha)
	draw_window(Vector3(1560.0, 318.0, 82.0), pan, zoom, alpha)

	draw_poly([
		w(Vector3(760.0, 1340.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 1340.0, 0.0), pan, zoom),
		w(Vector3(1880.0, 1394.0, -28.0), pan, zoom),
		w(Vector3(760.0, 1394.0, -28.0), pan, zoom)
	], floor_dark)


func proximity_reveal(anchor: Vector2, radius: float) -> float:
	var distance := character_position().distance_to(anchor)
	return clampf(1.0 - distance / radius, 0.0, 1.0)


func draw_branch_destinations(pan: Vector2, zoom: float, alpha: float, left_reveal: float, right_reveal: float) -> void:
	var branch_awake := ease_range(13.45, 14.55)
	var left_stage := clampf(maxf(branch_awake, left_reveal), 0.0, 1.0)
	var right_stage := clampf(maxf(branch_awake, right_reveal), 0.0, 1.0)
	if left_stage <= 0.01 and right_stage <= 0.01:
		return

	if left_stage > 0.01:
		var left_alpha := alpha * 0.74 * left_stage
		var left_wall := alpha * 0.66 * left_stage
		var left_face_wall := alpha * lerpf(0.58, 0.14, left_reveal) * left_stage
		draw_flat_ellipse(w(Vector3(590.0, 1138.0, -18.0), pan, zoom), 270.0 * zoom, 76.0 * zoom, Color(0.0, 0.0, 0.0, 0.24 * left_alpha))
		draw_poly([
			w(Vector3(430.0, 980.0, 0.0), pan, zoom),
			w(Vector3(760.0, 980.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1276.0, 0.0), pan, zoom),
			w(Vector3(430.0, 1276.0, 0.0), pan, zoom)
		], Color(0.34, 0.42, 0.39, left_alpha))
		draw_floor_grid(Vector2(430.0, 980.0), Vector2(330.0, 296.0), pan, zoom, Color(0.72, 0.78, 0.72, 0.060 * left_alpha))
		draw_poly([
			w(Vector3(430.0, 980.0, 0.0), pan, zoom),
			w(Vector3(760.0, 980.0, 0.0), pan, zoom),
			w(Vector3(760.0, 980.0, 92.0), pan, zoom),
			w(Vector3(430.0, 980.0, 92.0), pan, zoom)
		], Color(0.28, 0.37, 0.35, left_wall))
		draw_poly([
			w(Vector3(430.0, 980.0, 0.0), pan, zoom),
			w(Vector3(430.0, 1276.0, 0.0), pan, zoom),
			w(Vector3(430.0, 1276.0, 92.0), pan, zoom),
			w(Vector3(430.0, 980.0, 92.0), pan, zoom)
		], Color(0.16, 0.23, 0.22, left_wall))
		draw_poly([
			w(Vector3(430.0, 1276.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1276.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1276.0, 42.0), pan, zoom),
			w(Vector3(430.0, 1276.0, 42.0), pan, zoom)
		], Color(0.17, 0.24, 0.23, left_wall * 0.82))
		draw_poly([
			w(Vector3(760.0, 980.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1052.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1052.0, 90.0), pan, zoom),
			w(Vector3(760.0, 980.0, 90.0), pan, zoom)
		], Color(0.20, 0.29, 0.28, left_face_wall))
		draw_poly([
			w(Vector3(760.0, 1176.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1276.0, 0.0), pan, zoom),
			w(Vector3(760.0, 1276.0, 90.0), pan, zoom),
			w(Vector3(760.0, 1176.0, 90.0), pan, zoom)
		], Color(0.20, 0.29, 0.28, left_face_wall))
		draw_box(Vector3(512.0, 1034.0, 0.0), Vector2(88.0, 48.0), 66.0, pan, zoom, Color(0.30, 0.38, 0.35, left_alpha), Color(0.15, 0.21, 0.20, left_alpha), Color(0.13, 0.18, 0.18, left_alpha))
		draw_box(Vector3(610.0, 1168.0, 0.0), Vector2(82.0, 28.0), 17.0, pan, zoom, Color(0.44, 0.44, 0.38, left_alpha), Color(0.22, 0.25, 0.23, left_alpha), Color(0.19, 0.22, 0.21, left_alpha))
		draw_wall_light(Vector3(664.0, 980.0, 58.0), pan, zoom, 0.20 * left_alpha)
		draw_line(w(Vector3(760.0, 1052.0, 76.0), pan, zoom), w(Vector3(760.0, 1176.0, 76.0), pan, zoom), Color(0.58, 0.70, 0.62, 0.10 * left_alpha), 2.0 * zoom)

	if right_stage > 0.01:
		var right_alpha := alpha * 0.74 * right_stage
		var right_wall := alpha * 0.66 * right_stage
		var right_face_wall := alpha * lerpf(0.58, 0.14, right_reveal) * right_stage
		draw_flat_ellipse(w(Vector3(2108.0, 1120.0, -18.0), pan, zoom), 310.0 * zoom, 84.0 * zoom, Color(0.0, 0.0, 0.0, 0.24 * right_alpha))
		draw_poly([
			w(Vector3(1880.0, 958.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 958.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 1266.0, 0.0), pan, zoom),
			w(Vector3(1880.0, 1266.0, 0.0), pan, zoom)
		], Color(0.35, 0.43, 0.40, right_alpha))
		draw_floor_grid(Vector2(1880.0, 958.0), Vector2(440.0, 308.0), pan, zoom, Color(0.72, 0.78, 0.72, 0.058 * right_alpha))
		draw_poly([
			w(Vector3(1880.0, 958.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 958.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 958.0, 96.0), pan, zoom),
			w(Vector3(1880.0, 958.0, 96.0), pan, zoom)
		], Color(0.29, 0.38, 0.35, right_wall))
		draw_poly([
			w(Vector3(2320.0, 958.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 1266.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 1266.0, 96.0), pan, zoom),
			w(Vector3(2320.0, 958.0, 96.0), pan, zoom)
		], Color(0.17, 0.24, 0.23, right_wall))
		draw_poly([
			w(Vector3(1880.0, 1266.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 1266.0, 0.0), pan, zoom),
			w(Vector3(2320.0, 1266.0, 42.0), pan, zoom),
			w(Vector3(1880.0, 1266.0, 42.0), pan, zoom)
		], Color(0.18, 0.25, 0.24, right_wall * 0.82))
		draw_poly([
			w(Vector3(1880.0, 958.0, 0.0), pan, zoom),
			w(Vector3(1880.0, 1006.0, 0.0), pan, zoom),
			w(Vector3(1880.0, 1006.0, 94.0), pan, zoom),
			w(Vector3(1880.0, 958.0, 94.0), pan, zoom)
		], Color(0.20, 0.29, 0.28, right_face_wall))
		draw_poly([
			w(Vector3(1880.0, 1152.0, 0.0), pan, zoom),
			w(Vector3(1880.0, 1266.0, 0.0), pan, zoom),
			w(Vector3(1880.0, 1266.0, 94.0), pan, zoom),
			w(Vector3(1880.0, 1152.0, 94.0), pan, zoom)
		], Color(0.20, 0.29, 0.28, right_face_wall))
		draw_box(Vector3(2012.0, 1034.0, 0.0), Vector2(132.0, 58.0), 20.0, pan, zoom, Color(0.42, 0.42, 0.36, right_alpha), Color(0.21, 0.24, 0.22, right_alpha), Color(0.18, 0.21, 0.20, right_alpha))
		draw_box(Vector3(2170.0, 1128.0, 0.0), Vector2(58.0, 48.0), 42.0, pan, zoom, Color(0.28, 0.36, 0.34, right_alpha), Color(0.14, 0.20, 0.19, right_alpha), Color(0.12, 0.17, 0.16, right_alpha))
		draw_box(Vector3(1940.0, 1176.0, 0.0), Vector2(82.0, 26.0), 17.0, pan, zoom, Color(0.45, 0.45, 0.39, right_alpha), Color(0.22, 0.25, 0.23, right_alpha), Color(0.19, 0.22, 0.21, right_alpha))
		draw_wall_light(Vector3(2108.0, 958.0, 60.0), pan, zoom, 0.20 * right_alpha)
		draw_line(w(Vector3(1880.0, 1006.0, 78.0), pan, zoom), w(Vector3(1880.0, 1152.0, 78.0), pan, zoom), Color(0.58, 0.70, 0.62, 0.10 * right_alpha), 2.0 * zoom)


func draw_tree(pos: Vector3, pan: Vector2, zoom: float, alpha: float) -> void:
	draw_box(pos + Vector3(-8.0, -8.0, 0.0), Vector2(16.0, 16.0), 64.0, pan, zoom, Color(0.28, 0.18, 0.12, alpha), Color(0.16, 0.10, 0.08, alpha), Color(0.12, 0.08, 0.07, alpha))
	var crown := w(pos + Vector3(0.0, 0.0, 92.0), pan, zoom)
	draw_flat_ellipse(crown + Vector2(-18.0, 2.0) * zoom, 58.0 * zoom, 32.0 * zoom, Color(0.22, 0.36, 0.30, 0.88 * alpha))
	draw_flat_ellipse(crown + Vector2(20.0, -7.0) * zoom, 55.0 * zoom, 30.0 * zoom, Color(0.25, 0.42, 0.34, 0.84 * alpha))
	draw_flat_ellipse(crown + Vector2(2.0, -26.0) * zoom, 50.0 * zoom, 28.0 * zoom, Color(0.29, 0.45, 0.36, 0.78 * alpha))


func draw_door_foreground(pan: Vector2, zoom: float) -> void:
	if time > 8.25:
		return
	var door_open := ease_range(3.75, 4.45)
	if door_open <= 0.01:
		return

	var mouth_alpha := minf(1.0, door_open + ease_range(5.1, 5.5) * 0.35)
	var frame_dark := Color(0.018, 0.022, 0.023, 0.92 * mouth_alpha)
	var frame_edge := Color(0.60, 0.70, 0.67, 0.16 * mouth_alpha)
	var wood_shadow := Color(0.10, 0.15, 0.15, 0.72 * mouth_alpha)

	draw_poly([
		w(Vector3(518.0, 112.0, 0.0), pan, zoom),
		w(Vector3(518.0, 232.0, 0.0), pan, zoom),
		w(Vector3(518.0, 232.0, 150.0), pan, zoom),
		w(Vector3(518.0, 112.0, 150.0), pan, zoom)
	], frame_dark)
	draw_line(w(Vector3(518.0, 112.0, 0.0), pan, zoom), w(Vector3(518.0, 112.0, 150.0), pan, zoom), frame_edge, 3.0 * zoom)
	draw_line(w(Vector3(518.0, 232.0, 0.0), pan, zoom), w(Vector3(518.0, 232.0, 150.0), pan, zoom), Color(0.0, 0.0, 0.0, 0.28 * mouth_alpha), 4.0 * zoom)
	draw_line(w(Vector3(518.0, 112.0, 150.0), pan, zoom), w(Vector3(518.0, 232.0, 150.0), pan, zoom), Color(0.0, 0.0, 0.0, 0.30 * mouth_alpha), 3.0 * zoom)

	var leaf := 22.0 * door_open
	draw_poly([
		w(Vector3(520.0, 116.0, 0.0), pan, zoom),
		w(Vector3(520.0 - leaf, 126.0, 0.0), pan, zoom),
		w(Vector3(520.0 - leaf, 126.0, 142.0), pan, zoom),
		w(Vector3(520.0, 116.0, 150.0), pan, zoom)
	], wood_shadow)

	var threshold_alpha := clampf((time - 4.1) / 1.4, 0.0, 1.0)
	if threshold_alpha > 0.0:
		draw_poly([
			w(Vector3(480.0, 130.0, 1.2), pan, zoom),
			w(Vector3(544.0, 130.0, 1.2), pan, zoom),
			w(Vector3(544.0, 226.0, 1.2), pan, zoom),
			w(Vector3(480.0, 226.0, 1.2), pan, zoom)
		], Color(0.0, 0.0, 0.0, 0.20 * threshold_alpha))


func character_position() -> Vector2:
	if time < 1.1:
		return Vector2(260.0, 256.0)
	if time < 4.25:
		return Vector2(260.0, 256.0).lerp(Vector2(472.0, 176.0), ease_range(1.1, 4.25))
	if time < 5.25:
		return Vector2(472.0, 176.0)
	if time < 5.75:
		return Vector2(472.0, 176.0).lerp(Vector2(522.0, 176.0), ease_range(5.25, 5.75))
	if time < 6.05:
		return Vector2(594.0, 176.0)
	if time < 8.75:
		return Vector2(594.0, 176.0).lerp(Vector2(858.0, 178.0), ease_range(6.05, 8.75))
	if time < 9.15:
		return Vector2(858.0, 178.0)
	if time < 10.05:
		return Vector2(858.0, 178.0).lerp(Vector2(926.0, 252.0), ease_range(9.15, 10.05))
	if time < 11.75:
		return Vector2(966.0, 356.0).lerp(Vector2(1006.0, 562.0), ease_range(10.05, 11.75))
	if time < 12.65:
		return Vector2(1006.0, 562.0).lerp(Vector2(1114.0, 758.0), ease_range(11.75, 12.65))
	if time < 14.85:
		return Vector2(1114.0, 758.0).lerp(Vector2(1260.0, 930.0), ease_range(12.65, 14.85))
	return Vector2(1260.0, 930.0)


func character_walk_phase() -> float:
	if (time >= 1.1 and time < 4.25) or (time >= 5.25 and time < 5.75) or (time >= 6.05 and time < 8.75) or (time >= 9.15 and time < 14.85):
		return sin(time * 11.0)
	return 0.0


func character_alpha() -> float:
	if time < 5.25:
		return 1.0
	if time < 5.75:
		return lerpf(1.0, 0.0, ease_range(5.25, 5.75))
	if time < 6.05:
		return 0.0
	if time < 6.35:
		return lerpf(0.0, 1.0, ease_range(6.05, 6.35))
	return 1.0


func draw_character(pos: Vector2, walk: float, pan: Vector2, zoom: float, alpha: float) -> void:
	var foot := w(Vector3(pos.x, pos.y, 0.0), pan, zoom)
	draw_flat_ellipse(foot + Vector2(0.0, 3.0 * zoom), 22.0 * zoom, 8.0 * zoom, Color(0.0, 0.0, 0.0, 0.28 * alpha))

	var bob := absf(walk) * 2.0 * zoom
	var hip := foot + Vector2(0.0, -25.0 * zoom - bob)
	var head := foot + Vector2(0.0, -56.0 * zoom - bob)
	var leg_a := foot + Vector2((-6.0 - walk * 2.4) * zoom, -6.0 * zoom)
	var leg_b := foot + Vector2((7.0 + walk * 2.2) * zoom, -5.0 * zoom)
	draw_line(hip + Vector2(-4.0 * zoom, 4.0 * zoom), leg_a, Color(0.10, 0.12, 0.15, alpha), 4.0 * zoom)
	draw_line(hip + Vector2(5.0 * zoom, 4.0 * zoom), leg_b, Color(0.10, 0.12, 0.15, alpha), 4.0 * zoom)
	draw_poly([
		hip + Vector2(-13.0, -17.0) * zoom,
		hip + Vector2(10.0, -19.0) * zoom,
		hip + Vector2(14.0, 9.0) * zoom,
		hip + Vector2(-11.0, 11.0) * zoom
	], Color(0.74, 0.72, 0.66, alpha))
	draw_line(hip + Vector2(-12.0, -10.0) * zoom, hip + Vector2(-22.0, 4.0 + walk * 2.0) * zoom, Color(0.63, 0.61, 0.56, alpha), 3.0 * zoom)
	draw_line(hip + Vector2(11.0, -10.0) * zoom, hip + Vector2(21.0, 2.0 - walk * 2.0) * zoom, Color(0.63, 0.61, 0.56, alpha), 3.0 * zoom)
	draw_circle(head, 10.0 * zoom, Color(0.76, 0.62, 0.52, alpha))
	draw_circle(head + Vector2(-2.0, -6.0) * zoom, 10.0 * zoom, Color(0.12, 0.10, 0.09, alpha))
	draw_circle(head + Vector2(4.0, -1.0) * zoom, 5.0 * zoom, Color(0.76, 0.62, 0.52, alpha))


func draw_floor_grid(origin: Vector2, size: Vector2, pan: Vector2, zoom: float, color: Color) -> void:
	var step := 52.0
	var x := origin.x
	while x <= origin.x + size.x:
		draw_line(w(Vector3(x, origin.y, 0.6), pan, zoom), w(Vector3(x, origin.y + size.y, 0.6), pan, zoom), color, 1.0)
		x += step
	var y := origin.y
	while y <= origin.y + size.y:
		draw_line(w(Vector3(origin.x, y, 0.6), pan, zoom), w(Vector3(origin.x + size.x, y, 0.6), pan, zoom), color, 1.0)
		y += step


func draw_box(pos: Vector3, size: Vector2, height: float, pan: Vector2, zoom: float, top: Color, side_a: Color, side_b: Color) -> void:
	var x := pos.x
	var y := pos.y
	var z := pos.z
	var wdt := size.x
	var dep := size.y
	draw_poly([
		w(Vector3(x, y + dep, z), pan, zoom),
		w(Vector3(x + wdt, y + dep, z), pan, zoom),
		w(Vector3(x + wdt, y + dep, z + height), pan, zoom),
		w(Vector3(x, y + dep, z + height), pan, zoom)
	], side_a)
	draw_poly([
		w(Vector3(x + wdt, y, z), pan, zoom),
		w(Vector3(x + wdt, y + dep, z), pan, zoom),
		w(Vector3(x + wdt, y + dep, z + height), pan, zoom),
		w(Vector3(x + wdt, y, z + height), pan, zoom)
	], side_b)
	draw_poly([
		w(Vector3(x, y, z + height), pan, zoom),
		w(Vector3(x + wdt, y, z + height), pan, zoom),
		w(Vector3(x + wdt, y + dep, z + height), pan, zoom),
		w(Vector3(x, y + dep, z + height), pan, zoom)
	], top)


func draw_wall_light(pos: Vector3, pan: Vector2, zoom: float, alpha: float) -> void:
	var center := w(pos, pan, zoom)
	draw_flat_ellipse(center + Vector2(0.0, 26.0 * zoom), 50.0 * zoom, 25.0 * zoom, Color(0.82, 0.84, 0.70, 0.13 * alpha))
	draw_rect(Rect2(center - Vector2(7.0, 15.0) * zoom, Vector2(14.0, 30.0) * zoom), Color(0.84, 0.88, 0.77, 0.74 * alpha))
	draw_rect(Rect2(center - Vector2(9.0, 17.0) * zoom, Vector2(18.0, 34.0) * zoom), Color(0.05, 0.06, 0.06, 0.18 * alpha), false, 2.0 * zoom)


func draw_wall_picture(pos: Vector3, pan: Vector2, zoom: float) -> void:
	var a := w(pos, pan, zoom)
	var b := w(pos + Vector3(110.0, 0.0, 0.0), pan, zoom)
	var c := w(pos + Vector3(110.0, 0.0, 46.0), pan, zoom)
	var d := w(pos + Vector3(0.0, 0.0, 46.0), pan, zoom)
	draw_poly([a, b, c, d], Color(0.15, 0.19, 0.20))
	draw_poly([
		a.lerp(c, 0.18),
		b.lerp(d, 0.18),
		c.lerp(a, 0.18),
		d.lerp(b, 0.18)
	], Color(0.38, 0.46, 0.45))


func draw_window(pos: Vector3, pan: Vector2, zoom: float, alpha: float) -> void:
	var a := w(pos, pan, zoom)
	var b := w(pos + Vector3(82.0, 0.0, 0.0), pan, zoom)
	var c := w(pos + Vector3(82.0, 0.0, 44.0), pan, zoom)
	var d := w(pos + Vector3(0.0, 0.0, 44.0), pan, zoom)
	draw_poly([a, b, c, d], Color(0.11, 0.18, 0.20, 0.70 * alpha))
	draw_poly([
		a.lerp(c, 0.16),
		b.lerp(d, 0.16),
		c.lerp(a, 0.16),
		d.lerp(b, 0.16)
	], Color(0.49, 0.63, 0.65, 0.18 * alpha))


func draw_light_patch(pos: Vector3, rx: float, ry: float, pan: Vector2, zoom: float, color: Color) -> void:
	var center := w(pos, pan, zoom)
	draw_flat_ellipse(center, rx * zoom, ry * zoom, color)


func draw_soft_dark_corner(pos: Vector3, pan: Vector2, zoom: float, radius: float, alpha: float) -> void:
	var center := w(pos, pan, zoom)
	draw_flat_ellipse(center, radius * zoom, radius * 0.46 * zoom, Color(0.0, 0.0, 0.0, alpha))


func draw_stage_shadow(center_world: Vector2, size: Vector2, color: Color, pan: Vector2, zoom: float) -> void:
	var center := w(Vector3(center_world.x, center_world.y, -20.0), pan, zoom)
	draw_flat_ellipse(center + Vector2(0.0, 44.0 * zoom), size.x * 0.50 * zoom, size.y * 0.22 * zoom, color)


func draw_air_and_vignette(camera_shift: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.0, 0.0, 0.0, 0.07))
	draw_flat_ellipse(Vector2(640.0, 392.0).lerp(Vector2(712.0, 356.0), camera_shift), 620.0, 255.0, Color(0.38, 0.48, 0.47, 0.045))
	draw_rect(Rect2(0.0, 0.0, 150.0, VIEW_SIZE.y), Color(0.0, 0.0, 0.0, 0.18))
	draw_rect(Rect2(VIEW_SIZE.x - 150.0, 0.0, 150.0, VIEW_SIZE.y), Color(0.0, 0.0, 0.0, 0.20))
	draw_rect(Rect2(0.0, 0.0, VIEW_SIZE.x, 94.0), Color(0.0, 0.0, 0.0, 0.12))
	draw_rect(Rect2(0.0, VIEW_SIZE.y - 112.0, VIEW_SIZE.x, 112.0), Color(0.0, 0.0, 0.0, 0.16))


func draw_letterbox() -> void:
	draw_rect(Rect2(0.0, 0.0, VIEW_SIZE.x, 42.0), Color(0.0, 0.0, 0.0, 0.54))
	draw_rect(Rect2(0.0, VIEW_SIZE.y - 42.0, VIEW_SIZE.x, 42.0), Color(0.0, 0.0, 0.0, 0.54))


func draw_replay_hint() -> void:
	if replay_hint_alpha <= 0.01:
		return
	var font := ThemeDB.fallback_font
	var text := "SPACE / 点击：重看这一段"
	var color := Color(0.78, 0.82, 0.78, 0.56 * replay_hint_alpha)
	draw_string(font, Vector2(50.0, 662.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18.0, color)


func draw_poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func draw_flat_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, color)


func w(point: Vector3, pan: Vector2, zoom: float) -> Vector2:
	return (iso(point) + pan) * zoom + VIEW_SIZE * 0.5


func iso(point: Vector3) -> Vector2:
	return Vector2((point.x - point.y) * ISO_X, (point.x + point.y) * ISO_Y - point.z)


func ease_range(start: float, finish: float) -> float:
	if finish <= start:
		return 1.0
	var x := clampf((time - start) / (finish - start), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
