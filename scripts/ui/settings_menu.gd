extends Control

signal closed

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/ui/buttons/pause-menu.png")
const CLOSE_TEXTURE: Texture2D = preload("res://assets/sprites/ui/buttons/close.png")
const CLOSE_PRESSED: Texture2D = preload("res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/btn_close_pressed.png")
const PIXEL_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const DESIGN_SIZE := Vector2(480.0, 270.0)

var _panel: Sprite2D
var _close_icon: Sprite2D
var _close_button: Button
var _music_value: Label
var _sfx_value: Label
var _opacity_value: Label
var _size_value: Label
var _music_slider: HSlider
var _sfx_slider: HSlider
var _opacity_slider: HSlider
var _size_slider: HSlider
var _layout_items: Array[Dictionary] = []
var _base_scale := 1.0
var _closing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()
	modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.025, 0.03, 0.055, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	_panel = Sprite2D.new()
	_panel.name = "SettingsPanelArt"
	_panel.texture = PANEL_TEXTURE
	_panel.position = DESIGN_SIZE * 0.5
	_panel.scale = Vector2(0.68, 0.68)
	add_child(_panel)

	_add_label("SETTINGS", Rect2(130.0, 34.0, 220.0, 22.0), 9, HORIZONTAL_ALIGNMENT_CENTER)
	_add_label("AUDIO", Rect2(99.0, 65.0, 282.0, 14.0), 5, HORIZONTAL_ALIGNMENT_LEFT, Color("#a4e7e5"))

	_add_label("MUSIC", Rect2(99.0, 83.0, 68.0, 16.0), 5)
	_music_slider = _add_slider(Rect2(166.0, 80.0, 157.0, 20.0), GameAudio.get_music_volume() * 100.0)
	_music_slider.value_changed.connect(_on_music_volume_changed)
	_music_value = _add_value_label(Rect2(333.0, 83.0, 48.0, 16.0))

	_add_label("SFX", Rect2(99.0, 111.0, 68.0, 16.0), 5)
	_sfx_slider = _add_slider(Rect2(166.0, 108.0, 157.0, 20.0), GameAudio.get_sfx_volume() * 100.0)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_sfx_value = _add_value_label(Rect2(333.0, 111.0, 48.0, 16.0))

	_add_label("MOBILE CONTROLS", Rect2(99.0, 139.0, 282.0, 14.0), 5, HORIZONTAL_ALIGNMENT_LEFT, Color("#a4e7e5"))
	_add_label("HUD OPACITY", Rect2(99.0, 158.0, 68.0, 16.0), 4)
	_opacity_slider = _add_slider(Rect2(166.0, 155.0, 157.0, 20.0), GameSettings.controls_opacity * 100.0)
	_opacity_slider.min_value = 25.0
	_opacity_slider.value_changed.connect(_on_opacity_changed)
	_opacity_value = _add_value_label(Rect2(333.0, 158.0, 48.0, 16.0))

	_add_label("HUD SIZE", Rect2(99.0, 184.0, 68.0, 16.0), 4)
	_size_slider = _add_slider(Rect2(166.0, 181.0, 157.0, 20.0), GameSettings.controls_scale * 100.0)
	_size_slider.min_value = 75.0
	_size_slider.max_value = 125.0
	_size_slider.value_changed.connect(_on_size_changed)
	_size_value = _add_value_label(Rect2(333.0, 184.0, 48.0, 16.0))

	var reset_button := _add_button("RESET", Rect2(198.0, 211.0, 84.0, 24.0))
	reset_button.pressed.connect(_reset_settings)

	_close_icon = Sprite2D.new()
	_close_icon.name = "CloseIcon"
	_close_icon.texture = CLOSE_TEXTURE
	add_child(_close_icon)
	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.flat = true
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_button.modulate.a = 0.0
	_close_button.pressed.connect(GameAudio.play_click)
	_close_button.pressed.connect(_close)
	_close_button.button_down.connect(func(): _close_icon.texture = CLOSE_PRESSED)
	_close_button.button_up.connect(func(): _close_icon.texture = CLOSE_TEXTURE)
	add_child(_close_button)
	_add_layout_item(_close_button, Vector2(359.0, 30.0), Vector2(30.0, 30.0))

	_refresh_values()


func _add_label(text: String, rect: Rect2, font_size: int, alignment := HORIZONTAL_ALIGNMENT_LEFT, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#24283f"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	_add_layout_item(label, rect.position, rect.size)
	return label


func _add_value_label(rect: Rect2) -> Label:
	return _add_label("100%", rect, 4, HORIZONTAL_ALIGNMENT_RIGHT, Color("#e3e0f2"))


func _add_slider(rect: Rect2, starting_value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = starting_value
	slider.focus_mode = Control.FOCUS_NONE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#343950")
	track.border_color = Color("#24283e")
	track.set_border_width_all(1)
	track.set_content_margin_all(1.0)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#70c6c5")
	fill.set_content_margin_all(1.0)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	add_child(slider)
	_add_layout_item(slider, rect.position, rect.size)
	return slider


func _add_button(text: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", PIXEL_FONT)
	button.add_theme_font_size_override("font_size", 4)
	var normal := _button_style(Color("#5f668d"), Color("#25283d"))
	var hover := _button_style(Color("#717ba7"), Color("#d2c8ea"))
	var pressed := _button_style(Color("#424968"), Color("#24283d"))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal)
	add_child(button)
	_add_layout_item(button, rect.position, rect.size)
	return button


func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(2)
	style.set_content_margin_all(3.0)
	return style


func _add_layout_item(control: Control, position: Vector2, size: Vector2) -> void:
	_layout_items.append({"node": control, "position": position, "size": size})


func _apply_layout() -> void:
	var viewport_size := get_viewport_rect().size
	_base_scale = minf(1.0, minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
	var content_offset := (viewport_size - DESIGN_SIZE * _base_scale) * 0.5
	_panel.position = content_offset + DESIGN_SIZE * 0.5 * _base_scale
	_panel.scale = Vector2.ONE * (0.68 * _base_scale)
	_close_icon.position = content_offset + Vector2(374.0, 45.0) * _base_scale
	_close_icon.scale = Vector2.ONE * (1.6 * _base_scale)
	for item in _layout_items:
		var control: Control = item["node"]
		var base_position: Vector2 = item["position"]
		var base_size: Vector2 = item["size"]
		control.position = content_offset + base_position * _base_scale
		control.size = base_size
		control.scale = Vector2.ONE * _base_scale


func _refresh_values() -> void:
	_music_value.text = "%d%%" % roundi(GameAudio.get_music_volume() * 100.0)
	_sfx_value.text = "%d%%" % roundi(GameAudio.get_sfx_volume() * 100.0)
	_opacity_value.text = "%d%%" % roundi(GameSettings.controls_opacity * 100.0)
	_size_value.text = "%d%%" % roundi(GameSettings.controls_scale * 100.0)


func _on_music_volume_changed(value: float) -> void:
	GameAudio.set_music_volume(value / 100.0)
	_music_value.text = "%d%%" % roundi(value)


func _on_sfx_volume_changed(value: float) -> void:
	GameAudio.set_sfx_volume(value / 100.0)
	_sfx_value.text = "%d%%" % roundi(value)


func _on_opacity_changed(value: float) -> void:
	GameSettings.set_controls_opacity(value / 100.0)
	_opacity_value.text = "%d%%" % roundi(value)


func _on_size_changed(value: float) -> void:
	GameSettings.set_controls_scale(value / 100.0)
	_size_value.text = "%d%%" % roundi(value)


func _reset_settings() -> void:
	GameSettings.reset_defaults()
	GameAudio.set_music_volume(GameSettings.music_volume)
	GameAudio.set_sfx_volume(GameSettings.sfx_volume)
	GameAudio.set_music_muted(GameSettings.music_muted)
	_music_slider.value = GameAudio.get_music_volume() * 100.0
	_sfx_slider.value = GameAudio.get_sfx_volume() * 100.0
	_opacity_slider.value = GameSettings.controls_opacity * 100.0
	_size_slider.value = GameSettings.controls_scale * 100.0
	_refresh_values()
	GameAudio.play_click()


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	await tween.finished
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()
