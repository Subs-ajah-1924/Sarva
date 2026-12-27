extends Node

var _main_bgm: AudioStreamMP3 = preload("res://assets/audio/music/bgm utama.mp3")
var _boss_bgm: AudioStreamMP3 = preload("res://assets/audio/sfx/enemy/main boss/boss bgm,.mp3")
const UI_CLICK: AudioStream = preload("res://assets/audio/sfx/ui/klik.mp3")
const ITEM_PICKUP: AudioStream = preload("res://assets/audio/music/milih buff.mp3")

var _music_player: AudioStreamPlayer
var _click_player: AudioStreamPlayer
var _pickup_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main_bgm.loop = true

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MainBgm"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.stream = _main_bgm
	add_child(_music_player)
	_music_player.play()

	_click_player = AudioStreamPlayer.new()
	_click_player.name = "UiClick"
	_click_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_click_player.stream = UI_CLICK
	add_child(_click_player)

	_pickup_player = AudioStreamPlayer.new()
	_pickup_player.name = "ItemPickup"
	_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_pickup_player.stream = ITEM_PICKUP
	_pickup_player.volume_db = -3.0
	add_child(_pickup_player)


func play_click() -> void:
	if is_instance_valid(_click_player):
		_click_player.play()


func play_item_pickup() -> void:
	if is_instance_valid(_pickup_player):
		_pickup_player.play()


func play_boss_bgm() -> void:
	if not is_instance_valid(_music_player) or _music_player.stream == _boss_bgm:
		return
	_boss_bgm.loop = true
	_music_player.stream = _boss_bgm
	_music_player.play()


func restore_main_bgm() -> void:
	if not is_instance_valid(_music_player) or _music_player.stream == _main_bgm:
		return
	_music_player.stream = _main_bgm
	_music_player.play()
