class_name DynamiteStick
extends Node2D

## Thrown stick of dynamite that arcs onto the road, burns its fuse, then
## detonates in a multi-lane AoE blast resolved through DynamiteRules & DamageMath.

signal detonated(origin: Vector2, hits: int)

@export var base_damage: int = DynamiteRules.BASE_DAMAGE
@export var blast_radius: float = DynamiteRules.BLAST_RADIUS
@export var fuse_seconds: float = DynamiteRules.FUSE_SECONDS
@export var flight_seconds: float = DynamiteRules.FLIGHT_SECONDS

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var _target_parent: Node = null
var _elapsed: float = 0.0
var _exploded: bool = false
var _blast_timer: float = 0.0

func launch(from: Vector2, to: Vector2, target_parent: Node = null) -> void:
	start_pos = from
	target_pos = to
	_target_parent = target_parent
	global_position = from
	z_index = DepthSort.z_index_for_y(to.y) + 25
	queue_redraw()

func _process(delta: float) -> void:
	if _exploded:
		_blast_timer -= delta
		queue_redraw()
		if _blast_timer <= 0.0:
			queue_free()
		return
	_elapsed += delta
	if _elapsed < flight_seconds:
		var progress: float = _elapsed / maxf(flight_seconds, 0.001)
		global_position = DynamiteRules.arc_position(start_pos, target_pos, progress)
		rotation += delta * 11.0
	else:
		global_position = target_pos
		if _elapsed >= fuse_seconds:
			detonate()
	queue_redraw()

func detonate() -> int:
	if _exploded:
		return 0
	_exploded = true
	_blast_timer = 0.24
	rotation = 0.0
	var hits: int = 0
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("shootable"):
			if not is_instance_valid(node) or not (node is Node2D):
				continue
			var enemy: Node2D = node as Node2D
			if _target_parent != null and enemy.get_parent() != _target_parent:
				continue
			if not enemy.visible or not enemy.has_method("apply_damage"):
				continue
			var dist: float = global_position.distance_to(enemy.global_position)
			var raw: int = DynamiteRules.blast_damage(base_damage, dist, blast_radius)
			if raw > 0:
				var resolved: int = DamageMath.resolve(raw, 1.0, false, 0, 0.0, false)
				enemy.call("apply_damage", resolved)
				hits += 1
	EventBus.dynamite_exploded.emit(global_position, blast_radius)
	detonated.emit(global_position, hits)
	queue_redraw()
	return hits

func _draw() -> void:
	if _exploded:
		var ratio: float = clampf(_blast_timer / 0.24, 0.0, 1.0)
		var r: float = blast_radius * (1.0 - ratio * 0.45)
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.45, 0.12, ratio * 0.42))
		draw_circle(Vector2.ZERO, r * 0.62, Color(1.0, 0.84, 0.34, ratio * 0.72))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.94, 0.65, ratio * 0.85), 4.0)
		return
	# Red dynamite stick + black band + sparking lit fuse
	draw_rect(Rect2(-9.0, -4.0, 18.0, 8.0), Color(0.84, 0.16, 0.14, 1.0))
	draw_rect(Rect2(-2.0, -4.0, 4.0, 8.0), Color(0.14, 0.12, 0.12, 1.0))
	draw_line(Vector2(9.0, 0.0), Vector2(16.0, -5.0), Color(0.76, 0.68, 0.52, 1.0), 2.0)
	draw_circle(Vector2(17.0, -6.0), 4.0, Color(1.0, 0.88, 0.32, 0.95))
