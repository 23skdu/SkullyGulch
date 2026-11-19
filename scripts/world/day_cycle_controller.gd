extends Node

## Runtime bridge for the local-clock day cycle. Reads the machine's local
## hour, adds trail progress, and tints the 2D scene as dawn/dusk are crossed.

signal phase_changed(phase: StringName, hour: float)
signal sun_event(kind: StringName)

@export var use_local_time: bool = true
@export var fixed_local_hour: float = 18.0
@export var leader_path: NodePath = NodePath("../DepthSorted/Skully")
@export var tint_path: NodePath = NodePath("../DayTint")
@export var progress_start_x: float = 220.0
@export var progress_end_x: float = 4200.0
@export var refresh_interval: float = 1.0

var last_sun_event: StringName = &"none"

var _leader: Node2D = null
var _tint: CanvasModulate = null
var _elapsed: float = 0.0
var _last_phase: StringName = &""
var _current_hour: float = 0.0

func _ready() -> void:
	_leader = get_node_or_null(leader_path) as Node2D
	_tint = get_node_or_null(tint_path) as CanvasModulate
	refresh(true)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < refresh_interval:
		return
	_elapsed = 0.0
	refresh()

func refresh(force: bool = false) -> void:
	var local_hour: float = fixed_local_hour
	if use_local_time:
		local_hour = _system_hour()
	var trail_hour: float = DayCycle.progressed_hour(local_hour, progress())
	var phase: StringName = DayCycle.phase_for_hour(trail_hour)
	var first_reading: bool = _last_phase == &""
	var kind: StringName = &"none"
	if not first_reading:
		kind = DayCycle.transition_kind(_last_phase, phase)
	_current_hour = trail_hour
	if _tint != null:
		_tint.color = DayCycle.tint_for_phase(phase)
	if force or first_reading or phase != _last_phase:
		phase_changed.emit(phase, trail_hour)
		EventBus.day_phase_changed.emit(phase, trail_hour)
	if kind != &"none":
		last_sun_event = kind
		sun_event.emit(kind)
		EventBus.sun_event.emit(kind)
	_last_phase = phase

func current_phase() -> StringName:
	return _last_phase

func current_hour() -> float:
	return _current_hour

func progress() -> float:
	if _leader == null:
		return 0.0
	var span: float = maxf(1.0, progress_end_x - progress_start_x)
	return clampf((_leader.global_position.x - progress_start_x) / span, 0.0, 1.0)

func _system_hour() -> float:
	var clock: Dictionary = Time.get_datetime_dict_from_system(false)
	var hour: float = float(clock.get("hour", 12))
	var minute: float = float(clock.get("minute", 0))
	var second: float = float(clock.get("second", 0))
	return hour + minute / 60.0 + second / 3600.0
