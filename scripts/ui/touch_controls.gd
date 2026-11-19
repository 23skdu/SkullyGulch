class_name TouchControls
extends CanvasLayer

## Optional touch control overlay using Godot 4.7's built-in VirtualJoystick
## node plus Draw, Reload, and Interact buttons for mobile/Web touch builds.

@export var force_visible: bool = false

var joystick: VirtualJoystick = null

func _ready() -> void:
	layer = 15
	visible = InputRouterRules.show_virtual_controls(
		DisplayServer.is_touchscreen_available(), force_visible
	)
	_build_controls()

func _build_controls() -> void:
	joystick = get_node_or_null("VirtualJoystick") as VirtualJoystick
	if joystick == null:
		joystick = VirtualJoystick.new()
		joystick.name = "VirtualJoystick"
		joystick.position = Vector2(120.0, 560.0)
		add_child(joystick)
	joystick.accessibility_name = "Movement joystick"

