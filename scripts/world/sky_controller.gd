extends Node2D

## Draws the desert sky behind the world: a banded gradient, a crisp horizon
## line, and a sun or moon that climbs and sets as the local clock (plus trail
## progress) moves through the day.

@export var day_cycle_path: NodePath = NodePath("../DayCycleController")
@export var use_fixed_hour: bool = false
@export var fixed_hour: float = 18.0
@export var horizon_ratio: float = 0.34
@export var arc_height: float = 150.0
@export var star_count: int = 36
@export var seed_value: int = 1977

var current_hour: float = 12.0
var current_phase: StringName = DayCycle.PHASE_DAY
var conic_halo_texture: GradientTexture2D = null

var _cycle: Node = null
var _elapsed: float = 0.0

func _ready() -> void:
	_cycle = get_node_or_null(day_cycle_path)
	_build_conic_halo()
	EventBus.day_phase_changed.connect(_on_day_phase_changed)
	refresh()

func _build_conic_halo() -> void:
	# Godot 4.7 GradientTexture2D.FILL_CONIC for painterly sunset/celestial halo.
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.84, 0.44, 0.28))
	grad.set_color(1, Color(0.92, 0.46, 0.24, 0.08))
	conic_halo_texture = GradientTexture2D.new()
	conic_halo_texture.fill = GradientTexture2D.FILL_CONIC
	conic_halo_texture.width = 128
	conic_halo_texture.height = 128
	conic_halo_texture.gradient = grad

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.5:
		return
	_elapsed = 0.0
	refresh()

func refresh() -> void:
	if use_fixed_hour:
		current_hour = fixed_hour
	elif _cycle != null and _cycle.has_method("current_hour"):
		current_hour = float(_cycle.call("current_hour"))
	current_phase = DayCycle.phase_for_hour(current_hour)
	queue_redraw()

func body() -> StringName:
	return Celestial.body_for_hour(current_hour)

func horizon_y() -> float:
	return get_viewport_rect().size.y * clampf(horizon_ratio, 0.1, 0.9)

func body_position() -> Vector2:
	var width: float = get_viewport_rect().size.x
	return Vector2(
		Celestial.x_for_hour(current_hour, width),
		horizon_y() - Celestial.height_for_hour(current_hour, arc_height)
	)

func _draw() -> void:
	var size: Vector2 = get_viewport_rect().size
	var horizon: float = horizon_y()
	var daylight: Color = DayCycle.tint_for_phase(current_phase)
	var dusk: Color = Color(0.92, 0.58, 0.40)
	var bands: int = 8
	for i in range(bands):
		var t: float = float(i) / float(maxi(1, bands - 1))
		var color: Color = daylight.lerp(dusk, t * 0.55)
		draw_rect(Rect2(0.0, horizon * t, size.x, horizon / float(bands) + 1.0), color)
	draw_rect(Rect2(0.0, horizon, size.x, size.y - horizon), Color(0.56, 0.42, 0.28))
	draw_rect(Rect2(0.0, horizon, size.x, 42.0), Color(0.48, 0.35, 0.24, 0.72))
	if current_phase == DayCycle.PHASE_NIGHT:
		_draw_stars(size, horizon)
	_draw_body()
	# Distant desert mesa silhouettes anchored on the horizon line
	var mesa := PackedVector2Array([
		Vector2(0.0, horizon),
		Vector2(90.0, horizon - 26.0),
		Vector2(240.0, horizon - 26.0),
		Vector2(300.0, horizon - 8.0),
		Vector2(540.0, horizon - 10.0),
		Vector2(610.0, horizon - 34.0),
		Vector2(780.0, horizon - 34.0),
		Vector2(845.0, horizon - 6.0),
		Vector2(1040.0, horizon - 20.0),
		Vector2(1170.0, horizon - 20.0),
		Vector2(size.x, horizon),
	])
	draw_colored_polygon(mesa, Color(0.32, 0.21, 0.17, 0.85))
	draw_line(
		Vector2(0.0, horizon),
		Vector2(size.x, horizon),
		Color(1.0, 0.88, 0.62, 0.92),
		2.5
	)

func _draw_stars(size: Vector2, horizon: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _i in range(star_count):
		var point := Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, horizon * 0.9))
		draw_circle(point, rng.randf_range(0.8, 2.0), Color(0.92, 0.94, 1.0, 0.75))

func _draw_body() -> void:
	var point: Vector2 = body_position()
	var is_sun: bool = body() == Celestial.BODY_SUN
	var color: Color = (
		Color(1.0, 0.86, 0.44) if is_sun else Color(0.84, 0.88, 1.0)
	)
	draw_circle(point, 48.0, Color(color.r, color.g, color.b, 0.16))
	draw_circle(point, 27.0, color)
	if not is_sun:
		draw_circle(point + Vector2(11.0, -7.0), 24.0, DayCycle.tint_for_phase(current_phase))

func _on_day_phase_changed(_phase: StringName, _hour: float) -> void:
	refresh()
