extends Node

func _ready() -> void:
	# Boot hosts the director; the sunset main menu is the first screen.
	SceneDirector.current_key = &"boot"
	var started: bool = SceneDirector.request_transition(&"main_menu")
	if not started:
		push_warning("Skully Gulch: could not load the main menu; trying the first trail.")
		started = SceneDirector.request_transition(&"trail_01")
	if not started:
		push_warning("Skully Gulch: could not load the first trail segment.")
