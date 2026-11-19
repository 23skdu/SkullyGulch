extends Node

## Bridges the pure Revolver rules to GameState reserve ammo, input, and EventBus.
## Skully always carries this component; interiors reuse the same controller.

const FIRE_ACTION: StringName = &"draw"
const RELOAD_ACTION: StringName = &"reload"

signal reload_progress(ratio: float)

var revolver: Revolver = Revolver.new()

func _ready() -> void:
	revolver.reload_progress.connect(_on_reload_progress)
	revolver.dry_fired.connect(_on_dry_fired)
	EventBus.state_reset.connect(_on_state_reset)

func _physics_process(delta: float) -> void:
	advance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RELOAD_ACTION):
		try_reload()
	elif event.is_action_pressed(FIRE_ACTION):
		try_fire()

func try_fire() -> bool:
	if not revolver.fire():
		return false
	EventBus.revolver_fired.emit(revolver.chambers)
	return true

func try_reload() -> bool:
	if not revolver.start_reload(GameState.ammo):
		return false
	EventBus.revolver_reload_started.emit(revolver.reload_target)
	return true

func cancel_reload() -> bool:
	return revolver.cancel_reload()

func advance(delta: float) -> void:
	if not revolver.is_reloading:
		return
	var loaded: int = revolver.advance_reload(delta, GameState.ammo)
	if loaded > 0:
		GameState.spend_ammo(loaded)
		EventBus.revolver_reload_finished.emit(loaded)

func chambers() -> int:
	return revolver.chambers

func reload_ratio() -> float:
	return revolver.reload_ratio()

func _on_reload_progress(ratio: float) -> void:
	reload_progress.emit(ratio)

func _on_dry_fired() -> void:
	EventBus.revolver_dry_fired.emit()

func _on_state_reset() -> void:
	revolver.reset()
