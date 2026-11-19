class_name Bullet2D
extends Node2D

## Visible flying bullet projectile spawned on each shot so players can watch
## brass slugs streak across the desert toward the target with an impact burst.

signal impacted(world_position: Vector2)

@export var speed: float = 1650.0
@export var trail_length: float = 42.0
@export var impact_flash_duration: float = 0.08

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _total_dist: float = 0.0
var _traveled: float = 0.0
var _impacted: bool = false
var _impact_timer: float = 0.0

func launch(from: Vector2, to: Vector2, bullet_speed: float = 1650.0) -> void:
	start_pos = from
	target_pos = to
	speed = maxf(200.0, bullet_speed)
	var delta_vec: Vector2 = to - from
	_total_dist = delta_vec.length()
	_direction = delta_vec.normalized() if _total_dist > 0.001 else Vector2.RIGHT
	global_position = from
	rotation = _direction.angle()
	z_index = DepthSort.z_index_for_y(from.y) + 20
	queue_redraw()

func _process(delta: float) -> void:
	if _impacted:
		_impact_timer -= delta
		queue_redraw()
		if _impact_timer <= 0.0:
			queue_free()
		return
	var step: float = speed * delta
	_traveled += step
	if _traveled >= _total_dist:
		global_position = target_pos
		_impacted = true
		_impact_timer = impact_flash_duration
		impacted.emit(target_pos)
		queue_redraw()
		return
	global_position = start_pos + _direction * _traveled
	queue_redraw()

func _draw() -> void:
	if _impacted:
		var ratio: float = clampf(_impact_timer / maxf(impact_flash_duration, 0.001), 0.0, 1.0)
		draw_circle(Vector2.ZERO, 12.0 * ratio + 3.0, Color(1.0, 0.72, 0.24, ratio * 0.85))
		draw_circle(Vector2.ZERO, 5.0 * ratio + 1.0, Color(1.0, 0.96, 0.78, ratio))
		return
	var tail: float = minf(trail_length, maxf(8.0, _traveled))
	# Glowing bullet streak + brass slug + hot core
	draw_line(Vector2(-tail, 0.0), Vector2(0.0, 0.0), Color(1.0, 0.82, 0.36, 0.45), 3.0)
	draw_line(Vector2(-tail * 0.45, 0.0), Vector2(4.0, 0.0), Color(1.0, 0.94, 0.68, 0.9), 2.2)
	draw_circle(Vector2(3.0, 0.0), 3.4, Color(0.98, 0.78, 0.26, 1.0))
	draw_circle(Vector2(4.0, 0.0), 1.8, Color(1.0, 0.98, 0.88, 1.0))
