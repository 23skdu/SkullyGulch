class_name Portal2D
extends Area2D

## 2D trail portal on layer 7 (portal) that transitions into a 3D FPS interior
## while storing Skully's exact trail coordinate in the transition payload.

signal portal_triggered(destination_key: StringName)

@export var destination_key: StringName = &"mine_shaft"
@export var return_scene_key: StringName = &"trail_02"

var _rider_inside: Node2D = null

func _ready() -> void:
	collision_layer = 64  # bit 7: portal
	collision_mask = 2    # bit 2: player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _unhandled_input(event: InputEvent) -> void:
	if _rider_inside != null and event.is_action_pressed(&"interact"):
		enter_portal(_rider_inside)

func enter_portal(rider: Node2D = null) -> bool:
	var target_rider: Node2D = rider if rider != null else _rider_inside
	var payload: Dictionary = {
		"return_scene_key": String(return_scene_key),
		"return_position": target_rider.global_position if target_rider != null else Vector2.ZERO,
	}
	portal_triggered.emit(destination_key)
	return SceneDirector.request_transition(destination_key, payload)

func _on_body_entered(body: Node2D) -> void:
	if body != null and body.name == "Skully":
		_rider_inside = body

func _on_body_exited(body: Node2D) -> void:
	if body == _rider_inside:
		_rider_inside = null

