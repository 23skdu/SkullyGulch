class_name ThrowingKnife
extends Node2D

## Fast spinning silver throwing knife that streaks forward and deals crisp
## single-target damage without consuming firearm ammunition.

signal hit_target(target: Node2D, damage: int)

@export var speed: float = ThrowingKnifeRules.KNIFE_SPEED
@export var max_range: float = ThrowingKnifeRules.KNIFE_RANGE
@export var base_damage: int = ThrowingKnifeRules.KNIFE_DAMAGE

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _traveled: float = 0.0
var _total_dist: float = 0.0

func launch(from: Vector2, to: Vector2) -> void:
	start_pos = from
	target_pos = to
	_total_dist = maxf(16.0, (to - from).length())
	global_position = from
	z_index = DepthSort.z_index_for_y(from.y) + 22
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	_traveled += speed * delta
	rotation = ThrowingKnifeRules.spin_angle(_elapsed)
	if _traveled >= _total_dist:
		global_position = target_pos
		queue_free()
		return
	var t: float = _traveled / _total_dist
	global_position = start_pos.lerp(target_pos, t)
	queue_redraw()

func _draw() -> void:
	# Gleaming steel blade + wooden grip + brass guard
	var blade := PackedVector2Array([
		Vector2(-2.0, -3.5),
		Vector2(16.0, 0.0),
		Vector2(-2.0, 3.5),
	])
	draw_colored_polygon(blade, Color(0.86, 0.90, 0.94, 1.0))
	draw_rect(Rect2(-4.0, -5.0, 3.0, 10.0), Color(0.84, 0.66, 0.28, 1.0))
	draw_rect(Rect2(-12.0, -2.5, 8.0, 5.0), Color(0.42, 0.24, 0.14, 1.0))
