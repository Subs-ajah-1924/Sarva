extends SceneTree

var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func _run() -> void:
	var level := (load("res://scenes/levels/level_1.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await physics_frame
	var hud := level.get_node_or_null("PlayerHUD")
	_check(hud != null, "level has player HUD")
	if hud:
		var frame := hud.get_node_or_null("HealthbarTrack/HealthbarFrame")
		_check(frame is Sprite2D and frame.texture.resource_path.ends_with("healthbar_frame.png"), "HUD frame has no bottom bar")
		hud.set_energy(8, 5)
		_check(hud.get("energy") == 5, "HUD clamps energy to capacity")
		var track := hud.get_node_or_null("HealthbarTrack")
		var fill := hud.get_node_or_null("HealthbarTrack/HealthbarFill")
		_check(fill is Sprite2D and fill.texture.resource_path.ends_with("healthbar_fill.png"), "health fill uses green bar art")
		_check(track is Sprite2D and track.texture.resource_path.ends_with("healthbar_track.png"), "health fill has empty track art")
		if fill:
			hud.set_health(5, 10)
			_check(is_equal_approx(fill.region_rect.size.x, 42.0), "health fill shrinks with current HP")
		var icon := hud.get_node_or_null("HealthbarTrack/HandsFrame")
		_check(icon is Sprite2D and icon.texture.resource_path.ends_with("hands_frame.png"), "energy container has no red bar")
		var energy_fill := hud.get_node_or_null("HealthbarTrack/HandsFill")
		_check(energy_fill is Sprite2D and energy_fill.texture.resource_path.ends_with("hands_fill.png"), "energy fill is separate from container")
		if energy_fill:
			hud.set_energy(0, 5)
			_check(not energy_fill.visible, "energy fill hides when empty")
			hud.set_energy(5, 5)
			_check(energy_fill.visible and is_equal_approx(energy_fill.region_rect.size.y, 51.0), "energy fill is full at max energy")
			hud.set_energy(2, 5)
			_check(is_equal_approx(energy_fill.region_rect.size.y, 20.4), "energy fill tracks energy")
	var player := level.get_node("Player")
	var slime := level.get_node("Slime")
	_check(player.get("energy") == 0, "energy starts empty")
	player.health = player.max_health - 2
	player.add_energy(2)
	_check(InputMap.has_action("heal") and InputMap.action_get_events("heal")[0].physical_keycode == KEY_H, "heal action is bound to physical H")
	_check(player.heal_from_energy() == 2 and player.health == player.max_health and player.energy == 0, "energy healing restores HP and spends energy")
	slime.died.emit(slime)
	_check(player.get("energy") == 1, "enemy death grants one energy")
	for i in 6:
		player.add_energy()
	_check(player.get("energy") == 5, "energy clamps at five")
	if failures == 0:
		print("ALL TESTS PASSED")
	quit(1 if failures else 0)
