extends CanvasLayer

enum Style { NIGHTBORNE, DEMON_SLIME, REINFORCED_GOLEM, BRINGER }

const ART := "res://assets/sprites/enemies/bosses/sub_boss/boss_healthbars_gotik/"
const FILL_SIZE := Vector2(180, 14)

@export var style: Style = Style.NIGHTBORNE
@export var encounter_distance := 260.0

@onready var panel: Control = $Panel
@onready var back: Sprite2D = $Panel/Back
@onready var fill: Sprite2D = $Panel/Fill
@onready var frame: Sprite2D = $Panel/Frame
@onready var title: Label = $Panel/Title

var _boss: Node2D
var _player: Node2D
var _ratio := 1.0
var _alpha := 0.0


func _ready() -> void:
	add_to_group("boss_health_bars")
	_boss = get_parent() as Node2D
	_boss.connect("health_changed", set_health)
	var prefix := ["NightBorne", "Demon_Slime", "Golem_Reinforced", "NightBorne"][style] as String
	back.texture = load(ART + prefix + "_back.png")
	fill.texture = load(ART + prefix + "_fill.png")
	var frame_suffix := "_frame_no_name.png" if style == Style.BRINGER else "_frame.png"
	frame.texture = load(ART + prefix + frame_suffix)
	title.visible = style == Style.BRINGER
	title.text = "Bringer of Death"
	panel.modulate.a = 0.0
	panel.visible = false
	set_health(1, 1)


func set_health(current: int, maximum: int) -> void:
	_ratio = clampf(float(current) / maxi(maximum, 1), 0.0, 1.0)
	if is_node_ready():
		_update_fill()


func _update_fill() -> void:
	fill.visible = _ratio > 0.0
	fill.region_rect = Rect2(Vector2.ZERO, Vector2(floorf(FILL_SIZE.x * _ratio), FILL_SIZE.y))


func _in_encounter() -> bool:
	if not is_instance_valid(_boss) or not is_instance_valid(_player) or _boss.get("dead"):
		return false
	if style == Style.REINFORCED_GOLEM:
		var arena: Rect2 = _boss.get("_arena_world_bounds")
		if arena.has_area():
			var shape := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
			var center := shape.global_position if shape else _player.global_position
			return arena.has_point(center)
	return _boss.global_position.distance_to(_player.global_position) <= encounter_distance


func _process(delta: float) -> void:
	if not is_instance_valid(_boss):
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var show_bar := _in_encounter()
	if show_bar:
		var distance := _boss.global_position.distance_to(_player.global_position)
		for other in get_tree().get_nodes_in_group("boss_health_bars"):
			if other == self or not other._in_encounter():
				continue
			var other_distance: float = other._boss.global_position.distance_to(_player.global_position)
			if other_distance < distance:
				show_bar = false
				break
	_alpha = move_toward(_alpha, 1.0 if show_bar else 0.0, delta * 5.0)
	panel.visible = _alpha > 0.0
	panel.modulate.a = _alpha
