extends CharacterBody2D

## Macaroni, the black tabby sidekick. Drifts around Skully as he pushes right,
## keeps to the three depth lanes, and meows on a seeded cadence.

signal meowed()

@export var leader_path: NodePath = NodePath("../Skully")
@export var bubble_path: NodePath = NodePath("MeowBubble")
@export var seed_value: int = 20261118
@export var move_speed: float = MacaroniRules.STEP_SPEED
@export var view_width: float = 1280.0
@export var camera_path: NodePath = NodePath("../../Camera2D")

var target: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var next_meow_at: float = 0.0
var leader: Node2D = null
var camera: Camera2D = null
var bubble: Label = null
var meow_display_left: float = 0.0

func _ready() -> void:
	leader = get_node_or_null(leader_path) as Node2D
	camera = get_node_or_null(camera_path) as Camera2D
	bubble = get_node_or_null(bubble_path) as Label
	next_meow_at = MacaroniRules.meow_interval(seed_value)
	target = global_position
	if bubble != null:
		bubble.visible = false
	z_index = DepthSort.z_index_for_y(global_position.y)

func _physics_process(delta: float) -> void:
	elapsed += delta
	_refresh_target()
	var step: Vector2 = MacaroniRules.step_toward(global_position, target, delta, move_speed)
	velocity = (step - global_position) / maxf(delta, 0.0001)
	move_and_slide()
	z_index = DepthSort.z_index_for_y(global_position.y)
	if MacaroniRules.should_meow(elapsed, next_meow_at):
		force_meow()
	if meow_display_left > 0.0:
		meow_display_left -= delta
		if meow_display_left <= 0.0 and bubble != null:
			bubble.visible = false

func force_meow() -> void:
	meowed.emit()
	EventBus.macaroni_meowed.emit()
	seed_value += 1
	next_meow_at = elapsed + MacaroniRules.meow_interval(seed_value)
	meow_display_left = 0.9
	if bubble != null:
		bubble.visible = true

func lane() -> int:
	return DepthSort.lane_for_y(global_position.y)

func _refresh_target() -> void:
	if leader == null:
		return
	if global_position.distance_to(target) < 12.0:
		var view_left: float = leader.global_position.x - view_width * 0.5
		if camera != null:
			view_left = camera.global_position.x - view_width * 0.5
		target = MacaroniRules.wander_target(
			seed_value, leader.global_position, view_left, view_width, DepthSort.LANE_COUNT
		)
		seed_value += 101
