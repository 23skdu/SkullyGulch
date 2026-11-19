extends CanvasLayer

## Persistent play HUD: live ammo, weapon tier, screen progress, sky/weather
## status, and a pause menu with a real exit back to the main menu.

const PAUSE_ACTION: StringName = &"pause"

var _ammo_label: Label = null
var _weapon_label: Label = null
var _progress_label: Label = null
var _status_label: Label = null
var _pause_panel: PanelContainer = null

var _chambers: int = Revolver.CAPACITY
var _weapon_tier: int = WeaponUpgrades.TIER_PISTOL
var _cleared: int = 0
var _total_screens: int = TrailProgress.SCREENS_TO_BOSS
var _phase: StringName = DayCycle.PHASE_DAY
var _weather: StringName = Weather.WEATHER_CLEAR
var _boss_state: String = "SNEK AWAITS"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ammo_label = get_node_or_null("TopBar/Stack/AmmoLabel") as Label
	_weapon_label = get_node_or_null("TopBar/Stack/WeaponLabel") as Label
	_progress_label = get_node_or_null("TopBar/Stack/ProgressLabel") as Label
	_status_label = get_node_or_null("TopBar/Stack/StatusLabel") as Label
	_pause_panel = get_node_or_null("PausePanel") as PanelContainer

	GameState.ammo_changed.connect(_on_ammo_changed)
	GameState.level_changed.connect(_on_level_changed)
	EventBus.chambers_changed.connect(_on_chambers_changed)
	EventBus.weapon_tier_changed.connect(_on_tier_changed)
	EventBus.screen_cleared.connect(_on_screen_cleared)
	EventBus.boss_ready.connect(_on_boss_ready)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.day_phase_changed.connect(_on_day_phase_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.state_reset.connect(_on_state_reset)
	SceneDirector.transition_finished.connect(_on_scene_changed)

	_bind_button("Resume", resume)
	_bind_button("ExitToMenu", exit_to_menu)
	_bind_button("Quit", quit_game)

	_on_state_reset()
	_on_scene_changed(SceneDirector.current_key)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(PAUSE_ACTION) and visible:
		toggle_pause()

func toggle_pause() -> void:
	var next_paused: bool = not get_tree().paused
	get_tree().paused = next_paused
	if _pause_panel != null:
		_pause_panel.visible = next_paused

func resume() -> void:
	get_tree().paused = false
	if _pause_panel != null:
		_pause_panel.visible = false

func exit_to_menu() -> void:
	resume()
	GameState.reset()
	SceneDirector.request_transition(&"main_menu")

func quit_game() -> void:
	get_tree().quit()

func is_paused() -> bool:
	return get_tree().paused

func _refresh() -> void:
	if _ammo_label != null:
		_ammo_label.text = "AMMO  %d / %d" % [_chambers, GameState.ammo]
	if _weapon_label != null:
		_weapon_label.text = WeaponUpgrades.name_for(_weapon_tier)
	if _progress_label != null:
		var screen: int = mini(_cleared + 1, _total_screens)
		_progress_label.text = "LEVEL %d   SCREEN %d / %d" % [
			GameState.level, screen, _total_screens
		]
	if _status_label != null:
		_status_label.text = "%s   %s   %s" % [
			DayCycle.label_for(_phase),
			Weather.label_for(_weather),
			_boss_state,
		]

func _on_ammo_changed(_current: int) -> void:
	_refresh()

func _on_chambers_changed(loaded: int, _capacity: int) -> void:
	_chambers = loaded
	_refresh()

func _on_tier_changed(tier: int) -> void:
	_weapon_tier = tier
	_refresh()

func _on_screen_cleared(cleared: int, total: int) -> void:
	_cleared = cleared
	_total_screens = total
	_refresh()

func _on_level_changed(level: int) -> void:
	_total_screens = TrailProgress.screens_for_level(level)
	_boss_state = "HOOCH AWAITS" if level >= 2 else "SNEK AWAITS"
	_refresh()

func _on_boss_ready() -> void:
	_boss_state = "BOSS AWAITS"
	_refresh()

func _on_boss_defeated() -> void:
	_boss_state = "BOSS DOWN"
	_refresh()

func _on_day_phase_changed(phase: StringName, _hour: float) -> void:
	_phase = phase
	_refresh()

func _on_weather_changed(kind: StringName) -> void:
	_weather = kind
	_refresh()

func _on_state_reset() -> void:
	_chambers = Revolver.CAPACITY
	_weapon_tier = WeaponUpgrades.TIER_PISTOL
	_cleared = 0
	_total_screens = TrailProgress.screens_for_level(GameState.level)
	_phase = DayCycle.PHASE_DAY
	_weather = Weather.WEATHER_CLEAR
	_boss_state = "SNEK AWAITS"
	_refresh()

func _on_scene_changed(key: StringName) -> void:
	visible = key != &"boot" and key != &"main_menu"
	if not visible:
		resume()

func _bind_button(name: String, callback: Callable) -> void:
	# The authored scene nests the buttons in a VBoxContainer; tests may attach
	# them directly. Search the whole pause panel so both shapes stay wired.
	var pause_panel: Node = get_node_or_null("PausePanel")
	if pause_panel == null:
		return
	var button: Button = pause_panel.find_child(name, true, false) as Button
	if button != null:
		button.pressed.connect(callback)
