class_name DesertScenery
extends Node2D

## Sparse, uncluttered Western desert props placed well outside the winding
## stagecoach road so the world stays wide open and readable:
## saguaro cacti, sun-bleached bison skulls, and rare stagecoach wreckages.

@export var road_path: NodePath = NodePath("../Road")
@export var length: float = 7600.0
@export var seed_value: int = 1882

var prop_count: int = 0

var _props: Array[Dictionary] = []

func _ready() -> void:
	z_index = -5
	_generate_layout()
	queue_redraw()

func _generate_layout() -> void:
	_props.clear()
	var road: Node = get_node_or_null(road_path)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# Sparse saguaro cacti (well-spaced ~440-660 px apart, always below the horizon)
	var x: float = 280.0
	while x < length - 200.0:
		var side: float = -1.0 if rng.randi_range(0, 1) == 0 else 1.0
		var road_y: float = _road_y(road, x)
		var offset_y: float = side * rng.randf_range(165.0, 235.0)
		var py: float = maxf(-70.0, road_y + offset_y)
		_props.append({
			"kind": &"cactus",
			"pos": Vector2(x, py),
			"scale": rng.randf_range(0.65, 0.95),
			"flip": rng.randi_range(0, 1) == 1,
		})
		x += rng.randf_range(440.0, 660.0)

	# Sun-bleached bison skulls (sparse ~950-1350 px apart, always below the horizon)
	x = 520.0
	while x < length - 300.0:
		var side: float = -1.0 if rng.randi_range(0, 1) == 0 else 1.0
		var road_y: float = _road_y(road, x)
		var offset_y: float = side * rng.randf_range(155.0, 215.0)
		var py: float = maxf(-65.0, road_y + offset_y)
		_props.append({
			"kind": &"bison_skull",
			"pos": Vector2(x, py),
			"scale": rng.randf_range(0.75, 0.95),
			"flip": rng.randi_range(0, 1) == 1,
		})
		x += rng.randf_range(950.0, 1380.0)

	# Rare stagecoach wreckages (landmarks ~1750-2250 px apart, never cluttering)
	x = 1120.0
	while x < length - 500.0:
		var side: float = -1.0 if int(x) % 2 == 0 else 1.0
		var road_y: float = _road_y(road, x)
		var offset_y: float = side * rng.randf_range(185.0, 240.0)
		var py: float = maxf(-55.0, road_y + offset_y)
		_props.append({
			"kind": &"coach_wreck",
			"pos": Vector2(x, py),
			"scale": rng.randf_range(0.8, 0.95),
			"flip": rng.randi_range(0, 1) == 1,
		})
		x += rng.randf_range(1750.0, 2250.0)

	prop_count = _props.size()

func _road_y(road: Node, x: float) -> float:
	if road != null and road.has_method("road_y_at"):
		return float(road.call("road_y_at", x))
	return 96.0

func _draw() -> void:
	for item: Dictionary in _props:
		var kind: StringName = item.get("kind", &"cactus")
		var pos: Vector2 = item.get("pos", Vector2.ZERO)
		var sc: float = float(item.get("scale", 1.0))
		var flip: float = -1.0 if bool(item.get("flip", false)) else 1.0
		match kind:
			&"cactus":
				_draw_cactus(pos, sc, flip)
			&"bison_skull":
				_draw_bison_skull(pos, sc, flip)
			&"coach_wreck":
				_draw_coach_wreck(pos, sc, flip)

func _draw_cactus(pos: Vector2, sc: float, flip: float) -> void:
	var h: float = 54.0 * sc
	var w: float = 11.0 * sc
	# Diagonal upper-left shadow
	draw_circle(pos + Vector2(10.0 * sc, 2.0), 14.0 * sc, Color(0.10, 0.07, 0.05, 0.28))
	var green := Color(0.28, 0.42, 0.24, 0.94)
	var hi := Color(0.38, 0.54, 0.30, 0.94)
	# Trunk
	draw_rect(Rect2(pos.x - w * 0.5, pos.y - h, w, h), green)
	draw_rect(Rect2(pos.x - w * 0.5, pos.y - h, w * 0.4, h), hi)
	draw_circle(Vector2(pos.x, pos.y - h), w * 0.5, green)
	# Left & right saguaro arms
	var arm_w: float = 7.0 * sc
	draw_rect(Rect2(pos.x - 18.0 * sc * flip, pos.y - h * 0.62, 16.0 * sc * flip, arm_w), green)
	draw_rect(Rect2(pos.x - 18.0 * sc * flip, pos.y - h * 0.88, arm_w, h * 0.28), green)
	draw_rect(Rect2(pos.x + 2.0 * sc * flip, pos.y - h * 0.46, 15.0 * sc * flip, arm_w), green)
	draw_rect(Rect2(pos.x + 12.0 * sc * flip, pos.y - h * 0.72, arm_w, h * 0.28), green)

func _draw_bison_skull(pos: Vector2, sc: float, flip: float) -> void:
	draw_circle(pos + Vector2(6.0 * sc, 4.0 * sc), 15.0 * sc, Color(0.10, 0.07, 0.05, 0.26))
	var bone := Color(0.88, 0.83, 0.72, 0.96)
	var shade := Color(0.68, 0.61, 0.50, 0.96)
	var horn := Color(0.24, 0.18, 0.15, 0.96)
	# Broad bison cranium & snout
	var skull_pts := PackedVector2Array([
		pos + Vector2(-14.0 * sc * flip, -7.0 * sc),
		pos + Vector2(14.0 * sc * flip, -7.0 * sc),
		pos + Vector2(9.0 * sc * flip, 9.0 * sc),
		pos + Vector2(-9.0 * sc * flip, 9.0 * sc),
	])
	draw_colored_polygon(skull_pts, bone)
	# Eye sockets
	draw_circle(pos + Vector2(-6.0 * sc, -1.0 * sc), 2.8 * sc, Color(0.16, 0.12, 0.10, 0.9))
	draw_circle(pos + Vector2(6.0 * sc, -1.0 * sc), 2.8 * sc, Color(0.16, 0.12, 0.10, 0.9))
	draw_line(pos + Vector2(-4.0 * sc, 5.0 * sc), pos + Vector2(4.0 * sc, 5.0 * sc), shade, 2.0)
	# Curved bison horns
	var horn_l := PackedVector2Array([
		pos + Vector2(-12.0 * sc, -5.0 * sc),
		pos + Vector2(-24.0 * sc, -11.0 * sc),
		pos + Vector2(-21.0 * sc, -20.0 * sc),
	])
	var horn_r := PackedVector2Array([
		pos + Vector2(12.0 * sc, -5.0 * sc),
		pos + Vector2(24.0 * sc, -11.0 * sc),
		pos + Vector2(21.0 * sc, -20.0 * sc),
	])
	draw_polyline(horn_l, horn, 4.0 * sc, true)
	draw_polyline(horn_r, horn, 4.0 * sc, true)

func _draw_coach_wreck(pos: Vector2, sc: float, flip: float) -> void:
	# Shadow under wrecked stagecoach
	draw_circle(pos + Vector2(12.0 * sc, 8.0 * sc), 38.0 * sc, Color(0.09, 0.06, 0.05, 0.30))
	var wood := Color(0.36, 0.22, 0.14, 0.95)
	var wood_hi := Color(0.50, 0.33, 0.20, 0.95)
	var iron := Color(0.24, 0.20, 0.18, 0.95)
	# Tilted broken coach cabin
	var cabin := PackedVector2Array([
		pos + Vector2(-34.0 * sc * flip, 4.0 * sc),
		pos + Vector2(28.0 * sc * flip, 12.0 * sc),
		pos + Vector2(36.0 * sc * flip, -26.0 * sc),
		pos + Vector2(-26.0 * sc * flip, -34.0 * sc),
	])
	draw_colored_polygon(cabin, wood)
	draw_polyline(cabin, iron, 2.5, true)
	# Broken window cutout
	draw_rect(Rect2(pos.x - 10.0 * sc, pos.y - 24.0 * sc, 20.0 * sc, 15.0 * sc), Color(0.14, 0.10, 0.09, 0.9))
	# Splintered roof plank
	draw_line(
		pos + Vector2(-32.0 * sc * flip, -30.0 * sc),
		pos + Vector2(38.0 * sc * flip, -22.0 * sc),
		wood_hi,
		4.0 * sc
	)
	# Fallen spoked wooden wagon wheel in foreground
	var wheel_c: Vector2 = pos + Vector2(26.0 * sc * flip, 14.0 * sc)
	var wheel_r: float = 16.0 * sc
	draw_arc(wheel_c, wheel_r, 0.0, TAU, 18, iron, 3.5 * sc)
	draw_arc(wheel_c, wheel_r - 2.0 * sc, 0.0, TAU, 18, wood_hi, 2.5 * sc)
	for i: int in range(6):
		var a: float = (float(i) / 6.0) * TAU
		draw_line(wheel_c, wheel_c + Vector2(cos(a), sin(a)) * (wheel_r - 2.0 * sc), wood_hi, 2.0 * sc)
	draw_circle(wheel_c, 3.2 * sc, iron)
