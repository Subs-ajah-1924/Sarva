extends CharacterBody2D
class_name Player

const SPEED := 180.0
const ACCELERATION := 1400.0
const FRICTION := 1500.0
const JUMP_VELOCITY := -400.0
const SPRITE_OFFSET_X := 8.0
const ATTACK_WINDUP := 0.07
const ATTACK_ACTIVE := 0.10
const ATTACK_RECOVERY := 0.25
const ATTACK2_WINDUP := 0.11
const ATTACK2_ACTIVE := 0.12
const ATTACK2_RECOVERY := 0.21
const ATTACK_CHAIN_DELAY := 0.09
const HURT_TIME := 0.35
const BURN_TICK_INTERVAL := 1.0
const BURN_TICK_DAMAGE := 1
const DASH_SPEED := 420.0
const DASH_TIME := 0.18
const DASH_INVULNERABILITY_TIME := DASH_TIME
const DASH_COOLDOWN := 0.6
const AIR_DASH_RUN_SPEED_SCALE := 4.0
const AIR_DASH_TRAIL_INTERVAL := 0.035
const AIR_DASH_TRAIL_LIFETIME := 0.18
const COMBO_WINDOW := 0.35
const DEATH_OVERLAY: PackedScene = preload("res://scenes/ui/Death.tscn")
const PICKUP_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const BOSS_ITEM_ICONS := {
	"inti_zirah_golem": preload("res://assets/sprites/items/mob drob/inti_zirah_golem.png"),
	"pedang_bayangan_violet": preload("res://assets/sprites/items/mob drob/pedang_bayangan_violet.png"),
	"tanduk_api_iblis": preload("res://assets/sprites/items/mob drob/tanduk_api_iblis.png"),
}
const BOSS_ITEM_NAMES := {
	"inti_zirah_golem": "INTI ZIRAH GOLEM",
	"pedang_bayangan_violet": "PEDANG BAYANGAN VIOLET",
	"tanduk_api_iblis": "TANDUK API IBLIS",
}

signal health_changed(current: int, maximum: int)
signal energy_changed(current: int, maximum: int)
signal died(player: Player)
signal rusty_key_obtained
signal boss_item_collected(item_id: String)

@export var max_health := 10
@export var max_energy := 5
@export var post_hit_invulnerability := 0.5

var facing := 1
var hurt_time := 0.0
var health: int
var energy: int
var is_invulnerable := false
var invulnerability_time := 0.0
var _burn_remaining := 0.0
var _burn_tick_left := 0.0
var _burn_particles: CPUParticles2D
var _death_transition_running := false
var dead := false
var has_rusty_key := false
var collected_boss_items: Array[String] = []
var spawn_position := Vector2.ZERO
var attacking := false
var attack_type := 1
var attack_time := 0.0
var combo_time_left := 0.0
var attack_chain_delay_left := 0.0
var _attack_buffered := false
var hit_targets: Array[Node] = []
var dashing := false
var _dash_started_in_air := false
var _air_dash_trail_timer := 0.0
var dash_time := 0.0
var dash_cooldown := 0.0
var _hit_this_attack := false
var _hitstop_done := false
var _attack_done := false
var _was_in_air := false
var _fall_speed := 0.0
var _landing := false
var _recovering := false
var _apex_played := false
var _air_frames := 0
var _slide_ending := false
var _stomp_pass_through_enemy: Enemy
var _dash_pass_through_bosses: Array[PhysicsBody2D] = []
var _pickup_toast: Panel
var _pickup_toast_tween: Tween

var shake_time := 0.0
var shake_amp := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackHitbox
@onready var attack1_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var attack2_shape: CollisionShape2D = $AttackHitbox/Attack2CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var hit_sfx: AudioStreamPlayer = $HitSfx
@onready var miss_sfx: AudioStreamPlayer = $MissSfx
@onready var jump_sfx: AudioStreamPlayer = $JumpSfx
@onready var dash_sfx: AudioStreamPlayer = $DashSfx
@onready var landing_sfx: AudioStreamPlayer = $LandingSfx
@onready var dead_sfx: AudioStreamPlayer = $DeadSfx
@onready var respawn_sfx: AudioStreamPlayer = $RespawnSfx
@onready var healing_sfx: AudioStreamPlayer = $HealingSfx
@onready var run_sfx: AudioStreamPlayer = $RunSfx
@onready var healing_sprite: AnimatedSprite2D = get_node_or_null("HealingSprite")


func collect_boss_item(item_id: String) -> void:
	if item_id.is_empty() or collected_boss_items.has(item_id):
		return
	collected_boss_items.append(item_id)
	boss_item_collected.emit(item_id)
	GameAudio.play_item_pickup()
	_show_boss_item_notification(item_id)


func _show_boss_item_notification(item_id: String) -> void:
	if is_instance_valid(_pickup_toast):
		if _pickup_toast_tween and _pickup_toast_tween.is_running():
			_pickup_toast_tween.kill()
		var previous_canvas := _pickup_toast.get_parent()
		if is_instance_valid(previous_canvas):
			previous_canvas.queue_free()

	var canvas := CanvasLayer.new()
	canvas.name = "BossItemNotification"
	canvas.layer = 30
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(canvas)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -132.0
	panel.offset_top = -64.0
	panel.offset_right = 132.0
	panel.offset_bottom = -12.0
	panel.modulate.a = 0.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#20283b")
	style.border_color = Color("#d5bb79")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	canvas.add_child(panel)

	var icon := TextureRect.new()
	icon.texture = BOSS_ITEM_ICONS.get(item_id)
	icon.position = Vector2(10.0, 9.0)
	icon.size = Vector2(34.0, 34.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)

	var heading := Label.new()
	heading.position = Vector2(53.0, 8.0)
	heading.size = Vector2(168.0, 14.0)
	heading.text = "ITEM DIDAPATKAN"
	heading.add_theme_font_override("font", PICKUP_FONT)
	heading.add_theme_font_size_override("font_size", 5)
	heading.add_theme_color_override("font_color", Color("#f1d98b"))
	heading.add_theme_color_override("font_outline_color", Color("#111625"))
	heading.add_theme_constant_override("outline_size", 2)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(heading)

	var item_label := Label.new()
	item_label.position = Vector2(53.0, 25.0)
	item_label.size = Vector2(168.0, 20.0)
	item_label.text = BOSS_ITEM_NAMES.get(item_id, item_id.to_upper())
	item_label.add_theme_font_override("font", PICKUP_FONT)
	item_label.add_theme_font_size_override("font_size", 5)
	item_label.add_theme_color_override("font_color", Color("#f4e9cf"))
	item_label.add_theme_color_override("font_outline_color", Color("#111625"))
	item_label.add_theme_constant_override("outline_size", 2)
	item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(item_label)

	_pickup_toast = panel
	_pickup_toast_tween = create_tween()
	_pickup_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pickup_toast_tween.tween_property(panel, "offset_top", 16.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pickup_toast_tween.parallel().tween_property(panel, "offset_bottom", 68.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pickup_toast_tween.parallel().tween_property(panel, "modulate:a", 1.0, 0.18)
	_pickup_toast_tween.tween_interval(2.0)
	_pickup_toast_tween.tween_property(panel, "modulate:a", 0.0, 0.2)
	_pickup_toast_tween.tween_callback(func():
		if is_instance_valid(canvas):
			canvas.queue_free()
		if _pickup_toast == panel:
			_pickup_toast = null
			_pickup_toast_tween = null
	)


func _ready() -> void:
	spawn_position = global_position
	health = max_health
	energy = 0
	health_changed.emit(health, max_health)
	energy_changed.emit(energy, max_energy)
	sprite.animation_finished.connect(_on_animation_finished)
	
	hit_sfx.stream = load("res://assets/audio/sfx/char/keno damage.mp3")
	miss_sfx.stream = load("res://assets/audio/sfx/sword/basic attack rk keno.wav")
	jump_sfx.stream = load("res://assets/audio/sfx/char/jump.mp3")
	dash_sfx.stream = load("res://assets/audio/sfx/char/dash.mp3")
	landing_sfx.stream = load("res://assets/audio/sfx/char/landing.mp3")
	dead_sfx.stream = load("res://assets/audio/sfx/char/dead.mp3")
	respawn_sfx.stream = load("res://assets/audio/sfx/char/respawn.mp3")
	healing_sfx.stream = load("res://assets/audio/sfx/char/healing.mp3")
	run_sfx.stream = load("res://assets/audio/sfx/char/run.mp3")
	
	if healing_sprite:
		healing_sprite.hide()
		healing_sprite.animation_finished.connect(_on_healing_animation_finished)


func _process(delta: float) -> void:
	if shake_time > 0.0:
		shake_time -= delta / maxf(Engine.time_scale, 0.001)
		if shake_time <= 0.0:
			shake_time = 0.0
			camera.offset = Vector2.ZERO
		else:
			camera.offset = Vector2(randf_range(-shake_amp, shake_amp), randf_range(-shake_amp, shake_amp))


func _physics_process(delta: float) -> void:
	if dead:
		return
	_update_burn(delta)
	if dead:
		return
	combo_time_left = maxf(combo_time_left - delta, 0.0)
	if Input.is_action_just_pressed("heal"):
		_try_heal()
	if hurt_time > 0.0:
		hurt_time = maxf(hurt_time - delta, 0.0)
		if hurt_time <= 0.0:
			_recovering = true
	if invulnerability_time > 0.0:
		invulnerability_time = maxf(invulnerability_time - delta, 0.0)
		if invulnerability_time <= 0.0:
			is_invulnerable = false

	dash_cooldown = maxf(dash_cooldown - delta, 0.0)

	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		_start_dash()
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return

	if dashing:
		dash_time -= delta
		if _dash_started_in_air:
			_air_dash_trail_timer -= delta
			if _air_dash_trail_timer <= 0.0:
				_spawn_air_dash_trail()
				_air_dash_trail_timer = AIR_DASH_TRAIL_INTERVAL
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		if dash_time <= 0.0:
			dashing = false
			sprite.speed_scale = 1.0
			if invulnerability_time <= 0.0:
				is_invulnerable = false
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return

	if attack_chain_delay_left > 0.0:
		attack_chain_delay_left = maxf(attack_chain_delay_left - delta, 0.0)
		if attack_chain_delay_left <= 0.0 and _attack_buffered:
			if is_on_floor():
				_start_attack(2 if attack_type == 1 else 1)
				return
			_attack_buffered = false

	if not is_on_floor():
		velocity += get_gravity() * delta

	if hurt_time > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return
	if _recovering:
		if sprite.animation != "knockback_recover":
			sprite.play("knockback_recover")
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return

	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		_start_dash()
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return

	if attacking:
		_process_attack(delta)
		_move_and_slide_with_stomp_pass_through()
		_update_animation()
		return

	if Input.is_action_just_pressed("attack") and is_on_floor() and attack_chain_delay_left <= 0.0:
		if combo_time_left > 0.0 and _attack_done:
			_start_attack(2 if attack_type == 1 else 1)
		else:
			_start_attack(1)
		return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		jump_sfx.play()

	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1
		velocity.x = move_toward(velocity.x, direction * SPEED, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if not is_on_floor():
		_was_in_air = true
		_air_frames += 1
		_fall_speed = velocity.y
	elif _was_in_air and _air_frames > 4 and _fall_speed > 100.0 and absf(velocity.x) < 50.0:
		_landing = true
		_was_in_air = false
		_air_frames = 0
		_apex_played = false
		landing_sfx.play()
	elif is_on_floor():
		_air_frames = 0

	_move_and_slide_with_stomp_pass_through()
	_update_animation()


func _move_and_slide_with_stomp_pass_through() -> void:
	move_and_slide()
	_clear_dash_boss_exceptions()
	if is_instance_valid(_stomp_pass_through_enemy):
		var enemy_shape := _stomp_pass_through_enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if enemy_shape and enemy_shape.shape and body_collision_shape.shape:
			var player_bounds: Rect2 = body_collision_shape.global_transform * body_collision_shape.shape.get_rect()
			var enemy_bounds: Rect2 = enemy_shape.global_transform * enemy_shape.shape.get_rect()
			if player_bounds.position.y >= enemy_bounds.end.y:
				if not _dash_pass_through_bosses.has(_stomp_pass_through_enemy):
					remove_collision_exception_with(_stomp_pass_through_enemy)
				_stomp_pass_through_enemy = null
		return

	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var collider := collision.get_collider()
		if collision.get_normal().y <= -0.7 and collider is Enemy:
			_stomp_pass_through_enemy = collider as Enemy
			add_collision_exception_with(_stomp_pass_through_enemy)
			break


func _start_dash() -> void:
	_dash_started_in_air = not is_on_floor()
	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1
	dashing = true
	for node in get_tree().get_nodes_in_group("bosses"):
		if node is PhysicsBody2D and not _dash_pass_through_bosses.has(node):
			_dash_pass_through_bosses.append(node)
			add_collision_exception_with(node)
			node.add_collision_exception_with(self)
	dash_time = DASH_TIME
	invulnerability_time = DASH_INVULNERABILITY_TIME
	is_invulnerable = true
	dash_cooldown = DASH_COOLDOWN
	attacking = false
	_attack_buffered = false
	combo_time_left = 0.0
	attack_chain_delay_left = 0.0
	_slide_ending = false
	attack_area.monitoring = false
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	if _dash_started_in_air:
		sprite.speed_scale = AIR_DASH_RUN_SPEED_SCALE
		sprite.play("run")
		_air_dash_trail_timer = AIR_DASH_TRAIL_INTERVAL
		_spawn_air_dash_trail()
	else:
		sprite.speed_scale = 1.0
		sprite.play("dash")
	dash_sfx.play()


func _clear_dash_boss_exceptions(force: bool = false) -> void:
	if dashing and not force:
		return
	for index in range(_dash_pass_through_bosses.size() - 1, -1, -1):
		var boss := _dash_pass_through_bosses[index]
		if not is_instance_valid(boss):
			_dash_pass_through_bosses.remove_at(index)
			continue
		var boss_shape := boss.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not force and boss_shape and boss_shape.shape and body_collision_shape.shape:
			var player_bounds: Rect2 = body_collision_shape.global_transform * body_collision_shape.shape.get_rect()
			var boss_bounds: Rect2 = boss_shape.global_transform * boss_shape.shape.get_rect()
			if player_bounds.intersects(boss_bounds, true):
				continue
		if _stomp_pass_through_enemy != boss:
			remove_collision_exception_with(boss)
		boss.remove_collision_exception_with(self)
		_dash_pass_through_bosses.remove_at(index)


func _spawn_air_dash_trail() -> void:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return

	var trail := Sprite2D.new()
	trail.texture = texture
	trail.centered = true
	trail.offset = sprite.offset
	trail.flip_h = sprite.flip_h
	trail.z_index = sprite.z_index - 1
	trail.modulate = Color(0.35, 0.9, 1.0, 0.42)
	var trail_parent := get_parent()
	if trail_parent == null:
		return
	trail_parent.add_child(trail)
	trail.global_position = sprite.global_position
	trail.global_scale = sprite.global_scale

	var fade := create_tween()
	fade.tween_property(trail, "modulate:a", 0.0, AIR_DASH_TRAIL_LIFETIME)
	fade.tween_callback(trail.queue_free)


func _start_attack(type: int) -> void:
	attacking = true
	attack_type = type
	attack_time = 0.0
	combo_time_left = 0.0
	attack_chain_delay_left = 0.0
	hit_targets.clear()
	_hit_this_attack = false
	_hitstop_done = false
	_attack_done = false
	_attack_buffered = false
	sprite.play("attack2" if attack_type == 2 else "attack")
	attack_area.position.x = 20.0 * facing
	attack1_shape.position.x = 3.0 * facing
	attack2_shape.position.x = 4.0 * facing
	attack1_shape.set_deferred("disabled", attack_type == 2)
	attack2_shape.set_deferred("disabled", attack_type == 1)
	attack_area.monitoring = false

	hit_sfx.stream = load("res://assets/audio/sfx/char/keno damage.mp3")
	miss_sfx.stream = load("res://assets/audio/sfx/sword/basic attack rk keno.wav")
	miss_sfx.stop()
	miss_sfx.play()


func _process_attack(delta: float) -> void:
	attack_time += delta
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if Input.is_action_just_pressed("attack"):
		_attack_buffered = true

	var windup := ATTACK2_WINDUP if attack_type == 2 else ATTACK_WINDUP
	var active := ATTACK2_ACTIVE if attack_type == 2 else ATTACK_ACTIVE
	var recovery := ATTACK2_RECOVERY if attack_type == 2 else ATTACK_RECOVERY
	var in_window := attack_time >= windup and attack_time <= windup + active
	attack_area.monitoring = in_window
	if in_window:
		for body in attack_area.get_overlapping_bodies():
			if body in hit_targets or not body.has_method("take_hit"):
				continue
			hit_targets.append(body)
			if body.take_hit(facing, 1):
				_on_hit(body)

	if attack_time >= windup + active + recovery:
		_attack_done = true
		attack_area.monitoring = false
		attack1_shape.set_deferred("disabled", true)
		attack2_shape.set_deferred("disabled", true)
		if _attack_buffered:
			attacking = false
			attack_chain_delay_left = ATTACK_CHAIN_DELAY
		else:
			attacking = false
			combo_time_left = COMBO_WINDOW


func _on_hit(enemy: Node) -> void:
	if _hit_this_attack:
		return
	_hit_this_attack = true
	miss_sfx.stop()
	hit_sfx.play()

	shake_time = 0.10
	shake_amp = 6.0

	_spawn_hitspark(enemy.global_position + Vector2(0, -12), facing)

	if not _hitstop_done:
		_hitstop_done = true
		_do_hitstop()


func _do_hitstop() -> void:
	Engine.time_scale = 0.06
	var timer := get_tree().create_timer(0.05, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0


func apply_burn(duration: float) -> void:
	if dead or duration <= 0.0:
		return
	if _burn_remaining <= 0.0:
		_burn_tick_left = BURN_TICK_INTERVAL
	_burn_remaining = maxf(_burn_remaining, duration)
	if not is_instance_valid(_burn_particles):
		_burn_particles = CPUParticles2D.new()
		_burn_particles.name = "BurnParticles"
		_burn_particles.emitting = false
		_burn_particles.amount = 18
		_burn_particles.lifetime = 0.55
		_burn_particles.local_coords = false
		_burn_particles.position = body_collision_shape.position
		_burn_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_burn_particles.emission_rect_extents = Vector2(8, 15)
		_burn_particles.direction = Vector2.UP
		_burn_particles.spread = 30.0
		_burn_particles.gravity = Vector2(0, -35)
		_burn_particles.initial_velocity_min = 16.0
		_burn_particles.initial_velocity_max = 32.0
		_burn_particles.scale_amount_min = 2.0
		_burn_particles.scale_amount_max = 4.0
		var colors := Gradient.new()
		colors.colors = PackedColorArray([Color("#fff19a"), Color("#ff692b"), Color("#a8271700")])
		colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_burn_particles.color_ramp = colors
		add_child(_burn_particles)
	_burn_particles.emitting = true


func _update_burn(delta: float) -> void:
	if _burn_remaining <= 0.0:
		return
	var elapsed := minf(delta, _burn_remaining)
	_burn_remaining = maxf(0.0, _burn_remaining - delta)
	_burn_tick_left -= elapsed
	while _burn_tick_left <= 0.00001 and not dead:
		_burn_tick_left += BURN_TICK_INTERVAL
		health = maxi(health - BURN_TICK_DAMAGE, 0)
		health_changed.emit(health, max_health)
		if health <= 0:
			die()
	if _burn_remaining <= 0.0:
		_clear_burn()


func _clear_burn() -> void:
	_burn_remaining = 0.0
	_burn_tick_left = 0.0
	if is_instance_valid(_burn_particles):
		_burn_particles.emitting = false


func take_hit(direction: int, damage: int = 1) -> bool:
	if dead or is_invulnerable or dashing:
		return false
	health = maxi(health - maxi(damage, 0), 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		die()
		return true
	is_invulnerable = true
	invulnerability_time = post_hit_invulnerability
	hurt_time = HURT_TIME
	attacking = false
	_attack_buffered = false
	combo_time_left = 0.0
	attack_chain_delay_left = 0.0
	_recovering = false
	attack_area.monitoring = false
	velocity = Vector2(direction * 150.0, -120.0)
	sprite.play("hurt")
	return true

func heal(amount: int) -> int:
	var restored := mini(maxi(amount, 0), max_health - health)
	if restored <= 0:
		return 0
	health += restored
	health_changed.emit(health, max_health)
	if healing_sprite and healing_sprite.sprite_frames.has_animation("healing"):
		healing_sprite.play("healing")
		healing_sprite.show()
	return restored


func _try_heal() -> void:
	if energy <= 0 or health >= max_health:
		return
	if heal(1) != 1:
		return
	energy -= 1
	energy_changed.emit(energy, max_energy)
	healing_sfx.play()


func _on_healing_animation_finished() -> void:
	if healing_sprite and healing_sprite.animation == "healing":
		healing_sprite.hide()


func add_energy(amount: int = 1) -> void:
	if dead:
		return
	var before := energy
	energy = mini(energy + maxi(amount, 0), max_energy)
	if energy != before:
		energy_changed.emit(energy, max_energy)


func award_energy_from_enemy(_enemy: Node = null) -> void:
	add_energy(1)


func die() -> void:
	if dead:
		return
	dead = true
	_clear_burn()
	dashing = false
	_clear_dash_boss_exceptions(true)
	attacking = false
	_attack_buffered = false
	combo_time_left = 0.0
	attack_chain_delay_left = 0.0
	hurt_time = 0.0
	_recovering = false
	attack_time = 0.0
	dash_time = 0.0
	velocity = Vector2.ZERO
	is_invulnerable = false
	invulnerability_time = 0.0
	energy = 0
	energy_changed.emit(energy, max_energy)
	attack_area.set_deferred("monitoring", false)
	attack_area.set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	for collision_shape in find_children("CollisionShape2D", "CollisionShape2D", true, false):
		collision_shape.set_deferred("disabled", true)
	died.emit(self)
	if run_sfx.playing:
		run_sfx.stop()
	dead_sfx.play()
	sprite.play("death")
	_run_death_transition()


func _run_death_transition() -> void:
	if _death_transition_running:
		return
	_death_transition_running = true
	var overlay := DEATH_OVERLAY.instantiate()
	get_tree().root.add_child(overlay)
	await overlay.play_death()
	await overlay.restart_requested
	if dead:
		await overlay.play_respawn()
	await overlay.fade_out()
	if dead:
		var current_scene_path := get_tree().current_scene.scene_file_path
		await LoadingTransition.change_scene(current_scene_path)


func respawn(at: Vector2) -> void:
	_clear_burn()
	_clear_dash_boss_exceptions(true)
	global_position = at
	dead = false
	health = max_health
	energy = 0
	health_changed.emit(health, max_health)
	energy_changed.emit(energy, max_energy)
	velocity = Vector2.ZERO
	attacking = false
	_attack_buffered = false
	combo_time_left = 0.0
	attack_chain_delay_left = 0.0
	dashing = false
	hurt_time = 0.0
	attack_time = 0.0
	dash_time = 0.0
	dash_cooldown = 0.0
	is_invulnerable = true
	invulnerability_time = 0.85
	facing = 1
	hit_targets.clear()
	_hit_this_attack = false
	_hitstop_done = false
	_attack_done = false
	_was_in_air = false
	_fall_speed = 0.0
	_landing = false
	_recovering = false
	_apex_played = false
	_air_frames = 0
	_slide_ending = false
	attack_area.set_deferred("monitoring", false)
	attack_area.set_deferred("monitorable", false)
	collision_layer = 1
	collision_mask = 3
	for collision_shape in find_children("CollisionShape2D", "CollisionShape2D", true, false):
		collision_shape.set_deferred("disabled", false)
	attack2_shape.set_deferred("disabled", true)
	sprite.modulate = Color.WHITE
	sprite.play("idle")
	respawn_sfx.play()


func _on_animation_finished() -> void:
	if sprite.animation == "knockback_recover":
		_recovering = false
		return
	if sprite.animation in ["attack", "attack2"]:
		return


func _update_animation() -> void:
	if dead:
		return
	_update_run_sfx()
	sprite.flip_h = facing < 0
	# Keep the sprite origin aligned with the collision body in both directions.
	# flip_h mirrors the artwork; shifting offset as well makes it drift left.
	sprite.offset.x = SPRITE_OFFSET_X

	if hurt_time > 0.0:
		if sprite.animation != "hurt": sprite.play("hurt")
		return
	if _recovering:
		if sprite.animation != "knockback_recover":
			sprite.play("knockback_recover")
		return
	if dashing:
		if _dash_started_in_air:
			sprite.speed_scale = AIR_DASH_RUN_SPEED_SCALE
			if sprite.animation != "run":
				sprite.play("run")
			return
		sprite.speed_scale = 1.0
		if sprite.animation == "slide_start" and not sprite.is_playing():
			sprite.play("dash")
		elif sprite.animation not in ["slide_start", "dash", "slide_end"]:
			sprite.play("slide_start")
		return
	if attacking:
		var attack_animation := "attack2" if attack_type == 2 else "attack"
		if sprite.animation != attack_animation:
			sprite.play(attack_animation)
		return
	if not is_on_floor():
		_apex_played = _apex_played or sprite.animation == "jump_apex"
		if velocity.y < -20.0:
			if sprite.animation != "jump":
				sprite.play("jump")
		elif velocity.y > 20.0:
			if sprite.animation != "fall":
				sprite.play("fall")
		elif not _apex_played:
			_apex_played = true
			if sprite.animation != "jump_apex":
				sprite.play("jump_apex")
		return
	if _landing:
		if sprite.animation not in ["land", "land_hard"]:
			if absf(_fall_speed) > 260.0:
				sprite.play("land_hard")
			else:
				sprite.play("land")
		if not sprite.is_playing():
			_landing = false
		else:
			return
	if absf(velocity.x) > 1.0:
		if sprite.animation == "run_stop":
			if sprite.is_playing():
				return
		if sprite.animation not in ["run", "run_start"]:
			if sprite.animation == "idle":
				sprite.play("run_start")
			else:
				sprite.play("run")
		elif sprite.animation == "run_start" and not sprite.is_playing():
			sprite.play("run")
	else:
		if sprite.animation == "run":
			sprite.play("run_stop")
		elif sprite.animation == "run_stop" and sprite.is_playing():
			return
		else:
			sprite.play("idle")


func _update_run_sfx() -> void:
	var should_play := is_on_floor() and not dashing and not attacking and hurt_time <= 0.0 and not _recovering and absf(velocity.x) > 10.0
	if should_play:
		if not run_sfx.playing:
			run_sfx.play()
	elif run_sfx.playing:
		run_sfx.stop()


func _spawn_hitspark(pos: Vector2, dir: int) -> void:
	var spark := CPUParticles2D.new()
	spark.one_shot = true
	spark.explosiveness = 1.0
	spark.amount = 16
	spark.lifetime = 0.28
	spark.direction = Vector2(dir, -0.35).normalized()
	spark.spread = 45.0
	spark.initial_velocity_min = 90.0
	spark.initial_velocity_max = 190.0
	spark.gravity = Vector2(0.0, 280.0)
	spark.scale_amount_min = 1.0
	spark.scale_amount_max = 2.5
	spark.color = Color(1.0, 0.85, 0.3)
	spark.z_index = 20
	spark.position = pos
	get_parent().add_child(spark)
	var timer := get_tree().create_timer(0.4, true, false, true)
	timer.timeout.connect(spark.queue_free)
