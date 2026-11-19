extends Node2D

## Animated weather layer above the world and below the HUD. The pure Weather
## rules choose the variant; this node only draws rain, lightning, or heat.

@export var hour_source_path: NodePath = NodePath("../Sky/SkyView")
@export var seed_value: int = 4271
@export var use_fixed_weather: bool = false
@export var fixed_weather: StringName = Weather.WEATHER_RAIN
@export var drop_count: int = 70
@export var view_width: float = 1280.0
@export var view_height: float = 720.0

var weather: StringName = Weather.WEATHER_CLEAR
var intensity: float = 0.0
var flash: float = 0.0

var _drops: Array[Dictionary] = []
var _elapsed: float = 0.0
var _next_bolt: float = 3.0
var _bolt_x: float = 0.0

func _ready() -> void:
	EventBus.day_phase_changed.connect(_on_day_phase_changed)
	refresh()

func refresh() -> void:
	var hour: float = 12.0
	var source: Node = get_node_or_null(hour_source_path)
	if source != null:
		var value: Variant = source.get("current_hour")
		if value is float or value is int:
			hour = float(value)
	var phase: StringName = DayCycle.phase_for_hour(hour)
	if use_fixed_weather:
		weather = fixed_weather
	else:
		weather = Weather.weather_for(seed_value, phase)
	intensity = Weather.intensity_for(weather, seed_value)
	_build_drops()
	EventBus.weather_changed.emit(weather)
	queue_redraw()

func set_weather(value: StringName) -> void:
	weather = value
	intensity = Weather.intensity_for(weather, seed_value)
	_build_drops()
	EventBus.weather_changed.emit(weather)
	queue_redraw()

func _build_drops() -> void:
	_drops.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _i in range(drop_count):
		_drops.append({
			"x": rng.randf_range(0.0, view_width),
			"y": rng.randf_range(0.0, view_height),
			"speed": rng.randf_range(520.0, 900.0),
			"length": rng.randf_range(10.0, 26.0),
		})

func _process(delta: float) -> void:
	_elapsed += delta
	if weather == Weather.WEATHER_LIGHTNING:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			flash = 1.0
			_next_bolt = 2.5 + float(absi(seed_value) % 20) / 10.0
			_bolt_x = view_width * (0.2 + float(absi(seed_value) % 60) / 100.0)
			seed_value += 1
		flash = maxf(0.0, flash - delta * 3.5)
	if weather != Weather.WEATHER_CLEAR or flash > 0.0:
		queue_redraw()

func _draw() -> void:
	var size := Vector2(view_width, view_height)
	var tint: Color = Weather.tint_for(weather)
	if tint.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), tint)
	match weather:
		Weather.WEATHER_RAIN:
			_draw_rain()
		Weather.WEATHER_LIGHTNING:
			_draw_rain()
			_draw_bolt()
		Weather.WEATHER_HEAT:
			_draw_heat()

func _draw_rain() -> void:
	for drop in _drops:
		var x: float = float(drop.get("x", 0.0))
		var speed: float = float(drop.get("speed", 600.0))
		var length: float = float(drop.get("length", 18.0))
		var y: float = fmod(float(drop.get("y", 0.0)) + _elapsed * speed, view_height)
		draw_line(
			Vector2(x, y),
			Vector2(x - length * 0.22, y + length),
			Color(0.78, 0.86, 1.0, 0.45 * clampf(intensity, 0.0, 1.0)),
			2.0
		)

func _draw_bolt() -> void:
	if flash <= 0.0:
		return
	var alpha: float = clampf(flash, 0.0, 1.0)
	draw_rect(
		Rect2(Vector2.ZERO, Vector2(view_width, view_height)),
		Color(0.86, 0.92, 1.0, alpha * 0.22)
	)
	var points: PackedVector2Array = PackedVector2Array()
	var y: float = 0.0
	var x: float = _bolt_x
	points.append(Vector2(x, y))
	for _i in range(6):
		y += view_height * 0.11
		x += 26.0 if _i % 2 == 0 else -34.0
		points.append(Vector2(x, y))
	draw_polyline(points, Color(1.0, 0.98, 0.82, alpha), 3.0)

func _draw_heat() -> void:
	var wave: float = sin(_elapsed * 2.4) * 6.0
	for i in range(5):
		var y: float = view_height * (0.48 + i * 0.09)
		draw_line(
			Vector2(0.0, y + wave),
			Vector2(view_width, y - wave),
			Color(1.0, 0.84, 0.54, 0.10 * clampf(intensity, 0.0, 1.0)),
			6.0
		)

func _on_day_phase_changed(_phase: StringName, _hour: float) -> void:
	if not use_fixed_weather:
		refresh()
