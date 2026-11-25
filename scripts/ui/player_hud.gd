extends Control

const HEALTH_FRAME = preload("res://assets/sprites/ui/Horror Healthbar.png")
const ENERGY_TEXTURE = preload("res://assets/sprites/ui/hands.png")

var health := 10
var max_health := 10
var energy := 0
var max_energy := 5

@onready var health_frame: TextureRect = $HealthFrame
@onready var health_fill: ColorRect = $HealthFrame/HealthFill
@onready var health_label: Label = $HealthFrame/HealthLabel
@onready var energy_segments: VBoxContainer = $EnergySegments

func _ready() -> void:
	health_frame.texture = HEALTH_FRAME
	for segment in energy_segments.get_children():
		segment.texture = ENERGY_TEXTURE
	_update_health()
	_update_energy()

func set_health(current: int, maximum: int) -> void:
	max_health = maxi(maximum, 1)
	health = clampi(current, 0, max_health)
	_update_health()

func set_energy(current: int, maximum: int) -> void:
	max_energy = maxi(maximum, 0)
	energy = clampi(current, 0, max_energy)
	_update_energy()

func _update_health() -> void:
	if not is_node_ready():
		return
	health_fill.size.x = 68.0 * float(health) / float(max_health)
	health_label.text = "%d / %d" % [health, max_health]

func _update_energy() -> void:
	if not is_node_ready():
		return
	for i in energy_segments.get_child_count():
		energy_segments.get_child(i).modulate.a = 1.0 if i < energy else 0.25
