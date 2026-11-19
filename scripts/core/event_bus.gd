extends Node

## Cross-cutting signal hub (autoload name: EventBus). Holds no state; gameplay services own state.

signal damage_dealt(amount: int, target: Node)
signal enemy_defeated(enemy_id: StringName)
signal room_entered(room_key: StringName)
signal snek_phase_changed(phase: StringName)
signal scene_transition_requested(key: StringName, payload: Dictionary)
signal state_reset()
