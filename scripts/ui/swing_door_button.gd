class_name SwingDoorButton
extends Button

## A menu button styled like a pair of western saloon swing doors.
## The two halves part slightly when hovered or pressed.

func _ready() -> void:
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _draw() -> void:
	var size_vec: Vector2 = size
	if size_vec.x <= 0.0 or size_vec.y <= 0.0:
		super._draw()
		return
	var open: float = 0.0
	if is_hovered() or button_pressed or has_focus():
		open = 12.0
	var mid: float = size_vec.x * 0.5
	var gap: float = 8.0 + open
	var left_rect: Rect2 = Rect2(0.0, 0.0, mid - gap * 0.5, size_vec.y)
	var right_rect: Rect2 = Rect2(mid + gap * 0.5, 0.0, size_vec.x - (mid + gap * 0.5), size_vec.y)

	var wood: Color = Color(0.46, 0.26, 0.12)
	var wood_dark: Color = Color(0.28, 0.15, 0.07)
	var wood_light: Color = Color(0.62, 0.38, 0.18)
	var border: Color = Color(0.16, 0.08, 0.04)

	draw_rect(left_rect, wood)
	draw_rect(right_rect, wood)
	# vertical planks
	for i: int in range(3):
		var x: float = left_rect.position.x + (i + 1) * left_rect.size.x / 4.0
		draw_line(Vector2(x, 2.0), Vector2(x, size_vec.y - 2.0), wood_dark, 1.5)
	for i: int in range(3):
		var x: float = right_rect.position.x + (i + 1) * right_rect.size.x / 4.0
		draw_line(Vector2(x, 2.0), Vector2(x, size_vec.y - 2.0), wood_dark, 1.5)
	# borders
	draw_rect(left_rect, border, false, 2.0)
	draw_rect(right_rect, border, false, 2.0)
	# hinges
	draw_circle(Vector2(6.0, size_vec.y * 0.22), 2.5, wood_light)
	draw_circle(Vector2(6.0, size_vec.y * 0.78), 2.5, wood_light)
	draw_circle(Vector2(size_vec.x - 6.0, size_vec.y * 0.22), 2.5, wood_light)
	draw_circle(Vector2(size_vec.x - 6.0, size_vec.y * 0.78), 2.5, wood_light)
	# center gap shadow
	draw_rect(Rect2(mid - gap * 0.5, 0.0, gap, size_vec.y), Color(0.05, 0.03, 0.02, 0.7))

	super._draw()