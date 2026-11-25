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
		_check(hud.get_node("HealthFrame") is TextureRect, "HUD has health frame")
		_check(hud.get_node("HealthFrame").texture.resource_path.ends_with("Horror Healthbar.png"), "HUD uses supplied healthbar art")
		_check(hud.get_node("HealthFrame").size == Vector2(96, 48), "health frame is 96 by 48")
		_check(hud.get_node("EnergySegments").get_child_count() == 5, "energy meter has five vertical segments")
		hud.set_energy(8, 5)
		_check(hud.get("energy") == 5, "HUD clamps energy to capacity")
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
