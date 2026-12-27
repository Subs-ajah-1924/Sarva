extends "res://scripts/enemies/enemy.gd"

@export var animation_cache_key := ""
@export var animation_specs: Array[Dictionary] = []
@export var death_drop_id := ""
@export var death_drop_texture: Texture2D

const BOSS_DROP_SCENE: PackedScene = preload("res://scenes/items/boss_item_drop.tscn")

static var _sprite_frames_cache: Dictionary = {}


func _die() -> void:
	if dead:
		return
	if not death_drop_id.is_empty() and death_drop_texture:
		_spawn_death_drop()
	super._die()


func _spawn_death_drop() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var drop := BOSS_DROP_SCENE.instantiate() as Area2D
	if drop == null:
		return
	drop.set("item_id", death_drop_id)
	drop.set("item_texture", death_drop_texture)
	parent.add_child(drop)
	drop.global_position = global_position + Vector2(0.0, -22.0)


func _ready() -> void:
	_build_sprite_frames()
	super._ready()
	sprite.play("idle")


func _build_sprite_frames() -> void:
	if not animation_cache_key.is_empty() and _sprite_frames_cache.has(animation_cache_key):
		sprite.sprite_frames = _sprite_frames_cache[animation_cache_key]
		return

	var frames := SpriteFrames.new()
	frames.clear_all()
	for spec in animation_specs:
		var animation_name := StringName(spec.get("name", ""))
		if animation_name.is_empty():
			continue
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, float(spec.get("fps", 10.0)))
		frames.set_animation_loop(animation_name, bool(spec.get("loop", false)))
		if spec.has("files"):
			_add_file_frames(frames, animation_name, spec["files"])
		elif spec.has("sheet"):
			_add_sheet_frames(frames, animation_name, spec)

	sprite.sprite_frames = frames
	if not animation_cache_key.is_empty():
		_sprite_frames_cache[animation_cache_key] = frames


func _add_file_frames(frames: SpriteFrames, animation_name: StringName, paths: Array) -> void:
	for path in paths:
		var texture := load(String(path)) as Texture2D
		if texture:
			frames.add_frame(animation_name, texture)


func _add_sheet_frames(frames: SpriteFrames, animation_name: StringName, spec: Dictionary) -> void:
	var sheet := load(String(spec["sheet"])) as Texture2D
	if sheet == null:
		push_warning("Sprite sheet tidak dapat dimuat untuk animasi %s." % animation_name)
		return
	var frame_width := int(spec.get("frame_width", 0))
	var frame_height := int(spec.get("frame_height", 0))
	var columns := maxi(int(spec.get("columns", 1)), 1)
	var start_frame := maxi(int(spec.get("start_frame", 0)), 0)
	var frame_count := maxi(int(spec.get("frame_count", 0)), 0)
	for index in frame_count:
		var sheet_index := start_frame + index
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(
			(sheet_index % columns) * frame_width,
			floori(float(sheet_index) / float(columns)) * frame_height,
			frame_width,
			frame_height
		)
		frame.filter_clip = true
		frames.add_frame(animation_name, frame)
