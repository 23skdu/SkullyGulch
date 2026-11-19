extends Node2D

## Harmless rolling scenery. No hitbox, no damage, no combat signals: it only
## spins, bobs, wraps across the view, and participates in depth sorting.

@export var start_x: float = -48.0
@export var base_y: float = 96.0
@export var roll_speed: float = 160.0
@export var view_left: float = 0.0
@export var view_width: float = 1280.0
@export var spin_radius: float = 24.0
@export var seed_value: int = 3

var elapsed: float = 0.0
var phase: float = 0.0
var sprite: Sprite2D = null
var base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	phase = rng.randf_range(0.0, TAU)
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		base_scale = sprite.scale
	_apply_motion()

func _process(delta: float) -> void:
	elapsed += delta
	_apply_motion()

func _apply_motion() -> void:
	global_position.x = TumbleweedRules.roll_x(
		start_x, elapsed, roll_speed, view_left, view_width
	)
	global_position.y = TumbleweedRules.bob_y(base_y, elapsed, phase)
	rotation = TumbleweedRules.spin_angle(elapsed, roll_speed, spin_radius)
	z_index = DepthSort.z_index_for_y(global_position.y)
	if sprite != null:
		var facing: float = 1.0 if roll_speed >= 0.0 else -1.0
		sprite.scale = Vector2(base_scale.x * facing, base_scale.y)
