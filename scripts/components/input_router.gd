class_name InputRouter
extends Node

## Tracks InputEvent.device IDs across keyboard/mouse, gamepad, and touch so
## future co-op and touch/gamepad inputs do not collide.

signal active_device_changed(device_id: int, kind: StringName)

var active_device_id: int = 0
var active_kind: StringName = InputRouterRules.KIND_KEYBOARD

func _input(event: InputEvent) -> void:
	route_event(event)

func route_event(event: InputEvent) -> bool:
	if event == null:
		return false
	var is_touch: bool = event is InputEventScreenTouch or event is InputEventScreenDrag
	var is_joy: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	var kind: StringName = InputRouterRules.classify_device(is_touch, is_joy)
	var device_id: int = event.device
	if not InputRouterRules.should_accept(active_kind, kind, active_device_id, device_id):
		return false
	if kind != active_kind or device_id != active_device_id:
		active_kind = kind
		active_device_id = device_id
		active_device_changed.emit(active_device_id, active_kind)
	return true

