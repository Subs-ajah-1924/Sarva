extends "res://scripts/enemies/animated_enemy.gd"

const GOLEM_SCENE: PackedScene = preload("res://scenes/enemies/golem.tscn")

var _helpers_summoned := false
var _summoning := false


func _ready() -> void:
	super._ready()
	sprite.animation_finished.connect(_on_summon_animation_finished)


func _physics_process(delta: float) -> void:
	if _summoning and not dead:
		if not is_on_floor():
			velocity += get_gravity() * delta
		velocity.x = 0.0
		_move_in_arena()
		sprite.flip_h = (facing < 0) != sprite_faces_left
		return
	super._physics_process(delta)


func take_hit(direction: int, damage: int = 1) -> bool:
	var was_summoning := _summoning
	var summon_frame := sprite.frame
	var summon_progress := sprite.frame_progress
	var accepted := super.take_hit(direction, damage)
	if not accepted or dead:
		return accepted

	if was_summoning and sprite.animation != "ability":
		sprite.play("ability")
		sprite.set_frame_and_progress(summon_frame, summon_progress)
	if not _helpers_summoned and health <= int(max_health / 2):
		_begin_summon()
	return true


func _begin_summon() -> void:
	_helpers_summoned = true
	_summoning = true
	attacking = false
	hurt_time = 0.0
	invulnerable = 0.0
	attack_area.monitoring = false
	velocity.x = 0.0
	sprite.play("ability")


func _on_summon_animation_finished() -> void:
	if not _summoning or sprite.animation != "ability" or dead:
		return
	_summoning = false
	hurt_time = 0.0
	_summon_helper_golems()


func _summon_helper_golems() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for offset in [-72.0, 72.0]:
		var helper := GOLEM_SCENE.instantiate() as Enemy
		if helper == null:
			continue
		parent.add_child(helper)
		var spawn := global_position + Vector2(offset, 0.0)
		if _arena_world_bounds.has_area():
			spawn.x = clampf(spawn.x, _arena_world_bounds.position.x + 30.0, _arena_world_bounds.end.x - 30.0)
		helper.global_position = spawn
		if is_instance_valid(player) and player.has_method("award_energy_from_enemy"):
			helper.died.connect(Callable(player, "award_energy_from_enemy"))
