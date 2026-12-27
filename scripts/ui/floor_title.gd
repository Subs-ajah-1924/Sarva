extends CanvasLayer

@export var title_texture: Texture2D
@onready var title: TextureRect = $Title
@onready var chime: AudioStreamPlayer = $Chime


func _ready() -> void:
	title.texture = title_texture
	title.modulate.a = 0.0
	var intro := create_tween()
	intro.tween_interval(0.25)
	intro.tween_callback(chime.play)
	intro.tween_property(title, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	intro.tween_interval(2.0)
	intro.tween_property(title, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	intro.tween_callback(queue_free)
