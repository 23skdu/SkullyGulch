class_name InputRouterRules
extends RefCounted

## Pure device-ID classification and arbitration rules for keyboard/mouse,
## gamepad, and touch input so local co-op and touch never double-trigger.

const KIND_KEYBOARD: StringName = &"keyboard"
const KIND_GAMEPAD: StringName = &"gamepad"
const KIND_TOUCH: StringName = &"touch"

static func classify_device(is_touch: bool, is_joypad: bool) -> StringName:
	if is_touch:
		return KIND_TOUCH
	if is_joypad:
		return KIND_GAMEPAD
	return KIND_KEYBOARD

static func should_accept(active_kind: StringName, incoming_kind: StringName, active_device: int, incoming_device: int) -> bool:
	if active_kind.is_empty():
		return true
	if incoming_kind == active_kind:
		return incoming_device == active_device or active_kind == KIND_KEYBOARD
	return true

static func show_virtual_controls(is_touch_device: bool, force_show: bool) -> bool:
	return is_touch_device or force_show

