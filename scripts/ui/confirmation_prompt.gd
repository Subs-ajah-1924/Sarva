extends Control

signal confirmed
signal cancelled

@export var confirm_sprite_path: NodePath
@export var cancel_sprite_path: NodePath


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter = Control.MOUSE_FILTER_STOP
	_add_button_over_sprite("ConfirmButton", get_node(confirm_sprite_path), confirmed.emit)
	_add_button_over_sprite("CancelButton", get_node(cancel_sprite_path), cancelled.emit)


func _add_button_over_sprite(button_name: String, sprite: Sprite2D, callback: Callable) -> void:
	var button := Button.new()
	button.name = button_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.modulate = Color(1, 1, 1, 0)
	var hit_rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
	hit_rect = hit_rect.grow(7.0)
	button.position = hit_rect.position
	button.size = hit_rect.size
	button.pressed.connect(callback)
	add_child(button)
