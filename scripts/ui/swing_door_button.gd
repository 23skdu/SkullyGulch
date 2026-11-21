class_name SwingDoorButton
extends Button

## A menu button styled like a pair of western saloon swing doors.
## The two halves part and swing outward when hovered, pressed, or focused,
## with beveled wood, brass hinges, nail heads, and corner scrollwork.

var _open: float = 0.0
var _target_open: float = 0.0

func _ready() -> void:
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_process(true)


func _process(delta: float) -> void:
	_target_open = 1.0 if (is_hovered() or button_pressed or has_focus()) else 0.0
	var rate: float = 12.0 * delta
	if _open < _target_open:
		_open = minf(_target_open, _open + rate)
	else:
		_open = maxf(_target_open, _open - rate)
	queue_redraw()


func _draw() -> void:
	var size_vec: Vector2 = size
	if size_vec.x <= 0.0 or size_vec.y <= 0.0:
		super._draw()
		return

	var open_px: float = 8.0 + _open * 14.0
	var swing: float = deg_to_rad(20.0 * _open)
	var mid: float = size_vec.x * 0.5
	var door_w: float = (size_vec.x - open_px) * 0.5

	var wood: Color = Color(0.46, 0.26, 0.12)
	var wood_dark: Color = Color(0.28, 0.15, 0.07)
	var wood_light: Color = Color(0.62, 0.38, 0.18)
	var wood_highlight: Color = Color(0.78, 0.56, 0.30, 0.85)
	var wood_shadow: Color = Color(0.12, 0.06, 0.03, 0.9)
	var border: Color = Color(0.16, 0.08, 0.04)
	var brass: Color = Color(0.82, 0.62, 0.28)
	var brass_dark: Color = Color(0.50, 0.34, 0.14)
	var gap_color: Color = Color(0.05, 0.03, 0.02, 0.85)

	# Left door, hinged on its left edge.
	draw_set_transform(Vector2(0.0, size_vec.y * 0.5), -swing, Vector2.ONE)
	var left_rect: Rect2 = Rect2(0.0, -size_vec.y * 0.5, door_w, size_vec.y)
	draw_rect(left_rect, wood)
	for i: int in range(4):
		var x: float = left_rect.position.x + (i + 1) * left_rect.size.x / 5.0
		draw_line(Vector2(x, -size_vec.y * 0.5 + 2.0), Vector2(x, size_vec.y * 0.5 - 2.0), wood_dark, 1.4)
	draw_rect(left_rect, border, false, 2.0)
	# bevel
	draw_line(Vector2(1.0, -size_vec.y * 0.5 + 1.0), Vector2(door_w - 1.0, -size_vec.y * 0.5 + 1.0), wood_highlight, 1.5)
	draw_line(Vector2(1.0, -size_vec.y * 0.5 + 1.0), Vector2(1.0, size_vec.y * 0.5 - 1.0), wood_highlight, 1.5)
	draw_line(Vector2(door_w - 1.0, -size_vec.y * 0.5 + 1.0), Vector2(door_w - 1.0, size_vec.y * 0.5 - 1.0), wood_shadow, 1.5)
	draw_line(Vector2(1.0, size_vec.y * 0.5 - 1.0), Vector2(door_w - 1.0, size_vec.y * 0.5 - 1.0), wood_shadow, 1.5)
	# hinges & nails
	for hy: float in [size_vec.y * 0.22, size_vec.y * 0.78]:
		draw_circle(Vector2(6.0, hy - size_vec.y * 0.5), 3.0, brass)
		draw_circle(Vector2(6.0, hy - size_vec.y * 0.5), 1.2, brass_dark)
	for nx: float in [door_w * 0.35, door_w * 0.65]:
		for ny: float in [-size_vec.y * 0.35, size_vec.y * 0.35]:
			draw_circle(Vector2(nx, ny), 1.6, brass_dark)
	# corner scrollwork on left door
	_draw_scrollwork(left_rect.position + Vector2(6.0, 6.0 - size_vec.y * 0.5), 10.0, false)
	_draw_scrollwork(left_rect.position + Vector2(6.0, size_vec.y * 0.5 - 6.0), 10.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Right door, hinged on its right edge.
	draw_set_transform(Vector2(size_vec.x, size_vec.y * 0.5), swing, Vector2.ONE)
	var right_rect: Rect2 = Rect2(open_px * 0.5 + door_w + open_px * 0.5 - door_w, -size_vec.y * 0.5, door_w, size_vec.y)
	# simpler: place at x = door_w + open_px
	right_rect = Rect2(door_w + open_px, -size_vec.y * 0.5, door_w, size_vec.y)
	draw_rect(right_rect, wood)
	for i: int in range(4):
		var x: float = right_rect.position.x + (i + 1) * right_rect.size.x / 5.0
		draw_line(Vector2(x, -size_vec.y * 0.5 + 2.0), Vector2(x, size_vec.y * 0.5 - 2.0), wood_dark, 1.4)
	draw_rect(right_rect, border, false, 2.0)
	draw_line(Vector2(right_rect.position.x + 1.0, -size_vec.y * 0.5 + 1.0), Vector2(right_rect.position.x + door_w - 1.0, -size_vec.y * 0.5 + 1.0), wood_highlight, 1.5)
	draw_line(Vector2(right_rect.position.x + 1.0, -size_vec.y * 0.5 + 1.0), Vector2(right_rect.position.x + 1.0, size_vec.y * 0.5 - 1.0), wood_highlight, 1.5)
	draw_line(Vector2(right_rect.position.x + door_w - 1.0, -size_vec.y * 0.5 + 1.0), Vector2(right_rect.position.x + door_w - 1.0, size_vec.y * 0.5 - 1.0), wood_shadow, 1.5)
	draw_line(Vector2(right_rect.position.x + 1.0, size_vec.y * 0.5 - 1.0), Vector2(right_rect.position.x + door_w - 1.0, size_vec.y * 0.5 - 1.0), wood_shadow, 1.5)
	for hy: float in [size_vec.y * 0.22, size_vec.y * 0.78]:
		draw_circle(Vector2(-6.0 + right_rect.size.x, hy - size_vec.y * 0.5), 3.0, brass)
		draw_circle(Vector2(-6.0 + right_rect.size.x, hy - size_vec.y * 0.5), 1.2, brass_dark)
	for nx: float in [door_w * 0.35, door_w * 0.65]:
		for ny: float in [-size_vec.y * 0.35, size_vec.y * 0.35]:
			draw_circle(Vector2(right_rect.position.x + nx, ny), 1.6, brass_dark)
	_draw_scrollwork(right_rect.position + Vector2(6.0, 6.0 - size_vec.y * 0.5), 10.0, false)
	_draw_scrollwork(right_rect.position + Vector2(6.0, size_vec.y * 0.5 - 6.0), 10.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# center gap shadow
	draw_rect(Rect2(mid - open_px * 0.5, 0.0, open_px, size_vec.y), gap_color)

	# beveled outer frame
	draw_rect(Rect2(0, 0, size_vec.x, size_vec.y), border, false, 2.5)
	draw_line(Vector2(1.0, 1.0), Vector2(size_vec.x - 1.0, 1.0), wood_highlight, 1.2)
	draw_line(Vector2(1.0, 1.0), Vector2(1.0, size_vec.y - 1.0), wood_highlight, 1.2)
	draw_line(Vector2(size_vec.x - 1.0, 1.0), Vector2(size_vec.x - 1.0, size_vec.y - 1.0), wood_shadow, 1.2)
	draw_line(Vector2(1.0, size_vec.y - 1.0), Vector2(size_vec.x - 1.0, size_vec.y - 1.0), wood_shadow, 1.2)

	# corner scrollwork on the whole button
	_draw_corner_scrollwork(Vector2(4.0, 4.0), 12.0, false, false)
	_draw_corner_scrollwork(Vector2(size_vec.x - 4.0, 4.0), 12.0, true, false)
	_draw_corner_scrollwork(Vector2(4.0, size_vec.y - 4.0), 12.0, false, true)
	_draw_corner_scrollwork(Vector2(size_vec.x - 4.0, size_vec.y - 4.0), 12.0, true, true)

	super._draw()


func _draw_scrollwork(origin: Vector2, radius: float, flip_y: bool) -> void:
	var dir: float = -1.0 if flip_y else 1.0
	draw_arc(origin, radius, 0.0, PI * 0.5 * dir, 12, Color(0.86, 0.68, 0.34, 0.7), 1.2)
	draw_arc(origin + Vector2(2.0, 2.0 * dir), radius * 0.6, 0.0, PI * 0.5 * dir, 8, Color(0.58, 0.40, 0.20, 0.6), 1.0)


func _draw_corner_scrollwork(cx: float, cy: float, flip_x: bool, flip_y: bool) -> void:
	var sx: float = -1.0 if flip_x else 1.0
	var sy: float = -1.0 if flip_y else 1.0
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(9):
		var t: float = float(i) / 8.0 * PI * 0.5
		var r: float = 10.0 - t * 4.0
		points.append(Vector2(cx + cos(t) * r * sx, cy + sin(t) * r * sy))
	draw_polyline(points, Color(0.86, 0.68, 0.34, 0.75), 1.4)
	draw_polyline(points, Color(0.50, 0.34, 0.16, 0.5), 0.8)
