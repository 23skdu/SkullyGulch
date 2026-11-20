extends Actor2D

## Macaroni, the black tabby sidekick. Drifts around Skully as he pushes right,
## keeps to the three depth lanes, and calls out on a seeded cadence.

signal meowed()
signal ate_mouse(enemy_id: StringName)

@export var leader_path: NodePath = NodePath("../Skully")
@export var meow_player_path: NodePath = NodePath("MeowPlayer")
@export var seed_value: int = 20261118
@export var move_speed: float = MacaroniRules.STEP_SPEED
@export var view_width: float = 1280.0
@export var camera_path: NodePath = NodePath("../../Camera2D")
@export var eat_range: float = 78.0

var target: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var next_meow_at: float = 0.0
var mice_eaten: int = 0
var leader: Node2D = null
var camera: Camera2D = null
var meow_player: AudioStreamPlayer2D = null
var _animator: MacaroniAnimator = null

func _ready() -> void:
	leader = get_node_or_null(leader_path) as Node2D
	camera = get_node_or_null(camera_path) as Camera2D
	meow_player = get_node_or_null(meow_player_path) as AudioStreamPlayer2D
	_animator = get_node_or_null("MacaroniAnimator") as MacaroniAnimator
	if _animator == null:
		_animator = MacaroniAnimator.new()
		_animator.name = "MacaroniAnimator"
		add_child(_animator)
	next_meow_at = MacaroniRules.meow_interval(seed_value)
	target = global_position
	z_index = DepthSort.z_index_for_y(global_position.y)

func _physics_process(delta: float) -> void:
	elapsed += delta
	_refresh_target()
	var step: Vector2 = MacaroniRules.step_toward(global_position, target, delta, move_speed)
	velocity = (step - global_position) / maxf(delta, 0.0001)
	move_and_slide()
	z_index = DepthSort.z_index_for_y(global_position.y)
	_try_eat_nearby_mouse()
	if _animator != null:
		_animator.update_motion(velocity, delta)
	if MacaroniRules.should_meow(elapsed, next_meow_at):
		force_meow()

func force_meow() -> void:
	meowed.emit()
	EventBus.macaroni_meowed.emit()
	if _animator != null:
		_animator.trigger_meow()
	if meow_player != null and meow_player.stream != null:
		# A small seeded pitch shift keeps repeated calls from sounding cloned.
		meow_player.pitch_scale = 1.0 + float((seed_value % 7) - 3) * 0.025
		meow_player.play()
	seed_value += 1
	next_meow_at = elapsed + MacaroniRules.meow_interval(seed_value)

func _try_eat_nearby_mouse() -> bool:
	if not is_inside_tree():
		return false
	var my_lane: int = lane()
	for node in get_tree().get_nodes_in_group("shootable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var rat: Node2D = node as Node2D
		if not rat.visible:
			continue
		var eid: Variant = rat.get("enemy_id")
		if eid != &"enemy.sand_rat":
			continue
		if not DepthSort.can_interact_lanes(my_lane, DepthSort.lane_for_y(rat.global_position.y)):
			continue
		if global_position.distance_to(rat.global_position) <= eat_range:
			mice_eaten += 1
			if _animator != null:
				_animator.trigger_eat()
			ate_mouse.emit(&"enemy.sand_rat")
			if rat.has_method("apply_damage"):
				rat.call("apply_damage", 999)
			return true
	return false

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
