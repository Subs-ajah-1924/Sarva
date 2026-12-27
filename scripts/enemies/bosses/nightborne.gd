extends "res://scripts/enemies/animated_enemy.gd"

const PURPLE_SLIME: PackedScene = preload("res://scenes/enemies/slime_purple.tscn")

var _next_summon_quarter := 3


func take_hit(direction: int, damage: int = 1) -> bool:
	var accepted := super.take_hit(direction, damage)
	if not accepted or dead:
		return accepted

	while _next_summon_quarter > 0 and health * 4 <= max_health * _next_summon_quarter:
		_next_summon_quarter -= 1
		_summon_slime_pair()
	return true


func _summon_slime_pair() -> void:
	var parent := get_parent() as Node2D
	var body_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if parent == null or body_shape == null or body_shape.shape == null:
		return
	var body_bounds: Rect2 = body_shape.global_transform * body_shape.shape.get_rect()
	for offset in [-48.0, 48.0]:
		var slime := PURPLE_SLIME.instantiate() as Enemy
		if slime == null:
			continue
		var spawn := Vector2(global_position.x + offset, body_bounds.end.y - 1.0)
		if _arena_world_bounds.has_area():
			spawn.x = clampf(spawn.x, _arena_world_bounds.position.x + 12.0, _arena_world_bounds.end.x - 12.0)
			slime.arena_bounds = Rect2(_arena_world_bounds.position - spawn, _arena_world_bounds.size)
		slime.max_health = 4
		slime.position = parent.to_local(spawn)
		parent.add_child(slime)
		if is_instance_valid(player) and player.has_method("award_energy_from_enemy"):
			slime.died.connect(Callable(player, "award_energy_from_enemy"))
		var slime_sprite := slime.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if slime_sprite:
			var original_scale := slime_sprite.scale
			slime_sprite.scale = original_scale * 0.35
			var appear := slime.create_tween()
			appear.tween_property(slime_sprite, "scale", original_scale, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
