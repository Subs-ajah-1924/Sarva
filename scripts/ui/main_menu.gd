extends Control

const PRESSED_SPRITE := preload("res://scripts/ui/pressed_sprite.gd")
const PLAY_PRESSED := preload("res://assets/sprites/ui/main menu/play_pressed.png")
const SETTINGS_PRESSED := preload("res://assets/sprites/ui/main menu/settings_pressed.png")
const CONTINUE_PRESSED := preload("res://assets/sprites/ui/main menu/continue_pressed.png")
const QUIT_PRESSED := preload("res://assets/sprites/ui/main menu/quitgame_pressed.png")
const INFO_PRESSED := preload("res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/btn_info_pressed.png")

const BOB_AMPLITUDE := 1.5
const BOB_SPEED := 2.2
const SHADOW_LAG := 0.55
const REVEAL_DELAY := 0.35
const REVEAL_DURATION := 0.55
const DESIGN_SIZE := Vector2(480.0, 270.0)
const MOBILE_SAFE_MARGIN := 16.0
const QUIT_CONFIRMATION := preload("res://scenes/ui/sure-quit.tscn")
const SETTINGS_MENU := preload("res://scenes/ui/settings_menu.tscn")
const HOW_TO_PLAY := preload("res://scenes/ui/how_to_play.tscn")

@onready var title: Label = $Sarva
@onready var title_shadow: Label = $TitleShadow
@onready var start_button: Button = $StartButton
@onready var animated_icon: AnimatedSprite2D = $Bgbiru/Icon
@onready var menu_character: AnimatedSprite2D = $Bgbiru/Char
@onready var info_sprite: Sprite2D = $Bgbiru/Info
@onready var settings_sprite: Sprite2D = $Bgbiru/Settings
@onready var settings_label: Label = $SettingsLabel
@onready var continue_sprite: Sprite2D = $Bgbiru/Continue
@onready var continue_label: Label = $Label2
@onready var quit_sprite: Sprite2D = $Bgbiru/Quitgame

var _title_origin := Vector2.ZERO
var _shadow_origin := Vector2.ZERO
var _base_layout: Dictionary = {}
var _quit_confirmation: Control
var _continue_button: Button
var _settings_button: Button
var _settings_panel: Control
var _info_button: Button
var _help_panel: Control


func _ready() -> void:
	PRESSED_SPRITE.bind(start_button, $Bgbiru/Play, PLAY_PRESSED, $"Start Game")
	start_button.pressed.connect(GameAudio.play_click)
	start_button.pressed.connect(_start_game)
	_create_info_button()
	_create_settings_button()
	_create_continue_button()
	_create_quit_button()
	animated_icon.play("default")
	menu_character.play("default")
	for child in get_children():
		if child is Control:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
		elif child is Node2D:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_apply_responsive_layout()
	_title_origin = title.position
	_shadow_origin = title_shadow.position

	var character_count := title.text.length()
	title.visible_characters = 0
	title_shadow.visible_characters = 0

	var reveal := create_tween()
	reveal.tween_interval(REVEAL_DELAY)
	reveal.tween_property(title, "visible_characters", character_count, REVEAL_DURATION).set_trans(Tween.TRANS_LINEAR)
	reveal.parallel().tween_property(title_shadow, "visible_characters", character_count, REVEAL_DURATION).set_trans(Tween.TRANS_LINEAR)


func _on_viewport_size_changed() -> void:
	_apply_responsive_layout()
	_title_origin = title.position
	_shadow_origin = title_shadow.position


func _apply_responsive_layout() -> void:
	var viewport_size := size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = get_viewport_rect().size
	var safe_margin := MOBILE_SAFE_MARGIN if OS.has_feature("mobile") else 0.0
	var available_width := maxf(viewport_size.x - safe_margin * 2.0, 1.0)
	var layout_scale := minf(1.0, minf(available_width / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
	var content_size := DESIGN_SIZE * layout_scale
	var content_offset := (viewport_size - content_size) * 0.5
	for child in _base_layout:
		var layout: Dictionary = _base_layout[child]
		var original_position: Vector2 = layout["position"]
		var original_scale: Vector2 = layout["scale"]
		if child is Control:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale
		elif child is Node2D:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale


func _start_game() -> void:
	start_button.disabled = true
	var error: Error = await LoadingTransition.change_scene("res://scenes/levels/level_1.tscn")
	if error != OK:
		start_button.disabled = false
		push_error("Gagal membuka Level 1: %s" % error_string(error))


func _create_continue_button() -> void:
	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.flat = true
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_continue_button.modulate.a = 0.0
	var to_menu := get_global_transform_with_canvas().affine_inverse() * continue_sprite.get_global_transform_with_canvas()
	var hit_rect := (to_menu * continue_sprite.get_rect()).grow(2.0)
	_continue_button.position = hit_rect.position
	_continue_button.size = hit_rect.size
	_continue_button.pressed.connect(GameAudio.play_click)
	_continue_button.pressed.connect(_continue_game)
	PRESSED_SPRITE.bind(_continue_button, continue_sprite, CONTINUE_PRESSED, continue_label)
	add_child(_continue_button)
	_set_continue_visible(SaveManager.has_save())


func _create_settings_button() -> void:
	_settings_button = Button.new()
	_settings_button.name = "SettingsButton"
	_settings_button.flat = true
	_settings_button.focus_mode = Control.FOCUS_NONE
	_settings_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_settings_button.modulate.a = 0.0
	var to_menu := get_global_transform_with_canvas().affine_inverse() * settings_sprite.get_global_transform_with_canvas()
	var icon_rect := to_menu * settings_sprite.get_rect()
	var label_transform := get_global_transform_with_canvas().affine_inverse() * settings_label.get_global_transform_with_canvas()
	var hit_rect := icon_rect.merge(label_transform * settings_label.get_rect()).grow(2.0)
	_settings_button.position = hit_rect.position
	_settings_button.size = hit_rect.size
	_settings_button.pressed.connect(GameAudio.play_click)
	_settings_button.pressed.connect(_open_settings_menu)
	PRESSED_SPRITE.bind(_settings_button, settings_sprite, SETTINGS_PRESSED, settings_label)
	add_child(_settings_button)


func _create_info_button() -> void:
	_info_button = Button.new()
	_info_button.name = "HowToPlayButton"
	_info_button.flat = true
	_info_button.focus_mode = Control.FOCUS_NONE
	_info_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_info_button.modulate.a = 0.0
	var to_menu := get_global_transform_with_canvas().affine_inverse() * info_sprite.get_global_transform_with_canvas()
	var hit_rect := (to_menu * info_sprite.get_rect()).grow(5.0)
	_info_button.position = hit_rect.position
	_info_button.size = hit_rect.size
	_info_button.pressed.connect(GameAudio.play_click)
	_info_button.pressed.connect(_open_how_to_play)
	PRESSED_SPRITE.bind(_info_button, info_sprite, INFO_PRESSED)
	add_child(_info_button)


func _open_settings_menu() -> void:
	if is_instance_valid(_settings_panel):
		return
	_settings_panel = SETTINGS_MENU.instantiate() as Control
	_settings_panel.closed.connect(_on_settings_closed)
	add_child(_settings_panel)


func _on_settings_closed() -> void:
	_settings_panel = null


func _open_how_to_play() -> void:
	if is_instance_valid(_help_panel):
		return
	_help_panel = HOW_TO_PLAY.instantiate() as Control
	_help_panel.closed.connect(_on_how_to_play_closed)
	add_child(_help_panel)


func _on_how_to_play_closed() -> void:
	_help_panel = null


func _set_continue_visible(should_show: bool) -> void:
	continue_sprite.visible = should_show
	continue_label.visible = should_show
	if is_instance_valid(_continue_button):
		_continue_button.visible = should_show


func _continue_game() -> void:
	var scene_path := SaveManager.get_saved_scene_path()
	if scene_path.is_empty():
		_set_continue_visible(false)
		return
	_continue_button.disabled = true
	var error: Error = await LoadingTransition.change_scene(scene_path)
	if error != OK:
		_continue_button.disabled = false
		push_error("Gagal melanjutkan permainan: %s" % error_string(error))


func _create_quit_button() -> void:
	var button := Button.new()
	button.name = "QuitButton"
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var to_menu := get_global_transform_with_canvas().affine_inverse() * quit_sprite.get_global_transform_with_canvas()
	var hit_rect := (to_menu * quit_sprite.get_rect()).grow(2.0)
	button.position = hit_rect.position
	button.size = hit_rect.size
	button.pressed.connect(GameAudio.play_click)
	button.pressed.connect(_show_quit_confirmation)
	PRESSED_SPRITE.bind(button, quit_sprite, QUIT_PRESSED, $Label)
	add_child(button)


func _show_quit_confirmation() -> void:
	if is_instance_valid(_quit_confirmation):
		return
	_quit_confirmation = QUIT_CONFIRMATION.instantiate() as Control
	_quit_confirmation.confirmed.connect(_confirm_quit)
	_quit_confirmation.cancelled.connect(_cancel_quit)
	add_child(_quit_confirmation)


func _cancel_quit() -> void:
	if is_instance_valid(_quit_confirmation):
		_quit_confirmation.queue_free()
	_quit_confirmation = null


func _confirm_quit() -> void:
	get_tree().quit()


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0

	var bob := sin(time * BOB_SPEED) * BOB_AMPLITUDE
	title.position = _title_origin + Vector2(0.0, bob)

	var shadow_bob := sin(time * BOB_SPEED - SHADOW_LAG) * BOB_AMPLITUDE
	title_shadow.position = _shadow_origin + Vector2(0.0, shadow_bob)
