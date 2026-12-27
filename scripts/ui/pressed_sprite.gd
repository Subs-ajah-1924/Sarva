extends RefCounted


static func move_label(label: Label, pressed: bool, state: Dictionary) -> void:
	if label == null:
		return
	if pressed and not state.has("offset"):
		var offset := Vector2(0, 1.5) * label.scale.y
		state["offset"] = offset
		label.position += offset
	elif not pressed and state.has("offset"):
		label.position -= Vector2(state["offset"])
		state.erase("offset")


static func bind(button: BaseButton, sprite: Sprite2D, pressed_texture: Texture2D, label: Label = null) -> void:
	var normal := sprite.texture
	var state := {}
	button.button_down.connect(func():
		sprite.texture = pressed_texture
		move_label(label, true, state)
	)
	button.button_up.connect(func():
		sprite.texture = normal
		move_label(label, false, state)
	)
	button.visibility_changed.connect(func():
		if not button.is_visible_in_tree():
			sprite.texture = normal
			move_label(label, false, state)
	)
