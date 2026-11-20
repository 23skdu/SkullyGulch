class_name MacaroniAnimator
extends Node2D

## 4-state AnimatedSprite2D driver for Macaroni (idle, trot, meow, pounce_eat).

signal animation_changed(anim_name: StringName)

const SHEET_PATH: String = "res://assets/sprites/sidekicks/macaroni_sheet.png"
const FRAME_SIZE: int = 256
const COLS: int = 4
const DISPLAY_SCALE: Vector2 = Vector2(0.24, 0.24)

var anim_sprite: AnimatedSprite2D = null
var current_anim: StringName = &"idle"

var _lock_timer: float = 0.0

func _ready() -> void:
	_setup_sprite()
	set_state(&"idle")

func _setup_sprite() -> void:
	var parent: Node = get_parent()
	if parent != null:
		var static_sprite: Sprite2D = parent.get_node_or_null("Sprite2D") as Sprite2D
		if static_sprite != null:
			static_sprite.visible = false
	anim_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim_sprite == null:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.name = "AnimatedSprite2D"
		add_child(anim_sprite)
	anim_sprite.scale = DISPLAY_SCALE
	var sheet: Texture2D = load(SHEET_PATH) as Texture2D
	if sheet != null:
		anim_sprite.sprite_frames = _build_frames(sheet)

func _build_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var specs: Array[Dictionary] = [
		{"name": &"idle", "row": 0, "fps": 4.0, "loop": true},
		{"name": &"trot", "row": 1, "fps": 9.0, "loop": true},
		{"name": &"meow", "row": 2, "fps": 7.0, "loop": false},
		{"name": &"pounce_eat", "row": 3, "fps": 10.0, "loop": false},
	]
	for spec: Dictionary in specs:
		var anim_name: StringName = spec["name"]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(spec["fps"]))
		frames.set_animation_loop(anim_name, bool(spec["loop"]))
		var row: int = int(spec["row"])
		for col: int in range(COLS):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(col * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
			frames.add_frame(anim_name, atlas)
	return frames

func trigger_meow() -> void:
	_lock_timer = 0.45
	current_anim = &""
	set_state(&"meow")

func trigger_eat() -> void:
	_lock_timer = 0.55
	current_anim = &""
	set_state(&"pounce_eat")

func update_motion(velocity: Vector2, delta: float) -> void:
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
		if _lock_timer > 0.0:
			return
	if velocity.length() > 10.0:
		set_state(&"trot")
	else:
		set_state(&"idle")
	if anim_sprite != null and absf(velocity.x) > 4.0:
		anim_sprite.flip_h = velocity.x < 0.0

func set_state(anim_name: StringName) -> void:
	if anim_name == current_anim and anim_sprite != null and anim_sprite.is_playing():
		return
	current_anim = anim_name
	animation_changed.emit(current_anim)
	if anim_sprite != null and anim_sprite.sprite_frames != null:
		if anim_sprite.sprite_frames.has_animation(current_anim):
			anim_sprite.play(current_anim)
