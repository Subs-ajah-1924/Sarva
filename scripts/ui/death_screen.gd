extends CanvasLayer

signal restart_requested

const DESIGN_SIZE := Vector2(480.0, 270.0)
const MOBILE_SAFE_MARGIN := 16.0
const RESTART_PRESSED := preload("res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/btn_restart_pressed.png")
const PRESSED_SPRITE := preload("res://scripts/ui/pressed_sprite.gd")

@onready var screen: Control = $Screen
@onready var card: Sprite2D = $Screen/PauseMenu
@onready var restart_icon: Sprite2D = $Screen/PauseMenu/Restart
@onready var title: Label = $Screen/Label
@onready var restart_label: Label = $Screen/Label3

var _backdrop: ColorRect
var _restart_button: Button
var _pulse: Tween
var _restart_sent := false
var _ready_to_restart := false
var _base_layout: Dictionary = {}
var _card_scale := Vector2.ONE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_add_backdrop()
	for child in screen.get_children():
		if child == _backdrop:
			continue
		if child is Control or child is Node2D:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
	_create_restart_button()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	screen.modulate.a = 0.0


func _add_backdrop() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(0.025, 0.02, 0.045, 0.0)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(_backdrop)
	screen.move_child(_backdrop, 0)


func _create_restart_button() -> void:
	_restart_button = Button.new()
	_restart_button.name = "RestartButton"
	_restart_button.flat = true
	_restart_button.focus_mode = Control.FOCUS_NONE
	_restart_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_restart_button.modulate.a = 0.0
	_restart_button.disabled = true
	_restart_button.pressed.connect(_on_restart_pressed)
	screen.add_child(_restart_button)
	PRESSED_SPRITE.bind(_restart_button, restart_icon, RESTART_PRESSED, restart_label)


func _apply_responsive_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var safe_margin := MOBILE_SAFE_MARGIN if OS.has_feature("mobile") else 0.0
	var available_width := maxf(viewport_size.x - safe_margin * 2.0, 1.0)
	var layout_scale := minf(1.0, minf(available_width / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
	var content_offset := (viewport_size - DESIGN_SIZE * layout_scale) * 0.5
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
	_card_scale = card.scale
	var local_transform := screen.get_global_transform_with_canvas().affine_inverse() * restart_icon.get_global_transform_with_canvas()
	var button_rect := (local_transform * restart_icon.get_rect()).grow(10.0)
	_restart_button.position = button_rect.position
	_restart_button.size = button_rect.size


func play_death() -> void:
	var card_target := _card_scale
	card.scale = card_target * 0.86
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tween.tween_property(_backdrop, "color:a", 0.58, 0.28).set_trans(Tween.TRANS_SINE)
	tween.tween_property(screen, "modulate:a", 1.0, 0.2)
	tween.tween_property(card, "scale", card_target, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(restart_icon, "modulate:a", 1.0, 0.24).set_delay(0.14)
	tween.tween_property(title, "modulate:a", 1.0, 0.24).set_delay(0.08)
	tween.tween_property(restart_label, "modulate:a", 1.0, 0.24).set_delay(0.18)
	await tween.finished
	if not _restart_sent:
		_ready_to_restart = true
		_restart_button.disabled = false
		_start_restart_pulse()


func _start_restart_pulse() -> void:
	var base_scale := restart_icon.scale
	_pulse = create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pulse.tween_property(restart_icon, "scale", base_scale * 1.08, 0.5).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(restart_icon, "scale", base_scale, 0.5).set_trans(Tween.TRANS_SINE)


func _on_restart_pressed() -> void:
	if _restart_sent or not _ready_to_restart:
		return
	_restart_sent = true
	_ready_to_restart = false
	if _pulse and _pulse.is_running():
		_pulse.kill()
	restart_requested.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and _ready_to_restart and not _restart_sent:
		_on_restart_pressed()
		get_viewport().set_input_as_handled()


func play_respawn() -> void:
	title.text = "Mengulang level..."
	restart_label.modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(card, "scale", _card_scale * 0.94, 0.24).set_trans(Tween.TRANS_SINE)
	await tween.finished


func fade_out() -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tween.tween_property(screen, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_backdrop, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE)
	await tween.finished
	queue_free()
