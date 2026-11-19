extends Node2D

## Hitscan feedback for the drawn shot. Uses 2D physics raycasting against
## layer 3 (enemy HurtboxComponents) gated by DepthSort lanes, with a safe
## group fallback for actors spawned before the first physics tick.

signal target_hit(target: Node2D, damage: int)

@export var weapon_data: WeaponData
@export var shooter_path: NodePath = NodePath("../DepthSorted/Skully")
@export var target_parent_path: NodePath = NodePath("../DepthSorted")
@export var range: float = 900.0
@export var damage: int = 4
@export var stance_multiplier: float = 1.0
@export var bullet_speed: float = 1650.0
@export var tracer_lifetime: float = 0.09

var shots_fired: int = 0
var hits_landed: int = 0
var last_bullet: Bullet2D = null

var _shooter: Node2D = null
var _target_parent: Node = null
var _tracer_from: Vector2 = Vector2.ZERO
var _tracer_to: Vector2 = Vector2.ZERO
var _tracer_timer: float = 0.0

func _ready() -> void:
	if weapon_data != null:
		range = weapon_data.range_2d
		damage = weapon_data.damage
	_shooter = get_node_or_null(shooter_path) as Node2D
	_target_parent = get_node_or_null(target_parent_path)
	EventBus.revolver_fired.connect(_on_revolver_fired)

func _on_revolver_fired(_chambers_remaining: int) -> void:
	fire_hitscan()

func fire_hitscan() -> void:
	shots_fired += 1
	if _shooter == null:
		return
	var from: Vector2 = _shooter.global_position
	var to: Vector2 = from + Vector2(range, 0.0)
	var target: Node2D = _find_target_physics(from)
	if target == null:
		target = _find_target_lane_group(from)
	if target != null:
		to = target.global_position
		if target.has_method("apply_damage"):
			var target_armor: int = int(target.get("armor")) if target.get("armor") != null else 0
			var target_resist: float = (
				float(target.get("resist_percent"))
				if target.get("resist_percent") != null
				else 0.0
			)
			var resolved: int = DamageMath.resolve(
				damage, stance_multiplier, false, target_armor, target_resist, false
			)
			target.call("apply_damage", resolved)
			hits_landed += 1
			target_hit.emit(target, resolved)
	_tracer_from = from + Vector2(22.0, -6.0)
	_tracer_to = to
	_tracer_timer = tracer_lifetime
	_spawn_bullet(_tracer_from, _tracer_to)
	queue_redraw()

func _spawn_bullet(from: Vector2, to: Vector2) -> void:
	var bullet := Bullet2D.new()
	add_child(bullet)
	bullet.launch(from, to, bullet_speed)
	last_bullet = bullet

func _find_target_physics(from: Vector2) -> Node2D:
	var world: World2D = get_world_2d()
	if world == null:
		return null
	var space: PhysicsDirectSpaceState2D = world.direct_space_state
	if space == null:
		return null
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(range, 0.0), 4)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit.get("collider", null)
	if not (collider is Node):
		return null
	var node: Node = collider as Node
	var actor: Node2D = node as Node2D
	if actor != null and not actor.has_method("apply_damage") and actor.get_parent() is Node2D:
		actor = actor.get_parent() as Node2D
	if actor == null or not actor.visible or not actor.has_method("apply_damage"):
		return null
	if _target_parent != null and actor.get_parent() != _target_parent:
		return null
	if not DepthSort.can_interact_lanes(
		DepthSort.lane_for_y(from.y), DepthSort.lane_for_y(actor.global_position.y)
	):
		return null
	return actor

func _find_target_lane_group(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_x: float = INF
	for node in get_tree().get_nodes_in_group("shootable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var candidate: Node2D = node as Node2D
		if _target_parent != null and candidate.get_parent() != _target_parent:
			continue
		if not candidate.visible:
			continue
		var offset: float = candidate.global_position.x - from.x
		if offset <= 0.0 or offset > range:
			continue
		if not DepthSort.can_interact_lanes(
			DepthSort.lane_for_y(from.y), DepthSort.lane_for_y(candidate.global_position.y)
		):
			continue
		if candidate.global_position.x < best_x:
			best_x = candidate.global_position.x
			best = candidate
	return best

func _process(delta: float) -> void:
	if _tracer_timer <= 0.0:
		return
	_tracer_timer -= delta
	if _tracer_timer <= 0.0:
		queue_redraw()

func _draw() -> void:
	if _tracer_timer <= 0.0:
		return
	var alpha: float = clampf(_tracer_timer / maxf(tracer_lifetime, 0.001), 0.0, 1.0)
	draw_line(_tracer_from, _tracer_to, Color(1.0, 0.91, 0.58, alpha), 3.0)
	draw_circle(_tracer_to, 7.0, Color(1.0, 0.62, 0.24, alpha * 0.8))
