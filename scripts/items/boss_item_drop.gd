extends Area2D

@export var item_id := ""
@export var item_texture: Texture2D

var _elapsed := 0.0
var _collected := false

@onready var icon: Sprite2D = $Icon


func _ready() -> void:
	icon.texture = item_texture
	body_entered.connect(_on_body_entered)
	var pop := create_tween()
	pop.tween_property(icon, "scale", Vector2(1.12, 1.12), 0.16).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(icon, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.45).timeout
	if is_inside_tree():
		monitoring = true


func _process(delta: float) -> void:
	if _collected:
		return
	_elapsed += delta
	icon.position.y = sin(_elapsed * 3.2) * 3.5
	var pulse := 0.94 + (sin(_elapsed * 3.0) + 1.0) * 0.06
	icon.modulate = Color(pulse, pulse, pulse, 1.0)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.has_method("collect_boss_item"):
		return
	_collected = true
	set_deferred("monitoring", false)
	body.call("collect_boss_item", item_id)
	var pickup := create_tween()
	pickup.set_parallel(true)
	pickup.tween_property(icon, "scale", Vector2(1.35, 1.35), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pickup.tween_property(icon, "modulate:a", 0.0, 0.14)
	pickup.chain().tween_callback(queue_free)
