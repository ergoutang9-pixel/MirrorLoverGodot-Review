class_name DialogueManager
extends CanvasLayer

signal dialogue_finished(dialogue_id: StringName)
signal line_changed(text: String)
signal choice_selected(choice_id: StringName)

@export var shot_director: Node

var active := false
var current_dialogue_id := StringName()
var auto_advance := false
var restore_camera_on_finish := true
var typewriter_speed := 38.0

var _panel: PanelContainer
var _avatar: ColorRect
var _name_label: Label
var _text_label: Label
var _choices: VBoxContainer
var _ambient_label: Label
var _lines: Array = []
var _line_index := 0
var _visible_characters := 0.0
var _waiting_for_choice := false
var _auto_wait := 0.0


func _ready() -> void:
	layer = 70
	_build_formal_panel()
	_build_ambient_label()


func begin_dialogue(dialogue_id: StringName, lines: Array, anchor: Node3D, auto_play := false, restore_camera := true) -> void:
	if active:
		finish_dialogue()
	current_dialogue_id = dialogue_id
	_lines = lines
	_line_index = 0
	_visible_characters = 0.0
	_waiting_for_choice = false
	auto_advance = auto_play
	restore_camera_on_finish = restore_camera
	active = true
	_panel.visible = true
	_panel.modulate.a = 0.0
	if shot_director != null:
		shot_director.enter_dialogue(anchor)
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
	_show_line()


func begin_invisible_voice(dialogue_id: StringName, lines: Array, anchor: Node3D, auto_play := false, restore_camera := false) -> void:
	var voice_lines: Array = []
	for line in lines:
		var item: Dictionary = line.duplicate(true)
		item["show_avatar"] = false
		item["show_name"] = false
		item["voice_mode"] = true
		voice_lines.append(item)
	begin_dialogue(dialogue_id, voice_lines, anchor, auto_play, restore_camera)


func show_ambient_bark(text: String, duration := 2.0) -> void:
	_ambient_label.text = text
	_ambient_label.visible = true
	_ambient_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(maxf(duration, 0.2))
	tween.tween_property(_ambient_label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void: _ambient_label.visible = false)


func finish_dialogue() -> void:
	if not active:
		return
	var finished_id := current_dialogue_id
	active = false
	_waiting_for_choice = false
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 0.0, 0.16)
	tween.tween_callback(func() -> void: _panel.visible = false)
	if shot_director != null:
		if restore_camera_on_finish:
			shot_director.exit_dialogue()
		else:
			shot_director.keep_dialogue_camera_for_event()
	dialogue_finished.emit(finished_id)


func _process(delta: float) -> void:
	if not active or _line_index >= _lines.size():
		return
	var line: Dictionary = _lines[_line_index]
	var text := String(line.get("text", ""))
	if _visible_characters < text.length():
		var speed := float(line.get("speed", typewriter_speed))
		_visible_characters = minf(_visible_characters + speed * delta, text.length())
		_text_label.visible_characters = int(_visible_characters)
		return
	if auto_advance:
		_auto_wait -= delta
		if _auto_wait <= 0.0:
			if _waiting_for_choice:
				_choose_first_option()
			else:
				_advance_line()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
		if _line_index < _lines.size():
			var line: Dictionary = _lines[_line_index]
			var text := String(line.get("text", ""))
			if _visible_characters < text.length():
				_visible_characters = text.length()
				_text_label.visible_characters = text.length()
			elif not _waiting_for_choice:
				_advance_line()
		get_viewport().set_input_as_handled()
	elif _waiting_for_choice and key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
		_choose_option_index(key_event.keycode - KEY_1)
		get_viewport().set_input_as_handled()


func _show_line() -> void:
	if _line_index >= _lines.size():
		finish_dialogue()
		return
	var line: Dictionary = _lines[_line_index]
	var text := String(line.get("text", ""))
	var show_avatar := bool(line.get("show_avatar", true))
	var show_name := bool(line.get("show_name", true))
	var voice_mode := bool(line.get("voice_mode", false))
	_avatar.visible = show_avatar
	_avatar.custom_minimum_size.x = 86.0 if show_avatar else 0.0
	_name_label.visible = show_name and not voice_mode
	_name_label.text = String(line.get("speaker", ""))
	_text_label.text = text
	_visible_characters = 0.0
	_text_label.visible_characters = 0
	_text_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.80, 0.92) if voice_mode else Color(0.92, 0.92, 0.88))
	_clear_choices()
	var choices: Array = line.get("choices", [])
	_waiting_for_choice = not choices.is_empty()
	if _waiting_for_choice:
		_add_choices(choices)
	_auto_wait = float(line.get("hold", 0.9 if not _waiting_for_choice else 0.35))
	line_changed.emit(text)


func _advance_line() -> void:
	_line_index += 1
	_show_line()


func _add_choices(choices: Array) -> void:
	for index in range(choices.size()):
		var choice: Dictionary = choices[index]
		var button := Button.new()
		button.text = String(choice.get("text", "Option %d" % (index + 1)))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_choose_option_index.bind(index))
		_choices.add_child(button)


func _choose_first_option() -> void:
	_choose_option_index(0)


func _choose_option_index(index: int) -> void:
	var line: Dictionary = _lines[_line_index] if _line_index < _lines.size() else {}
	var choices: Array = line.get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	choice_selected.emit(StringName(String(choice.get("id", "choice_%d" % index))))
	_waiting_for_choice = false
	_advance_line()


func _clear_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()


func _build_formal_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "DialoguePanel"
	_panel.visible = false
	_panel.modulate.a = 0.0
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.anchor_top = 0.72
	_panel.offset_left = 34.0
	_panel.offset_right = -34.0
	_panel.offset_bottom = -28.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.045, 0.045, 0.86)
	style.border_color = Color(0.34, 0.35, 0.31, 0.82)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var row := HBoxContainer.new()
	row.name = "DialogueRow"
	row.add_theme_constant_override("separation", 16)
	_panel.add_child(row)

	_avatar = ColorRect.new()
	_avatar.name = "Portrait"
	_avatar.custom_minimum_size = Vector2(86.0, 96.0)
	_avatar.color = Color(0.30, 0.32, 0.30, 0.94)
	row.add_child(_avatar)

	var body := VBoxContainer.new()
	body.name = "DialogueBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)

	_name_label = Label.new()
	_name_label.name = "SpeakerName"
	_name_label.add_theme_font_size_override("font_size", 17)
	_name_label.add_theme_color_override("font_color", Color(0.78, 0.80, 0.72))
	body.add_child(_name_label)

	_text_label = Label.new()
	_text_label.name = "DialogueText"
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 22)
	_text_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.88))
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_text_label)

	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.add_theme_constant_override("separation", 4)
	body.add_child(_choices)


func _build_ambient_label() -> void:
	_ambient_label = Label.new()
	_ambient_label.name = "AmbientBark"
	_ambient_label.visible = false
	_ambient_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ambient_label.add_theme_font_size_override("font_size", 18)
	_ambient_label.add_theme_color_override("font_color", Color(0.86, 0.86, 0.80))
	_ambient_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_ambient_label.add_theme_constant_override("shadow_offset_x", 1)
	_ambient_label.add_theme_constant_override("shadow_offset_y", 1)
	_ambient_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_ambient_label.offset_top = 54.0
	_ambient_label.offset_left = 160.0
	_ambient_label.offset_right = -160.0
	add_child(_ambient_label)
