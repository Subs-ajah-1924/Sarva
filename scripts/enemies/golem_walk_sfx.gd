extends AudioStreamPlayer2D

@onready var sprite: AnimatedSprite2D = get_node("../AnimatedSprite2D")


func _ready() -> void:
	if stream is AudioStreamMP3:
		var looping_stream := stream.duplicate() as AudioStreamMP3
		looping_stream.loop = true
		stream = looping_stream
	sprite.animation_changed.connect(_update_walk_sound)
	_update_walk_sound()


func _update_walk_sound() -> void:
	if sprite.animation == "walk":
		if not playing:
			play()
	else:
		stop()
