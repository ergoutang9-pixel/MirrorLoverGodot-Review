class_name TransitionOverlay
extends CanvasLayer

var _black: ColorRect
var _caption: Label
var _tween: Tween


func _ready() -> void:
	layer = 90
	_black = ColorRect.new()
	_black.name = "BlackOverlay"
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	_caption = Label.new()
	_caption.name = "BlackCaption"
	_caption.visible = false
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 26)
	_caption.add_theme_color_override("font_color", Color(0.88, 0.88, 0.84))
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_caption)


func fade_to_black(duration := 0.25) -> void:
	await _fade_to(1.0, duration)


func fade_from_black(duration := 0.35) -> void:
	await _fade_to(0.0, duration)
	_caption.visible = false


func dip_to_black(fade_out := 0.22, hold := 0.08, fade_in := 0.32) -> void:
	await fade_to_black(fade_out)
	if hold > 0.0:
		await get_tree().create_timer(hold).timeout
	await fade_from_black(fade_in)


func flash_black(duration := 0.08) -> void:
	cancel_and_restore(false)
	_black.color.a = 1.0
	await get_tree().create_timer(maxf(duration, 0.01)).timeout
	await fade_from_black(0.18)


func show_black_caption(text: String) -> void:
	_caption.text = text
	_caption.visible = text.strip_edges() != ""


func cancel_and_restore(visible_black := false) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_black.color.a = 1.0 if visible_black else 0.0
	if not visible_black:
		_caption.visible = false


func is_black() -> bool:
	return _black != null and _black.color.a >= 0.985


func alpha() -> float:
	return _black.color.a if _black != null else 0.0


func _fade_to(target_alpha: float, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_black, "color:a", clampf(target_alpha, 0.0, 1.0), maxf(duration, 0.001))
	await _tween.finished
	_tween = null
