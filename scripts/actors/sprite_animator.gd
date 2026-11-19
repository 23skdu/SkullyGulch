class_name SpriteAnimator
extends Node

## State-driven animation bridge for 2D actors. Plays named clips on an
## AnimatedSprite2D (AtlasTexture SpriteFrames) when available, and provides
## subtle procedural walk-bob / hit-flash feedback on static Sprite2D stand-ins.

signal animation_state_changed(state: StringName)

@export var animated_sprite_path: NodePath = NodePath("../AnimatedSprite2D")
@export var fallback_sprite_path: NodePath = NodePath("../Sprite2D")

var current_state: StringName = &"idle"

var _anim_sprite: AnimatedSprite2D = null
var _fallback_sprite: Sprite2D = null
var _base_y: float = 0.0
var _elapsed: float = 0.0

func _ready() -> void:
	_anim_sprite = get_node_or_null(animated_sprite_path) as AnimatedSprite2D
	_fallback_sprite = get_node_or_null(fallback_sprite_path) as Sprite2D
	if _fallback_sprite != null:
		_base_y = _fallback_sprite.position.y

func play_state(state: StringName) -> void:
	if state == current_state:
		return
	current_state = state
	animation_state_changed.emit(current_state)
	if _anim_sprite != null and _anim_sprite.sprite_frames != null:
		if _anim_sprite.sprite_frames.has_animation(current_state):
			_anim_sprite.play(current_state)

func _process(delta: float) -> void:
	if _fallback_sprite == null:
		return
	_elapsed += delta
	match current_state:
		&"walk":
			_fallback_sprite.position.y = _base_y + sin(_elapsed * 12.0) * 3.0
		&"attack":
			_fallback_sprite.position.y = _base_y - 4.0
		_:
			_fallback_sprite.position.y = lerpf(_fallback_sprite.position.y, _base_y, clampf(delta * 10.0, 0.0, 1.0))
