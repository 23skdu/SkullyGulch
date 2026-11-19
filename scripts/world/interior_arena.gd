class_name InteriorArena
extends Node3D

## Controller for compact 3D FPS interior vignettes. Emits room_entered,
## preserves the trail return payload, and routes back through SceneDirector.

@export var room_key: StringName = &"mine_shaft"
@export var return_scene_key: StringName = &"trail_02"
@export var reward_marker: StringName = &"iron"
@export var completion_bounty: int = 15

var return_payload: Dictionary = {}

func _ready() -> void:
	EventBus.room_entered.emit(room_key)

func apply_transition_payload(payload: Dictionary) -> void:
	return_payload = payload.duplicate(true)
	if payload.has("return_scene_key"):
		return_scene_key = StringName(String(payload.get("return_scene_key")))

func complete_and_exit() -> bool:
	if not reward_marker.is_empty():
		GameState.add_marker(reward_marker)
	if completion_bounty > 0:
		GameState.add_bounty(completion_bounty)
	return SceneDirector.request_transition(return_scene_key, return_payload)

