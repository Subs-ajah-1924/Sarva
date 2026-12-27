extends Node2D

@export_range(-1, 1, 2) var shoot_direction: int = 1
@export var damage: int = 1
@export var cooldown: float = 1.0
@export var warning_time: float = 0.35
@export var active_time: float = 0.22

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var trigger_area: Area2D = $TriggerArea
@onready var damage_area: Area2D = $DamageArea

var _busy := false
var _damage_active := false
var _hit_players: Array[int] = []


func _ready() -> void:
	shoot_direction = -1 if shoot_direction < 0 else 1
	sprite.flip_h = shoot_direction < 0
	damage_area.position.x = absf(damage_area.position.x) * shoot_direction
	trigger_area.body_entered.connect(_on_trigger_body_entered)
	damage_area.monitoring = false
	sprite.play("idle")


func _physics_process(_delta: float) -> void:
	if not _damage_active:
		return
	for body in damage_area.get_overlapping_bodies():
		_hit_body(body)


func _on_trigger_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not _busy:
		_fire()


func _fire() -> void:
	_busy = true
	_hit_players.clear()
	sprite.play("fire")
	await get_tree().create_timer(warning_time).timeout
	_damage_active = true
	damage_area.monitoring = true
	await get_tree().create_timer(active_time).timeout
	_damage_active = false
	damage_area.monitoring = false
	await sprite.animation_finished
	sprite.play("idle")
	await get_tree().create_timer(cooldown).timeout
	_busy = false


func _hit_body(body: Node2D) -> void:
	if not body.is_in_group("player") or not body.has_method("take_hit"):
		return
	var body_id := body.get_instance_id()
	if _hit_players.has(body_id):
		return
	_hit_players.append(body_id)
	body.take_hit(shoot_direction, damage)
