extends Control

const OPEN_DURATION := 0.18
const CLOSED_SCALE := Vector2(0.92, 0.92)

var _transitioning := false

@onready var close_button: Button = $CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	add_to_group("pause_menu")
	close_button.pressed.connect(close_menu)
	hide()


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


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause") and not _transitioning:
		close_menu()
		get_viewport().set_input_as_handled()
