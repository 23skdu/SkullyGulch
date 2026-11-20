class_name OrdnanceComponent
extends Node2D

## Handles Skully's secondary frontier ordnance:
## - Sticks of Dynamite (G): arcing fuse + AoE explosion across all lanes.
## - Throwing Knives (F): fast spinning blades with close-range bonus damage.

const DYNAMITE_ACTION: StringName = &"dynamite_throw"
const KNIFE_ACTION: StringName = &"knife_throw"
const CRAFT_ACTION: StringName = &"craft_dynamite"

@export var target_parent_path: NodePath = NodePath("../../")

var last_dynamite: DynamiteStick = null
var last_knife: ThrowingKnife = null
var _dynamite_cd: float = 0.0
var _knife_cd: float = 0.0
var _elapsed: float = 0.0
var _throws_count: int = 0

func _physics_process(delta: float) -> void:
	_elapsed += delta
	_dynamite_cd = maxf(0.0, _dynamite_cd - delta)
	_knife_cd = maxf(0.0, _knife_cd - delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(DYNAMITE_ACTION):
		try_throw_dynamite()
	elif event.is_action_pressed(KNIFE_ACTION):
		try_throw_knife()
	elif event.is_action_pressed(CRAFT_ACTION):
		try_craft_dynamite()

func try_craft_dynamite() -> int:
	return GameState.craft_dynamite_from_turds()

func try_throw_dynamite() -> bool:
	if not DynamiteRules.can_throw(GameState.dynamite, _dynamite_cd):
		return false
	if not GameState.spend_dynamite(1):
		return false
	_dynamite_cd = DynamiteRules.COOLDOWN
	var origin: Vector2 = global_position + Vector2(18.0, -14.0)
	var dest: Vector2 = origin + Vector2(DynamiteRules.THROW_DISTANCE, 14.0)
	var stick := DynamiteStick.new()
	add_child(stick)
	stick.launch(origin, dest, get_node_or_null(target_parent_path))
	last_dynamite = stick
	EventBus.dynamite_thrown.emit(dest)
	return true

func try_throw_knife() -> bool:
	if not ThrowingKnifeRules.can_throw(GameState.knives, _knife_cd):
		return false
	if not GameState.spend_knife(1):
		return false
	_knife_cd = ThrowingKnifeRules.COOLDOWN
	_throws_count += 1
	var origin: Vector2 = global_position + Vector2(20.0, -8.0)
	var drunk: bool = GameState.is_drunk()
	var scatter_y: float = TequilaRules.aim_scatter_y(_elapsed, _throws_count) if drunk else 0.0
	var lane_drift: int = TequilaRules.drunk_lane_drift(_elapsed, _throws_count) if drunk else 0
	var dest: Vector2 = origin + Vector2(ThrowingKnifeRules.KNIFE_RANGE, scatter_y)
	var target: Node2D = _find_knife_target(origin, lane_drift)
	if target != null:
		dest = target.global_position
		var close: bool = (target.global_position.x - origin.x) <= 220.0
		var raw: int = ThrowingKnifeRules.effective_damage(ThrowingKnifeRules.KNIFE_DAMAGE, close)
		var resolved: int = DamageMath.resolve(raw, 1.0, false, 0, 0.0, false)
		if target.has_method("apply_damage"):
			target.call("apply_damage", resolved)
	var knife := ThrowingKnife.new()
	add_child(knife)
	knife.launch(origin, dest)
	last_knife = knife
	EventBus.knife_thrown.emit(origin)
	return true

func _find_knife_target(origin: Vector2, lane_drift: int = 0) -> Node2D:
	if not is_inside_tree():
		return null
	var target_parent: Node = get_node_or_null(target_parent_path)
	var best: Node2D = null
	var best_x: float = INF
	var aim_lane: int = clampi(
		DepthSort.lane_for_y(origin.y) + lane_drift, 0, DepthSort.LANE_COUNT - 1
	)
	for node in get_tree().get_nodes_in_group("shootable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy: Node2D = node as Node2D
		if target_parent != null and enemy.get_parent() != target_parent:
			continue
		if not enemy.visible:
			continue
		var dx: float = enemy.global_position.x - origin.x
		if dx <= 0.0 or dx > ThrowingKnifeRules.KNIFE_RANGE:
			continue
		if not DepthSort.can_interact_lanes(
			aim_lane, DepthSort.lane_for_y(enemy.global_position.y)
		):
			continue
		if enemy.global_position.x < best_x:
			best_x = enemy.global_position.x
			best = enemy
	return best
