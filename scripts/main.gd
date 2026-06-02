extends Node2D

const CONFIG_PATH := "res://data/demo_events.json"
const PLAYER_SPEED := 230.0
const INTERACT_DISTANCE := 92.0
const PLAYER_RADIUS := 18.0
const AUTO_TRANSITION_DISTANCE := 44.0
const WORLD_WIDTH := 1040.0
const WORLD_VIEW_WIDTH := 1280.0
const WORLD_SCALE := WORLD_VIEW_WIDTH / WORLD_WIDTH
const WORLD_VIEW_OFFSET := Vector2(0.0, -68.0 * WORLD_SCALE)
const HIGH_ANGLE_FRAME := Rect2(0.0, 68.0, 1040.0, 585.0)
const STORY_PANEL_RECT := Rect2(936.0, 66.0, 318.0, 618.0)
const STAGE_STORY_PANEL_RECT := Rect2(936.0, 66.0, 318.0, 584.0)

var config: Dictionary = {}
var stats: Dictionary = {}
var flags: Dictionary = {}
var inventory: Array[String] = []
var mode := "cinematic"
var scene_id := ""
var current_map := "room"
var player_pos := Vector2(520, 455)
var target_pos := player_pos
var nearby_item: Dictionary = {}
var hint_text := ""
var bubble_text := ""
var bubble_timer := 0.0
var black_timer := 0.0
var black_next := ""
var black_auto_advance := false
var transition_cooldown := 0.0
var portals_armed := true
var choice_buttons: Array[Button] = []
var pending_overlay_feedback := ""
var active_interaction := "none"
var active_exit_flags: Dictionary = {}
var active_stage := ""
var sequence_page_index := 0
var scene_clock := 0.0
var player_facing := Vector2(0.0, 1.0)
var player_walk_phase := 0.0

var story_panel: Panel
var story_content: MarginContainer
var story_scroll: ScrollContainer
var history_box: VBoxContainer
var story_close_button: Button
var action_prompt_label: Label
var title_label: Label
var body_label: RichTextLabel
var effects_label: Label
var choices_box: VBoxContainer
var stats_box: HBoxContainer
var inventory_label: Label
var diary_button: Button
var backpack_panel: Panel
var backpack_box: HBoxContainer
var menu_panel: Control
var menu_title: Label
var menu_subtitle: Label
var menu_buttons: Array[Button] = []
var skip_button: Button
var prompt_label: Label
var map_title_label: Label
var bubble_label: Label
var map_backgrounds: Dictionary = {}
var menu_background: Texture2D
var texture_cache: Dictionary = {}


func _ready() -> void:
	randomize()
	load_config()
	load_assets()
	build_ui()
	reset_game()
	queue_redraw()


func _process(delta: float) -> void:
	scene_clock += delta
	if mode == "black":
		if black_auto_advance:
			black_timer -= delta
		if black_auto_advance and black_timer <= 0.0 and black_next != "":
			render_scene(black_next)
		queue_redraw()
		return

	if mode == "explore":
		transition_cooldown = maxf(0.0, transition_cooldown - delta)
		handle_keyboard(delta)
		if player_pos.distance_to(target_pos) > 2.0:
			move_player_to(player_pos.move_toward(target_pos, PLAYER_SPEED * delta))
			update_nearby()
		queue_redraw()
	elif active_stage != "":
		queue_redraw()

	if bubble_timer > 0.0:
		bubble_timer -= delta
		if bubble_timer <= 0.0:
			bubble_text = ""
			bubble_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if mode == "black" and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_SPACE):
			advance_black_scene()
			return
		if (mode == "event" or mode == "cinematic") and scene_has_hidden_page_advance() and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_SPACE):
			advance_sequence_page()
			return
		if key_event.keycode == KEY_ESCAPE and mode == "event" and interaction_can_close():
			close_current_interaction()
			return
		if mode == "event" and interaction_can_close() and is_movement_key(key_event.keycode):
			close_current_interaction()
			return
		if key_event.keycode == KEY_E and mode == "explore" and not nearby_item.is_empty():
			open_interaction(nearby_item)
			return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == "black":
			advance_black_scene()
			return
		if (mode == "event" or mode == "cinematic") and scene_has_hidden_page_advance():
			advance_sequence_page()
			return
		var mouse_event := event as InputEventMouseButton
		var click: Vector2 = (mouse_event.position - WORLD_VIEW_OFFSET) / WORLD_SCALE
		if mode == "event" and interaction_can_close() and Rect2(Vector2.ZERO, Vector2(WORLD_WIDTH, 720.0)).has_point(click):
			close_current_interaction()
			target_pos = closest_walkable_point(click)
			return
		if not Rect2(Vector2.ZERO, Vector2(WORLD_WIDTH, 720.0)).has_point(click):
			return
		if mode != "explore":
			return

		var item: Dictionary = item_at(click)
		if not item.is_empty():
			if item.has("auto_to"):
				target_pos = closest_walkable_point(item_approach_position(item))
				if portals_armed and distance_to_item(item) <= auto_transition_distance(item) and transition_cooldown <= 0.0:
					trigger_auto_transition(item)
				return
			if distance_to_item(item) > INTERACT_DISTANCE:
				target_pos = closest_walkable_point(item_approach_position(item))
				show_bubble("过去看看。", 1.2)
			else:
				open_interaction(item)
			return

		target_pos = closest_walkable_point(click)
		update_nearby()


func is_movement_key(keycode: Key) -> bool:
	return keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]


func _draw() -> void:
	var draw_world := mode != "menu" and mode != "black" and active_stage == ""
	if draw_world:
		draw_set_transform(WORLD_VIEW_OFFSET, 0.0, Vector2(WORLD_SCALE, WORLD_SCALE))
	draw_compound()
	if draw_world:
		draw_scene_motion_layers(false)
		draw_items()
		draw_player()
		draw_foreground()
		draw_scene_motion_layers(true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func load_config() -> void:
	var text := FileAccess.get_file_as_string(CONFIG_PATH)
	config = JSON.parse_string(text)
	if config == null:
		push_error("Cannot read demo config.")
		config = {}


func load_assets() -> void:
	menu_background = load_image_texture("res://assets/backgrounds/main_menu_title_screen_v2.png")
	map_backgrounds = {
		"room": load_image_texture("res://assets/stylized_maps/map_ear_room_v3_stylized.png"),
		"corridor": load_image_texture("res://assets/stylized_maps/map_rear_corridor_v5_closed_door.png"),
		"garden": load_image_texture("res://assets/stylized_maps/map_central_garden_v4_woodblock_stage.png"),
		"junction": load_image_texture("res://assets/stylized_maps/map_fork_path_v3_stylized.png"),
		"junction_footprints": load_image_texture("res://assets/stylized_maps/map_fork_path_v3_stylized.png"),
		"office1": load_image_texture("res://assets/stylized_maps/map_office_first_floor_v4_woodblock_stage.png"),
		"common_office": load_image_texture("res://assets/stylized_maps/map_office_first_floor_v4_woodblock_stage.png"),
		"office2": load_image_texture("res://assets/stylized_maps/map_office_second_floor_v3_stylized.png"),
		"furnace": load_image_texture("res://assets/stylized_maps/map_cremation_hall_before_accident_v4_woodblock_stage.png"),
		"furnace_uncovered": load_image_texture("res://assets/stylized_maps/map_cremation_hall_before_accident_v4_woodblock_stage.png"),
		"furnace_accident": load_image_texture("res://assets/painted_scenes/scene_cremation_hall_after_accident_v2_painted.png")
	}


func load_image_texture(path: String) -> Texture2D:
	if texture_cache.has(path):
		return texture_cache[path]

	var image := Image.new()
	var error := image.load(ProjectSettings.globalize_path(path))
	if error == OK:
		var texture := ImageTexture.create_from_image(image)
		texture_cache[path] = texture
		return texture

	if ResourceLoader.exists(path):
		var imported_texture: Texture2D = load(path) as Texture2D
		if imported_texture != null:
			texture_cache[path] = imported_texture
			return imported_texture

	push_warning("Cannot load image: %s" % path)
	return null


func reset_game() -> void:
	init_run_state()
	mode = "cinematic"
	scene_id = config.get("start", "main_menu")
	render_scene(scene_id)
	show_bubble("", 0.0)
	queue_redraw()


func init_run_state() -> void:
	stats.clear()
	for key in config.get("stats", {}).keys():
		stats[key] = config["stats"][key]["value"]

	flags.clear()
	inventory.clear()
	current_map = "room"
	player_pos = Vector2(520, 455)
	target_pos = player_pos
	nearby_item = {}
	hint_text = ""
	black_timer = 0.0
	black_next = ""
	transition_cooldown = 0.0
	portals_armed = true
	pending_overlay_feedback = ""
	active_interaction = "none"
	active_exit_flags.clear()
	clear_story_history()


func start_new_game(skip_opening: bool = false) -> void:
	init_run_state()
	if skip_opening:
		render_scene("explore_room")
	else:
		render_scene("opening")


func build_ui() -> void:
	menu_panel = Control.new()
	menu_panel.position = Vector2.ZERO
	menu_panel.size = Vector2(1280, 720)
	add_child(menu_panel)

	var menu_margin := MarginContainer.new()
	menu_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_margin.add_theme_constant_override("margin_left", 92)
	menu_margin.add_theme_constant_override("margin_top", 92)
	menu_margin.add_theme_constant_override("margin_right", 92)
	menu_margin.add_theme_constant_override("margin_bottom", 68)
	menu_panel.add_child(menu_margin)
	menu_margin.visible = false

	var menu_root := VBoxContainer.new()
	menu_root.add_theme_constant_override("separation", 16)
	menu_margin.add_child(menu_root)

	menu_title = Label.new()
	menu_title.text = "镜中情人"
	menu_title.add_theme_font_size_override("font_size", 64)
	menu_title.add_theme_color_override("font_color", Color(0.88, 0.90, 0.86))
	menu_root.add_child(menu_title)

	menu_subtitle = Label.new()
	menu_subtitle.text = "试玩版 / 雨还在"
	menu_subtitle.add_theme_font_size_override("font_size", 20)
	menu_subtitle.add_theme_color_override("font_color", Color(0.40, 0.88, 0.80))
	menu_root.add_child(menu_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 240)
	menu_root.add_child(spacer)

	var start_button := make_menu_button("开始游戏")
	start_button.pressed.connect(func() -> void: start_new_game(false))
	menu_root.add_child(start_button)

	var settings_button := make_menu_button("设置")
	settings_button.disabled = true
	menu_root.add_child(settings_button)

	build_main_menu_layout()

	story_panel = Panel.new()
	var story_rect := STAGE_STORY_PANEL_RECT if active_stage != "" else STORY_PANEL_RECT
	story_panel.position = story_rect.position
	story_panel.size = story_rect.size
	var story_style := StyleBoxFlat.new()
	story_style.bg_color = Color(0.028, 0.029, 0.033, 0.94)
	story_style.border_color = Color(0.26, 0.34, 0.35, 0.84)
	story_style.border_width_left = 1
	story_panel.add_theme_stylebox_override("panel", story_style)
	add_child(story_panel)

	story_content = MarginContainer.new()
	story_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	story_content.add_theme_constant_override("margin_left", 22)
	story_content.add_theme_constant_override("margin_top", 25)
	story_content.add_theme_constant_override("margin_right", 20)
	story_content.add_theme_constant_override("margin_bottom", 22)
	story_panel.add_child(story_content)

	var story_layout := VBoxContainer.new()
	story_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_layout.add_theme_constant_override("separation", 16)
	story_content.add_child(story_layout)

	story_scroll = ScrollContainer.new()
	story_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	story_layout.add_child(story_scroll)

	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(266, 0)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	story_scroll.add_child(root)

	history_box = VBoxContainer.new()
	history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_box.add_theme_constant_override("separation", 16)
	root.add_child(history_box)

	title_label = Label.new()
	title_label.visible = false
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.79))
	root.add_child(title_label)

	stats_box = HBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 8)
	stats_box.visible = false
	root.add_child(stats_box)

	inventory_label = Label.new()
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_label.add_theme_font_size_override("font_size", 13)
	inventory_label.add_theme_color_override("font_color", Color(0.78, 0.72, 0.62))
	root.add_child(inventory_label)

	diary_button = Button.new()
	diary_button.text = "打开日记"
	diary_button.visible = false
	diary_button.pressed.connect(func() -> void: render_scene("pocket_diary", true))
	root.add_child(diary_button)

	body_label = RichTextLabel.new()
	body_label.visible = false
	body_label.fit_content = true
	body_label.scroll_active = false
	body_label.bbcode_enabled = false
	body_label.custom_minimum_size = Vector2(0, 0)
	body_label.add_theme_font_size_override("normal_font_size", 16)
	body_label.add_theme_color_override("default_color", Color(0.87, 0.86, 0.81))
	root.add_child(body_label)

	effects_label = Label.new()
	effects_label.visible = false
	effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effects_label.add_theme_color_override("font_color", Color(0.78, 0.61, 0.34))
	root.add_child(effects_label)

	action_prompt_label = Label.new()
	action_prompt_label.visible = false
	action_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_prompt_label.add_theme_font_size_override("font_size", 15)
	action_prompt_label.add_theme_color_override("font_color", Color(0.70, 0.78, 0.75))
	root.add_child(action_prompt_label)

	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 8)
	root.add_child(choices_box)

	story_close_button = Button.new()
	story_close_button.text = "返回现场"
	story_close_button.visible = false
	story_close_button.custom_minimum_size = Vector2(0, 44)
	story_close_button.add_theme_font_size_override("font_size", 16)
	story_close_button.pressed.connect(func() -> void: close_current_interaction())
	story_layout.add_child(story_close_button)

	backpack_panel = Panel.new()
	backpack_panel.position = Vector2(18, 18)
	backpack_panel.size = Vector2(560, 50)
	add_child(backpack_panel)

	var backpack_margin := MarginContainer.new()
	backpack_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	backpack_margin.add_theme_constant_override("margin_left", 10)
	backpack_margin.add_theme_constant_override("margin_top", 7)
	backpack_margin.add_theme_constant_override("margin_right", 10)
	backpack_margin.add_theme_constant_override("margin_bottom", 7)
	backpack_panel.add_child(backpack_margin)

	var backpack_root := HBoxContainer.new()
	backpack_root.add_theme_constant_override("separation", 8)
	backpack_margin.add_child(backpack_root)

	var backpack_title := Label.new()
	backpack_title.text = "背包"
	backpack_title.add_theme_font_size_override("font_size", 15)
	backpack_title.add_theme_color_override("font_color", Color(0.92, 0.86, 0.76))
	backpack_root.add_child(backpack_title)

	backpack_box = HBoxContainer.new()
	backpack_box.add_theme_constant_override("separation", 6)
	backpack_root.add_child(backpack_box)

	skip_button = Button.new()
	skip_button.text = "跳过"
	skip_button.position = Vector2(1166, 646)
	skip_button.size = Vector2(82, 36)
	skip_button.visible = false
	skip_button.pressed.connect(func() -> void: skip_current_scene())
	add_child(skip_button)

	prompt_label = Label.new()
	prompt_label.position = Vector2(24, 672)
	prompt_label.size = Vector2(WORLD_VIEW_WIDTH - 48.0, 34)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 17)
	prompt_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.76))
	prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.94))
	prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(prompt_label)

	map_title_label = Label.new()
	map_title_label.position = Vector2(1000, 18)
	map_title_label.size = Vector2(250, 36)
	map_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	map_title_label.add_theme_font_size_override("font_size", 22)
	map_title_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.76))
	add_child(map_title_label)

	bubble_label = Label.new()
	bubble_label.visible = false
	bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_label.add_theme_font_size_override("font_size", 16)
	bubble_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.80))
	add_child(bubble_label)


func make_menu_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(250, 54)
	button.add_theme_font_size_override("font_size", 24)
	menu_buttons.append(button)
	return button


func build_main_menu_layout() -> void:
	menu_title = Label.new()
	menu_title.text = "镜中情人"
	menu_title.position = Vector2(535, 92)
	menu_title.size = Vector2(220, 48)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 32)
	menu_title.add_theme_color_override("font_color", Color(0.88, 0.90, 0.86))
	menu_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	menu_title.add_theme_constant_override("shadow_offset_x", 2)
	menu_title.add_theme_constant_override("shadow_offset_y", 2)
	menu_panel.add_child(menu_title)

	menu_subtitle = Label.new()
	menu_subtitle.text = "雨还在 / 浮城开场版"
	menu_subtitle.position = Vector2(520, 142)
	menu_subtitle.size = Vector2(250, 28)
	menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_subtitle.add_theme_font_size_override("font_size", 18)
	menu_subtitle.add_theme_color_override("font_color", Color(0.40, 0.88, 0.80))
	menu_subtitle.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	menu_subtitle.add_theme_constant_override("shadow_offset_x", 2)
	menu_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	menu_panel.add_child(menu_subtitle)

	var start_button := make_vertical_menu_button("开\n始\n游\n戏", Vector2(255, 250))
	start_button.pressed.connect(func() -> void: start_new_game(false))

	var load_button := make_vertical_menu_button("读\n取\n存\n档", Vector2(210, 250))
	load_button.pressed.connect(func() -> void: start_new_game(false))

	var settings_button := make_vertical_menu_button("系\n统\n设\n置", Vector2(90, 250))
	settings_button.disabled = true

	var continue_button := make_vertical_menu_button("继\n续\n游\n戏", Vector2(865, 250))
	continue_button.pressed.connect(func() -> void: start_new_game(false))

	var story_button := make_vertical_menu_button("剧\n情\n模\n式", Vector2(985, 250))
	story_button.pressed.connect(func() -> void: start_new_game(false))

	var quit_button := make_vertical_menu_button("退\n出\n游\n戏", Vector2(1105, 250))
	quit_button.pressed.connect(func() -> void: get_tree().quit())


func make_vertical_menu_button(text: String, position: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = Vector2(82, 230)
	button.flat = true
	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_color_override("font_color", Color(0.78, 0.83, 0.74))
	button.add_theme_color_override("font_hover_color", Color(0.94, 0.92, 0.80))
	button.add_theme_color_override("font_pressed_color", Color(0.45, 0.88, 0.80))
	button.add_theme_color_override("font_disabled_color", Color(0.42, 0.48, 0.44, 0.70))
	button.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.96))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)
	menu_buttons.append(button)
	menu_panel.add_child(button)
	return button


func scene_for_current_page(scene: Dictionary) -> Dictionary:
	if not scene.has("pages"):
		return scene

	var pages: Array = scene.get("pages", [])
	if pages.is_empty():
		return scene

	sequence_page_index = clampi(sequence_page_index, 0, pages.size() - 1)
	var page: Dictionary = pages[sequence_page_index]
	var display_scene := scene.duplicate(true)

	for key in page.keys():
		display_scene[key] = page[key]

	if not page.has("choices"):
		if sequence_page_index < pages.size() - 1:
			if bool(scene.get("advance_without_choices", false)):
				display_scene["choices"] = []
			else:
				display_scene["choices"] = [
					{
						"text": String(page.get("continue_text", "继续")),
						"advance_page": true,
						"silent": true
					}
				]
		else:
			display_scene["choices"] = scene.get("choices", [])

	return display_scene


func scene_has_hidden_page_advance() -> bool:
	if not config.get("scenes", {}).has(scene_id):
		return false
	var scene: Dictionary = config["scenes"][scene_id]
	if not bool(scene.get("advance_without_choices", false)):
		return false
	var pages: Array = scene.get("pages", [])
	return sequence_page_index < pages.size() - 1


func advance_sequence_page() -> void:
	sequence_page_index += 1
	render_scene(scene_id, true, true)


func render_scene(id: String, keep_position: bool = false, keep_sequence_page: bool = false) -> void:
	scene_id = id
	var scene: Dictionary = config["scenes"][scene_id]
	mode = scene.get("mode", "event")
	apply_flags(scene.get("flags", {}))
	if not keep_sequence_page:
		sequence_page_index = 0
	var display_scene := scene_for_current_page(scene)
	active_stage = String(display_scene.get("stage", ""))
	if mode == "menu":
		active_stage = ""
		menu_panel.visible = true
		story_panel.visible = false
		backpack_panel.visible = false
		prompt_label.visible = false
		map_title_label.visible = false
		skip_button.visible = false
		if diary_button != null:
			diary_button.visible = false
		queue_redraw()
		return

	menu_panel.visible = false
	if mode == "black":
		active_stage = ""
		story_panel.visible = false
		backpack_panel.visible = false
		prompt_label.visible = false
		map_title_label.visible = false
		if diary_button != null:
			diary_button.visible = false
		black_timer = float(scene.get("duration", 5.0))
		black_next = String(scene.get("next", ""))
		black_auto_advance = bool(scene.get("auto_advance", false))
		skip_button.visible = bool(scene.get("show_skip", false)) and (black_next != "" or String(scene.get("skip_to", "")) != "")
		queue_redraw()
		return

	skip_button.visible = false
	backpack_panel.visible = active_stage == ""
	if scene.has("map"):
		current_map = String(scene["map"])
	if scene.has("spawn") and not keep_position:
		var spawn: Array = scene["spawn"]
		player_pos = Vector2(float(spawn[0]), float(spawn[1]))
		player_pos = closest_walkable_point(player_pos)
		target_pos = player_pos
		transition_cooldown = 0.35
	story_panel.position = STORY_PANEL_RECT.position
	story_panel.size = STORY_PANEL_RECT.size
	story_panel.visible = mode != "explore"
	story_content.visible = mode != "explore"
	prompt_label.visible = false
	map_title_label.visible = active_stage == ""
	map_title_label.text = map_display_name()

	var feedback := pending_overlay_feedback
	pending_overlay_feedback = ""
	if mode != "explore":
		prepare_story_panel()
		if scene.has("pages") and bool(scene.get("replace_history", true)) and not keep_sequence_page:
			clear_story_history()
		append_story_entry(display_scene, feedback)
		configure_interaction(display_scene)
	else:
		active_interaction = "none"
		active_exit_flags.clear()
		action_prompt_label.visible = false
		story_close_button.visible = false
	title_label.text = display_scene.get("title", "")
	body_label.text = "\n\n".join(display_scene.get("body", []))
	effects_label.text = ""
	render_stats()
	render_inventory()
	if mode != "explore" and display_scene.has("resume_choices_from"):
		var choice_source: Dictionary = config["scenes"].get(String(display_scene["resume_choices_from"]), {})
		render_choices(choice_source.get("choices", []))
	elif (mode == "event" or mode == "cinematic") and active_interaction != "passive":
		render_choices(display_scene.get("choices", []))
	else:
		render_choices([])

	if mode == "explore":
		hint_text = scene.get("hint", "点击地面移动。靠近人物或物件后按 E / 点击互动。")
		update_nearby()

	queue_redraw()


func map_display_name() -> String:
	match current_map:
		"room":
			return "李谦平耳房"
		"corridor":
			return "宿舍楼后侧走廊"
		"garden":
			return "小花园"
		"junction":
			return "岔路口"
		"office1":
			return "办公楼一层"
		"common_office":
			return "大办公室"
		"office2":
			return "办公楼二层"
		"furnace":
			return "焚化厅"
	return ""


func prepare_story_panel() -> void:
	body_label.custom_minimum_size = Vector2(0, 0)


func configure_interaction(scene: Dictionary) -> void:
	var default_interaction := "locked" if mode == "cinematic" else "choice"
	active_interaction = String(scene.get("interaction", default_interaction))
	var exit_flags: Dictionary = scene.get("exit_flags", {})
	active_exit_flags = exit_flags.duplicate()
	if scene_has_hidden_page_advance():
		action_prompt_label.text = String(scene.get("advance_prompt", "点击 / 空格 / 回车继续"))
	else:
		action_prompt_label.text = String(scene.get("prompt", ""))
	action_prompt_label.visible = action_prompt_label.text != ""
	story_close_button.visible = false
	story_close_button.text = "结束交谈" if active_interaction == "conversation" else "返回现场"


func interaction_can_close() -> bool:
	return active_interaction == "choice" or active_interaction == "conversation" or active_interaction == "passive"


func close_current_interaction() -> void:
	if not interaction_can_close():
		return
	apply_flags(active_exit_flags)
	return_to_explore()


func clear_story_history() -> void:
	if history_box == null:
		return
	for child in history_box.get_children():
		child.queue_free()


func append_story_entry(scene: Dictionary, feedback: String = "") -> void:
	if history_box == null:
		return
	if String(scene.get("stage", "")) != "":
		append_stage_story_entry(scene, feedback)
		return

	var entry := VBoxContainer.new()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_constant_override("separation", 8)
	history_box.add_child(entry)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	entry.add_child(row)

	row.add_child(make_avatar_slot(scene))

	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override("separation", 8)
	row.add_child(text_column)

	var heading := Label.new()
	heading.text = String(scene.get("title", ""))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color(0.92, 0.88, 0.79))
	text_column.add_child(heading)

	var body := RichTextLabel.new()
	body.fit_content = true
	body.scroll_active = false
	body.bbcode_enabled = false
	body.text = "\n\n".join(scene.get("body", []))
	body.add_theme_font_size_override("normal_font_size", 15)
	body.add_theme_color_override("default_color", Color(0.85, 0.84, 0.79))
	text_column.add_child(body)

	if feedback != "":
		var result := Label.new()
		result.text = feedback
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result.add_theme_font_size_override("font_size", 14)
		result.add_theme_color_override("font_color", Color(0.48, 0.84, 0.76))
		text_column.add_child(result)

	var divider := HSeparator.new()
	divider.modulate = Color(0.30, 0.38, 0.39, 0.72)
	entry.add_child(divider)
	call_deferred("scroll_story_to_bottom")


func append_stage_story_entry(scene: Dictionary, feedback: String = "") -> void:
	var entry := VBoxContainer.new()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_constant_override("separation", 7)
	history_box.add_child(entry)

	var speaker := String(scene.get("title", ""))
	if speaker != "":
		var heading := Label.new()
		heading.text = speaker
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.add_theme_font_size_override("font_size", 18)
		var heading_color := Color(0.92, 0.86, 0.74)
		if speaker != "李谦平":
			heading_color = Color(0.70, 0.78, 0.74)
		heading.add_theme_color_override("font_color", heading_color)
		entry.add_child(heading)

	var body := RichTextLabel.new()
	body.fit_content = true
	body.scroll_active = false
	body.bbcode_enabled = false
	body.text = "\n\n".join(scene.get("body", []))
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_color_override("default_color", Color(0.88, 0.86, 0.78))
	body.add_theme_constant_override("line_separation", 5)
	entry.add_child(body)

	if feedback != "":
		var result := Label.new()
		result.text = feedback
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result.add_theme_font_size_override("font_size", 14)
		result.add_theme_color_override("font_color", Color(0.48, 0.84, 0.76))
		entry.add_child(result)

	var divider := HSeparator.new()
	divider.modulate = Color(0.22, 0.30, 0.30, 0.42)
	entry.add_child(divider)
	call_deferred("scroll_story_to_bottom")


func make_avatar_slot(scene: Dictionary) -> Control:
	var avatar := Panel.new()
	avatar.custom_minimum_size = Vector2(58, 58)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.058, 0.062, 0.82)
	style.border_color = Color(0.34, 0.42, 0.42, 0.90)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	avatar.add_theme_stylebox_override("panel", style)

	var mark := Label.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.text = String(scene.get("avatar", ""))
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 13)
	mark.add_theme_color_override("font_color", Color(0.62, 0.68, 0.66, 0.72))
	avatar.add_child(mark)
	return avatar


func append_story_choice(text: String) -> void:
	if history_box == null or text == "":
		return
	var chosen := Label.new()
	chosen.text = "> %s" % text
	chosen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chosen.add_theme_font_size_override("font_size", 14)
	chosen.add_theme_color_override("font_color", Color(0.52, 0.80, 0.74))
	history_box.add_child(chosen)
	call_deferred("scroll_story_to_bottom")


func scroll_story_to_bottom() -> void:
	if story_scroll != null:
		story_scroll.scroll_vertical = int(story_scroll.get_v_scroll_bar().max_value)


func render_stats() -> void:
	for child in stats_box.get_children():
		child.queue_free()

	for key in ["self", "taint"]:
		if not config.get("stats", {}).has(key):
			continue
		var stat: Dictionary = config["stats"][key]
		var label := Label.new()
		label.text = "%s %s" % [stat["label"], stats.get(key, 0)]
		label.add_theme_font_size_override("font_size", 13)
		stats_box.add_child(label)


func render_inventory() -> void:
	inventory_label.visible = false
	diary_button.visible = false
	render_backpack()


func render_backpack() -> void:
	if backpack_box == null:
		return
	for child in backpack_box.get_children():
		child.queue_free()

	if inventory.is_empty():
		var empty_label := Label.new()
		empty_label.text = "空"
		empty_label.add_theme_font_size_override("font_size", 14)
		empty_label.add_theme_color_override("font_color", Color(0.60, 0.56, 0.49))
		backpack_box.add_child(empty_label)
		return

	for raw_item_name in inventory:
		var item_name := String(raw_item_name)
		var captured_item: String = item_name
		var button := Button.new()
		button.text = item_name
		button.custom_minimum_size = Vector2(78, 32)
		button.pressed.connect(func() -> void: use_inventory_item(captured_item))
		backpack_box.add_child(button)


func use_inventory_item(item_name: String) -> void:
	if mode == "black":
		return
	clear_story_history()
	if item_name == "日记本":
		render_scene("pocket_diary", true)
	elif item_name == "潮湿纸条":
		render_scene("item_bed_note", true)
	elif item_name == "雨衣":
		render_scene("item_raincoat", true)
	else:
		show_bubble("%s在背包里。" % item_name, 1.5)


func render_choices(choices: Array) -> void:
	for button in choice_buttons:
		button.queue_free()
	choice_buttons.clear()

	for choice in choices:
		if not choice_is_available(choice):
			continue
		if choice_is_universal_exit(choice):
			continue
		var button := Button.new()
		button.text = choice["text"]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 40)
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_color", Color(0.91, 0.88, 0.79))
		button.add_theme_color_override("font_hover_color", Color(0.98, 0.94, 0.84))
		button.pressed.connect(func() -> void: choose(choice))
		choices_box.add_child(button)
		choice_buttons.append(button)
	call_deferred("scroll_story_to_bottom")


func choice_is_universal_exit(choice: Dictionary) -> bool:
	if not interaction_can_close():
		return false
	if not bool(choice.get("close", false)):
		return false
	if choice.has("effects") or choice.has("gain_items") or choice.has("remove_items") or choice.has("bubble") or choice.has("check"):
		return false
	for key in choice.get("flags", {}).keys():
		if String(key) != "lying_on_bed":
			return false
	return true


func choice_is_available(choice: Dictionary) -> bool:
	var visible_flag := String(choice.get("visible_if", ""))
	if visible_flag != "" and not bool(flags.get(visible_flag, false)):
		return false
	var hidden_flag := String(choice.get("hidden_if", ""))
	if hidden_flag != "" and bool(flags.get(hidden_flag, false)):
		return false
	for hidden_key in choice.get("hidden_if_any", []):
		if bool(flags.get(String(hidden_key), false)):
			return false
	for item_name in choice.get("requires_items", []):
		if not inventory.has(String(item_name)):
			return false
	if not choice.has("requires"):
		return true
	for key in choice["requires"].keys():
		if int(stats.get(key, 0)) < int(choice["requires"][key]):
			return false
	return true


func choose(choice: Dictionary) -> void:
	if choice.get("reset", false):
		reset_game()
		return

	if choice.get("advance_page", false):
		advance_sequence_page()
		return

	if not bool(choice.get("silent", false)):
		append_story_choice(String(choice.get("text", "")))
	if choice.has("check"):
		resolve_check(choice)
		return

	apply_effects(choice.get("effects", {}))
	apply_inventory(choice.get("gain_items", []), choice.get("remove_items", []))

	apply_flags(choice.get("flags", {}))

	var bubble := String(choice.get("bubble", ""))
	if bubble != "":
		show_bubble(bubble, 2.0)

	if choice.get("close", false):
		if active_interaction == "conversation":
			close_current_interaction()
		else:
			return_to_explore()
		return

	var next_id := String(choice.get("next", ""))
	if next_id == "explore":
		return_to_explore()
	else:
		render_scene(next_id)


func resolve_check(choice: Dictionary) -> void:
	var check: Dictionary = choice.get("check", {})
	var stat_key := String(check.get("stat", "self"))
	var difficulty := int(check.get("difficulty", 3))
	var roll := randi_range(1, 6)
	var stat_value := int(stats.get(stat_key, 0))
	var score := roll + stat_value
	var success := score >= difficulty
	var stat_label := stat_key
	if config.get("stats", {}).has(stat_key):
		var stat_def: Dictionary = config["stats"][stat_key]
		stat_label = String(stat_def.get("label", stat_key))

	apply_flags(choice.get("flags", {}))
	if success:
		apply_effects(choice.get("success_effects", {}))
		apply_flags(choice.get("success_flags", {}))
		pending_overlay_feedback = "检索成功  |  %s %s + %s >= %s" % [stat_label, roll, stat_value, difficulty]
		render_scene(String(choice.get("success", "")))
	else:
		apply_effects(choice.get("failure_effects", {}))
		apply_flags(choice.get("failure_flags", {}))
		pending_overlay_feedback = "检索失败  |  %s %s + %s < %s" % [stat_label, roll, stat_value, difficulty]
		render_scene(String(choice.get("failure", "")))


func skip_current_scene() -> void:
	if mode != "black":
		return
	var scene: Dictionary = config["scenes"].get(scene_id, {})
	var target := String(scene.get("skip_to", black_next))
	if target != "":
		render_scene(target)


func advance_black_scene() -> void:
	if mode != "black":
		return
	if black_next != "":
		render_scene(black_next)


func return_to_explore() -> void:
	flags["lying_on_bed"] = false
	if current_map == "room":
		if bool(flags.get("chapter_day1", false)):
			render_scene("explore_room_day1", true)
		else:
			render_scene("explore_room", true)
	elif current_map == "corridor":
		render_scene("explore_corridor", true)
	elif current_map == "garden":
		render_scene("explore_garden", true)
	elif current_map == "junction":
		render_scene("explore_junction", true)
	elif current_map == "office1":
		render_scene("explore_office1", true)
	elif current_map == "office2":
		render_scene("explore_office2", true)
	elif current_map == "common_office":
		render_scene("explore_common_office", true)
	elif current_map == "furnace":
		if bool(flags.get("chapter_day1", false)):
			render_scene("explore_furnace_day1", true)
		else:
			render_scene("explore_furnace", true)
	else:
		render_scene("explore_garden", true)


func apply_effects(effects: Dictionary) -> void:
	var lines: Array[String] = []
	for key in effects.keys():
		if not config["stats"].has(key):
			continue
		var stat: Dictionary = config["stats"][key]
		var old_value := int(stats.get(key, 0))
		var delta := int(effects[key])
		var new_value: int = clamp(old_value + delta, int(stat["min"]), int(stat["max"]))
		stats[key] = new_value
		var sign := "+" if delta > 0 else ""
		lines.append("%s %s%s" % [stat["label"], sign, delta])
	effects_label.text = " / ".join(lines)


func apply_flags(new_flags: Dictionary) -> void:
	for key in new_flags.keys():
		flags[key] = new_flags[key]


func apply_inventory(gain_items: Array, remove_items: Array) -> void:
	for item_name in gain_items:
		var item_label := String(item_name)
		if not inventory.has(item_label):
			inventory.append(item_label)
	for item_name in remove_items:
		var item_label := String(item_name)
		if inventory.has(item_label):
			inventory.erase(item_label)
	render_inventory()


func handle_keyboard(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1

	if direction != Vector2.ZERO:
		move_player_to(player_pos + direction.normalized() * PLAYER_SPEED * delta)
		target_pos = player_pos
		update_nearby()
		queue_redraw()


func move_player_to(next_pos: Vector2) -> void:
	var previous_pos := player_pos
	if is_position_walkable(next_pos):
		player_pos = next_pos
		update_player_motion(previous_pos)
		return

	var x_pos: Vector2 = Vector2(next_pos.x, player_pos.y)
	if is_position_walkable(x_pos):
		player_pos = x_pos

	var y_pos: Vector2 = Vector2(player_pos.x, next_pos.y)
	if is_position_walkable(y_pos):
		player_pos = y_pos

	if not is_position_walkable(player_pos):
		player_pos = closest_walkable_point(player_pos)
	update_player_motion(previous_pos)


func update_player_motion(previous_pos: Vector2) -> void:
	var travel := player_pos - previous_pos
	if travel.length() <= 0.05:
		return
	player_facing = travel.normalized()
	player_walk_phase += travel.length() * 0.075


func closest_walkable_point(point: Vector2) -> Vector2:
	if is_position_walkable(point):
		return point

	var data: Dictionary = map_collision_data(current_map)
	var walk_rects: Array = data.get("walk", [])
	var best: Vector2 = player_pos
	var best_distance: float = INF
	for raw_rect in walk_rects:
		var rect: Rect2 = raw_rect
		var inset: Rect2 = rect.grow(-PLAYER_RADIUS)
		if inset.size.x <= 0.0 or inset.size.y <= 0.0:
			inset = rect
		var candidate: Vector2 = Vector2(
			clamp(point.x, inset.position.x, inset.end.x),
			clamp(point.y, inset.position.y, inset.end.y)
		)
		candidate = nearest_unblocked_point(candidate)
		var distance: float = candidate.distance_to(point)
		if is_position_walkable(candidate) and distance < best_distance:
			best = candidate
			best_distance = distance
	var radial_candidate := nearest_walkable_around(point)
	if is_position_walkable(radial_candidate) and radial_candidate.distance_to(point) < best_distance:
		return radial_candidate
	return best


func nearest_walkable_around(point: Vector2) -> Vector2:
	for radius: float in [8.0, 18.0, 32.0, 48.0, 72.0, 96.0, 128.0, 164.0, 220.0, 280.0]:
		for step in range(0, 32):
			var angle: float = TAU * float(step) / 32.0
			var candidate: Vector2 = point + Vector2(cos(angle), sin(angle)) * radius
			if is_position_walkable(candidate):
				return candidate
	return player_pos


func nearest_unblocked_point(point: Vector2) -> Vector2:
	if is_position_walkable(point):
		return point
	for radius: float in [24.0, 48.0, 72.0, 96.0, 128.0]:
		for step in range(0, 16):
			var angle: float = TAU * float(step) / 16.0
			var candidate: Vector2 = point + Vector2(cos(angle), sin(angle)) * radius
			if is_position_walkable(candidate):
				return candidate
	return point


func is_position_walkable(point: Vector2) -> bool:
	var data: Dictionary = map_collision_data(current_map)
	for raw_offset in player_collision_offsets():
		var offset: Vector2 = raw_offset
		var sample: Vector2 = point + offset
		if not sample_inside_walk_area(sample, data):
			return false
		if sample_inside_block_area(sample, data):
			return false
	return true


func player_collision_offsets() -> Array:
	return [
		Vector2.ZERO,
		Vector2(PLAYER_RADIUS, 0),
		Vector2(-PLAYER_RADIUS, 0),
		Vector2(0, PLAYER_RADIUS),
		Vector2(0, -PLAYER_RADIUS),
		Vector2(PLAYER_RADIUS * 0.7, PLAYER_RADIUS * 0.7),
		Vector2(-PLAYER_RADIUS * 0.7, PLAYER_RADIUS * 0.7),
		Vector2(PLAYER_RADIUS * 0.7, -PLAYER_RADIUS * 0.7),
		Vector2(-PLAYER_RADIUS * 0.7, -PLAYER_RADIUS * 0.7)
	]


func sample_inside_walk_area(point: Vector2, data: Dictionary) -> bool:
	var walk_polys: Array = data.get("walk_poly", [])
	if not walk_polys.is_empty():
		for raw_poly in walk_polys:
			var polygon: PackedVector2Array = packed_polygon(raw_poly)
			if Geometry2D.is_point_in_polygon(point, polygon):
				return true
		return false

	var walk_rects: Array = data.get("walk", [])
	if walk_rects.is_empty():
		return point.x >= 45.0 and point.x <= 1000.0 and point.y >= 75.0 and point.y <= 650.0

	for raw_rect in walk_rects:
		var rect: Rect2 = raw_rect
		if rect.has_point(point):
			return true
	return false


func sample_inside_block_area(point: Vector2, data: Dictionary) -> bool:
	for raw_rect in data.get("block", []):
		var rect: Rect2 = raw_rect
		if rect.has_point(point):
			return true

	for raw_poly in data.get("block_poly", []):
		var polygon: PackedVector2Array = packed_polygon(raw_poly)
		if Geometry2D.is_point_in_polygon(point, polygon):
			return true
	return false


func packed_polygon(points: Array) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for raw_point in points:
		if raw_point is Vector2:
			polygon.append(raw_point)
		else:
			var pair: Array = raw_point
			polygon.append(Vector2(float(pair[0]), float(pair[1])))
	return polygon


func map_collision_data(map_id: String) -> Dictionary:
	match map_id:
		"room":
			return {
				"walk_poly": [
					[
						Vector2(118, 350),
						Vector2(205, 280),
						Vector2(520, 260),
						Vector2(872, 328),
						Vector2(914, 520),
						Vector2(704, 574),
						Vector2(248, 566),
						Vector2(108, 470)
					]
				],
				"block": [
					Rect2(505, 286, 314, 182),
					Rect2(712, 430, 222, 130),
					Rect2(300, 222, 104, 170)
				]
			}
		"corridor":
			return {
				"walk_poly": [
					[
						Vector2(48, 265),
						Vector2(846, 190),
						Vector2(984, 258),
						Vector2(1018, 498),
						Vector2(856, 566),
						Vector2(150, 552),
						Vector2(38, 420)
					]
				],
				"block": [
					Rect2(615, 342, 112, 86)
				]
			}
		"garden":
			return {
				"walk_poly": [
					[
						Vector2(86, 356),
						Vector2(212, 332),
						Vector2(342, 418),
						Vector2(264, 510),
						Vector2(92, 486)
					],
					[
						Vector2(242, 418),
						Vector2(372, 338),
						Vector2(540, 366),
						Vector2(586, 452),
						Vector2(438, 548),
						Vector2(280, 506)
					],
					[
						Vector2(296, 500),
						Vector2(510, 500),
						Vector2(520, 620),
						Vector2(258, 620)
					],
					[
						Vector2(536, 294),
						Vector2(890, 256),
						Vector2(936, 412),
						Vector2(792, 524),
						Vector2(585, 512),
						Vector2(558, 420)
					]
				],
				"block": [
					Rect2(334, 220, 244, 174),
					Rect2(704, 312, 142, 104),
					Rect2(188, 396, 126, 68)
				]
			}
		"junction":
			return {
				"walk_poly": [
					[
						Vector2(78, 420),
						Vector2(246, 338),
						Vector2(420, 348),
						Vector2(508, 410),
						Vector2(638, 370),
						Vector2(780, 342),
						Vector2(1010, 430),
						Vector2(972, 560),
						Vector2(634, 562),
						Vector2(520, 514),
						Vector2(310, 568),
						Vector2(90, 548)
					],
					[
						Vector2(620, 258),
						Vector2(778, 252),
						Vector2(790, 372),
						Vector2(642, 392)
					]
				],
				"block": [
					Rect2(356, 270, 80, 104),
					Rect2(282, 420, 170, 72)
				]
			}
		"office1":
			return {
				"walk_poly": [
					[
						Vector2(96, 366),
						Vector2(218, 282),
						Vector2(778, 262),
						Vector2(966, 390),
						Vector2(904, 568),
						Vector2(274, 568),
						Vector2(74, 480)
					],
					[
						Vector2(42, 430),
						Vector2(212, 420),
						Vector2(246, 556),
						Vector2(34, 572)
					],
					[
						Vector2(794, 250),
						Vector2(986, 276),
						Vector2(1000, 506),
						Vector2(834, 522)
					]
				],
				"block": [
					Rect2(338, 312, 142, 112),
					Rect2(584, 352, 178, 114),
					Rect2(248, 224, 168, 104),
					Rect2(472, 430, 158, 108)
				]
			}
		"common_office":
			return {
				"walk_poly": [
					[
						Vector2(96, 366),
						Vector2(218, 282),
						Vector2(778, 262),
						Vector2(966, 390),
						Vector2(904, 568),
						Vector2(274, 568),
						Vector2(74, 480)
					],
					[
						Vector2(42, 430),
						Vector2(212, 420),
						Vector2(246, 556),
						Vector2(34, 572)
					]
				],
				"block": [
					Rect2(338, 312, 142, 112),
					Rect2(584, 352, 178, 114),
					Rect2(248, 224, 168, 104),
					Rect2(472, 430, 158, 108)
				]
			}
		"office2":
			return {
				"walk_poly": [
					[
						Vector2(78, 346),
						Vector2(310, 278),
						Vector2(758, 260),
						Vector2(966, 346),
						Vector2(904, 548),
						Vector2(596, 558),
						Vector2(480, 470),
						Vector2(178, 548)
					],
					[
						Vector2(314, 500),
						Vector2(610, 500),
						Vector2(628, 640),
						Vector2(286, 640)
					]
				],
				"block": [
					Rect2(286, 238, 148, 116),
					Rect2(850, 292, 124, 134),
					Rect2(430, 402, 320, 90)
				]
			}
		"furnace":
			return {
				"walk_poly": [
					[
						Vector2(58, 338),
						Vector2(292, 270),
						Vector2(630, 278),
						Vector2(914, 338),
						Vector2(970, 546),
						Vector2(518, 590),
						Vector2(70, 540)
					],
					[
						Vector2(740, 260),
						Vector2(940, 250),
						Vector2(970, 420),
						Vector2(760, 430)
					]
				],
				"block": [
					Rect2(242, 156, 262, 230),
					Rect2(574, 318, 320, 158),
					Rect2(782, 218, 228, 148)
				]
			}
	return {}


func update_nearby() -> void:
	if not portals_armed:
		if player_is_clear_of_portals():
			portals_armed = true
		else:
			nearby_item = {}
			prompt_label.visible = false
			return

	var nearest: Dictionary = {}
	var nearest_distance := 99999.0

	for raw_item in all_items():
		var item: Dictionary = raw_item
		var dist: float = distance_to_item(item)
		if item.has("auto_to"):
			if portals_armed and dist <= auto_transition_distance(item) and transition_cooldown <= 0.0:
				trigger_auto_transition(item)
				return
			continue
		if dist < nearest_distance:
			nearest = item
			nearest_distance = dist

	if not nearest.is_empty() and nearest_distance <= INTERACT_DISTANCE:
		nearby_item = nearest
		var action := "交谈" if not nearest.has("kind") else "调查"
		prompt_label.visible = true
		prompt_label.text = "E   %s  %s" % [action, nearest["name"]]
		var thought := String(nearest.get("thought", ""))
		var thought_flag := "thought_" + String(nearest.get("id", nearest.get("name", "")))
		if thought != "" and not bool(flags.get(thought_flag, false)):
			flags[thought_flag] = true
			show_bubble(thought, 1.6)
	else:
		nearby_item = {}
		prompt_label.visible = false


func trigger_auto_transition(item: Dictionary) -> void:
	var destination := pick_scene_by_state(item, String(item.get("auto_to", "")))
	if destination == "":
		return
	nearby_item = {}
	transition_cooldown = 0.35
	portals_armed = false
	render_scene(destination)


func auto_transition_distance(item: Dictionary) -> float:
	return float(item.get("auto_distance", AUTO_TRANSITION_DISTANCE))


func player_is_clear_of_portals() -> bool:
	for raw_item in all_items():
		var item: Dictionary = raw_item
		if item.has("auto_to") and distance_to_item(item) <= auto_transition_distance(item) + 12.0:
			return false
	return true


func all_items() -> Array:
	var result: Array = []
	for raw_area in config.get("areas", []):
		var area: Dictionary = raw_area
		if String(area.get("map", "")) == current_map and item_is_visible(area):
			result.append(area)
	for raw_npc in config.get("npcs", []):
		var item: Dictionary = raw_npc
		if String(item.get("map", "")) == current_map and item_is_visible(item):
			result.append(item)
	return result


func item_is_visible(item: Dictionary) -> bool:
	var required_flag := String(item.get("visible_if", ""))
	var hidden_flag := String(item.get("hidden_if", ""))
	for hidden_key in item.get("hidden_if_any", []):
		if bool(flags.get(String(hidden_key), false)):
			return false
	if required_flag == "":
		if hidden_flag != "" and bool(flags.get(hidden_flag, false)):
			return false
		return true
	if not bool(flags.get(required_flag, false)):
		return false
	if hidden_flag != "" and bool(flags.get(hidden_flag, false)):
		return false
	return true


func item_at(point: Vector2) -> Dictionary:
	for raw_item in all_items():
		var item: Dictionary = raw_item
		if item.has("segment"):
			if item.has("auto_to"):
				var visible_center := Vector2(float(item["x"]), float(item["y"]))
				var visible_size := Vector2(float(item["w"]), float(item["h"]))
				if Rect2(visible_center - visible_size / 2.0, visible_size).has_point(point):
					return item
			var thickness: float = float(item.get("thickness", 20.0))
			if point.distance_to(closest_point_on_item_segment(point, item)) <= thickness / 2.0 + 8.0:
				return item
			continue
		var rect := item_rect(item)
		if rect.has_point(point):
			return item
	return {}


func item_center(item: Dictionary) -> Vector2:
	if item.has("segment"):
		return (item_segment_start(item) + item_segment_end(item)) / 2.0
	return Vector2(float(item["x"]), float(item["y"]))


func item_approach_position(item: Dictionary) -> Vector2:
	if item.has("approach"):
		var approach: Array = item["approach"]
		return Vector2(float(approach[0]), float(approach[1]))
	return item_center(item) + Vector2(0, 62)


func item_rect(item: Dictionary) -> Rect2:
	var size := Vector2(float(item["w"]), float(item["h"]))
	var center := item_center(item)
	return Rect2(center - size / 2.0, size)


func distance_to_item(item: Dictionary) -> float:
	if item.has("segment"):
		var thickness: float = float(item.get("thickness", 20.0))
		return maxf(0.0, player_pos.distance_to(closest_point_on_item_segment(player_pos, item)) - thickness / 2.0)
	var rect: Rect2 = item_rect(item)
	var nearest_point: Vector2 = Vector2(
		clamp(player_pos.x, rect.position.x, rect.end.x),
		clamp(player_pos.y, rect.position.y, rect.end.y)
	)
	return player_pos.distance_to(nearest_point)


func item_segment_start(item: Dictionary) -> Vector2:
	var points: Array = item["segment"]
	var start: Array = points[0]
	return Vector2(float(start[0]), float(start[1]))


func item_segment_end(item: Dictionary) -> Vector2:
	var points: Array = item["segment"]
	var finish: Array = points[1]
	return Vector2(float(finish[0]), float(finish[1]))


func closest_point_on_item_segment(point: Vector2, item: Dictionary) -> Vector2:
	var start := item_segment_start(item)
	var finish := item_segment_end(item)
	var direction := finish - start
	var length_squared := direction.length_squared()
	if length_squared <= 0.001:
		return start
	var amount := clampf((point - start).dot(direction) / length_squared, 0.0, 1.0)
	return start + direction * amount


func scene_rule_matches(rule: Dictionary) -> bool:
	var flag := String(rule.get("flag", ""))
	if flag != "" and not bool(flags.get(flag, false)):
		return false
	var missing_flag := String(rule.get("missing_flag", ""))
	if missing_flag != "" and bool(flags.get(missing_flag, false)):
		return false
	for flag_name in rule.get("all_flags", []):
		if not bool(flags.get(String(flag_name), false)):
			return false
	for flag_name in rule.get("missing_flags", []):
		if bool(flags.get(String(flag_name), false)):
			return false
	return flag != "" or missing_flag != "" or rule.has("all_flags") or rule.has("missing_flags")


func pick_scene_by_state(item: Dictionary, fallback_scene: String) -> String:
	for raw_rule in item.get("scene_rules", []):
		var rule: Dictionary = raw_rule
		if scene_rule_matches(rule):
			return String(rule.get("scene", fallback_scene))

	var scene_if_flags: Dictionary = item.get("scene_if_flags", {})
	if scene_if_flags.has("roof_broken") and bool(flags.get("roof_broken", false)):
		return String(scene_if_flags["roof_broken"])
	for key in scene_if_flags.keys():
		if bool(flags.get(key, false)):
			return String(scene_if_flags[key])
	return fallback_scene


func open_interaction(item: Dictionary) -> void:
	var interaction_scene := pick_scene_by_state(item, String(item.get("scene", "")))
	var repeat_scene := String(item.get("repeat_scene", ""))
	var talked_flag := String(item.get("talked_flag", ""))
	if talked_flag != "" and bool(flags.get(talked_flag, false)) and repeat_scene != "":
		interaction_scene = repeat_scene
		var repeat_state: Dictionary = item.get("repeat_state", {})
		interaction_scene = pick_scene_by_state(repeat_state, interaction_scene)
	elif talked_flag != "":
		flags[talked_flag] = true

	if interaction_scene == "":
		show_bubble(String(item.get("desc", "")), 2.0)
		return
	for item_name in item.get("requires_items", []):
		if not inventory.has(String(item_name)):
			show_bubble(String(item.get("missing_text", "还缺点东西。")), 1.8)
			return
	clear_story_history()
	render_scene(interaction_scene)


func show_bubble(text: String, seconds: float) -> void:
	bubble_text = text
	bubble_timer = seconds
	bubble_label.visible = text != ""
	bubble_label.text = text
	bubble_label.position = world_to_screen_position(player_pos) + Vector2(-95, -106)
	bubble_label.size = Vector2(190, 34)


func world_to_screen_position(position: Vector2) -> Vector2:
	return WORLD_VIEW_OFFSET + position * WORLD_SCALE


func draw_compound() -> void:
	if mode == "menu":
		draw_menu_scene()
		return

	if mode == "black":
		draw_black_scene()
		return

	if active_stage != "":
		draw_stage_scene(active_stage)
		return

	draw_rect(Rect2(Vector2.ZERO, Vector2(1040, 720)), Color(0.075, 0.070, 0.060))

	if current_map == "room":
		draw_room_map()
	elif current_map == "corridor":
		draw_corridor_map()
	elif current_map == "garden":
		draw_garden_map()
	elif current_map == "junction":
		draw_junction_map()
	elif current_map == "office1":
		draw_office1_map()
	elif current_map == "office2":
		draw_office2_map()
	elif current_map == "common_office":
		draw_common_office_map()
	elif current_map == "furnace":
		draw_furnace_map()
	else:
		draw_garden_map()


func draw_stage_scene(stage_id: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.012, 0.014, 0.018))
	if stage_id == "rain_wall":
		var scene: Dictionary = config["scenes"].get(scene_id, {})
		var image_path := String(scene.get("stage_image", ""))
		var texture := load_image_texture(image_path) if image_path != "" else null
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(1280, 720)), false)
		else:
			draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.025, 0.030, 0.034))
		draw_rect(Rect2(Vector2(936, 0), Vector2(344, 720)), Color(0.0, 0.0, 0.0, 0.46))
		draw_string(ThemeDB.fallback_font, Vector2(226, 180), "杨桃", HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color(0.44, 0.04, 0.035, 0.50))
		draw_string(ThemeDB.fallback_font, Vector2(352, 298), "杨桃", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.44, 0.04, 0.035, 0.34))
		draw_string(ThemeDB.fallback_font, Vector2(516, 238), "杨桃", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.44, 0.04, 0.035, 0.22))


func draw_menu_scene() -> void:
	if menu_background != null:
		draw_texture_rect(menu_background, Rect2(Vector2.ZERO, Vector2(1280, 720)), false)
		return

	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.01, 0.012, 0.016))
	for i in range(0, 90):
		var x := float((i * 83) % 1280)
		var y := float((i * 47) % 720)
		draw_circle(Vector2(x, y), 1.5, Color(0.12, 0.36, 0.38, 0.18))
	for i in range(0, 26):
		var y := 76.0 + i * 22.0
		draw_line(Vector2(470, y), Vector2(980, y + sin(float(i)) * 18.0), Color(0.10, 0.20, 0.21, 0.35), 1.0)
	draw_rect(Rect2(Vector2(610, 165), Vector2(380, 330)), Color(0.04, 0.05, 0.055, 0.72))
	draw_rect(Rect2(Vector2(610, 165), Vector2(380, 330)), Color(0.46, 0.10, 0.09, 0.95), false, 3.0)
	draw_line(Vector2(650, 270), Vector2(940, 270), Color(0.46, 0.10, 0.09, 0.72), 2.0)
	draw_line(Vector2(650, 390), Vector2(940, 390), Color(0.25, 0.84, 0.76, 0.34), 2.0)
	draw_circle(Vector2(760, 326), 62.0, Color(0.14, 0.22, 0.22, 0.22))
	draw_circle(Vector2(835, 345), 92.0, Color(0.46, 0.10, 0.09, 0.12))
	draw_rect(Rect2(Vector2(0, 650), Vector2(1280, 70)), Color(0.36, 0.04, 0.035, 0.55))


func draw_black_scene() -> void:
	var scene: Dictionary = config["scenes"].get(scene_id, {})
	var image_path := String(scene.get("image", ""))
	if image_path != "":
		var texture: Texture2D = load_image_texture(image_path)
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(1280, 720)), false)
		else:
			draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.02, 0.018, 0.016))
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.0, 0.0, 0.0, 0.16))
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 118)), Color(0.0, 0.0, 0.0, 0.18))
		draw_rect(Rect2(Vector2(56, 420), Vector2(740, 236)), Color(0.0, 0.0, 0.0, 0.54))
		draw_rect(Rect2(Vector2(56, 420), Vector2(740, 236)), Color(0.52, 0.43, 0.30, 0.42), false, 1.0)
	else:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.02, 0.018, 0.016))
	var lines: Array = scene.get("body", [])
	var y := 488.0 if image_path != "" else 245.0
	if image_path != "":
		var title_text := String(scene.get("title", ""))
		if title_text != "":
			draw_string(ThemeDB.fallback_font, Vector2(88, 456), title_text, HORIZONTAL_ALIGNMENT_LEFT, 660, 24, Color(0.86, 0.76, 0.58))
	for line in lines:
		var x := 88.0 if image_path != "" else 220.0
		var width := 660 if image_path != "" else 840
		draw_string(ThemeDB.fallback_font, Vector2(x, y), String(line), HORIZONTAL_ALIGNMENT_LEFT, width, 24, Color(0.90, 0.86, 0.76))
		y += 34.0
	if black_next != "" and not skip_button.visible:
		draw_string(ThemeDB.fallback_font, Vector2(1116, 680), "点击继续", HORIZONTAL_ALIGNMENT_RIGHT, 92, 16, Color(0.78, 0.73, 0.64, 0.62))


func active_map_background_id(map_id: String) -> String:
	if map_id == "furnace" and bool(flags.get("roof_broken", false)):
		return "furnace_accident"
	if map_id == "furnace" and bool(flags.get("body_uncovered", false)) and not bool(flags.get("body_loaded", false)):
		return "furnace_uncovered"
	if map_id == "junction" and (
		bool(flags.get("revealed_footprint_trail", false))
		or bool(flags.get("linked_absent_footprints", false))
		or (bool(flags.get("signed_absent_name", false)) and bool(flags.get("revealed_absent_name", false)))
	):
		return "junction_footprints"
	return map_id


func draw_map_background(map_id: String) -> bool:
	var texture: Texture2D = map_backgrounds.get(active_map_background_id(map_id), null)
	if texture == null:
		return false
	draw_texture_rect(texture, HIGH_ANGLE_FRAME, false)
	return true


func draw_room_map() -> void:
	if draw_map_background("room"):
		if not bool(flags.get("chapter_day1", false)):
			draw_room_yangtao_marks()
		return

	draw_rect(Rect2(Vector2(110, 90), Vector2(800, 520)), Color(0.13, 0.11, 0.09))
	draw_rect(Rect2(Vector2(110, 90), Vector2(800, 520)), Color(0.40, 0.34, 0.27), false, 4.0)
	draw_line(Vector2(110, 205), Vector2(910, 205), Color(0.22, 0.19, 0.16), 3.0)
	draw_line(Vector2(735, 90), Vector2(735, 610), Color(0.20, 0.17, 0.14), 2.0)
	for i in range(0, 18):
		var x := 160.0 + i * 38.0
		draw_line(Vector2(x, 92), Vector2(x - 18, 160), Color(0.42, 0.52, 0.50, 0.10), 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(390, 76), "李谦平耳房", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.72, 0.65, 0.54))


func draw_room_yangtao_marks() -> void:
	var marks := [
		{"pos": Vector2(430, 155), "size": 26, "rot": -0.11, "alpha": 0.58},
		{"pos": Vector2(520, 178), "size": 22, "rot": 0.05, "alpha": 0.44},
		{"pos": Vector2(610, 145), "size": 30, "rot": 0.08, "alpha": 0.50},
		{"pos": Vector2(710, 200), "size": 24, "rot": -0.07, "alpha": 0.42},
		{"pos": Vector2(480, 235), "size": 20, "rot": 0.10, "alpha": 0.34}
	]
	for raw_mark in marks:
		var mark: Dictionary = raw_mark
		draw_set_transform(mark["pos"], float(mark["rot"]), Vector2.ONE)
		draw_string(
			ThemeDB.fallback_font,
			Vector2.ZERO,
			"杨桃",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			int(mark["size"]),
			Color(0.48, 0.18, 0.14, float(mark["alpha"]))
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_corridor_map() -> void:
	if draw_map_background("corridor"):
		return

	draw_rect(Rect2(Vector2(66, 104), Vector2(904, 544)), Color(0.055, 0.064, 0.062))
	draw_rect(Rect2(Vector2(106, 156), Vector2(828, 418)), Color(0.18, 0.20, 0.18))
	draw_floor_tiles(Rect2(112, 204, 815, 350), Vector2(54, 48), Color(0.25, 0.29, 0.27, 0.62))
	draw_wall_band(Rect2(104, 142, 832, 72), Color(0.18, 0.15, 0.13))
	draw_wall_band(Rect2(104, 553, 832, 38), Color(0.11, 0.10, 0.09))
	draw_door(Rect2(124, 414, 110, 142), Color(0.19, 0.15, 0.12), true)
	draw_door(Rect2(862, 321, 64, 142), Color(0.10, 0.13, 0.13), false)
	draw_rect(Rect2(278, 166, 150, 54), Color(0.12, 0.11, 0.09))
	draw_rect(Rect2(294, 174, 118, 38), Color(0.52, 0.49, 0.39))
	draw_rect(Rect2(469, 166, 128, 54), Color(0.12, 0.11, 0.09))
	draw_rect(Rect2(485, 174, 96, 38), Color(0.68, 0.63, 0.52))
	draw_rect(Rect2(594, 401, 184, 68), Color(0.11, 0.10, 0.09))
	draw_rect(Rect2(602, 391, 178, 38), Color(0.27, 0.21, 0.17))
	draw_rect(Rect2(648, 395, 54, 28), Color(0.72, 0.67, 0.57))
	draw_line(Vector2(738, 212), Vector2(738, 552), Color(0.32, 0.39, 0.36, 0.28), 2.0)
	draw_rain(Rect2(837, 130, 94, 420), 18)


func draw_garden_map() -> void:
	if draw_map_background("garden"):
		return

	draw_rect(Rect2(Vector2(42, 84), Vector2(950, 562)), Color(0.065, 0.12, 0.095))
	draw_rect(Rect2(Vector2(58, 101), Vector2(918, 529)), Color(0.09, 0.17, 0.125))
	draw_rect(Rect2(Vector2(76, 434), Vector2(860, 152)), Color(0.22, 0.24, 0.21))
	draw_rect(Rect2(Vector2(278, 292), Vector2(598, 152)), Color(0.22, 0.24, 0.21))
	draw_rect(Rect2(Vector2(256, 202), Vector2(154, 256)), Color(0.22, 0.24, 0.21))
	draw_floor_tiles(Rect2(78, 438, 858, 142), Vector2(58, 42), Color(0.34, 0.36, 0.31, 0.34))
	draw_floor_tiles(Rect2(285, 297, 584, 136), Vector2(58, 42), Color(0.34, 0.36, 0.31, 0.25))
	draw_door(Rect2(68, 478, 66, 102), Color(0.12, 0.12, 0.11), true)
	draw_door(Rect2(899, 434, 48, 114), Color(0.12, 0.12, 0.11), false)
	draw_circle(Vector2(234, 213), 89.0, Color(0.10, 0.12, 0.11))
	draw_circle(Vector2(234, 213), 69.0, Color(0.15, 0.27, 0.27))
	draw_circle(Vector2(234, 213), 56.0, Color(0.18, 0.33, 0.34))
	draw_line(Vector2(328, 553), Vector2(548, 579), Color(0.055, 0.12, 0.12), 13.0)
	draw_line(Vector2(328, 553), Vector2(548, 579), Color(0.25, 0.60, 0.57, 0.55), 2.0)
	draw_rect(Rect2(615, 494, 174, 48), Color(0.16, 0.12, 0.10))
	draw_rect(Rect2(620, 488, 164, 14), Color(0.39, 0.29, 0.20))
	draw_line(Vector2(635, 542), Vector2(635, 556), Color(0.23, 0.18, 0.14), 5.0)
	draw_line(Vector2(770, 542), Vector2(770, 556), Color(0.23, 0.18, 0.14), 5.0)
	draw_tree_base(Vector2(520, 363))
	draw_rain(Rect2(48, 90, 926, 532), 74)


func draw_junction_map() -> void:
	if draw_map_background("junction"):
		return

	draw_rect(Rect2(Vector2(45, 92), Vector2(952, 553)), Color(0.055, 0.080, 0.074))
	draw_rect(Rect2(Vector2(75, 311), Vector2(836, 282)), Color(0.19, 0.21, 0.19))
	draw_floor_tiles(Rect2(86, 331, 813, 241), Vector2(68, 54), Color(0.31, 0.34, 0.31, 0.42))
	draw_wall_band(Rect2(530, 120, 384, 128), Color(0.19, 0.18, 0.17))
	draw_rect(Rect2(545, 132, 350, 103), Color(0.26, 0.27, 0.25))
	draw_rect(Rect2(579, 161, 68, 43), Color(0.56, 0.63, 0.54, 0.45))
	draw_rect(Rect2(676, 161, 68, 43), Color(0.56, 0.63, 0.54, 0.45))
	draw_door(Rect2(769, 175, 102, 73), Color(0.18, 0.15, 0.13), false)
	draw_wall_band(Rect2(702, 555, 215, 74), Color(0.14, 0.12, 0.11))
	draw_door(Rect2(788, 542, 86, 72), Color(0.16, 0.13, 0.12), true)
	draw_door(Rect2(67, 385, 56, 111), Color(0.10, 0.13, 0.12), true)
	draw_rect(Rect2(425, 326, 82, 61), Color(0.20, 0.15, 0.11))
	draw_line(Vector2(466, 326), Vector2(466, 278), Color(0.23, 0.18, 0.13), 8.0)
	draw_circle(Vector2(567, 449), 62, Color(0.11, 0.18, 0.18, 0.78))
	draw_circle(Vector2(567, 449), 46, Color(0.13, 0.23, 0.23, 0.72))
	for step in range(0, 5):
		draw_circle(Vector2(601 + float(step) * 24.0, 474 + float(step % 2) * 9.0), 7.0, Color(0.37, 0.35, 0.29, 0.66))
	draw_rain(Rect2(47, 94, 946, 540), 62)


func draw_office1_map() -> void:
	if draw_map_background("office1"):
		return

	draw_rect(Rect2(Vector2(92, 92), Vector2(854, 554)), Color(0.075, 0.071, 0.061))
	draw_rect(Rect2(Vector2(118, 129), Vector2(803, 480)), Color(0.20, 0.21, 0.19))
	draw_floor_tiles(Rect2(132, 321, 764, 239), Vector2(58, 48), Color(0.34, 0.34, 0.29, 0.55))
	draw_wall_band(Rect2(135, 133, 354, 170), Color(0.17, 0.145, 0.12))
	draw_wall_band(Rect2(608, 133, 225, 170), Color(0.16, 0.14, 0.12))
	draw_door(Rect2(294, 268, 105, 70), Color(0.22, 0.18, 0.14), false)
	draw_door(Rect2(670, 268, 103, 70), Color(0.17, 0.13, 0.11), false)
	draw_door(Rect2(140, 504, 86, 77), Color(0.12, 0.13, 0.12), true)
	draw_rect(Rect2(744, 425, 115, 114), Color(0.12, 0.12, 0.11))
	for stair in range(0, 5):
		draw_line(Vector2(755, 440 + stair * 17), Vector2(848, 440 + stair * 17), Color(0.32, 0.38, 0.35), 4.0)


func draw_common_office_map() -> void:
	if draw_map_background("common_office"):
		return

	draw_rect(Rect2(Vector2(112, 93), Vector2(825, 542)), Color(0.085, 0.078, 0.065))
	draw_rect(Rect2(Vector2(134, 127), Vector2(783, 481)), Color(0.21, 0.22, 0.20))
	draw_floor_tiles(Rect2(143, 147, 765, 444), Vector2(54, 48), Color(0.35, 0.36, 0.32, 0.52))
	draw_wall_band(Rect2(137, 126, 777, 42), Color(0.19, 0.16, 0.13))
	draw_rect(Rect2(184, 190, 184, 111), Color(0.25, 0.19, 0.15))
	draw_rect(Rect2(424, 185, 194, 118), Color(0.25, 0.19, 0.15))
	draw_rect(Rect2(674, 193, 159, 103), Color(0.25, 0.19, 0.15))
	draw_rect(Rect2(302, 391, 504, 93), Color(0.24, 0.18, 0.14))
	draw_rect(Rect2(322, 400, 464, 16), Color(0.37, 0.28, 0.20))
	for cup in range(0, 6):
		draw_circle(Vector2(356 + cup * 60, 432), 8.0, Color(0.75, 0.71, 0.59))
	draw_door(Rect2(146, 513, 88, 69), Color(0.14, 0.12, 0.10), true)


func draw_office2_map() -> void:
	if draw_map_background("office2"):
		return

	draw_rect(Rect2(Vector2(116, 92), Vector2(816, 544)), Color(0.075, 0.071, 0.061))
	draw_rect(Rect2(Vector2(140, 124), Vector2(768, 488)), Color(0.18, 0.19, 0.18))
	draw_floor_tiles(Rect2(418, 137, 203, 448), Vector2(50, 48), Color(0.32, 0.34, 0.31, 0.52))
	draw_floor_tiles(Rect2(166, 475, 700, 105), Vector2(52, 45), Color(0.32, 0.34, 0.31, 0.44))
	draw_wall_band(Rect2(180, 177, 269, 290), Color(0.15, 0.13, 0.11))
	draw_wall_band(Rect2(588, 177, 253, 290), Color(0.13, 0.115, 0.10))
	draw_door(Rect2(383, 394, 66, 73), Color(0.17, 0.14, 0.11), false)
	draw_door(Rect2(588, 394, 66, 73), Color(0.16, 0.13, 0.11), false)
	draw_rect(Rect2(462, 127, 110, 48), Color(0.18, 0.28, 0.28))
	draw_line(Vector2(473, 157), Vector2(559, 141), Color(0.56, 0.70, 0.66), 2.0)
	draw_rect(Rect2(440, 506, 154, 70), Color(0.12, 0.12, 0.11))


func draw_furnace_map() -> void:
	if draw_map_background("furnace"):
		draw_furnace_state_overlays()
		if not bool(flags.get("roof_broken", false)):
			draw_furnace_controls()
		return

	draw_rect(Rect2(Vector2(66, 82), Vector2(900, 572)), Color(0.078, 0.070, 0.062))
	draw_rect(Rect2(Vector2(86, 111), Vector2(854, 515)), Color(0.18, 0.18, 0.16))
	draw_floor_tiles(Rect2(100, 133, 823, 469), Vector2(58, 51), Color(0.34, 0.34, 0.30, 0.48))
	draw_wall_band(Rect2(91, 102, 838, 38), Color(0.15, 0.13, 0.11))
	draw_rect(Rect2(118, 168, 329, 236), Color(0.24, 0.13, 0.10))
	draw_rect(Rect2(135, 185, 292, 186), Color(0.30, 0.14, 0.11))
	draw_rect(Rect2(169, 229, 158, 111), Color(0.09, 0.075, 0.065))
	draw_rect(Rect2(184, 243, 128, 84), Color(0.54, 0.18, 0.10))
	draw_rect(Rect2(195, 255, 106, 62), Color(0.85, 0.37, 0.15, 0.75))
	draw_rect(Rect2(625, 188, 244, 127), Color(0.18, 0.16, 0.14))
	draw_rect(Rect2(642, 204, 211, 82), Color(0.63, 0.61, 0.53))
	draw_line(Vector2(345, 280), Vector2(641, 244), Color(0.28, 0.27, 0.23), 7.0)
	draw_line(Vector2(345, 312), Vector2(641, 276), Color(0.28, 0.27, 0.23), 7.0)
	draw_rect(Rect2(650, 402, 219, 93), Color(0.22, 0.18, 0.14))
	draw_rect(Rect2(668, 415, 51, 39), Color(0.14, 0.24, 0.25))
	draw_rect(Rect2(735, 415, 103, 16), Color(0.42, 0.35, 0.25))
	draw_line(Vector2(141, 552), Vector2(775, 552), Color(0.045, 0.10, 0.10), 18.0)
	draw_line(Vector2(141, 552), Vector2(775, 552), Color(0.22, 0.60, 0.57, 0.76), 2.0)
	draw_door(Rect2(811, 565, 90, 62), Color(0.14, 0.12, 0.10), true)
	if bool(flags.get("roof_broken", false)):
		draw_line(Vector2(472, 120), Vector2(557, 160), Color(0.38, 0.68, 0.67, 0.65), 7.0)
		draw_line(Vector2(510, 126), Vector2(486, 436), Color(0.46, 0.62, 0.61, 0.35), 3.0)
		draw_furnace_accident_overlay()
	draw_rain(Rect2(79, 90, 860, 530), 38)
	draw_furnace_controls()


func draw_furnace_state_overlays() -> void:
	if bool(flags.get("roof_broken", false)):
		return
	if bool(flags.get("chapter_day1", false)):
		return
	if bool(flags.get("body_uncovered", false)) and not bool(flags.get("body_loaded", false)):
		draw_polygon(
			PackedVector2Array([
				Vector2(604, 340),
				Vector2(844, 354),
				Vector2(832, 430),
				Vector2(606, 414)
			]),
			PackedColorArray([
				Color(0.07, 0.065, 0.055, 0.84),
				Color(0.07, 0.065, 0.055, 0.84),
				Color(0.07, 0.065, 0.055, 0.84),
				Color(0.07, 0.065, 0.055, 0.84)
			])
		)
		draw_line(Vector2(614, 350), Vector2(828, 366), Color(0.78, 0.73, 0.64, 0.42), 3.0)
		draw_line(Vector2(610, 408), Vector2(824, 422), Color(0.78, 0.73, 0.64, 0.22), 2.0)


func draw_furnace_accident_overlay() -> void:
	draw_rect(HIGH_ANGLE_FRAME, Color(0.02, 0.035, 0.040, 0.20))

	for i in range(0, 26):
		var x := 510.0 + float((i * 23) % 180)
		draw_line(Vector2(x, 94.0), Vector2(x - 36.0, 520.0), Color(0.44, 0.72, 0.75, 0.32), 2.0)

	draw_line(Vector2(540, 116), Vector2(646, 186), Color(0.55, 0.80, 0.78, 0.76), 5.0)
	draw_line(Vector2(594, 128), Vector2(562, 390), Color(0.49, 0.70, 0.70, 0.45), 4.0)
	draw_circle(Vector2(594, 128), 12.0, Color(0.78, 0.92, 0.88, 0.35))

	draw_rect(Rect2(646, 248, 248, 104), Color(0.055, 0.060, 0.055, 0.78))
	draw_rect(Rect2(646, 248, 248, 104), Color(0.68, 0.68, 0.58, 0.58), false, 2.0)
	draw_line(Vector2(670, 292), Vector2(862, 292), Color(0.78, 0.78, 0.66, 0.28), 2.0)

	draw_circle(Vector2(421, 342), 58.0, Color(0.90, 0.34, 0.12, 0.24))
	draw_circle(Vector2(421, 342), 31.0, Color(0.94, 0.64, 0.30, 0.26))
	draw_line(Vector2(236, 502), Vector2(610, 565), Color(0.04, 0.12, 0.13, 0.86), 16.0)
	draw_line(Vector2(236, 502), Vector2(610, 565), Color(0.48, 0.80, 0.77, 0.66), 2.0)
	draw_line(Vector2(302, 520), Vector2(520, 556), Color(0.42, 0.35, 0.27, 0.42), 5.0)


func draw_furnace_controls() -> void:
	if bool(flags.get("chapter_day1", false)):
		return
	if bool(flags.get("roof_broken", false)):
		return
	var center := Vector2(326, 326)
	draw_rect(Rect2(center + Vector2(-22, -27), Vector2(44, 54)), Color(0.10, 0.12, 0.12, 0.92))
	draw_rect(Rect2(center + Vector2(-22, -27), Vector2(44, 54)), Color(0.36, 0.48, 0.46, 0.85), false, 2.0)
	draw_circle(center, 15.0, Color(0.53, 0.46, 0.36, 0.95), false, 3.0)
	var lever_angle := -0.85
	if bool(flags.get("furnace_stable", false)):
		lever_angle = 0.0
	elif bool(flags.get("forced_overfire", false)):
		lever_angle = -1.30
	var handle_end := center + Vector2(cos(lever_angle), sin(lever_angle)) * 21.0
	draw_line(center, handle_end, Color(0.78, 0.63, 0.39, 0.98), 4.0)
	draw_circle(handle_end, 4.0, Color(0.82, 0.66, 0.40, 1.0))


func draw_path(from: Vector2, to: Vector2, width: float) -> void:
	draw_line(from, to, Color(0.31, 0.30, 0.26, 1.0), width)
	draw_line(from, to, Color(0.40, 0.39, 0.34, 0.45), max(2.0, width * 0.18))


func draw_floor_tiles(rect: Rect2, tile_size: Vector2, line_color: Color) -> void:
	var x: float = rect.position.x
	while x <= rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), line_color, 1.0)
		x += tile_size.x
	var y: float = rect.position.y
	while y <= rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), line_color, 1.0)
		y += tile_size.y


func draw_wall_band(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 9.0), Vector2(rect.size.x, 9.0)), Color(0.06, 0.055, 0.050, 0.65))
	draw_line(rect.position + Vector2(0, rect.size.y), rect.position + rect.size, Color(0.42, 0.36, 0.29, 0.72), 2.0)


func draw_door(rect: Rect2, color: Color, vertical: bool) -> void:
	draw_rect(rect, Color(0.05, 0.05, 0.045))
	var leaf: Rect2 = rect.grow(-7.0)
	draw_rect(leaf, color)
	draw_rect(leaf, Color(0.49, 0.39, 0.27, 0.68), false, 2.0)
	if vertical:
		draw_circle(leaf.position + Vector2(leaf.size.x * 0.72, leaf.size.y * 0.48), 3.5, Color(0.78, 0.66, 0.41))
	else:
		draw_circle(leaf.position + Vector2(leaf.size.x * 0.50, leaf.size.y * 0.72), 3.5, Color(0.78, 0.66, 0.41))


func draw_rain(rect: Rect2, count: int) -> void:
	for i in range(0, count):
		var px: float = rect.position.x + float((i * 67 + 29) % int(rect.size.x)) + sin(scene_clock * 0.7 + float(i)) * 4.0
		var travel: float = fmod(float((i * 43 + 17) % int(rect.size.y)) + scene_clock * 170.0 + float(i * 9), rect.size.y + 70.0)
		var py: float = rect.position.y + travel - 35.0
		var alpha: float = 0.12 + 0.08 * abs(sin(scene_clock * 1.3 + float(i) * 0.37))
		draw_line(Vector2(px, py), Vector2(px - 13.0, py + 39.0), Color(0.33, 0.60, 0.59, alpha), 1.0)


func draw_tree_base(center: Vector2) -> void:
	draw_circle(center + Vector2(0, 22), 54.0, Color(0.08, 0.12, 0.09))
	draw_rect(Rect2(center + Vector2(-12, -8), Vector2(24, 96)), Color(0.25, 0.15, 0.09))
	draw_circle(center + Vector2(0, 0), 50.0, Color(0.09, 0.22, 0.13))


func draw_scene_motion_layers(after_player: bool) -> void:
	if mode == "menu" or mode == "black" or active_stage != "":
		return

	if not after_player:
		var flicker: float = 0.5 + 0.5 * sin(scene_clock * 5.7)
		if current_map == "room":
			draw_circle(Vector2(360, 355), 160.0, Color(0.85, 0.29, 0.10, 0.055 + flicker * 0.025))
			draw_rain(Rect2(70, 76, 900, 560), 42)
		elif current_map == "corridor":
			draw_circle(Vector2(112, 352), 120.0, Color(0.85, 0.34, 0.12, 0.055 + flicker * 0.020))
			draw_circle(Vector2(900, 404), 180.0, Color(0.12, 0.55, 0.60, 0.05))
			draw_rain(Rect2(820, 126, 180, 500), 34)
		elif current_map == "garden":
			draw_rain(Rect2(30, 78, 980, 570), 92)
		elif current_map == "junction":
			draw_rain(Rect2(42, 82, 950, 552), 82)
		elif current_map == "furnace":
			draw_circle(Vector2(425, 342), 145.0, Color(0.90, 0.31, 0.10, 0.080 + flicker * 0.040))
			draw_rain(Rect2(80, 80, 880, 550), 54)
		return

	if current_map == "garden":
		draw_garden_canopy_foreground()
	elif current_map == "corridor":
		draw_rect(Rect2(0, 68, 1040, 46), Color(0.0, 0.0, 0.0, 0.22))
	elif current_map == "furnace":
		draw_rect(Rect2(0, 68, 1040, 36), Color(0.0, 0.0, 0.0, 0.20))

	draw_rect(HIGH_ANGLE_FRAME, Color(0.0, 0.0, 0.0, 0.12))
	draw_rect(Rect2(0, 68, 70, 585), Color(0.0, 0.0, 0.0, 0.20))
	draw_rect(Rect2(970, 68, 70, 585), Color(0.0, 0.0, 0.0, 0.24))
	draw_rect(Rect2(0, 608, 1040, 45), Color(0.0, 0.0, 0.0, 0.18))


func draw_garden_canopy_foreground() -> void:
	var canopy := Vector2(440, 270)
	draw_circle(canopy + Vector2(-60, 8), 54.0, Color(0.04, 0.12, 0.07, 0.54))
	draw_circle(canopy + Vector2(0, -28), 72.0, Color(0.04, 0.14, 0.08, 0.58))
	draw_circle(canopy + Vector2(72, 12), 60.0, Color(0.035, 0.11, 0.07, 0.56))
	draw_circle(canopy + Vector2(24, 50), 62.0, Color(0.04, 0.13, 0.08, 0.48))


func draw_foreground() -> void:
	if mode == "menu" or mode == "black":
		return
	if map_backgrounds.get(current_map, null) != null:
		return
	if current_map == "garden":
		var canopy := Vector2(520, 297)
		draw_circle(canopy + Vector2(-39, 6), 46.0, Color(0.10, 0.26, 0.16, 0.98))
		draw_circle(canopy + Vector2(15, -21), 58.0, Color(0.10, 0.29, 0.17, 0.98))
		draw_circle(canopy + Vector2(53, 15), 47.0, Color(0.08, 0.23, 0.14, 0.98))
		draw_circle(canopy + Vector2(16, 38), 54.0, Color(0.09, 0.25, 0.15, 0.98))
		draw_circle(canopy + Vector2(-6, 6), 7.0, Color(0.67, 0.53, 0.18))
		draw_circle(canopy + Vector2(43, 23), 7.0, Color(0.67, 0.53, 0.18))
	elif current_map == "corridor":
		draw_rect(Rect2(104, 142, 832, 20), Color(0.10, 0.09, 0.08, 0.78))
	elif current_map == "furnace":
		draw_rect(Rect2(118, 168, 329, 18), Color(0.17, 0.09, 0.07, 0.96))


func draw_items() -> void:
	if mode == "black" or mode == "menu":
		return
	for raw_area in config.get("areas", []):
		var item: Dictionary = raw_area
		if String(item.get("map", "")) == current_map and item_is_visible(item):
			draw_area(item)

	for raw_npc in config.get("npcs", []):
		var item: Dictionary = raw_npc
		if String(item.get("map", "")) == current_map and item_is_visible(item):
			draw_npc(item)


func draw_area(item: Dictionary) -> void:
	if item.has("auto_to"):
		return
	var center := item_center(item)
	var near := distance_to_item(item) <= INTERACT_DISTANCE
	var fill := Color(0.17, 0.13, 0.10, 0.96)
	var stroke := Color(0.42, 0.35, 0.27, 1.0)

	if item.has("segment"):
		if near:
			var thickness: float = float(item.get("thickness", 20.0))
			var start := item_segment_start(item)
			var finish := item_segment_end(item)
			draw_line(start, finish, Color(0.05, 0.04, 0.03, 0.34), thickness + 6.0, true)
			draw_line(start, finish, Color(0.88, 0.66, 0.34, 0.95), 2.5, true)
			draw_action_marker(center + Vector2(0, -18))
		return

	var rect := item_rect(item)
	if current_map in ["room", "corridor", "garden", "junction", "office1", "common_office", "office2", "furnace"]:
		stroke = Color(0.74, 0.58, 0.33, 0.30)
		fill = Color(0.05, 0.04, 0.03, 0.0)
		if near:
			stroke = Color(0.88, 0.66, 0.34, 0.95)
			fill = Color(0.05, 0.04, 0.03, 0.34)
			draw_rect(rect, fill)
			draw_action_marker(Vector2(center.x, rect.position.y - 10.0))
		draw_rect(rect, stroke, false, 2.0)
		return

	var kind := String(item.get("kind", "area"))
	if kind == "front":
		fill = Color(0.24, 0.21, 0.16, 0.98)
	elif kind == "office":
		fill = Color(0.20, 0.18, 0.14, 0.98)
	elif kind == "furnace":
		fill = Color(0.22, 0.10, 0.08, 0.98)
	elif kind == "dorm":
		fill = Color(0.13, 0.13, 0.11, 0.98)
	elif kind == "room":
		fill = Color(0.08, 0.075, 0.07, 0.98)

	if near:
		stroke = Color(0.76, 0.60, 0.33, 1.0)
		draw_action_marker(Vector2(center.x, rect.position.y - 10.0))

	draw_rect(rect, fill)
	draw_rect(rect, stroke, false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(10, 27), item["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.91, 0.84, 0.73))


func draw_npc(item: Dictionary) -> void:
	var center := item_center(item)
	var near := player_pos.distance_to(center) <= INTERACT_DISTANCE
	var accent := Color(0.50, 0.42, 0.31)
	if near:
		accent = Color(0.76, 0.60, 0.33)
		draw_action_marker(center + Vector2(0, -60))
	draw_character_silhouette(center, Vector2(0.0, 1.0), 0.0, false, accent)
	if near:
		draw_string(ThemeDB.fallback_font, center + Vector2(-34, -78), item["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.90, 0.84, 0.74))


func draw_action_marker(position: Vector2) -> void:
	draw_circle(position, 12.0, Color(0.07, 0.10, 0.10, 0.95))
	draw_circle(position, 12.0, Color(0.50, 0.76, 0.68, 0.92), false, 2.0)
	draw_string(ThemeDB.fallback_font, position + Vector2(-5, 6), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.90, 0.93, 0.86))


func draw_player() -> void:
	if mode == "black" or mode == "menu":
		return
	if current_map == "room" and bool(flags.get("lying_on_bed", false)):
		draw_lying_player()
		return
	draw_character_silhouette(player_pos, player_facing, player_walk_phase, true, Color(0.64, 0.52, 0.36))
	if bubble_label.visible:
		bubble_label.position = world_to_screen_position(player_pos) + Vector2(-95, -108)


func draw_lying_player() -> void:
	var bed_pos := Vector2(718, 392)
	draw_polygon(
		PackedVector2Array([
			bed_pos + Vector2(-28, -30),
			bed_pos + Vector2(24, -36),
			bed_pos + Vector2(36, 40),
			bed_pos + Vector2(-22, 46)
		]),
		PackedColorArray([
			Color(0.05, 0.055, 0.050, 0.86),
			Color(0.05, 0.055, 0.050, 0.86),
			Color(0.05, 0.055, 0.050, 0.86),
			Color(0.05, 0.055, 0.050, 0.86)
		])
	)
	draw_line(bed_pos + Vector2(-16, -12), bed_pos + Vector2(20, 22), Color(0.15, 0.20, 0.18, 0.82), 13.0)
	draw_circle(bed_pos + Vector2(-20, -30), 12.0, Color(0.08, 0.075, 0.065, 0.98))


func draw_character_silhouette(base: Vector2, facing: Vector2, phase: float, is_player: bool, accent: Color) -> void:
	var moving := player_pos.distance_to(target_pos) > 2.5 if is_player else false
	var stride := sin(phase) if moving else sin(scene_clock * 1.2) * 0.10
	var breathe := sin(scene_clock * 1.7 + phase) * 1.0
	var side := 0.0
	if abs(facing.x) > 0.12:
		side = sign(facing.x)

	draw_polygon(
		PackedVector2Array([
			base + Vector2(-24, 9),
			base + Vector2(0, 2),
			base + Vector2(25, 9),
			base + Vector2(18, 17),
			base + Vector2(-18, 17)
		]),
		PackedColorArray([
			Color(0.0, 0.0, 0.0, 0.30),
			Color(0.0, 0.0, 0.0, 0.24),
			Color(0.0, 0.0, 0.0, 0.30),
			Color(0.0, 0.0, 0.0, 0.20),
			Color(0.0, 0.0, 0.0, 0.20)
		])
	)

	var hip := base + Vector2(0, -13 + breathe)
	var left_foot := base + Vector2(-8 + stride * 7.0, 5 + abs(stride) * 2.0)
	var right_foot := base + Vector2(9 - stride * 7.0, 7 + abs(stride) * 1.5)
	draw_line(hip + Vector2(-6, 0), left_foot, Color(0.055, 0.050, 0.045, 0.98), 5.0)
	draw_line(hip + Vector2(6, 0), right_foot, Color(0.055, 0.050, 0.045, 0.98), 5.0)
	draw_line(left_foot + Vector2(-5, 1), left_foot + Vector2(8, 1), Color(0.035, 0.032, 0.030, 0.98), 3.0)
	draw_line(right_foot + Vector2(-5, 1), right_foot + Vector2(8, 1), Color(0.035, 0.032, 0.030, 0.98), 3.0)

	var coat_color := Color(0.075, 0.070, 0.065, 0.98)
	if is_player and inventory.has("雨衣"):
		coat_color = Color(0.20, 0.045, 0.038, 0.98)
	var top := base + Vector2(side * 2.0, -51 + breathe)
	var shoulder_left := base + Vector2(-17 + side * 2.0, -39 + breathe)
	var shoulder_right := base + Vector2(17 + side * 2.0, -39 + breathe)
	var hem_left := base + Vector2(-21, -7)
	var hem_right := base + Vector2(21, -7)
	draw_polygon(
		PackedVector2Array([top, shoulder_right, hem_right, base + Vector2(4, 1), hem_left, shoulder_left]),
		PackedColorArray([coat_color, coat_color, coat_color, coat_color, coat_color, coat_color])
	)
	draw_line(shoulder_left, hem_left + Vector2(-4, -4), Color(0.035, 0.032, 0.030, 0.95), 5.0)
	draw_line(shoulder_right, hem_right + Vector2(4, -4), Color(0.035, 0.032, 0.030, 0.95), 5.0)
	draw_line(top + Vector2(-2, 9), base + Vector2(0, -7), Color(0.18, 0.17, 0.14, 0.55), 2.0)
	draw_line(shoulder_left + Vector2(3, 3), hem_left + Vector2(7, -2), accent, 1.3)

	var head := base + Vector2(side * 4.0, -64 + breathe)
	draw_circle(head, 12.5, Color(0.095, 0.085, 0.073, 0.98))
	draw_circle(head + Vector2(-4, -5), 7.0, Color(0.040, 0.036, 0.034, 0.98))
	draw_line(head + Vector2(-10, 4), head + Vector2(8, 5), Color(0.03, 0.03, 0.028, 0.70), 3.0)
	if is_player:
		draw_line(head + Vector2(-5, 12), top + Vector2(-4, 0), Color(0.55, 0.45, 0.32, 0.38), 1.5)
	return
	if current_map == "room" and bool(flags.get("lying_on_bed", false)):
		draw_rect(Rect2(Vector2(704, 356), Vector2(28, 92)), Color(0.16, 0.13, 0.10))
		draw_rect(Rect2(Vector2(699, 386), Vector2(38, 60)), Color(0.10, 0.25, 0.24))
		draw_circle(Vector2(718, 341), 14, Color(0.57, 0.47, 0.36))
		draw_string(ThemeDB.fallback_font, Vector2(670, 320), "李谦平", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.82, 0.76, 0.66))
		return
	draw_rect(Rect2(player_pos + Vector2(-20, 9), Vector2(40, 10)), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(player_pos + Vector2(-13, -44), Vector2(26, 44)), Color(0.16, 0.13, 0.10))
	draw_circle(player_pos + Vector2(0, -54), 14, Color(0.57, 0.47, 0.36))
	draw_string(ThemeDB.fallback_font, player_pos + Vector2(-30, -75), "李谦平", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.82, 0.76, 0.66))

	if bubble_label.visible:
		bubble_label.position = world_to_screen_position(player_pos) + Vector2(-95, -108)
