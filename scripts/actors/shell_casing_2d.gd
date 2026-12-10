class_name ShellCasing2D
extends Node2D

## Ejected spinning brass shell casing or red shotgun hull that arcs out of
## Skully's breech, bounces once on the desert floor, and fades away.

@export var lifetime: float = 0.72

var casing_kind: StringName = BulletRules.CASING_BRASS
var _velocity: Vector2 = Vector2.ZERO
var _spin_speed: float = 0.0
var _floor_y: float = 0.0
var _elapsed: float = 0.0
var _bounced: bool = false


func eject(origin: Vector2, kind: StringName, seed_val: int = 1) -> void:
	casing_kind = kind
	global_position = origin
	_floor_y = origin.y + 24.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_velocity = Vector2(rng.randf_range(-95.0, -45.0), rng.randf_range(-190.0, -135.0))
	_spin_speed = rng.randf_range(12.0, 22.0) * (-1.0 if (seed_val % 2) == 0 else 1.0)
	z_index = DepthSort.z_index_for_y(origin.y) + 15
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	_velocity.y += 680.0 * delta
	global_position += _velocity * delta
	rotation += _spin_speed * delta
	if global_position.y >= _floor_y:
		global_position.y = _floor_y
		if not _bounced:
			_bounced = true
			_velocity.y = -absf(_velocity.y) * 0.38
			_velocity.x *= 0.55
			_spin_speed *= 0.45
		else:
			_velocity = Vector2.ZERO
			_spin_speed = 0.0
	queue_redraw()


func _draw() -> void:
	var alpha: float = clampf(1.0 - (_elapsed / maxf(lifetime, 0.01)), 0.0, 1.0)
	if casing_kind == BulletRules.CASING_SHOTGUN_HULL:
		# Red plastic shotgun hull with brass base rim
		draw_rect(Rect2(-5.5, -2.0, 8.0, 4.0), Color(0.76, 0.16, 0.14, alpha))
		draw_rect(Rect2(2.5, -2.2, 3.0, 4.4), Color(0.88, 0.70, 0.28, alpha))
	elif casing_kind == BulletRules.CASING_RIFLE_BRASS:
		# Bottleneck rifle brass casing
		draw_rect(Rect2(-6.5, -1.7, 9.0, 3.4), Color(0.86, 0.68, 0.26, alpha))
		draw_rect(Rect2(2.5, -1.2, 3.5, 2.4), Color(0.92, 0.76, 0.36, alpha))
	else:
		# Revolver .45 brass casing with rim
		draw_rect(Rect2(-4.5, -1.8, 8.0, 3.6), Color(0.88, 0.70, 0.28, alpha))
		draw_line(Vector2(-4.5, -2.2), Vector2(-4.5, 2.2), Color(0.96, 0.84, 0.48, alpha), 1.2)
