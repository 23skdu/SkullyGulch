class_name SkullyAnimator
extends Node2D

## Builds and drives Skully Gulch's 4-state AnimatedSprite2D (idle, walk,
## shoot, reload) from assets/sprites/characters/skully_gulch_sheet.png.

signal animation_changed(anim_name: StringName)

const SHEET_PATH: String = "res://assets/sprites/characters/skully_gulch_sheet.png"
const FRAME_SIZE: int = 256
const COLS: int = 4
const DISPLAY_SCALE: Vector2 = Vector2(0.32, 0.32)  # 82 px tall = crisp open-desert scale

var anim_sprite: AnimatedSprite2D = null
var current_anim: StringName = &"idle"
var current_weather: StringName = Weather.WEATHER_CLEAR
var hat_flutter_angle: float = 0.0
var hat_flutter_offset: Vector2 = Vector2.ZERO

var _shoot_timer: float = 0.0
var _reloading: bool = false
var _drunk_phase: float = 0.0
var _wind_phase: float = 0.0

func _ready() -> void:
	_setup_animated_sprite()
	EventBus.revolver_fired.connect(_on_revolver_fired)
	EventBus.revolver_reload_started.connect(_on_reload_started)
	EventBus.revolver_reload_finished.connect(_on_reload_finished)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.state_reset.connect(_on_state_reset)
	set_state(&"idle")

func _setup_animated_sprite() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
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
		{"name": &"walk", "row": 1, "fps": 9.0, "loop": true},
		{"name": &"shoot", "row": 2, "fps": 14.0, "loop": false},
		{"name": &"reload", "row": 3, "fps": 6.0, "loop": true},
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

func is_windy_or_storming() -> bool:
	return current_weather == Weather.WEATHER_RAIN or current_weather == Weather.WEATHER_LIGHTNING

func update_motion(velocity: Vector2, delta: float) -> void:
	if is_windy_or_storming():
		_wind_phase += delta
		var gust_strength: float = 1.45 if current_weather == Weather.WEATHER_LIGHTNING else 1.0
		hat_flutter_angle = (sin(_wind_phase * 11.5) * 0.18 + cos(_wind_phase * 19.0) * 0.07) * gust_strength
		hat_flutter_offset = Vector2(
			sin(_wind_phase * 9.0) * 3.0 * gust_strength,
			-absf(sin(_wind_phase * 7.5)) * 4.5 * gust_strength
		)
		queue_redraw()
	else:
		if hat_flutter_angle != 0.0 or hat_flutter_offset != Vector2.ZERO:
			hat_flutter_angle = 0.0
			hat_flutter_offset = Vector2.ZERO
			queue_redraw()
		_wind_phase = 0.0
	if anim_sprite != null:
		var base_rot: float = hat_flutter_angle * 0.25
		if GameState.is_drunk():
			_drunk_phase += delta
			anim_sprite.rotation = base_rot + sin(_drunk_phase * 4.5) * 0.14
			anim_sprite.modulate = Color(1.0, 0.92, 0.72, 1.0)
		else:
			_drunk_phase = 0.0
			anim_sprite.rotation = base_rot
			anim_sprite.modulate = Color.WHITE
	if _shoot_timer > 0.0:
		_shoot_timer = maxf(0.0, _shoot_timer - delta)
		if _shoot_timer > 0.0:
			return
	if _reloading:
		set_state(&"reload")
		return
	if velocity.length() > 8.0:
		set_state(&"walk")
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

func _on_revolver_fired(_chambers_remaining: int) -> void:
	_reloading = false
	_shoot_timer = 0.24
	current_anim = &""
	set_state(&"shoot")

func _on_reload_started(_needed: int) -> void:
	_reloading = true
	_shoot_timer = 0.0
	set_state(&"reload")

func _on_reload_finished(_loaded: int) -> void:
	_reloading = false
	set_state(&"idle")

func _on_weather_changed(kind: StringName) -> void:
	current_weather = kind

func _on_state_reset() -> void:
	_reloading = false
	_shoot_timer = 0.0
	current_weather = Weather.WEATHER_CLEAR
	hat_flutter_angle = 0.0
	hat_flutter_offset = Vector2.ZERO
	set_state(&"idle")
	queue_redraw()

func _draw() -> void:
	if not is_windy_or_storming():
		return
	# Animated cowboy hat brim flutter in storm/wind gusts above Skully's skull
	var hat_pos: Vector2 = Vector2(0.0, -34.0) + hat_flutter_offset
	draw_set_transform(hat_pos, hat_flutter_angle, Vector2.ONE)
	draw_line(Vector2(-19.0, 2.0), Vector2(19.0, 0.0), Color(0.20, 0.13, 0.09, 0.92), 4.5)
	draw_rect(Rect2(-10.0, -10.0, 20.0, 11.0), Color(0.18, 0.11, 0.08, 0.92))
	draw_line(Vector2(-10.0, -1.0), Vector2(10.0, -1.0), Color(0.84, 0.64, 0.28, 0.95), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
