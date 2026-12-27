extends Control

signal closed

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/ui/buttons/pause-menu.png")
const CLOSE_TEXTURE: Texture2D = preload("res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/128px/btn_close_pressed.png")
const PIXEL_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const START_BUTTON: Texture2D = preload("res://assets/sprites/ui/main menu/play.png")
const CONTINUE_BUTTON: Texture2D = preload("res://assets/sprites/ui/main menu/continue.png")
const SETTINGS_BUTTON: Texture2D = preload("res://assets/sprites/ui/main menu/settings.png")
const QUIT_BUTTON: Texture2D = preload("res://assets/sprites/ui/main menu/quitgame.png")
const INFO_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/info.png")
const JOYSTICK_BUTTON: Texture2D = preload("res://assets/sprites/ui/joystick.png")
const JUMP_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/jump.png")
const DASH_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/dash.png")
const ATTACK_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/attack.png")
const HEAL_BUTTON: Texture2D = preload("res://assets/sprites/ui/healthbar/healthbar_frame.png")
const INTERACT_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/pixel-interact-button.svg")
const PAUSE_BUTTON: Texture2D = preload("res://assets/sprites/ui/buttons/pause.png")
const DESIGN_SIZE := Vector2(480.0, 270.0)

var _panel: Sprite2D
var _close_icon: Sprite2D
var _page_title: Label
var _page_counter: Label
var _page_root: Control
var _previous_button: Button
var _next_button: Button
var _close_button: Button
var _base_scale := 1.0
var _page := 0
var _closing := false
var _close_pressed := false
var _layout_items: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shell()
	_build_page_content()
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()
	modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)


func _build_shell() -> void:
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.025, 0.03, 0.055, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	_panel = Sprite2D.new()
	_panel.texture = PANEL_TEXTURE
	add_child(_panel)

	_page_title = _add_label("HOW TO PLAY", Rect2(110.0, 34.0, 260.0, 22.0), 9, HORIZONTAL_ALIGNMENT_CENTER)
	_page_root = Control.new()
	_page_root.name = "GuidePage"
	add_child(_page_root)
	_page_root.position = Vector2(78.0, 62.0)
	_page_root.size = Vector2(324.0, 150.0)
	_add_layout_item(_page_root, Vector2(78.0, 62.0), Vector2(324.0, 150.0))

	_page_counter = _add_label("1 / 2", Rect2(206.0, 218.0, 68.0, 13.0), 6, HORIZONTAL_ALIGNMENT_CENTER, Color("#bafff1"))

	_close_icon = Sprite2D.new()
	_close_icon.texture = CLOSE_TEXTURE
	add_child(_close_icon)
	_close_button = _new_button()
	_close_button.name = "CloseButton"
	_close_button.pressed.connect(GameAudio.play_click)
	_close_button.pressed.connect(_close)
	_close_button.button_down.connect(_set_close_pressed.bind(true))
	_close_button.button_up.connect(_set_close_pressed.bind(false))
	add_child(_close_button)
	_add_layout_item(_close_button, Vector2(359.0, 30.0), Vector2(30.0, 30.0))

	_previous_button = _make_nav_button("BACK", Vector2(97.0, 213.0), Vector2(74.0, 24.0))
	_previous_button.pressed.connect(_show_menu_page)
	_next_button = _make_nav_button("NEXT", Vector2(309.0, 213.0), Vector2(74.0, 24.0))
	_next_button.pressed.connect(_show_controls_page)


func _build_page_content() -> void:
	_show_menu_page()


func _show_menu_page() -> void:
	_page = 0
	_page_title.text = "HOW TO PLAY"
	_page_counter.text = "1 / 2"
	_previous_button.visible = false
	_next_button.text = "NEXT"
	_next_button.visible = true
	if _next_button.pressed.is_connected(_close):
		_next_button.pressed.disconnect(_close)
	if not _next_button.pressed.is_connected(_show_controls_page):
		_next_button.pressed.connect(_show_controls_page)
	_clear_page_rows()
	_add_section_title("MAIN MENU", 0.0)
	_add_guide_row("START", "Mulai petualangan baru (Lantai 1).", 17.0, START_BUTTON, true)
	_add_guide_row("CONTINUE", "Lanjutkan dari save terakhir.", 38.0, CONTINUE_BUTTON, true)
	_add_guide_row("SETTINGS", "Atur musik, efek suara, kontrol HP.", 59.0, SETTINGS_BUTTON, true)
	_add_guide_row("QUIT", "Keluar dari game.", 80.0, QUIT_BUTTON, true)
	_add_guide_row("INFO", "Buka panduan tombol.", 101.0, INFO_BUTTON)
	_add_guide_row("TIP", "Dash bantu menghindari serangan.", 122.0, DASH_BUTTON)


func _show_controls_page() -> void:
	_page = 1
	_page_title.text = "HOW TO PLAY"
	_page_counter.text = "2 / 2"
	_previous_button.visible = true
	_next_button.text = "DONE"
	_next_button.visible = true
	if _next_button.pressed.is_connected(_show_controls_page):
		_next_button.pressed.disconnect(_show_controls_page)
	if not _next_button.pressed.is_connected(_close):
		_next_button.pressed.connect(_close)
	_clear_page_rows()
	_add_section_title("IN GAME", 0.0)
	_add_guide_row("MOVE", "Joystick atau A / D / panah.", 14.0, JOYSTICK_BUTTON)
	_add_guide_row("JUMP", "Lompat / W / Space.", 33.0, JUMP_BUTTON)
	_add_guide_row("DASH", "Hindar / Shift / K.", 52.0, DASH_BUTTON)
	_add_guide_row("ATTACK", "Serang dengan pedang / X.", 71.0, ATTACK_BUTTON)
	_add_guide_row("HEAL", "Tap HP bar / E (butuh 1 energy).", 90.0, HEAL_BUTTON)
	_add_guide_row("INTERACT", "Dekati objek, tekan F / tombol aksi.", 109.0, INTERACT_BUTTON)
	_add_guide_row("PAUSE", "Buka menu jeda / Esc.", 128.0, PAUSE_BUTTON)


func _add_section_title(text: String, y: float) -> void:
	var label := _new_label(text, 7, HORIZONTAL_ALIGNMENT_LEFT, Color("#bafff1"))
	label.position = Vector2(5.0, y)
	label.size = Vector2(310.0, 15.0)
	_page_root.add_child(label)


func _add_guide_row(action: String, description: String, y: float, icon: Texture2D, wide_icon := false) -> void:
	var card := ColorRect.new()
	card.color = Color("#50577f")
	card.position = Vector2(0.0, y)
	card.size = Vector2(324.0, 19.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.add_child(card)

	var accent := ColorRect.new()
	accent.color = Color("#a4e7e5")
	accent.position = Vector2(0.0, y)
	accent.size = Vector2(2.0, 19.0)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.add_child(accent)

	var icon_rect := TextureRect.new()
	icon_rect.texture = icon
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wide_icon:
		icon_rect.position = Vector2(5.0, y + 2.0)
		icon_rect.size = Vector2(58.0, 15.0)
	else:
		icon_rect.position = Vector2(5.0, y + 1.0)
		icon_rect.size = Vector2(17.0, 17.0)
	_page_root.add_child(icon_rect)

	var action_label := _new_label(action, 6, HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)
	var description_label := _new_label(description, 6, HORIZONTAL_ALIGNMENT_LEFT, Color("#f3f0ff"))
	if wide_icon:
		description_label.position = Vector2(70.0, y + 1.0)
		description_label.size = Vector2(248.0, 17.0)
	else:
		action_label.position = Vector2(27.0, y + 1.0)
		action_label.size = Vector2(65.0, 17.0)
		description_label.position = Vector2(96.0, y + 1.0)
		description_label.size = Vector2(222.0, 17.0)
		_page_root.add_child(action_label)
	_page_root.add_child(description_label)


func _clear_page_rows() -> void:
	for child in _page_root.get_children():
		child.queue_free()


func _make_nav_button(text: String, position: Vector2, size: Vector2) -> Button:
	var button := _new_button()
	button.text = text
	button.add_theme_font_size_override("font_size", 6)
	button.position = position
	button.size = size
	var normal := _button_style(Color("#5f668d"), Color("#25283d"))
	var hover := _button_style(Color("#717ba7"), Color("#d2c8ea"))
	var pressed := _button_style(Color("#424968"), Color("#24283d"))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal)
	button.pressed.connect(GameAudio.play_click)
	add_child(button)
	_add_layout_item(button, position, size)
	return button


func _new_button() -> Button:
	var button := Button.new()
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", PIXEL_FONT)
	button.add_theme_color_override("font_color", Color("#eee9ff"))
	return button


func _new_label(text: String, font_size: int, alignment: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#29304d"))
	label.add_theme_constant_override("outline_size", 1)
	return label


func _add_label(text: String, rect: Rect2, font_size: int, alignment: int, color := Color.WHITE) -> Label:
	var label := _new_label(text, font_size, alignment, color)
	add_child(label)
	_add_layout_item(label, rect.position, rect.size)
	return label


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
	_panel.scale = Vector2.ONE * (0.7 * _base_scale)
	_close_icon.position = content_offset + Vector2(374.0, 45.0 + (1.0 if _close_pressed else 0.0)) * _base_scale
	_close_icon.scale = Vector2.ONE * ((0.19 if _close_pressed else 0.22) * _base_scale)
	for item in _layout_items:
		var control: Control = item["node"]
		var base_position: Vector2 = item["position"]
		var base_size: Vector2 = item["size"]
		control.position = content_offset + base_position * _base_scale
		control.size = base_size
		control.scale = Vector2.ONE * _base_scale


func _set_close_pressed(pressed: bool) -> void:
	_close_pressed = pressed
	_apply_layout()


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
