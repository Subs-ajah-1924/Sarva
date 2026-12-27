extends Node

signal controls_opacity_changed(value: float)
signal controls_scale_changed(value: float)
signal music_state_changed

const SETTINGS_PATH := "user://sarva_settings.cfg"
const SECTION := "settings"

var music_volume := 1.0
var sfx_volume := 1.0
var music_muted := false
var controls_opacity := 1.0
var controls_scale := 1.0


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	music_volume = clampf(float(config.get_value(SECTION, "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value(SECTION, "sfx_volume", sfx_volume)), 0.0, 1.0)
	music_muted = bool(config.get_value(SECTION, "music_muted", music_muted))
	controls_opacity = clampf(float(config.get_value(SECTION, "controls_opacity", controls_opacity)), 0.25, 1.0)
	controls_scale = clampf(float(config.get_value(SECTION, "controls_scale", controls_scale)), 0.75, 1.25)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	music_state_changed.emit()
	_save()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_save()


func set_music_muted(value: bool) -> void:
	music_muted = value
	music_state_changed.emit()
	_save()


func set_controls_opacity(value: float) -> void:
	controls_opacity = clampf(value, 0.25, 1.0)
	controls_opacity_changed.emit(controls_opacity)
	_save()


func set_controls_scale(value: float) -> void:
	controls_scale = clampf(value, 0.75, 1.25)
	controls_scale_changed.emit(controls_scale)
	_save()


func reset_defaults() -> void:
	music_volume = 1.0
	sfx_volume = 1.0
	music_muted = false
	controls_opacity = 1.0
	controls_scale = 1.0
	music_state_changed.emit()
	controls_opacity_changed.emit(controls_opacity)
	controls_scale_changed.emit(controls_scale)
	_save()


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "music_volume", music_volume)
	config.set_value(SECTION, "sfx_volume", sfx_volume)
	config.set_value(SECTION, "music_muted", music_muted)
	config.set_value(SECTION, "controls_opacity", controls_opacity)
	config.set_value(SECTION, "controls_scale", controls_scale)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Gagal menyimpan pengaturan: %s" % error_string(error))
