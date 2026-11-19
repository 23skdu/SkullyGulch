extends Node2D

## A lane-bound wandering monster (desert rat or hatchling Snek). Patrol is
## seeded and visual depth follows Y; hit tests are gated by DepthSort lanes.
## Snakes start hidden and only wake once the rider reaches their screen.

signal defeated(enemy_id: StringName)

@export var enemy_id: StringName = &"enemy.sand_rat"
@export var max_health: int = 1
@export var screen_index: int = 0
@export var activation_x: float = -1.0
@export var leader_path: NodePath = NodePath("../Skully")
@export var patrol_width: float = 120.0
@export var speed: float = 42.0
@export var seed_value: int = 7

var health: int = 1
var active: bool = true

var _leader: Node2D = null
var _origin_x: float = 0.0
var _phase: float = 0.0

func _ready() -> void:
	health = max_health
	active = activation_x < 0.0
	visible = active
	_leader = get_node_or_null(leader_path) as Node2D
	add_to_group("shootable")
	add_to_group("screen_enemy")
	_origin_x = global_position.x
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_phase = rng.randf_range(0.0, TAU)
	z_index = DepthSort.z_index_for_y(global_position.y)

func _process(delta: float) -> void:
	if not active:
		if _leader == null or _leader.global_position.x < activation_x:
			return
		active = true
		visible = true
	_phase += delta * speed / maxf(patrol_width, 1.0)
	global_position.x = _origin_x + sin(_phase) * patrol_width
	z_index = DepthSort.z_index_for_y(global_position.y)

func lane() -> int:
	return DepthSort.lane_for_y(global_position.y)

func apply_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return
	health -= amount
	EventBus.damage_dealt.emit(amount, self)
	if health > 0:
		return
	defeated.emit(enemy_id)
	EventBus.enemy_defeated.emit(enemy_id)
	GameState.add_bounty(2)
	queue_free()
