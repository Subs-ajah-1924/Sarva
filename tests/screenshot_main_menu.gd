extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: Node = load("res://scenes/ui/main-menu.tscn").instantiate()
	root.add_child(scene)

	var title: Label = scene.get_node("Sarva")
	var shadow: Label = scene.get_node("TitleShadow")
	print("reveal_start=", title.visible_characters, "/", shadow.visible_characters)

	for i in 18:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/opencode/main-menu.png")

	await create_timer(1.2).timeout
	print("reveal_end=", title.visible_characters, "/", shadow.visible_characters)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/opencode/main-menu-final.png")
	quit()
