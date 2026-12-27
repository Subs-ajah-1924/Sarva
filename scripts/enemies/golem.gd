extends "res://scripts/enemies/animated_enemy.gd"

var _half_health_shield_ready := false
var _half_health_shield_used := false


func take_hit(direction: int, damage: int = 1) -> bool:
	if dead or invulnerable > 0.0 or hurt_time > 0.0:
		return false

	if _half_health_shield_ready and not _half_health_shield_used:
		_half_health_shield_ready = false
		_half_health_shield_used = true
		_show_half_health_shield()
		return true

	var accepted := super.take_hit(direction, damage)
	if accepted and not dead and not _half_health_shield_used and health <= int(max_health / 2):
		_half_health_shield_ready = true
	return accepted


func _show_half_health_shield() -> void:
	sprite.modulate = Color(1.5, 1.3, 0.72, 1.0)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)
