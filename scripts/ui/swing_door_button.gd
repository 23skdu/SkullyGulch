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
	# Native Button text stays readable against the dark door wood.
	var cream := Color(0.96, 0.88, 0.70)
	add_theme_color_override("font_color", cream)
	add_theme_color_override("font_hovered_color", Color(1.0, 0.95, 0.80))
	add_theme_color_override("font_pressed_color", Color(0.85, 0.72, 0.48))
	add_theme_color_override("font_focus_color", cream)
	add_theme_color_override("font_disabled_color", Color(0.55, 0.50, 0.42, 0.6))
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
		return


	var wood: Color = Color(0.46, 0.26, 0.12)
	var wood_dark: Color = Color(0.28, 0.15, 0.07)
	var wood_light: Color = Color(0.62, 0.38, 0.18)
	var wood_highlight: Color = Color(0.78, 0.56, 0.30, 0.85)
	var wood_shadow: Color = Color(0.12, 0.06, 0.03, 0.9)
	var border: Color = Color(0.16, 0.08, 0.04)
	var brass: Color = Color(0.82, 0.62, 0.28)
	var brass_dark: Color = Color(0.50, 0.34, 0.14)
	var gap_color: Color = Color(0.05, 0.03, 0.02, 0.85)

	# Both doors slide outward from the center gap as the button opens
	# (hover / press / focus). No rotation: swinging around the hinge
	# threw the door tops far outside the button bounds.
	var shift: float = 4.0 + _open * 12.0
	var door_w: float = size_vec.x * 0.5
	# dark interior revealed between the doors
	draw_rect(Rect2(0.0, 0.0, size_vec.x, size_vec.y), gap_color)
	for side: int in [-1, 1]:
		var door_x: float = -shift if side < 0 else size_vec.x - door_w + shift
		var rect := Rect2(door_x, 0.0, door_w, size_vec.y)
		draw_rect(rect, wood)
		for i: int in range(4):
			var px: float = rect.position.x + float(i + 1) * rect.size.x / 5.0
			draw_line(Vector2(px, 2.0), Vector2(px, size_vec.y - 2.0), wood_dark, 1.4)
		draw_rect(rect, border, false, 2.0)
		# bevel
		draw_line(Vector2(rect.position.x + 1.0, 1.0), Vector2(rect.position.x + door_w - 1.0, 1.0), wood_highlight, 1.5)
		draw_line(Vector2(rect.position.x + 1.0, 1.0), Vector2(rect.position.x + 1.0, size_vec.y - 1.0), wood_highlight, 1.5)
		draw_line(Vector2(rect.position.x + door_w - 1.0, 1.0), Vector2(rect.position.x + door_w - 1.0, size_vec.y - 1.0), wood_shadow, 1.5)
		draw_line(Vector2(rect.position.x + 1.0, size_vec.y - 1.0), Vector2(rect.position.x + door_w - 1.0, size_vec.y - 1.0), wood_shadow, 1.5)
		# brass hinges on the outer edge, nails across the planks
		var hinge_x: float = rect.position.x + 6.0 if side < 0 else rect.position.x + door_w - 6.0
		for hy: float in [size_vec.y * 0.22, size_vec.y * 0.78]:
			draw_circle(Vector2(hinge_x, hy), 3.0, brass)
			draw_circle(Vector2(hinge_x, hy), 1.2, brass_dark)
		for nx: float in [door_w * 0.35, door_w * 0.65]:
			for ny: float in [size_vec.y * 0.18, size_vec.y * 0.82]:
				draw_circle(Vector2(rect.position.x + nx, ny), 1.6, brass_dark)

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
	_draw_label(size_vec)


## The native Button label is painted underneath this script's _draw, so
## the doors would cover it. Repaint text/icon on top with the same
## theme font the scene assigns, centered like a stock Button.
func _draw_label(size_vec: Vector2) -> void:
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	if font == null or font_size <= 0 or text.is_empty():
		return
	var color := Color(0.96, 0.88, 0.70)
	if disabled:
		color = Color(0.55, 0.50, 0.42, 0.6)
	elif button_pressed:
		color = Color(0.85, 0.72, 0.48)
	elif is_hovered() or has_focus():
		color = Color(1.0, 0.95, 0.80)
	var text_w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var icon_w: float = 0.0
	var icon_h: float = 0.0
	if icon != null:
		var max_w: int = get_theme_constant("icon_max_width")
		icon_w = float(icon.get_width()) if max_w <= 0 else minf(float(icon.get_width()), float(max_w))
		icon_h = icon_w * float(icon.get_height()) / maxf(1.0, float(icon.get_width()))
	var total_w: float = text_w + (icon_w + 8.0 if icon != null else 0.0)
	var start_x: float = (size_vec.x - total_w) * 0.5
	var baseline: float = size_vec.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	if icon != null:
		draw_texture_rect(icon, Rect2(start_x, size_vec.y * 0.5 - icon_h * 0.5, icon_w, icon_h), false)
		start_x += icon_w + 8.0
	draw_string(font, Vector2(start_x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)

func _draw_scrollwork(origin: Vector2, radius: float, flip_y: bool) -> void:
	var dir: float = -1.0 if flip_y else 1.0
	draw_arc(origin, radius, 0.0, PI * 0.5 * dir, 12, Color(0.86, 0.68, 0.34, 0.7), 1.2)
	draw_arc(origin + Vector2(2.0, 2.0 * dir), radius * 0.6, 0.0, PI * 0.5 * dir, 8, Color(0.58, 0.40, 0.20, 0.6), 1.0)


func _draw_corner_scrollwork(origin: Vector2, radius: float, flip_x: bool, flip_y: bool) -> void:
	var sx: float = -1.0 if flip_x else 1.0
	var sy: float = -1.0 if flip_y else 1.0
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(9):
		var t: float = float(i) / 8.0 * PI * 0.5
		var r: float = radius - t * radius * 0.34
		points.append(Vector2(origin.x + cos(t) * r * sx, origin.y + sin(t) * r * sy))
	draw_polyline(points, Color(0.86, 0.68, 0.34, 0.75), 1.4)
	draw_polyline(points, Color(0.50, 0.34, 0.16, 0.5), 0.8)
