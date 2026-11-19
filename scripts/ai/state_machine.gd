class_name StateMachine
extends Node

## Data-driven state machine for enemies and bosses.
## Transitions are returned by AIState.physics_update() or triggered via transition_to().

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: StringName = &"patrol"
@export var states: Array[AIState] = []

var current_name: StringName = &""
var _state_map: Dictionary = {}
var _current: AIState = null

func _ready() -> void:
	_rebuild_map()
	if not initial_state.is_empty() and _state_map.has(initial_state):
		transition_to(initial_state)

func register_state(state: AIState) -> void:
	if state == null or state.state_name.is_empty():
		return
	_state_map[state.state_name] = state

func transition_to(next_name: StringName) -> bool:
	if next_name.is_empty() or next_name == current_name:
		return false
	if not _state_map.has(next_name):
		return false
	var actor: Node = get_parent()
	var previous: StringName = current_name
	if _current != null:
		_current.exit(actor)
	current_name = next_name
	_current = _state_map[next_name] as AIState
	if _current != null:
		_current.enter(actor)
	state_changed.emit(previous, current_name)
	return true

func step(delta: float) -> void:
	if _current == null:
		return
	var next_name: StringName = _current.physics_update(get_parent(), delta)
	if not next_name.is_empty() and next_name != current_name:
		transition_to(next_name)

func _physics_process(delta: float) -> void:
	step(delta)

func _rebuild_map() -> void:
	_state_map.clear()
	for state: AIState in states:
		register_state(state)

