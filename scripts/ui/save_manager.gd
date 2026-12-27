extends Node

const SAVE_PATH := "user://sarva_save.cfg"
const SAVE_SECTION := "progress"
const SCENE_KEY := "last_scene"
const PLAYABLE_SCENES := [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/levels/level_2.tscn",
	"res://scenes/levels/level_boss.tscn",
]


func has_save() -> bool:
	return not get_saved_scene_path().is_empty()


func get_saved_scene_path() -> String:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return ""
	var scene_path := str(config.get_value(SAVE_SECTION, SCENE_KEY, ""))
	return scene_path if PLAYABLE_SCENES.has(scene_path) else ""


func save_scene_path(scene_path: String) -> Error:
	if not PLAYABLE_SCENES.has(scene_path):
		return ERR_INVALID_PARAMETER
	var config := ConfigFile.new()
	var load_error := config.load(SAVE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		return load_error
	config.set_value(SAVE_SECTION, SCENE_KEY, scene_path)
	return config.save(SAVE_PATH)
