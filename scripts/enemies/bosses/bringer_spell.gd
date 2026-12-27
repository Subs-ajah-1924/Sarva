extends Node2D

const DURATION := 1.15
const ACTIVE_START := 0.38
const ACTIVE_END := 0.82

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
var _elapsed := 0.0
var _hit := false


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	var count := sprite.sprite_frames.get_frame_count("spell")
	sprite.frame = mini(floori(_elapsed / DURATION * count), count - 1)
	if _elapsed >= ACTIVE_START and _elapsed <= ACTIVE_END and not _hit:
		for body in hitbox.get_overlapping_bodies():
			if body.is_in_group("player") and body.has_method("take_hit"):
				var direction := 1 if body.global_position.x >= global_position.x else -1
				_hit = body.take_hit(direction, 2)
				if _hit:
					break
	queue_redraw()


func _draw() -> void:
	if _elapsed < ACTIVE_START:
		var alpha := 0.35 + 0.4 * sin(_elapsed * 20.0)
		draw_arc(Vector2(0, 18), 19, 0, TAU, 32, Color(0.8, 0.38, 1.0, alpha), 2.0)
