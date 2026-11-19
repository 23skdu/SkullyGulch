class_name BaseShadow
extends Node2D

## Diagonal isometric base shadow aligned with the upper-left key light (§5.1).

@export var radius_x: float = 34.0
@export var radius_y: float = 12.0
@export var skew_x: float = 10.0
@export var shadow_color: Color = Color(0.08, 0.05, 0.04, 0.36)

func _ready() -> void:
	z_index = -1
	queue_redraw()

func _draw() -> void:
	var points := PackedVector2Array()
	var steps: int = 20
	for i: int in range(steps):
		var angle: float = (float(i) / float(steps)) * TAU
		var x: float = cos(angle) * radius_x + skew_x
		var y: float = sin(angle) * radius_y
		points.append(Vector2(x, y))
	draw_colored_polygon(points, shadow_color)

