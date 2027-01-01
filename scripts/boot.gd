extends Node

## Boot owns the run-scoped SaveManager: reaching a campaign level (including
## the transition after a boss kill) autosaves GameState so Main Menu's
## Continue can resume at the stamped checkpoint. Menu Play (New Game)
## deletes the save first.

const CAMPAIGN_KEYS: Array[StringName] = [
	&"trail_01", &"level_02", &"level_03", &"level_04",
	&"level_05", &"level_06", &"level_07", &"level_08",
]

var save_manager: SaveManager = null


func _ready() -> void:
	save_manager = SaveManager.new()
	save_manager.name = "SaveManager"
	add_child(save_manager)
	SceneDirector.transition_finished.connect(_on_transition_finished)
	# Boot hosts the director; the sunset main menu is the first screen.
	SceneDirector.current_key = &"boot"
	var started: bool = SceneDirector.request_transition(&"main_menu")
	if not started:
		push_warning("Skully Gulch: could not load the main menu; trying the first trail.")
		started = SceneDirector.request_transition(&"trail_01")
	if not started:
		push_warning("Skully Gulch: could not load the first trail segment.")


func _on_transition_finished(key: StringName) -> void:
	if save_manager != null and CAMPAIGN_KEYS.has(key):
		save_manager.save_game(GameState)
