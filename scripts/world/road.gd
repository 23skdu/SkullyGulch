extends Node2D

## Sun-baked desert asphalt highway winding gently across the open flats.
## Drawn procedurally as a dark weathered asphalt ribbon with gravel shoulders,
## subtle tire wear tracks, white edge lines, and yellow dashed centerlines.

@export var length: float = 8000.0
@export var center_y: float = 96.0
@export var width: float = 232.0
@export var curve_amplitude: float = 34.0
@export var curve_frequency: float = 0.0021
@export var dash_spacing: float = 160.0
@export var segment_step: float = 48.0

func road_y_at(x: float) -> float:
	return (
		center_y
		+ sin(x * curve_frequency) * curve_amplitude
		+ sin(x * curve_frequency * 0.43 + 1.1) * (curve_amplitude * 0.45)
	)

func _draw() -> void:
	var start_x: float = -240.0
	var end_x: float = length + 420.0
	var half_w: float = width * 0.5
	var shoulder_w: float = half_w + 16.0
	var step: float = maxf(16.0, segment_step)

	var top_shoulder := PackedVector2Array()
	var bot_shoulder := PackedVector2Array()
	var top_road := PackedVector2Array()
	var bot_road := PackedVector2Array()
	var top_stripe := PackedVector2Array()
	var bot_stripe := PackedVector2Array()
	var wear_top := PackedVector2Array()
	var wear_bot := PackedVector2Array()

	var x: float = start_x
	while x <= end_x:
		var cy: float = road_y_at(x)
		top_shoulder.append(Vector2(x, cy - shoulder_w))
		bot_shoulder.append(Vector2(x, cy + shoulder_w))
		top_road.append(Vector2(x, cy - half_w))
		bot_road.append(Vector2(x, cy + half_w))
		top_stripe.append(Vector2(x, cy - half_w + 10.0))
		bot_stripe.append(Vector2(x, cy + half_w - 10.0))
		wear_top.append(Vector2(x, cy - half_w * 0.42))
		wear_bot.append(Vector2(x, cy + half_w * 0.42))
		x += step

	# Dusty gravel shoulder
	var shoulder_poly := PackedVector2Array()
	for p: Vector2 in top_shoulder:
		shoulder_poly.append(p)
	for i: int in range(bot_shoulder.size() - 1, -1, -1):
		shoulder_poly.append(bot_shoulder[i])
	if shoulder_poly.size() >= 3:
		draw_colored_polygon(shoulder_poly, Color(0.42, 0.33, 0.24, 0.78))

	# Dark sun-baked asphalt surface
	var road_poly := PackedVector2Array()
	for p: Vector2 in top_road:
		road_poly.append(p)
	for i: int in range(bot_road.size() - 1, -1, -1):
		road_poly.append(bot_road[i])
	if road_poly.size() >= 3:
		draw_colored_polygon(road_poly, Color(0.16, 0.16, 0.18, 0.98))

	# Tire-wear lanes & crisp white asphalt edge stripes
	if top_road.size() >= 2:
		draw_polyline(wear_top, Color(0.22, 0.22, 0.24, 0.55), 14.0, true)
		draw_polyline(wear_bot, Color(0.22, 0.22, 0.24, 0.55), 14.0, true)
		draw_polyline(top_road, Color(0.10, 0.10, 0.12, 0.92), 4.0, true)
		draw_polyline(bot_road, Color(0.10, 0.10, 0.12, 0.92), 4.0, true)
		draw_polyline(top_stripe, Color(0.88, 0.86, 0.80, 0.62), 3.0, true)
		draw_polyline(bot_stripe, Color(0.88, 0.86, 0.80, 0.62), 3.0, true)

	# Yellow highway dashed centerline following the winding asphalt
	var spacing: float = maxf(40.0, dash_spacing)
	var dash_len: float = spacing * 0.44
	var dx: float = 0.0
	while dx < length:
		var p0 := Vector2(dx, road_y_at(dx))
		var p1 := Vector2(dx + dash_len, road_y_at(dx + dash_len))
		draw_line(p0, p1, Color(0.95, 0.76, 0.18, 0.92), 5.0, true)
		dx += spacing
