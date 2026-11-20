class_name TouchControls
extends CanvasLayer

## Optional touch control overlay using Godot 4.7's built-in VirtualJoystick
## node plus Draw, Reload, Switch Weapon, Dynamite, and Throwing Knife buttons
## for mobile/Web touch builds.

@export var force_visible: bool = false

var joystick: VirtualJoystick = null
var action_buttons: Dictionary = {}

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

	var specs: Array[Dictionary] = [
		{"name": "DrawBtn", "label": "DRAW", "action": &"draw", "pos": Vector2(1140.0, 560.0)},
		{"name": "ReloadBtn", "label": "RLD", "action": &"reload", "pos": Vector2(1050.0, 610.0)},
		{"name": "SwitchBtn", "label": "WPN", "action": &"switch_weapon", "pos": Vector2(1050.0, 520.0)},
		{"name": "DynBtn", "label": "DYN", "action": &"dynamite_throw", "pos": Vector2(960.0, 610.0)},
		{"name": "KnifeBtn", "label": "KNV", "action": &"knife_throw", "pos": Vector2(960.0, 520.0)},
	]
	for spec: Dictionary in specs:
		var btn_name: String = String(spec["name"])
		var btn: Button = get_node_or_null(btn_name) as Button
		if btn == null:
			btn = Button.new()
			btn.name = btn_name
			btn.text = String(spec["label"])
			btn.position = spec["pos"] as Vector2
			btn.custom_minimum_size = Vector2(74.0, 48.0)
			btn.accessibility_name = String(spec["label"])
			var action_name: StringName = spec["action"] as StringName
			btn.pressed.connect(_trigger_action.bind(action_name))
			add_child(btn)
		action_buttons[btn_name] = btn

func _trigger_action(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
