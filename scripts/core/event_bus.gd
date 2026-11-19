extends Node

## Cross-cutting signal hub (autoload name: EventBus). Holds no state; gameplay services own state.

signal damage_dealt(amount: int, target: Node)
signal enemy_defeated(enemy_id: StringName)
signal room_entered(room_key: StringName)
signal snek_phase_changed(phase: StringName)
signal scene_transition_requested(key: StringName, payload: Dictionary)
signal state_reset()
signal revolver_fired(chambers_remaining: int)
signal revolver_dry_fired()
signal revolver_reload_started(needed: int)
signal revolver_reload_finished(loaded: int)
signal macaroni_meowed()
signal day_phase_changed(phase: StringName, hour: float)
signal sun_event(kind: StringName)
