extends Area2D

const STONE_DIALOGUE_BOX: PackedScene = preload("res://scenes/ui/stone_dialogue_box.tscn")
const CHAT_BUBBLE: Texture2D = preload("res://assets/sprites/ui/etc/pixel-chat-bubble.svg")
const REQUIRED_ITEMS := {
	"inti_zirah_golem": "INTI ZIRAH GOLEM",
	"pedang_bayangan_violet": "PEDANG BAYANGAN VIOLET",
	"tanduk_api_iblis": "TANDUK API IBLIS",
}

@export var hover_height := 4.0
@export var hover_speed := 2.2
@export_file("*.tscn") var teleport_scene_path := "res://scenes/levels/level_boss.tscn"
@export var is_level_end_relic := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var prompt: Sprite2D = $ChatPrompt

var _nearby_player: Player
var _activated := false
var _dialogue_open := false
var _typing := false
var _teleport_after_dialogue := false
var _time := 0.0
var _base_y := 0.0
var _current_text := ""
var _typing_token := 0
var _dialogue_ui: Control
var _dialogue_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_base_y = sprite.position.y
	sprite.play("idle")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_connect_hud_button()
	prompt.texture = CHAT_BUBBLE
	prompt.hide()
	_build_dialogue_ui()


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = _base_y + sin(_time * hover_speed) * hover_height
	if _nearby_player and not _dialogue_open:
		prompt.position.y = -60.0 + sin(_time * 3.0) * 2.0


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("interact") and not event.is_echo():
		if _dialogue_open:
			_advance_dialogue()
		elif is_instance_valid(_nearby_player):
			_interact()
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
	elif is_instance_valid(_nearby_player):
		_interact()


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	_nearby_player = body
	prompt.show()
	_set_hud_interact_mode(true)


func _on_body_exited(body: Node2D) -> void:
	if body != _nearby_player:
		return
	_nearby_player = null
	prompt.hide()
	_set_hud_interact_mode(false)
	if _dialogue_open:
		_close_dialogue()


func _interact() -> void:
	if not is_instance_valid(_nearby_player) or _dialogue_open:
		return
	if _activated:
		_teleport_after_dialogue = true
		_open_dialogue("Relik telah aktif. Interaksi lagi setelah membaca pesan untuk teleport ke lantai terakhir.")
		return

	var missing := PackedStringArray()
	for item_id in REQUIRED_ITEMS:
		if not _nearby_player.collected_boss_items.has(item_id):
			missing.append(REQUIRED_ITEMS[item_id])

	if missing.is_empty():
		_activated = true
		_teleport_after_dialogue = true
		if is_level_end_relic:
			_open_dialogue("Ketiga item terkumpul! Relik di ujung level aktif. Interaksi lagi untuk teleport ke lantai terakhir.")
		else:
			_open_dialogue("Ketiga item terkumpul! Relik aktif dan siap mengantarmu ke lantai terakhir.")
		var glow := create_tween()
		glow.tween_property(sprite, "modulate", Color(1.45, 1.8, 2.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE)
		glow.tween_property(sprite, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
	else:
		var missing_text := "ITEM BELUM LENGKAP:\n" + "\n".join(missing)
		_open_dialogue("Kumpulkan tiga item sub-boss untuk mengaktifkan relik.\n\n" + missing_text)


func _build_dialogue_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)

	_dialogue_ui = Control.new()
	_dialogue_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialogue_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_ui.hide()
	canvas.add_child(_dialogue_ui)

	var box := STONE_DIALOGUE_BOX.instantiate() as Control
	_dialogue_ui.add_child(box)
	var title := box.get_node("Title") as Label
	title.text = "RELIK KUNO"
	_dialogue_label = box.get_node("Body") as Label


func _open_dialogue(text: String) -> void:
	_current_text = text
	_dialogue_open = true
	prompt.hide()
	_dialogue_ui.show()
	get_tree().paused = true
	_type_current_text()


func _type_current_text() -> void:
	_typing = true
	_typing_token += 1
	var token := _typing_token
	_dialogue_label.text = ""
	for index in _current_text.length():
		if token != _typing_token or not _dialogue_open:
			return
		_dialogue_label.text += _current_text.substr(index, 1)
		if _current_text.substr(index, 1) != " " and _current_text.substr(index, 1) != "\n":
			await get_tree().create_timer(0.022).timeout
	if token == _typing_token and _dialogue_open:
		_typing = false


func _advance_dialogue() -> void:
	if _typing:
		_typing_token += 1
		_dialogue_label.text = _current_text
		_typing = false
	else:
		_close_dialogue(_teleport_after_dialogue)


func _close_dialogue(teleport_after := false) -> void:
	_dialogue_open = false
	_typing_token += 1
	_dialogue_ui.hide()
	get_tree().paused = false
	_teleport_after_dialogue = false
	if teleport_after:
		var error: Error = await LoadingTransition.change_scene(teleport_scene_path)
		if error != OK:
			push_error("Gagal teleport ke lantai terakhir: %s" % error_string(error))
	if is_instance_valid(_nearby_player):
		prompt.show()


func _set_hud_interact_mode(enabled: bool) -> void:
	var hud := get_tree().get_first_node_in_group("player_hud")
	if hud and hud.has_method("set_interact_mode"):
		hud.call("set_interact_mode", enabled)


func _exit_tree() -> void:
	if _dialogue_open and get_tree():
		get_tree().paused = false
