extends Control

const BOB_AMPLITUDE := 1.5
const BOB_SPEED := 2.2
const SHADOW_LAG := 0.55
const REVEAL_DELAY := 0.35
const REVEAL_DURATION := 0.55

@onready var title: Label = $Sarva
@onready var title_shadow: Label = $TitleShadow
@onready var start_button: Button = $StartButton

var _title_origin := Vector2.ZERO
var _shadow_origin := Vector2.ZERO


func _ready() -> void:
	start_button.pressed.connect(_start_game)
	_title_origin = title.position
	_shadow_origin = title_shadow.position

	var character_count := title.text.length()
	title.visible_characters = 0
	title_shadow.visible_characters = 0

	var reveal := create_tween()
	reveal.tween_interval(REVEAL_DELAY)
	reveal.tween_property(title, "visible_characters", character_count, REVEAL_DURATION).set_trans(Tween.TRANS_LINEAR)
	reveal.parallel().tween_property(title_shadow, "visible_characters", character_count, REVEAL_DURATION).set_trans(Tween.TRANS_LINEAR)


func _start_game() -> void:
	start_button.disabled = true
	var error := get_tree().change_scene_to_file("res://scenes/levels/level_1.tscn")
	if error != OK:
		start_button.disabled = false
		push_error("Gagal membuka Level 1: %s" % error_string(error))


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0

	var bob := sin(time * BOB_SPEED) * BOB_AMPLITUDE
	title.position = _title_origin + Vector2(0.0, bob)

	var shadow_bob := sin(time * BOB_SPEED - SHADOW_LAG) * BOB_AMPLITUDE
	title_shadow.position = _shadow_origin + Vector2(0.0, shadow_bob)
