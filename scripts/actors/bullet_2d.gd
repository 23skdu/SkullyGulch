class_name Bullet2D
extends Node2D

## Visible flying bullet projectile spawned on each shot so players can watch
## metallic brass/copper bullets streak across the desert toward the target
## with an air wake and impact spark burst.

signal impacted(world_position: Vector2)

@export var speed: float = 1750.0
@export var trail_length: float = 34.0
@export var impact_flash_duration: float = 0.09

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var weapon_tier: int = WeaponUpgrades.TIER_PISTOL
var caliber: StringName = BulletRules.CALIBER_REVOLVER
var _direction: Vector2 = Vector2.RIGHT
var _total_dist: float = 0.0
var _traveled: float = 0.0
var _impacted: bool = false
var _impact_timer: float = 0.0

func launch(
	from: Vector2,
	to: Vector2,
	bullet_speed: float = -1.0,
	tier: int = WeaponUpgrades.TIER_PISTOL
) -> void:
	start_pos = from
	target_pos = to
	weapon_tier = tier
	caliber = BulletRules.caliber_for(tier)
	var resolved_speed: float = bullet_speed if bullet_speed > 0.0 else BulletRules.speed_for(tier)
	speed = maxf(200.0, resolved_speed)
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
		draw_circle(Vector2.ZERO, 9.0 * ratio + 2.0, Color(1.0, 0.72, 0.24, ratio * 0.75))
		for i: int in range(5):
			var angle: float = -PI * 0.65 + float(i) * (PI * 0.32)
			var spark_len: float = (10.0 + float(i % 2) * 5.0) * (1.2 - ratio * 0.5)
			draw_line(
				Vector2.ZERO,
				Vector2(cos(angle), sin(angle)) * spark_len,
				Color(1.0, 0.92, 0.56, ratio),
				1.6
			)
		return

	var wake_len: float = minf(trail_length, maxf(6.0, _traveled))
	# Faint supersonic smoke/air wake behind the projectile
	draw_line(
		Vector2(-wake_len, 0.0),
		Vector2(-BulletRules.length_for(weapon_tier) * 0.4, 0.0),
		Color(0.92, 0.88, 0.78, 0.22),
		1.8
	)

	if caliber == BulletRules.CALIBER_SHOTGUN:
		# Lead buckshot pellets + trailing cardboard wad
		var wad_x: float = -7.0
		draw_rect(Rect2(wad_x - 2.0, -2.2, 4.0, 4.4), Color(0.76, 0.22, 0.18, 0.85))
		for offset: Vector2 in [Vector2(0.0, -2.5), Vector2(3.5, 0.0), Vector2(0.5, 2.5)]:
			draw_circle(offset, 2.1, Color(0.28, 0.29, 0.32, 1.0))
			draw_circle(offset + Vector2(0.5, -0.5), 0.9, Color(0.72, 0.75, 0.80, 0.95))
		return

	# Metallic bullet silhouette: base, cylindrical body, cannelure ring, tapered ogive/spitzer tip
	var len_px: float = BulletRules.length_for(weapon_tier)
	var rad_px: float = BulletRules.radius_for(weapon_tier)
	var body_len: float = len_px * 0.58
	var base_x: float = -len_px * 0.5
	var shoulder_x: float = base_x + body_len
	var tip_x: float = len_px * 0.5

	var jacket_color: Color = Color(0.84, 0.56, 0.24, 1.0)
	var tip_color: Color = Color(0.94, 0.72, 0.34, 1.0)
	if caliber == BulletRules.CALIBER_REVOLVER:
		# Classic .45 Colt lead/copper-washed slug
		jacket_color = Color(0.72, 0.60, 0.42, 1.0)
		tip_color = Color(0.82, 0.78, 0.72, 1.0)
	elif caliber == BulletRules.CALIBER_GATLING:
		# Hot brass tracer tip
		tip_color = Color(1.0, 0.90, 0.55, 1.0)

	# Cylindrical body
	draw_rect(
		Rect2(base_x, -rad_px, body_len, rad_px * 2.0),
		jacket_color
	)
	# Tapered ogive / spitzer nose polygon
	var nose_pts := PackedVector2Array([
		Vector2(shoulder_x, -rad_px),
		Vector2(shoulder_x + (tip_x - shoulder_x) * 0.55, -rad_px * 0.62),
		Vector2(tip_x, 0.0),
		Vector2(shoulder_x + (tip_x - shoulder_x) * 0.55, rad_px * 0.62),
		Vector2(shoulder_x, rad_px),
	])
	draw_colored_polygon(nose_pts, tip_color)
	# Dark outline & cannelure crimping groove for crisp readability against desert sand
	draw_line(
		Vector2(base_x + body_len * 0.42, -rad_px),
		Vector2(base_x + body_len * 0.42, rad_px),
		Color(0.24, 0.16, 0.10, 0.85),
		1.2
	)
	# Upper-left specular metallic highlight
	draw_line(
		Vector2(base_x + 1.0, -rad_px * 0.55),
		Vector2(tip_x - 2.0, -rad_px * 0.15),
		Color(1.0, 0.96, 0.82, 0.85),
		1.1
	)
	# Flat base shadow
	draw_line(
		Vector2(base_x, -rad_px),
		Vector2(base_x, rad_px),
		Color(0.20, 0.13, 0.08, 0.9),
		1.4
	)
