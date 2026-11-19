class_name AIState
extends Resource

## Base Resource state for the actor StateMachine.
## Subclasses override enter(), physics_update(), and exit().

@export var state_name: StringName = &"idle"

func enter(_actor: Node) -> void:
	pass

func physics_update(_actor: Node, _delta: float) -> StringName:
	return &""

func exit(_actor: Node) -> void:
	pass

