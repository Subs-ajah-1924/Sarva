extends Control

const PRESSED_SPRITE := preload("res://scripts/ui/pressed_sprite.gd")
const PLAY_PRESSED := preload("res://assets/sprites/ui/main menu/play_pressed.png")
const QUIT_PRESSED := preload("res://assets/sprites/ui/main menu/quitgame_pressed.png")

const BOB_AMPLITUDE := 1.5
const BOB_SPEED := 2.2
const SHADOW_LAG := 0.55
const REVEAL_DELAY := 0.35
const REVEAL_DURATION := 0.55
const DESIGN_SIZE := Vector2(480.0, 270.0)
const MOBILE_SAFE_MARGIN := 16.0
const QUIT_CONFIRMATION := preload("res://scenes/ui/sure-quit.tscn")

@onready var title: Label = $Sarva
@onready var title_shadow: Label = $TitleShadow
@onready var start_button: Button = $StartButton
@onready var animated_icon: AnimatedSprite2D = $Bgbiru/Icon
@onready var menu_character: AnimatedSprite2D = $Bgbiru/Char
@onready var quit_sprite: Sprite2D = $Bgbiru/Quitgame

var _title_origin := Vector2.ZERO
var _shadow_origin := Vector2.ZERO
var _base_layout: Dictionary = {}
var _quit_confirmation: Control


func _ready() -> void:
	PRESSED_SPRITE.bind(start_button, $Bgbiru/Play, PLAY_PRESSED, $"Start Game")
	start_button.pressed.connect(GameAudio.play_click)
	start_button.pressed.connect(_start_game)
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
	var error := get_tree().change_scene_to_file("res://scenes/levels/level_1.tscn")
	if error != OK:
		start_button.disabled = false
		push_error("Gagal membuka Level 1: %s" % error_string(error))


func _create_quit_button() -> void:
	var button := Button.new()
	button.name = "QuitButton"
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var to_menu := get_global_transform_with_canvas().affine_inverse() * quit_sprite.get_global_transform_with_canvas()
	var hit_rect := (to_menu * quit_sprite.get_rect()).grow(8.0)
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
