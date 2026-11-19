extends Node2D

## The hard-packed stage road that runs through the middle of every trail.
## Drawn procedurally so the whole 5-screen run needs one node and no texture.

@export var length: float = 8000.0
@export var center_y: float = 96.0
@export var width: float = 268.0
@export var dash_spacing: float = 170.0

func _draw() -> void:
	var top: float = center_y - width * 0.5
	var total: float = length + 400.0
	draw_rect(Rect2(-200.0, top, total, width), Color(0.44, 0.32, 0.22))
	draw_rect(Rect2(-200.0, top, total, 10.0), Color(0.30, 0.21, 0.15))
	draw_rect(Rect2(-200.0, top + width - 10.0, total, 10.0), Color(0.30, 0.21, 0.15))
	var dash_count: int = int(length / maxf(dash_spacing, 1.0))
	for i in range(dash_count):
		var x: float = float(i) * dash_spacing
		draw_rect(Rect2(x, center_y - 4.0, dash_spacing * 0.48, 8.0),
			Color(0.92, 0.78, 0.48, 0.72))
