extends Node

var _main_bgm: AudioStreamMP3 = preload("res://assets/audio/music/bgm utama.mp3")
var _boss_bgm: AudioStreamMP3 = preload("res://assets/audio/sfx/enemy/main boss/boss bgm,.mp3")
const UI_CLICK: AudioStream = preload("res://assets/audio/sfx/ui/klik.mp3")
const ITEM_PICKUP: AudioStream = preload("res://assets/audio/music/milih buff.mp3")

var _music_player: AudioStreamPlayer
var _click_player: AudioStreamPlayer
var _pickup_player: AudioStreamPlayer
var _music_muted := false
var _music_volume := 1.0
var _sfx_volume := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_volume = GameSettings.music_volume
	_sfx_volume = GameSettings.sfx_volume
	_music_muted = GameSettings.music_muted
	_main_bgm.loop = true

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MainBgm"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.stream = _main_bgm
	add_child(_music_player)
	_apply_music_volume()
	_music_player.play()

	_click_player = AudioStreamPlayer.new()
	_click_player.name = "UiClick"
	_click_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_click_player.stream = UI_CLICK
	_click_player.volume_db = _volume_to_db(_sfx_volume)
	add_child(_click_player)

	_pickup_player = AudioStreamPlayer.new()
	_pickup_player.name = "ItemPickup"
	_pickup_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_pickup_player.stream = ITEM_PICKUP
	_pickup_player.volume_db = _volume_to_db(_sfx_volume) - 3.0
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


func toggle_music_muted() -> bool:
	set_music_muted(not _music_muted)
	return is_music_muted()


func is_music_muted() -> bool:
	return _music_muted or _music_volume <= 0.001


func set_music_muted(value: bool) -> void:
	_music_muted = value
	GameSettings.set_music_muted(_music_muted)
	_apply_music_volume()


func set_music_volume(value: float) -> void:
	_music_volume = clampf(value, 0.0, 1.0)
	GameSettings.set_music_volume(_music_volume)
	_apply_music_volume()


func get_music_volume() -> float:
	return _music_volume


func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	GameSettings.set_sfx_volume(_sfx_volume)
	if is_instance_valid(_click_player):
		_click_player.volume_db = _volume_to_db(_sfx_volume)
	if is_instance_valid(_pickup_player):
		_pickup_player.volume_db = _volume_to_db(_sfx_volume) - 3.0


func get_sfx_volume() -> float:
	return _sfx_volume


func _apply_music_volume() -> void:
	if is_instance_valid(_music_player):
		_music_player.volume_db = -80.0 if _music_muted else _volume_to_db(_music_volume)


func _volume_to_db(value: float) -> float:
	return -80.0 if value <= 0.001 else linear_to_db(value)
