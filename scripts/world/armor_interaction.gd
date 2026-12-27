extends Area2D

const STONE_DIALOGUE_BOX: PackedScene = preload("res://scenes/ui/stone_dialogue_box.tscn")
const KEY_TEXTURE: Texture2D = preload("res://assets/sprites/ui/etc/pixel-rusty-key.svg")
const TEXT_SFX: AudioStream = preload("res://assets/audio/sfx/ui/teks.mp3")
const DIALOGUE_LINES := [
	"Zirah tua ini masih menyimpan sesuatu...",
	"Di baliknya, kamu menemukan Kunci Karatan!",
]

@onready var prompt: Sprite2D = $ChatPrompt

var player: Player
var _player_near := false
var _dialogue_open := false
var _typing := false
var _key_granted := false
var _line_index := 0
var _typing_token := 0
var _dialogue_ui: Control
var _text_label: Label
var _key_icon: TextureRect
var _title_label: Label
var _reward_label: Label
var _text_sfx: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_event.connect(_on_area_input_event)
	_connect_hud_button()
	prompt.hide()
	_build_dialogue_ui()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("interact") and not event.is_echo():
		if _dialogue_open:
			_advance_dialogue()
		elif _player_near:
			_start_dialogue()
		else:
			return
		get_viewport().set_input_as_handled()


func _connect_hud_button() -> void:
	var hud := get_tree().get_first_node_in_group("player_hud")
	if hud and hud.has_signal("interact_pressed"):
		var callable := Callable(self, "_on_hud_interact_pressed")
		if not hud.is_connected("interact_pressed", callable):
			hud.connect("interact_pressed", callable)


func _on_hud_interact_pressed() -> void:
	if _dialogue_open:
		_advance_dialogue()
	elif _player_near:
		_start_dialogue()


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not body.has_rusty_key:
		player = body
		_player_near = true
		prompt.show()
		_set_hud_interact_mode(true)


func _on_body_exited(body: Node2D) -> void:
	if body == player:
		_player_near = false
		prompt.hide()
		_set_hud_interact_mode(false)


func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	if not _player_near or not _is_tap(event):
		return
	_start_dialogue()
	get_viewport().set_input_as_handled()


func _is_tap(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return false


func _build_dialogue_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)
	_text_sfx = AudioStreamPlayer.new()
	_text_sfx.stream = TEXT_SFX
	_text_sfx.volume_db = -8.0
	canvas.add_child(_text_sfx)

	_dialogue_ui = Control.new()
	_dialogue_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialogue_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_ui.hide()
	canvas.add_child(_dialogue_ui)

	var box := STONE_DIALOGUE_BOX.instantiate() as Control
	_dialogue_ui.add_child(box)
	_title_label = box.get_node("Title") as Label
	_title_label.text = "ZIRAH BERKARAT"
	_text_label = box.get_node("Body") as Label
	_key_icon = box.get_node("ItemIcon") as TextureRect
	_key_icon.texture = KEY_TEXTURE
	_reward_label = box.get_node("RewardName") as Label
	_reward_label.text = "KUNCI KARATAN"


func _start_dialogue() -> void:
	if _dialogue_open or not is_instance_valid(player) or player.has_rusty_key:
		return
	_dialogue_open = true
	_line_index = 0
	_key_granted = false
	_title_label.show()
	_text_label.show()
	_key_icon.hide()
	_reward_label.hide()
	prompt.hide()
	_dialogue_ui.show()
	get_tree().paused = true
	_show_current_line()


func _show_current_line() -> void:
	_typing = true
	_typing_token += 1
	var token := _typing_token
	var line: String = DIALOGUE_LINES[_line_index]
	_text_label.text = ""
	_text_sfx.play()
	for index in line.length():
		if token != _typing_token or not _dialogue_open:
			return
		_text_label.text += line.substr(index, 1)
		await get_tree().create_timer(0.035).timeout
	if token != _typing_token or not _dialogue_open:
		return
	_typing = false
	if _line_index == DIALOGUE_LINES.size() - 1:
		_grant_key()


func _advance_dialogue() -> void:
	if _typing:
		return
	if _line_index < DIALOGUE_LINES.size() - 1:
		_line_index += 1
		_show_current_line()
	elif _key_granted:
		_finish_dialogue()


func _grant_key() -> void:
	if _key_granted:
		return
	_key_granted = true
	player.has_rusty_key = true
	player.rusty_key_obtained.emit()
	_title_label.hide()
	_text_label.hide()
	_key_icon.show()
	_reward_label.show()


func _finish_dialogue() -> void:
	_dialogue_open = false
	_dialogue_ui.hide()
	_set_hud_interact_mode(false)
	get_tree().paused = false


func _set_hud_interact_mode(enabled: bool) -> void:
	var hud := get_tree().get_first_node_in_group("player_hud")
	if hud and hud.has_method("set_interact_mode"):
		hud.call("set_interact_mode", enabled)


func _exit_tree() -> void:
	if _dialogue_open and get_tree():
		get_tree().paused = false
