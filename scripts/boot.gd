extends Node

func _ready() -> void:
	# The boot scene only hosts the director; the first trail is loaded on demand.
	SceneDirector.current_key = &"boot"
	var started: bool = SceneDirector.request_transition(&"trail_01")
	if not started:
		push_warning("Skully Gulch: could not load the first trail segment.")
