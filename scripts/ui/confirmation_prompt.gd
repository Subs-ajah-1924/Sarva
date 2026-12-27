extends Control

const OPEN_DURATION := 0.16
const CLOSE_DURATION := 0.12
const OPEN_SCALE := Vector2(0.96, 0.96)
const DESIGN_SIZE := Vector2(480.0, 270.0)
const MOBILE_SAFE_MARGIN := 16.0
const PRESSED_PATH := "res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/"
const CLOSE_PRESSED := preload(PRESSED_PATH + "btn_close_pressed.png")
const RESTART_PRESSED := preload(PRESSED_PATH + "btn_restart_pressed.png")
const EXIT_PRESSED := preload(PRESSED_PATH + "btn_exit_pressed.png")
const PRESSED_SPRITE := preload("res://scripts/ui/pressed_sprite.gd")

signal confirmed
signal cancelled

@export var confirm_sprite_path: NodePath
@export var cancel_sprite_path: NodePath

@onready var confirm_sprite: Sprite2D = get_node(confirm_sprite_path) as Sprite2D
@onready var cancel_sprite: Sprite2D = get_node(cancel_sprite_path) as Sprite2D

var _closing := false
var _confirm_hit_rect := Rect2()
var _cancel_hit_rect := Rect2()
var _base_layout: Dictionary = {}
var _pressed_sprite: Sprite2D
var _normal_texture: Texture2D
var _label_press_state := {}
var _pressed_label: Label


func _ready() -> void:
	# This prompt is also used from the main menu, where the tree is not paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_add_backdrop()
	for child in get_children():
		# The dimmer is full-rect and follows the viewport anchors by itself.
		# Moving/scaling it with the dialog would leave parts of the screen uncovered.
		if child.name == "Backdrop":
			continue
		if child is Control:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
		elif child is Node2D:
			_base_layout[child] = {"position": child.position, "scale": child.scale}
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_apply_responsive_layout()
	_update_hit_rects()
	pivot_offset = size * 0.5
	scale = OPEN_SCALE
	modulate.a = 0.0
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, OPEN_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, OPEN_DURATION).set_trans(Tween.TRANS_SINE)


func _on_viewport_size_changed() -> void:
	_apply_responsive_layout()
	_update_hit_rects()
	pivot_offset = size * 0.5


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
		var original_position: Vector2 = layout["position"]
		var original_scale: Vector2 = layout["scale"]
		if child is Control:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale
		elif child is Node2D:
			child.position = content_offset + original_position * layout_scale
			child.scale = original_scale * layout_scale


func _update_hit_rects() -> void:
	_confirm_hit_rect = _get_hit_rect(confirm_sprite)
	_cancel_hit_rect = _get_hit_rect(cancel_sprite)


func _add_backdrop() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.0, 0.0, 0.0, 0.42)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)


func _get_hit_rect(sprite: Sprite2D) -> Rect2:
	var to_prompt := get_global_transform_with_canvas().affine_inverse() * sprite.get_global_transform_with_canvas()
	return (to_prompt * sprite.get_rect()).grow(12.0)


func _input(event: InputEvent) -> void:
	if _closing:
		return
	var screen_position := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		screen_position = event.position
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		screen_position = event.position
		pressed = event.pressed
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if pressed:
		if _pressed_sprite != null:
			return
		if _confirm_hit_rect.has_point(local_position):
			_pressed_sprite = confirm_sprite
			_normal_texture = confirm_sprite.texture
			confirm_sprite.texture = RESTART_PRESSED if confirm_sprite.name == "Restart" else EXIT_PRESSED
		elif _cancel_hit_rect.has_point(local_position):
			_pressed_sprite = cancel_sprite
			_normal_texture = cancel_sprite.texture
			cancel_sprite.texture = CLOSE_PRESSED
		if _pressed_sprite != null:
			_pressed_label = $Label3 if _pressed_sprite == confirm_sprite else $Label2
			PRESSED_SPRITE.move_label(_pressed_label, true, _label_press_state)
		get_viewport().set_input_as_handled()
	elif _pressed_sprite != null:
		var was_confirm := _pressed_sprite == confirm_sprite
		_pressed_sprite.texture = _normal_texture
		PRESSED_SPRITE.move_label(_pressed_label, false, _label_press_state)
		_pressed_label = null
		_pressed_sprite = null
		get_viewport().set_input_as_handled()
		if was_confirm and _confirm_hit_rect.has_point(local_position):
			_close_prompt(true)
		elif not was_confirm and _cancel_hit_rect.has_point(local_position):
			_close_prompt(false)


func _close_prompt(accept: bool) -> void:
	if _closing:
		return
	_closing = true
	GameAudio.play_click()
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", OPEN_SCALE, CLOSE_DURATION).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "modulate:a", 0.0, CLOSE_DURATION).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func():
		if accept:
			confirmed.emit()
		else:
			cancelled.emit()
	)
