extends Node2D

## The hard-packed stagecoach road that winds gently through the open desert.
## Drawn procedurally as a smooth meandering ribbon with soft shoulders,
## wagon ruts, and curved center dashes.

@export var length: float = 8000.0
@export var center_y: float = 96.0
@export var width: float = 268.0
@export var curve_amplitude: float = 42.0
@export var curve_frequency: float = 0.0021
@export var dash_spacing: float = 170.0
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
	var shoulder_w: float = half_w + 18.0
	var step: float = maxf(16.0, segment_step)

	var top_shoulder := PackedVector2Array()
	var bot_shoulder := PackedVector2Array()
	var top_road := PackedVector2Array()
	var bot_road := PackedVector2Array()
	var rut_top := PackedVector2Array()
	var rut_bot := PackedVector2Array()

	var x: float = start_x
	while x <= end_x:
		var cy: float = road_y_at(x)
		top_shoulder.append(Vector2(x, cy - shoulder_w))
		bot_shoulder.append(Vector2(x, cy + shoulder_w))
		top_road.append(Vector2(x, cy - half_w))
		bot_road.append(Vector2(x, cy + half_w))
		rut_top.append(Vector2(x, cy - half_w * 0.42))
		rut_bot.append(Vector2(x, cy + half_w * 0.42))
		x += step

	# Soft dusty outer shoulder polygon
	var shoulder_poly := PackedVector2Array()
	for p: Vector2 in top_shoulder:
		shoulder_poly.append(p)
	for i: int in range(bot_shoulder.size() - 1, -1, -1):
		shoulder_poly.append(bot_shoulder[i])
	if shoulder_poly.size() >= 3:
		draw_colored_polygon(shoulder_poly, Color(0.36, 0.26, 0.18, 0.72))

	# Main packed-earth winding road surface
	var road_poly := PackedVector2Array()
	for p: Vector2 in top_road:
		road_poly.append(p)
	for i: int in range(bot_road.size() - 1, -1, -1):
		road_poly.append(bot_road[i])
	if road_poly.size() >= 3:
		draw_colored_polygon(road_poly, Color(0.46, 0.34, 0.23, 0.96))

	# Winding road edge curbs & faint wagon wheel ruts
	if top_road.size() >= 2:
		draw_polyline(top_road, Color(0.28, 0.20, 0.14, 0.85), 6.0, true)
		draw_polyline(bot_road, Color(0.28, 0.20, 0.14, 0.85), 6.0, true)
		draw_polyline(rut_top, Color(0.37, 0.27, 0.18, 0.48), 4.0, true)
		draw_polyline(rut_bot, Color(0.37, 0.27, 0.18, 0.48), 4.0, true)

	# Curved dashed centerline following the meander
	var spacing: float = maxf(40.0, dash_spacing)
	var dash_len: float = spacing * 0.44
	var dx: float = 0.0
	while dx < length:
		var p0 := Vector2(dx, road_y_at(dx))
		var p1 := Vector2(dx + dash_len, road_y_at(dx + dash_len))
		draw_line(p0, p1, Color(0.92, 0.78, 0.48, 0.55), 5.0, true)
		dx += spacing
