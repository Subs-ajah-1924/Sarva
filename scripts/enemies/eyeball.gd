extends CharacterBody2D

signal died
signal health_changed(current: int, maximum: int)

const ROLL_CENTERS := [32, 32, 30, 37, 53, 65, 84, 101, 103, 104, 105]
const SPEED := 65.0
const ROLL_SPEED := 220.0

@export var max_health := 3
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $RollHitbox
@onready var health_bar: Node2D = $WorldHealthBar

var health := 3
var _player: Node2D
var _direction := -1
var _state := "chase"
var _timer := 0.0
var _cooldown := 1.0
var _hit := false


func _ready() -> void:
	health = max_health
	sprite.sprite_frames.set_animation_loop("death", false)
	sprite.sprite_frames.set_animation_loop("damaged", false)
	_player = get_tree().get_first_node_in_group("player") as Node2D
	sprite.frame_changed.connect(_align_sprite)
	sprite.animation_finished.connect(_on_animation_finished)
	health_changed.emit(health, max_health)
	_align_sprite()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_cooldown = maxf(0.0, _cooldown - delta)
	if _state == "dead" or _state == "hurt":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	elif _state == "windup":
		velocity.x = 0.0
		_timer -= delta
		if _timer <= 0.0:
			_state = "roll"
			_timer = 0.65
			_hit = false
			sprite.play("roll_attack")
	elif _state == "roll":
		velocity.x = _direction * ROLL_SPEED
		_timer -= delta
		if not _hit:
			for body in hitbox.get_overlapping_bodies():
				if body.is_in_group("player") and body.has_method("take_hit"):
					_hit = body.take_hit(_direction, 1)
		if _timer <= 0.0 or is_on_wall():
			_state = "chase"
			_cooldown = 2.5
	else:
		if not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node2D
		velocity.x = 0.0
		if is_instance_valid(_player):
			var dx := _player.global_position.x - global_position.x
			var dy := absf(_player.global_position.y - global_position.y)
			if absf(dx) < 180.0 and dy < 60.0:
				_direction = 1 if dx > 0 else -1
				velocity.x = _direction * SPEED
				if absf(dx) < 95.0 and _cooldown <= 0.0 and is_on_floor():
					_state = "windup"
					_timer = 0.35
					velocity.x = 0.0
					sprite.play("idle")
		if _state == "chase":
			sprite.play("walk" if absf(velocity.x) > 0 else "idle")
	move_and_slide()
	_align_sprite()


func _align_sprite() -> void:
	var center := 32.0
	if sprite.animation == "roll_attack":
		center = ROLL_CENTERS[mini(sprite.frame, ROLL_CENTERS.size() - 1)]
	sprite.flip_h = _direction < 0
	sprite.position = Vector2((64.0 - center) * 2.0 * _direction, -16.0)


func take_hit(_direction_from_hit: int, damage: int = 1) -> bool:
	if _state == "dead" or _state == "hurt":
		return false
	health = maxi(0, health - maxi(damage, 0))
	health_changed.emit(health, max_health)
	if health <= 0:
		_state = "dead"
		health_bar.hide()
		collision_layer = 0
		collision_mask = 0
		hitbox.set_deferred("monitoring", false)
		sprite.sprite_frames.set_animation_loop("death", false)
		sprite.frame = 0
		died.emit()
		sprite.play("death")
		var death_speed := maxf(sprite.sprite_frames.get_animation_speed("death"), 1.0)
		var death_length := float(sprite.sprite_frames.get_frame_count("death")) / death_speed
		get_tree().create_timer(death_length + 0.25).timeout.connect(queue_free)
	else:
		_state = "hurt"
		sprite.play("damaged")
	return true


func _on_animation_finished() -> void:
	if _state == "dead":
		queue_free()
	elif _state == "hurt":
		_state = "chase"
		_cooldown = 1.0
