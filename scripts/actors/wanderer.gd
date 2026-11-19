extends Node2D

## A lane-bound wandering monster (desert rat or hatchling Snek). Patrol is
## seeded and visual depth follows Y; hit tests are gated by DepthSort lanes.

@export var patrol_width: float = 120.0
@export var speed: float = 42.0
@export var seed_value: int = 7

var _origin_x: float = 0.0
var _phase: float = 0.0

func _ready() -> void:
	_origin_x = global_position.x
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_phase = rng.randf_range(0.0, TAU)
	z_index = DepthSort.z_index_for_y(global_position.y)

func _process(delta: float) -> void:
	_phase += delta * speed / maxf(patrol_width, 1.0)
	global_position.x = _origin_x + sin(_phase) * patrol_width
	z_index = DepthSort.z_index_for_y(global_position.y)

func lane() -> int:
	return DepthSort.lane_for_y(global_position.y)
