extends Node2D

const PIXEL_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var proximity_area: Area2D = $ProximityArea
@onready var prompt: Sprite2D = $ChatPrompt

var _nearby_player: Player
var _opened := false
var _entry_ready := false
var _notice_token := 0
var _notice_panel: Panel
var _notice_label: Label


func _ready() -> void:
	sprite.play("closed")
	sprite.animation_finished.connect(_on_animation_finished)
	proximity_area.body_entered.connect(_on_body_entered)
	proximity_area.body_exited.connect(_on_body_exited)
	_connect_hud_button()
	_build_notification()
	prompt.hide()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("interact") and not event.is_echo():
		if is_instance_valid(_nearby_player):
			_interact()
			get_viewport().set_input_as_handled()


func _connect_hud_button() -> void:
	var hud := get_tree().get_first_node_in_group("player_hud")
	if hud and hud.has_signal("interact_pressed"):
		var callable := Callable(self, "_interact")
		if not hud.is_connected("interact_pressed", callable):
			hud.connect("interact_pressed", callable)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	_nearby_player = body
	if not _opened:
		prompt.show()
		_set_hud_interact_mode(true)
	elif _entry_ready:
		_show_entry_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body != _nearby_player:
		return
	_nearby_player = null
	prompt.hide()
	_set_hud_interact_mode(false)
	if _entry_ready:
		_hide_notice()


func _interact() -> void:
	if not is_instance_valid(_nearby_player):
		return
	if _opened:
		if _entry_ready:
			var error: Error = await LoadingTransition.change_scene("res://scenes/levels/level_2.tscn")
			if error != OK:
				push_error("Gagal membuka Level 2: %s" % error_string(error))
		return
	if not _nearby_player.has_rusty_key:
		_show_key_required()
		return

	_opened = true
	prompt.hide()
	_set_hud_interact_mode(false)
	sprite.play("open")
	_hide_notice()


func _on_animation_finished() -> void:
	if sprite.animation != "open":
		return
	_entry_ready = true
	if is_instance_valid(_nearby_player):
		_show_entry_prompt()


func _show_entry_prompt() -> void:
	prompt.show()
	_set_hud_interact_mode(true)
	_show_notice("TEKAN INTERACT UNTUK MASUK")


func _set_hud_interact_mode(enabled: bool) -> void:
	var hud := get_tree().get_first_node_in_group("player_hud")
	if hud and hud.has_method("set_interact_mode"):
		hud.call("set_interact_mode", enabled)


func _build_notification() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 15
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	_notice_panel = Panel.new()
	_notice_panel.anchor_left = 0.5
	_notice_panel.anchor_right = 0.5
	_notice_panel.offset_left = -132.0
	_notice_panel.offset_top = 18.0
	_notice_panel.offset_right = 132.0
	_notice_panel.offset_bottom = 60.0
	_notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#252b40")
	panel_style.border_color = Color("#d5bb79")
	panel_style.set_border_width_all(2)
	_notice_panel.add_theme_stylebox_override("panel", panel_style)
	_notice_panel.hide()
	root.add_child(_notice_panel)

	_notice_label = Label.new()
	_notice_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_label.add_theme_font_override("font", PIXEL_FONT)
	_notice_label.add_theme_font_size_override("font_size", 8)
	_notice_label.add_theme_color_override("font_color", Color("#f4e9cf"))
	_notice_label.add_theme_color_override("font_outline_color", Color("#111625"))
	_notice_label.add_theme_constant_override("outline_size", 2)
	_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_panel.add_child(_notice_label)


func _show_key_required() -> void:
	_show_notice("KUNCI DIBUTUHKAN")
	_notice_token += 1
	var token := _notice_token
	await get_tree().create_timer(1.6).timeout
	if token == _notice_token and is_instance_valid(_notice_panel):
		_notice_panel.hide()


func _show_notice(message: String) -> void:
	_notice_token += 1
	_notice_label.text = message
	_notice_panel.show()


func _hide_notice() -> void:
	_notice_token += 1
	_notice_panel.hide()
