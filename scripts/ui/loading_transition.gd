extends Node

const PLAYER_FRAMES: SpriteFrames = preload("res://assets/sprites/player/player_frames.tres")
const PIXEL_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const MINIMUM_DISPLAY_TIME := 0.65
const FADE_TIME := 0.2

var _canvas: CanvasLayer
var _screen: Control
var _runner: AnimatedSprite2D
var _loading_label: Label
var _transitioning := false
var _dot_timer := 0.0
var _dot_count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_loading_screen()


func _process(delta: float) -> void:
	if not _transitioning:
		return
	_dot_timer += delta
	if _dot_timer >= 0.32:
		_dot_timer = 0.0
		_dot_count = (_dot_count + 1) % 4
		_loading_label.text = "NOW LOADING" + ".".repeat(_dot_count)


func _build_loading_screen() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "LoadingCanvas"
	_canvas.layer = 120
	_canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_canvas)

	_screen = Control.new()
	_screen.name = "LoadingScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.visible = false
	_canvas.add_child(_screen)

	var background := ColorRect.new()
	background.name = "DarkBackground"
	background.color = Color("#090a12")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(background)

	_runner = AnimatedSprite2D.new()
	_runner.name = "LoadingRunner"
	_runner.sprite_frames = PLAYER_FRAMES
	_runner.animation = "run"
	_runner.scale = Vector2(1.45, 1.45)
	_runner.play("run")
	_screen.add_child(_runner)

	_loading_label = Label.new()
	_loading_label.name = "LoadingText"
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_loading_label.offset_left = 40.0
	_loading_label.offset_top = 151.0
	_loading_label.offset_right = -40.0
	_loading_label.offset_bottom = 177.0
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_override("font", PIXEL_FONT)
	_loading_label.add_theme_font_size_override("font_size", 7)
	_loading_label.add_theme_color_override("font_color", Color("#e4e0f4"))
	_loading_label.text = "NOW LOADING"
	_screen.add_child(_loading_label)
	get_viewport().size_changed.connect(_layout_loading_screen)
	_layout_loading_screen()


func _layout_loading_screen() -> void:
	var visible_size := get_viewport().get_visible_rect().size
	_runner.position = Vector2(visible_size.x * 0.5, visible_size.y * 0.42)
	_loading_label.offset_top = visible_size.y * 0.56
	_loading_label.offset_bottom = visible_size.y * 0.66


func change_scene(scene_path: String) -> Error:
	if _transitioning:
		return ERR_BUSY
	_transitioning = true
	_dot_timer = 0.0
	_dot_count = 0
	_loading_label.text = "NOW LOADING"
	_screen.modulate.a = 0.0
	_screen.visible = true
	var started_at := Time.get_ticks_msec()

	var fade_in := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_in.tween_property(_screen, "modulate:a", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	await fade_in.finished

	var request_error := ResourceLoader.load_threaded_request(scene_path, "PackedScene", true)
	if request_error != OK:
		await _hide_screen()
		return request_error

	var load_status := ResourceLoader.load_threaded_get_status(scene_path)
	while load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		load_status = ResourceLoader.load_threaded_get_status(scene_path)

	if load_status != ResourceLoader.THREAD_LOAD_LOADED:
		push_error("Gagal memuat scene %s (status: %s)" % [scene_path, load_status])
		await _hide_screen()
		return ERR_CANT_OPEN

	var packed_scene := ResourceLoader.load_threaded_get(scene_path) as PackedScene
	if packed_scene == null:
		push_error("Scene tidak valid: %s" % scene_path)
		await _hide_screen()
		return ERR_INVALID_DATA

	var elapsed := float(Time.get_ticks_msec() - started_at) / 1000.0
	if elapsed < MINIMUM_DISPLAY_TIME:
		await get_tree().create_timer(MINIMUM_DISPLAY_TIME - elapsed, true, false, true).timeout

	var change_error := get_tree().change_scene_to_packed(packed_scene)
	if change_error != OK:
		push_error("Gagal membuka scene %s: %s" % [scene_path, error_string(change_error)])
		await _hide_screen()
		return change_error
	var save_error: Error = SaveManager.save_scene_path(scene_path)
	if save_error != OK and scene_path.begins_with("res://scenes/levels/"):
		push_warning("Level terbuka, tetapi save gagal ditulis: %s" % error_string(save_error))

	await get_tree().process_frame
	await get_tree().create_timer(0.08, true, false, true).timeout
	await _hide_screen()
	return OK


func _hide_screen() -> void:
	var fade_out := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_out.tween_property(_screen, "modulate:a", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	await fade_out.finished
	_screen.visible = false
	_transitioning = false
