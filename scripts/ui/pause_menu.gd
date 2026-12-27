extends Control

const PRESSED_SPRITE := preload("res://scripts/ui/pressed_sprite.gd")
const PRESSED_PATH := "res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/"

const OPEN_DURATION := 0.18
const CLOSED_SCALE := Vector2(0.92, 0.92)
const DESIGN_SIZE := Vector2(480.0, 270.0)
const DESIGN_ORIGIN := Vector2(158.0, 78.0)
const MOBILE_SAFE_MARGIN := 16.0
const RESTART_CONFIRMATION := preload("res://scenes/ui/sure-restart.tscn")
const QUIT_CONFIRMATION := preload("res://scenes/ui/sure-quit.tscn")

var _transitioning := false
var _confirmation: Control
var _base_layout: Dictionary = {}

@onready var close_button: Button = $CloseButton
@onready var restart_button: Button = $RestartButton
@onready var exit_button: Button = $ExitButton


func _ready() -> void:
	PRESSED_SPRITE.bind(close_button, $PauseMenu/Close, preload(PRESSED_PATH + "btn_close_pressed.png"))
	PRESSED_SPRITE.bind(restart_button, $PauseMenu/Restart, preload(PRESSED_PATH + "btn_restart_pressed.png"), $restart)
	PRESSED_SPRITE.bind(exit_button, $PauseMenu/Exit, preload(PRESSED_PATH + "btn_exit_pressed.png"), $quit)
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	add_to_group("pause_menu")
	close_button.pressed.connect(GameAudio.play_click)
	restart_button.pressed.connect(GameAudio.play_click)
	exit_button.pressed.connect(GameAudio.play_click)
	close_button.pressed.connect(close_menu)
	restart_button.pressed.connect(_show_restart_confirmation)
	exit_button.pressed.connect(_show_quit_confirmation)
	for child in get_children():
		if child is Control:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
		elif child is Node2D:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_apply_responsive_layout()
	hide()


func _on_viewport_size_changed() -> void:
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var viewport_size := size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = get_viewport_rect().size
	var safe_margin := MOBILE_SAFE_MARGIN if OS.has_feature("mobile") else 0.0
	var available_width := maxf(viewport_size.x - safe_margin * 2.0, 1.0)
	var layout_scale := minf(1.0, minf(available_width / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
	var content_offset := (viewport_size - DESIGN_SIZE * layout_scale) * 0.5
	for child in _base_layout:
		var layout: Dictionary = _base_layout[child]
		var original_position: Vector2 = layout["position"] + DESIGN_ORIGIN
		var original_scale: Vector2 = layout["scale"]
		if child is Control:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale
		elif child is Node2D:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale


func open_menu() -> void:
	if visible or _transitioning:
		return
	get_tree().paused = true
	visible = true
	scale = CLOSED_SCALE
	modulate.a = 0.0
	pivot_offset = size * 0.5
	_transitioning = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, OPEN_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, OPEN_DURATION).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func(): _transitioning = false)


func close_menu() -> void:
	if not visible or _transitioning:
		return
	_transitioning = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", CLOSED_SCALE, OPEN_DURATION * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, OPEN_DURATION * 0.8).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	_transitioning = false
	get_tree().paused = false


func _show_restart_confirmation() -> void:
	_show_confirmation(RESTART_CONFIRMATION, _confirm_restart)


func _show_quit_confirmation() -> void:
	_show_confirmation(QUIT_CONFIRMATION, _confirm_quit)


func _show_confirmation(scene: PackedScene, confirm_action: Callable) -> void:
	if _transitioning or is_instance_valid(_confirmation):
		return
	_confirmation = scene.instantiate() as Control
	_confirmation.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_confirmation.confirmed.connect(confirm_action)
	_confirmation.cancelled.connect(_cancel_confirmation)
	get_parent().add_child(_confirmation)


func _cancel_confirmation() -> void:
	if is_instance_valid(_confirmation):
		_confirmation.queue_free()
	_confirmation = null


func _confirm_restart() -> void:
	_cancel_confirmation()
	get_tree().paused = false
	var error := get_tree().reload_current_scene()
	if error != OK:
		push_error("Gagal memulai ulang level: %s" % error_string(error))


func _confirm_quit() -> void:
	_cancel_confirmation()
	get_tree().paused = false
	var error := get_tree().change_scene_to_file("res://scenes/ui/main-menu.tscn")
	if error != OK:
		push_error("Gagal kembali ke main menu: %s" % error_string(error))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause") and not _transitioning:
		if is_instance_valid(_confirmation):
			_cancel_confirmation()
		else:
			close_menu()
		get_viewport().set_input_as_handled()
