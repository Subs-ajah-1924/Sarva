extends Node2D


func _ready() -> void:
	GameAudio.play_boss_bgm()


func _exit_tree() -> void:
	GameAudio.restore_main_bgm()
