extends Control

signal interact_pressed

const HEALTH_FRAME = preload("res://assets/sprites/ui/healthbar/healthbar_frame.png")
const ENERGY_TEXTURE = preload("res://assets/sprites/ui/healthbar/hands_frame.png")
const INTERACT_TEXTURE = preload("res://assets/sprites/ui/buttons/pixel-interact-button.svg")
const HEALTH_FILL_WIDTH := 84.0
const HEALTH_FILL_HEIGHT := 14.0
const HEALTH_TRACK_WIDTH := 84.0
const HEALTH_TRACK_HEIGHT := 14.0
const ENERGY_FILL_WIDTH := 64.0
const ENERGY_FILL_HEIGHT := 51.0
const ENERGY_FILL_BOTTOM := 121.0
const ENERGY_TEXTURE_HEIGHT := 64.0
const JOYSTICK_HIT_RADIUS := 58.0
const JOYSTICK_MAX_DISTANCE := 48.0
const JOYSTICK_DEADZONE := 0.18
const DESIGN_VIEWPORT_WIDTH := 480.0
const MOBILE_RIGHT_SAFE_MARGIN := 16.0
const HEAL_TOUCH_SIZE := Vector2(96.0, 40.0)

var health := 10
var max_health := 10
var energy := 0
var max_energy := 5

@onready var health_track: Sprite2D = get_node_or_null("HealthbarTrack")
@onready var health_frame: Sprite2D = get_node_or_null("HealthbarTrack/HealthbarFrame")
@onready var health_fill: Sprite2D = get_node_or_null("HealthbarTrack/HealthbarFill")
@onready var pause_button: Button = get_node_or_null("PauseButton")
@onready var joystick: Sprite2D = get_node_or_null("Joystick")
@onready var pause_icon: Sprite2D = get_node_or_null("HealthbarTrack/Pause")
@onready var attack_icon: Sprite2D = get_node_or_null("Attack")
@onready var attack_touch: TouchScreenButton = get_parent().get_node_or_null("AttackTouch")
@onready var dash_icon: Sprite2D = get_node_or_null("Dash")
@onready var jump_icon: Sprite2D = get_node_or_null("Jump")
@onready var energy_frame: Sprite2D = get_node_or_null("HandsFill/HandsFrame")
@onready var energy_fill: Sprite2D = get_node_or_null("HandsFill")

var _joystick_touch_index := -1
var _joystick_mouse_active := false
var _right_touch_buttons: Array[TouchScreenButton] = []
var _applied_right_offset := 0.0
var _attack_texture: Texture2D
var _attack_scale := Vector2.ONE
var _interact_mode := false
var _base_control_scales: Dictionary = {}
var _base_touch_scales: Dictionary = {}

func _ready() -> void:
	if attack_icon:
		_attack_texture = attack_icon.texture
		_attack_scale = attack_icon.scale
	if attack_touch and not attack_touch.pressed.is_connected(_on_attack_touch_pressed):
		attack_touch.pressed.connect(_on_attack_touch_pressed)
	if pause_button:
		const pressed_sprite := preload("res://scripts/ui/pressed_sprite.gd")
		pressed_sprite.bind(pause_button, $HealthbarTrack/Pause, preload("res://assets/sprites/ui/buttons/pressed/stone_buttons_pressed/16px/btn_pause_pressed.png"))
		pause_button.pressed.connect(GameAudio.play_click)
		pause_button.pressed.connect(_open_pause_menu)
	var hud_layer := get_parent()
	if hud_layer:
		for button_name in ["AttackTouch", "DashTouch", "JumpTouch"]:
			var touch_button := hud_layer.get_node_or_null(button_name)
			if touch_button is TouchScreenButton:
				_right_touch_buttons.append(touch_button)
	get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	_create_heal_touch_button()
	if health_frame:
		health_frame.texture = HEALTH_FRAME
	if energy_frame:
		energy_frame.texture = ENERGY_TEXTURE
	if health_fill:
		health_fill.region_enabled = true
	if health_track:
		health_track.region_enabled = true
	if energy_fill:
		energy_fill.region_enabled = true
	for control_icon in [joystick, attack_icon, dash_icon, jump_icon]:
		if control_icon:
			_base_control_scales[control_icon] = control_icon.scale
	for touch_button in _right_touch_buttons:
		_base_touch_scales[touch_button] = touch_button.scale
	_update_health()
	_update_energy()
	GameSettings.controls_opacity_changed.connect(set_controls_opacity)
	GameSettings.controls_scale_changed.connect(set_controls_scale)
	set_controls_opacity(GameSettings.controls_opacity)
	set_controls_scale(GameSettings.controls_scale)


func set_controls_opacity(value: float) -> void:
	var alpha := clampf(value, 0.25, 1.0)
	for control_icon in [joystick, attack_icon, dash_icon, jump_icon]:
		if control_icon:
			control_icon.self_modulate.a = alpha


func set_controls_scale(value: float) -> void:
	var multiplier := clampf(value, 0.75, 1.25)
	for control_icon in [joystick, dash_icon, jump_icon]:
		if is_instance_valid(control_icon):
			var original_scale: Vector2 = _base_control_scales[control_icon]
			control_icon.scale = original_scale * multiplier
	if attack_icon:
		var base_attack_scale: Vector2 = _base_control_scales.get(attack_icon, _attack_scale)
		if _interact_mode:
			var displayed_size := _attack_texture.get_size() * base_attack_scale * multiplier
			attack_icon.scale = displayed_size / INTERACT_TEXTURE.get_size()
		else:
			attack_icon.scale = base_attack_scale * multiplier
	for touch_button in _base_touch_scales:
		if is_instance_valid(touch_button):
			var original_touch_scale: Vector2 = _base_touch_scales[touch_button]
			touch_button.scale = original_touch_scale * multiplier

func set_interact_mode(enabled: bool) -> void:
	if _interact_mode == enabled:
		return
	_interact_mode = enabled
	if attack_icon:
		if enabled:
			var displayed_attack_size := _attack_texture.get_size() * _attack_scale * GameSettings.controls_scale
			attack_icon.texture = INTERACT_TEXTURE
			var interact_texture_size := INTERACT_TEXTURE.get_size()
			attack_icon.scale = Vector2(
				displayed_attack_size.x / interact_texture_size.x,
				displayed_attack_size.y / interact_texture_size.y
			)
		else:
			attack_icon.texture = _attack_texture
			attack_icon.scale = _attack_scale * GameSettings.controls_scale
	if attack_touch:
		attack_touch.action = "interact" if enabled else "attack"
		attack_touch.process_mode = Node.PROCESS_MODE_ALWAYS if enabled else Node.PROCESS_MODE_INHERIT

func _on_attack_touch_pressed() -> void:
	if _interact_mode:
		interact_pressed.emit()

func _create_heal_touch_button() -> void:
	if health_track == null:
		return
	var touch_button := TouchScreenButton.new()
	touch_button.name = "HealTouch"
	touch_button.action = "heal"
	touch_button.passby_press = true
	touch_button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	var hit_shape := RectangleShape2D.new()
	hit_shape.size = HEAL_TOUCH_SIZE
	touch_button.shape = hit_shape
	touch_button.position = health_track.position
	add_child(touch_button)

func _update_responsive_layout() -> void:
	var safe_margin := MOBILE_RIGHT_SAFE_MARGIN if OS.has_feature("mobile") else 0.0
	var target_offset := get_viewport_rect().size.x - DESIGN_VIEWPORT_WIDTH - safe_margin
	var offset_change := target_offset - _applied_right_offset
	if is_zero_approx(offset_change):
		return
	for visual in [pause_icon, attack_icon, dash_icon, jump_icon]:
		if visual:
			visual.position.x += offset_change
	if pause_button:
		pause_button.position.x += offset_change
	for touch_button in _right_touch_buttons:
		touch_button.position.x += offset_change
	_applied_right_offset = target_offset

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _joystick_touch_index == -1 and _is_joystick_start(event.position):
			_joystick_touch_index = event.index
			_update_joystick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _joystick_touch_index:
			_release_joystick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _joystick_touch_index:
		_update_joystick(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if (
			event.pressed
			and not _joystick_mouse_active
			and _joystick_touch_index == -1
			and _is_joystick_start(event.position)
		):
			_joystick_mouse_active = true
			_update_joystick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _joystick_mouse_active:
			_release_joystick()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _joystick_mouse_active:
		_update_joystick(event.position)
		get_viewport().set_input_as_handled()

func _is_joystick_start(screen_position: Vector2) -> bool:
	if joystick == null:
		return false
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	return local_position.distance_to(joystick.position) <= JOYSTICK_HIT_RADIUS * GameSettings.controls_scale

func _update_joystick(screen_position: Vector2) -> void:
	if joystick == null:
		return
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	var offset := local_position - joystick.position
	var raw_axis := clampf(offset.x / (JOYSTICK_MAX_DISTANCE * GameSettings.controls_scale), -1.0, 1.0)
	var direction := signf(raw_axis) if absf(raw_axis) > JOYSTICK_DEADZONE else 0.0
	Input.action_release("move_left")
	Input.action_release("move_right")
	if direction < 0.0:
		Input.action_press("move_left")
	elif direction > 0.0:
		Input.action_press("move_right")
	joystick.self_modulate = Color(0.7, 1.0, 1.0, GameSettings.controls_opacity)

func _release_joystick() -> void:
	_joystick_touch_index = -1
	_joystick_mouse_active = false
	# The release touch event may not arrive while the scene tree is paused.
	# Always clear both synthetic movement actions when resetting the joystick.
	Input.action_release("move_left")
	Input.action_release("move_right")
	if joystick:
		joystick.self_modulate = Color(1.0, 1.0, 1.0, GameSettings.controls_opacity)

func _exit_tree() -> void:
	_release_joystick()

func _open_pause_menu() -> void:
	_release_joystick()
	var pause_menu := get_tree().get_first_node_in_group("pause_menu")
	if pause_menu and pause_menu.has_method("open_menu"):
		pause_menu.call("open_menu")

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
	var ratio := float(health) / float(max_health)
	if health_fill:
		var width := maxf(1.0, HEALTH_FILL_WIDTH * ratio)
		health_fill.region_rect = Rect2(0.0, 0.0, width, HEALTH_FILL_HEIGHT)
		# Keep the left edge fixed so damage drains the fill toward the left.
		health_fill.offset.x = (width - HEALTH_FILL_WIDTH) * 0.5
	if health_track and health_fill:
		# Match the track's right edge to the fill's right edge so the empty
		# background never peeks past the HP fill as it drains left.
		var fill_right := health_fill.position.x + (health_fill.offset.x + health_fill.region_rect.size.x * 0.5) * health_fill.scale.x
		var track_width := clampf(fill_right + HEALTH_TRACK_WIDTH * 0.5, 1.0, HEALTH_TRACK_WIDTH)
		health_track.region_rect = Rect2(0.0, 0.0, track_width, HEALTH_TRACK_HEIGHT)
		health_track.offset.x = (track_width - HEALTH_TRACK_WIDTH) * 0.5

func _update_energy() -> void:
	if not is_node_ready() or energy_fill == null:
		return
	var ratio := 0.0
	if max_energy > 0:
		ratio = float(energy) / float(max_energy)
	var height := ENERGY_FILL_HEIGHT * ratio
	energy_fill.region_rect = Rect2(0.0, ENERGY_FILL_BOTTOM - height, ENERGY_FILL_WIDTH, height)
	energy_fill.offset.y = (ENERGY_FILL_BOTTOM - ENERGY_TEXTURE_HEIGHT) - height * 0.5
	energy_fill.self_modulate.a = 1.0 if height > 0.0 else 0.0
