extends "res://scripts/enemies/animated_enemy.gd"

# The source frames place the body to the right of the canvas center.
const BODY_CENTER_OFFSET := 36.0
const SPELL := preload("res://scenes/enemies/bosses/bringer_spell.tscn")
const EYEBALL := preload("res://scenes/enemies/eyeball.tscn")
const DEFEAT_SOUND := preload("res://assets/audio/sfx/enemy/main boss/defead.mp3")
const GROWL_INTERVAL_MIN := 8.0
const GROWL_INTERVAL_MAX := 16.0

var _casting := false
var _cast_cooldown := 0.0
var _growl_timer := 0.0
var _summoned := false
var _summon_timer := 15.0
var _effects: Array[Node2D] = []


func _ready() -> void:
	super._ready()
	_cast_cooldown = randf_range(4.0, 7.0)
	_growl_timer = randf_range(3.0, 7.0)
	sprite.animation_finished.connect(_on_cast_finished)
	_align_sprite_to_body()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if _summoned:
		_summon_timer -= delta
		if _summon_timer <= 0.0:
			_summon_eye(0.0)
			_summon_timer = 15.0
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= detection_range:
		_growl_timer -= delta
		if _growl_timer <= 0.0:
			var growl: AudioStreamPlayer2D = get_node_or_null("GrowlingSfx")
			if growl and not growl.playing and not _casting:
				growl.play()
			_growl_timer = randf_range(GROWL_INTERVAL_MIN, GROWL_INTERVAL_MAX)
	if _casting:
		velocity.x = 0.0
		if not is_on_floor():
			velocity += get_gravity() * delta
		_move_in_arena()
		return
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= detection_range:
		_cast_cooldown -= delta
		if _cast_cooldown <= 0.0 and not attacking and hurt_time <= 0.0 and is_on_floor():
			_casting = true
			facing = 1 if player.global_position.x > global_position.x else -1
			sprite.flip_h = (facing < 0) != sprite_faces_left
			_align_sprite_to_body()
			sprite.play("cast")
			var cast_sound: AudioStreamPlayer2D = get_node_or_null("CastSfx")
			if cast_sound:
				cast_sound.play()
			velocity.x = 0.0
			_cast_cooldown = randf_range(5.0, 9.0)
			return
	super._physics_process(delta)


func _on_cast_finished() -> void:
	if not _casting or sprite.animation != "cast" or dead:
		return
	_casting = false
	if not is_instance_valid(player) or player.get("dead"):
		return
	var target_shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var target := target_shape.global_position if target_shape else player.global_position
	var spell := SPELL.instantiate() as Node2D
	spell.top_level = true
	add_child(spell)
	spell.global_position = target
	spell.get_node("LightningSfx").play()
	_effects = _effects.filter(func(effect): return is_instance_valid(effect))
	_effects.append(spell)


func take_hit(direction: int, damage: int = 1) -> bool:
	var accepted := super.take_hit(direction, damage)
	if not accepted or dead:
		return accepted
	if _casting and sprite.animation != "cast":
		_casting = false
	if not _summoned and health * 2 <= max_health:
		_summoned = true
		for offset in [-65.0, 0.0, 65.0]:
			_summon_eye(offset)
	return true


func _summon_eye(offset: float) -> void:
	var spawn := global_position + Vector2(offset, -8.0)
	var query := PhysicsRayQueryParameters2D.create(spawn - Vector2(0, 32), spawn + Vector2(0, 100), 1, [get_rid()])
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not floor_hit.is_empty():
		spawn.y = (floor_hit["position"] as Vector2).y - 2.0
	else:
		spawn = global_position + Vector2(0, -8)
	var eye := EYEBALL.instantiate() as Node2D
	eye.top_level = true
	add_child(eye)
	eye.global_position = spawn
	_effects.append(eye)


func _die() -> void:
	_casting = false
	_play_defeat_sound()
	for effect in _effects:
		if is_instance_valid(effect):
			effect.queue_free()
	_effects.clear()
	super._die()


func _play_defeat_sound() -> void:
	var sound := AudioStreamPlayer.new()
	sound.name = "BringerDefeatSfx"
	sound.stream = DEFEAT_SOUND
	sound.finished.connect(sound.queue_free)
	get_tree().root.add_child(sound)
	sound.play()


func _update_animation() -> void:
	super._update_animation()
	_align_sprite_to_body()


func _align_sprite_to_body() -> void:
	var side := 1.0 if sprite.flip_h else -1.0
	sprite.position.x = side * BODY_CENTER_OFFSET * sprite.scale.x
