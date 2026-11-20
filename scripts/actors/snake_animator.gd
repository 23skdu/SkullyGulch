class_name SnakeAnimator
extends Node2D

## Multi-pose AnimatedSprite2D driver for Sneklet (slither / coil / strike)
## and Snek (coil / burrow / strike). Attaches synchronously as a Node2D child
## so there are zero deferred orphan races in tests or runtime.

signal pose_changed(pose: StringName)

const SNEKLET_SHEET: String = "res://assets/sprites/enemies/sneklet_sheet.png"
const SNEK_SHEET: String = "res://assets/sprites/boss/snek_sheet.png"
const FRAME_SIZE: int = 256
const COLS: int = 4

@export var is_boss: bool = false

var anim_sprite: AnimatedSprite2D = null
var current_pose: StringName = &"slither"

var _strike_timer: float = 0.0

func _ready() -> void:
	_setup_sprite()
	set_pose(&"coil" if is_boss else &"slither")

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
	anim_sprite.scale = Vector2(0.56, 0.56) if is_boss else Vector2(0.28, 0.28)
	var sheet_path: String = SNEK_SHEET if is_boss else SNEKLET_SHEET
	var sheet: Texture2D = load(sheet_path) as Texture2D
	if sheet != null:
		anim_sprite.sprite_frames = _build_frames(sheet)

func _build_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var specs: Array[Dictionary] = []
	if is_boss:
		specs = [
			{"name": &"coil", "row": 0, "fps": 5.0, "loop": true},
			{"name": &"burrow", "row": 1, "fps": 7.0, "loop": true},
			{"name": &"strike", "row": 2, "fps": 12.0, "loop": false},
		]
	else:
		specs = [
			{"name": &"slither", "row": 0, "fps": 7.0, "loop": true},
			{"name": &"coil", "row": 1, "fps": 8.0, "loop": true},
			{"name": &"strike", "row": 2, "fps": 12.0, "loop": false},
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

func trigger_strike(duration: float = 0.32) -> void:
	_strike_timer = maxf(0.05, duration)
	current_pose = &""
	set_pose(&"strike")

func sync_wanderer_state(ai_state: StringName, delta: float) -> void:
	if _strike_timer > 0.0:
		_strike_timer = maxf(0.0, _strike_timer - delta)
		if _strike_timer > 0.0:
			return
	match ai_state:
		&"telegraph", &"alert":
			set_pose(&"coil")
		&"attack":
			trigger_strike()
		_:
			set_pose(&"slither")

func sync_boss_phase(phase: StringName) -> void:
	match phase:
		&"burrow", &"lair":
			set_pose(&"burrow")
		&"collapse":
			trigger_strike(0.4)
		_:
			set_pose(&"coil")

func set_pose(pose: StringName) -> void:
	if pose == current_pose and anim_sprite != null and anim_sprite.is_playing():
		return
	current_pose = pose
	pose_changed.emit(current_pose)
	if anim_sprite != null and anim_sprite.sprite_frames != null:
		if anim_sprite.sprite_frames.has_animation(current_pose):
			anim_sprite.play(current_pose)
