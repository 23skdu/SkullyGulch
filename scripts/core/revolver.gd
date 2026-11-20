class_name Revolver
extends RefCounted

## Pure single-action six-shooter rules.
##
## The revolver owns the six chambers and reload timing. Reserve ammunition is
## owned by GameState; callers pass the current reserve into [method start_reload]
## and [method advance_reload] so a pickup or a scene swap can change it safely.

signal fired(chambers_remaining: int)
signal dry_fired()
signal chambers_changed(loaded: int, capacity: int)
signal reload_started(needed: int, duration: float)
signal reload_progress(ratio: float)
signal reload_finished(loaded: int)
signal reload_cancelled()

const CAPACITY: int = 6
const RELOAD_DURATION: float = 1.6

var capacity: int = CAPACITY
var chambers: int = CAPACITY
var is_reloading: bool = false
var reload_target: int = 0
var reload_elapsed: float = 0.0

func _init(starting_rounds: int = CAPACITY) -> void:
	reset(starting_rounds)

func set_capacity(new_capacity: int) -> void:
	capacity = maxi(1, new_capacity)
	chambers = clampi(chambers, 0, capacity)
	chambers_changed.emit(chambers, capacity)

func reset(starting_rounds: int = -1) -> void:
	var target: int = capacity if starting_rounds == -1 else starting_rounds
	chambers = clampi(target, 0, capacity)
	is_reloading = false
	reload_target = 0
	reload_elapsed = 0.0
	chambers_changed.emit(chambers, capacity)

func can_fire() -> bool:
	return not is_reloading and chambers > 0

func fire() -> bool:
	if is_reloading:
		return false
	if chambers <= 0:
		dry_fired.emit()
		return false
	chambers -= 1
	chambers_changed.emit(chambers, capacity)
	fired.emit(chambers)
	return true

func start_reload(reserve: int) -> bool:
	if is_reloading or reserve <= 0 or chambers >= capacity:
		return false
	reload_target = mini(capacity - chambers, maxi(0, reserve))
	reload_elapsed = 0.0
	is_reloading = true
	reload_started.emit(reload_target, RELOAD_DURATION)
	reload_progress.emit(0.0)
	return true

func advance_reload(delta: float, reserve: int) -> int:
	if not is_reloading or delta <= 0.0:
		return 0
	reload_elapsed = minf(reload_elapsed + delta, RELOAD_DURATION)
	reload_progress.emit(reload_ratio())
	if reload_elapsed < RELOAD_DURATION:
		return 0
	var loaded: int = mini(reload_target, maxi(0, reserve))
	chambers = mini(capacity, chambers + loaded)
	_finish_reload()
	reload_finished.emit(loaded)
	return loaded

func cancel_reload() -> bool:
	if not is_reloading:
		return false
	_finish_reload()
	reload_cancelled.emit()
	return true

func reload_ratio() -> float:
	if not is_reloading:
		return 0.0
	return clampf(reload_elapsed / RELOAD_DURATION, 0.0, 1.0)

func _finish_reload() -> void:
	is_reloading = false
	reload_target = 0
	reload_elapsed = 0.0
	chambers_changed.emit(chambers, capacity)
