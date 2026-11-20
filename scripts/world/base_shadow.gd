class_name BaseShadow
extends Node2D

## Layered 3D-grounded cast shadow aligned with the desert sun angle.
## Draws a crisp contact shadow under the actor's feet plus a longer, softer
## sun-angled cast shadow that stretches dramatically at dawn and sunset.

@export var radius_x: float = 34.0
@export var radius_y: float = 12.0
@export var skew_x: float = 14.0
@export var shadow_color: Color = Color(0.06, 0.03, 0.02, 0.44)

var sun_stretch: float = 1.0
var sun_skew: float = 14.0


func _ready() -> void:
	z_index = -1
	sun_skew = skew_x
	if EventBus != null and EventBus.has_signal("day_phase_changed"):
		EventBus.day_phase_changed.connect(_on_day_phase_changed)
	queue_redraw()


func _on_day_phase_changed(_phase: StringName, hour: float) -> void:
	# Longer cast shadow near sunrise/sunset, shorter & tighter at high noon.
	var noon_delta: float = (hour - 12.5) / 6.5
	sun_skew = clampf(noon_delta * radius_x * 0.85, -radius_x * 1.1, radius_x * 1.1)
	sun_stretch = clampf(1.0 + absf(noon_delta) * 0.45, 0.85, 1.55)
	queue_redraw()


func _draw() -> void:
	var steps: int = 24
	# 1. Soft outer cast shadow stretched opposite the sun
	var cast_pts := PackedVector2Array()
	for i: int in range(steps):
		var angle: float = (float(i) / float(steps)) * TAU
		var x: float = cos(angle) * radius_x * sun_stretch + sun_skew
		var y: float = sin(angle) * radius_y * 1.15 + 3.0
		cast_pts.append(Vector2(x, y))
	draw_colored_polygon(
		cast_pts,
		Color(shadow_color.r, shadow_color.g, shadow_color.b, shadow_color.a * 0.55)
	)

	# 2. Mid-tone ground shadow
	var mid_pts := PackedVector2Array()
	for i: int in range(steps):
		var angle: float = (float(i) / float(steps)) * TAU
		var x: float = cos(angle) * radius_x * 0.92 + sun_skew * 0.45
		var y: float = sin(angle) * radius_y
		mid_pts.append(Vector2(x, y))
	draw_colored_polygon(mid_pts, shadow_color)

	# 3. Crisp dark contact occlusion directly under the character's feet
	var contact_pts := PackedVector2Array()
	for i: int in range(steps):
		var angle: float = (float(i) / float(steps)) * TAU
		var x: float = cos(angle) * radius_x * 0.55
		var y: float = sin(angle) * radius_y * 0.52
		contact_pts.append(Vector2(x, y))
	draw_colored_polygon(
		contact_pts,
		Color(shadow_color.r * 0.5, shadow_color.g * 0.5, shadow_color.b * 0.5, minf(0.72, shadow_color.a * 1.45))
	)
