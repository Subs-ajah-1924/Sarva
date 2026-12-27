extends Node2D

@export var damage: int = 1
@export var cooldown: float = 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var damage_area: Area2D = $DamageArea
@onready var thrust_sfx: AudioStreamPlayer2D = $ThrustSfx

var _damage_active := false
var _hit_players: Array[int] = []


func _ready() -> void:
	damage_area.monitoring = false
	sprite.animation = "rise"
	sprite.frame = 0
	sprite.stop()
	sprite.hide()
	_cycle_forever()


func _physics_process(_delta: float) -> void:
	_damage_active = _is_spike_extended()
	damage_area.monitoring = _damage_active
	if not _damage_active:
		return
	for body in damage_area.get_overlapping_bodies():
		_hit_body(body)


func _is_spike_extended() -> bool:
	if not sprite.visible:
		return false
	if sprite.animation == "rise":
		return sprite.frame >= 8
	if sprite.animation == "lower":
		return sprite.frame <= 6
	return false



func _cycle_forever() -> void:
	while is_inside_tree():
		_hit_players.clear()
		sprite.show()
		sprite.play("rise")
		thrust_sfx.play()
		# The recording has a long silent tail after the thrust.
		get_tree().create_timer(0.7, false).timeout.connect(thrust_sfx.stop)
		await sprite.animation_finished
		if not is_inside_tree():
			return
		sprite.play("lower")
		await sprite.animation_finished
		if not is_inside_tree():
			return
		sprite.hide()
		await get_tree().create_timer(cooldown).timeout


func _hit_body(body: Node2D) -> void:
	if not body.is_in_group("player") or not body.has_method("take_hit"):
		return
	var body_id := body.get_instance_id()
	if _hit_players.has(body_id):
		return
	_hit_players.append(body_id)
	var knockback_direction := signi(body.global_position.x - global_position.x)
	if knockback_direction == 0:
		knockback_direction = 1
	body.take_hit(knockback_direction, damage)
