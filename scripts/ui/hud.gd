extends CanvasLayer

## Persistent play HUD: live ammo, weapon tier, screen progress, sky/weather
## status, and a pause menu with a real exit back to the main menu.

const PAUSE_ACTION: StringName = &"pause"
const DailyHighScoreRulesScript = preload("res://scripts/core/daily_high_score_rules.gd")
const DailyHighScoreStoreScript = preload("res://scripts/world/daily_high_score_store.gd")
const SettingsStoreScript = preload("res://scripts/world/settings_store.gd")

var _ammo_label: Label = null
var _weapon_label: Label = null
var _progress_label: Label = null
var _status_label: Label = null
var _health_label: Label = null
var _bounty_label: Label = null
var _boss_health_bar: ProgressBar = null
var _pause_panel: PanelContainer = null

var _chambers: int = Revolver.CAPACITY
var _weapon_tier: int = WeaponUpgrades.TIER_PISTOL
var _cleared: int = 0
var _total_screens: int = TrailProgress.SCREENS_TO_BOSS
var _phase: StringName = DayCycle.PHASE_DAY
var _weather: StringName = Weather.WEATHER_CLEAR
var _boss_state: String = "SNEK AWAITS"
var _daily_scores: RefCounted = DailyHighScoreStoreScript.new()
var _daily_best: int = 0
var _death_flash: bool = false
var _settings_store: RefCounted = SettingsStoreScript.new()
var _sound_toggle: Button = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ammo_label = _find_node("%AmmoLabel", "TopBar/Stack/AmmoLabel") as Label
	_weapon_label = _find_node("%WeaponLabel", "TopBar/Stack/WeaponLabel") as Label
	_progress_label = _find_node("%ProgressLabel", "TopBar/Stack/ProgressLabel") as Label
	_status_label = _find_node("%StatusLabel", "TopBar/Stack/StatusLabel") as Label
	_health_label = _find_node("%HealthLabel", "TopBar/Stack/HealthLabel") as Label
	_bounty_label = _find_node("%BountyLabel", "TopBar/Stack/BountyLabel") as Label
	_boss_health_bar = _find_node("%BossHealthBar", "BossHealthBar") as ProgressBar
	_pause_panel = _find_node("%PausePanel", "PausePanel") as PanelContainer
	_configure_accessibility()

	GameState.health_changed.connect(_on_health_changed)
	GameState.bounty_changed.connect(_on_bounty_changed)
	GameState.ammo_changed.connect(_on_ammo_changed)
	GameState.shotgun_shells_changed.connect(_on_ordnance_changed)
	GameState.dynamite_changed.connect(_on_ordnance_changed)
	GameState.knives_changed.connect(_on_ordnance_changed)
	GameState.flaming_turds_changed.connect(_on_ordnance_changed)
	GameState.drunk_changed.connect(_on_drunk_changed)
	GameState.level_changed.connect(_on_level_changed)
	EventBus.chambers_changed.connect(_on_chambers_changed)
	EventBus.weapon_tier_changed.connect(_on_tier_changed)
	EventBus.screen_cleared.connect(_on_screen_cleared)
	EventBus.boss_ready.connect(_on_boss_ready)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.snek_phase_changed.connect(_on_boss_phase_changed)
	EventBus.day_phase_changed.connect(_on_day_phase_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.player_died.connect(_on_player_died)
	EventBus.state_reset.connect(_on_state_reset)
	SceneDirector.transition_finished.connect(_on_scene_changed)

	_bind_button("Resume", resume)
	_bind_button("ExitToMenu", exit_to_menu)
	_bind_button("Quit", quit_game)
	_add_sound_toggle()

	_on_state_reset()
	_on_scene_changed(SceneDirector.current_key)

## Pause-panel sound toggle, created in code (like other HUD children) so
## the authored boot scene needs no new node: flips the persisted mute
## flag and broadcasts it for AudioDirector to apply to every bus.
func _add_sound_toggle() -> void:
	if _pause_panel == null:
		return
	var stack: Node = _pause_panel.find_child("Stack", true, false)
	if stack == null or not (stack is Container):
		return
	_sound_toggle = Button.new()
	_sound_toggle.name = "SoundToggle"
	_sound_toggle.custom_minimum_size = Vector2(300.0, 52.0)
	_sound_toggle.pressed.connect(_toggle_sound)
	(stack as Container).add_child(_sound_toggle)
	_refresh_sound_toggle()


func _refresh_sound_toggle() -> void:
	if _sound_toggle == null:
		return
	var muted: bool = bool(_settings_store.call("is_muted"))
	_sound_toggle.text = "SOUND: OFF" if muted else "SOUND: ON"
	_sound_toggle.accessibility_name = "Toggle sound"


func _toggle_sound() -> void:
	var data: Dictionary = _settings_store.call("load_settings")
	data["muted"] = not bool(data.get("muted", false))
	var saved: Dictionary = _settings_store.call("save_settings", data)
	EventBus.settings_changed.emit(saved)
	_refresh_sound_toggle()


func _configure_accessibility() -> void:
	if _ammo_label != null:
		_ammo_label.accessibility_name = "Ammunition readout"
	if _status_label != null:
		_status_label.accessibility_name = "World and boss status"
	if _pause_panel != null:
		_pause_panel.accessibility_name = "Pause menu"

func pulse_control(control: Control, scale_peak: float = 1.12) -> void:
	if control == null or not is_inside_tree():
		return
	# Godot 4.7 Control.offset_transform_* animates without fighting Container layout.
	control.offset_transform_enabled = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	control.offset_transform_scale = Vector2(scale_peak, scale_peak)
	var tw: Tween = create_tween()
	tw.tween_property(control, "offset_transform_scale", Vector2.ONE, 0.16)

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
		if not WeaponUpgrades.uses_ammo(_weapon_tier):
			_ammo_label.text = "AMMO  INF"
		elif WeaponUpgrades.uses_shells(_weapon_tier):
			_ammo_label.text = "SHELLS  %d / %d" % [_chambers, GameState.shotgun_shells]
		else:
			_ammo_label.text = "AMMO  %d / %d" % [_chambers, GameState.ammo]
	if _weapon_label != null:
		var craft_hint: String = (
			" [C]" if ZagreusRules.can_craft_dynamite(
				GameState.flaming_turds, GameState.dynamite, GameState.max_dynamite
			) else ""
		)
		_weapon_label.text = "%s   |   DYN %d  KNV %d  TURDS %d%s" % [
			WeaponUpgrades.name_for(_weapon_tier),
			GameState.dynamite,
			GameState.knives,
			GameState.flaming_turds,
			craft_hint,
		]
	if _progress_label != null:
		var screen: int = mini(_cleared + 1, _total_screens)
		_progress_label.text = "LEVEL %d   SCREEN %d / %d" % [
			GameState.level, screen, _total_screens
		]
	if _status_label != null:
		var drunk_tag: String = (
			"   DRUNK %ds" % int(ceilf(GameState.drunk_timer))
			if GameState.is_drunk()
			else ""
		)
		var boss_segment: String = "SKULLY DOWN" if _death_flash else _boss_state
		_status_label.text = "%s   %s   %s%s" % [
			DayCycle.label_for(_phase),
			Weather.label_for(_weather),
			boss_segment,
			drunk_tag,
		]
	if _health_label != null:
		_health_label.text = "HP  %d / %d" % [GameState.health, GameState.max_health]
	if _bounty_label != null:
		_bounty_label.text = "BOUNTY  $%d   |   DAILY BEST  $%d" % [
			GameState.bounty, maxi(_daily_best, GameState.bounty)
		]

func _on_ordnance_changed(_current: int) -> void:
	_refresh()

func _on_drunk_changed(_is_drunk: bool, _remaining: float) -> void:
	_refresh()

func _on_health_changed(_current: int, _maximum: int) -> void:
	_refresh()
	pulse_control(_health_label, 1.1)

func _on_bounty_changed(total: int) -> void:
	if total > _daily_best:
		var board: Dictionary = _daily_scores.call("submit", total, GameState.level)
		_daily_best = DailyHighScoreRulesScript.best_for_day(board, String(_daily_scores.call("today_key")))
	_refresh()
	pulse_control(_bounty_label, 1.15)

func _on_ammo_changed(_current: int) -> void:
	_refresh()
	pulse_control(_ammo_label, 1.08)

func _on_chambers_changed(loaded: int, _capacity: int) -> void:
	_chambers = loaded
	_refresh()

func _on_tier_changed(tier: int) -> void:
	_weapon_tier = tier
	_refresh()

func _on_player_damaged(_amount: int, _remaining: int) -> void:
	pulse_control(_health_label, 1.25)


func _on_player_died() -> void:
	_death_flash = true
	pulse_control(_health_label, 1.4)
	_refresh()


func _on_screen_cleared(cleared: int, total: int) -> void:
	_cleared = cleared
	_total_screens = total
	_death_flash = false
	_refresh()

func _on_level_changed(level: int) -> void:
	_total_screens = TrailProgress.screens_for_level(level)
	match level:
		1:
			_boss_state = "SNEK AWAITS"
		2:
			_boss_state = "HOOCH AWAITS"
		3:
			_boss_state = "IRONJAW AWAITS"
		4:
			_boss_state = "EL VESPER AWAITS"
		5:
			_boss_state = "PALE MARSHAL AWAITS"
		6:
			_boss_state = "BIG RED AWAITS"
		7:
			_boss_state = "SUNLESS WARDEN AWAITS"
		_:
			_boss_state = "OBSIDIAN KING AWAITS"
	_refresh()

func _on_boss_ready() -> void:
	_boss_state = "BOSS AWAITS"
	if _boss_health_bar != null:
		_boss_health_bar.max_value = 100.0
		_boss_health_bar.step = 0.1
		_boss_health_bar.value = 100.0
		_boss_health_bar.visible = true
		pulse_control(_boss_health_bar, 1.08)
	_refresh()


func _on_damage_dealt(_amount: int, target: Node) -> void:
	# Only bosses expose hp_ratio(); wanderers/3D targets leave the bar alone.
	if _boss_health_bar == null or not _boss_health_bar.visible:
		return
	if target == null or not target.has_method("hp_ratio"):
		return
	_boss_health_bar.max_value = 100.0
	_boss_health_bar.value = clampf(float(target.call("hp_ratio")) * 100.0, 0.0, 100.0)


func _on_boss_phase_changed(_phase: StringName) -> void:
	if _boss_health_bar != null and _boss_health_bar.visible:
		pulse_control(_boss_health_bar, 1.14)

func _on_boss_defeated() -> void:
	_boss_state = "BOSS DOWN"
	if _boss_health_bar != null:
		_boss_health_bar.value = 0.0
		_boss_health_bar.visible = false
	_refresh()

func _on_day_phase_changed(phase: StringName, _hour: float) -> void:
	_phase = phase
	_refresh()

func _on_weather_changed(kind: StringName) -> void:
	_weather = kind
	_refresh()

func _on_state_reset() -> void:
	_death_flash = false
	_chambers = Revolver.CAPACITY
	_weapon_tier = WeaponUpgrades.TIER_PISTOL
	_cleared = 0
	_total_screens = TrailProgress.screens_for_level(GameState.level)
	_phase = DayCycle.PHASE_DAY
	_weather = Weather.WEATHER_CLEAR
	_boss_state = "SNEK AWAITS"
	_daily_best = int(_daily_scores.call("best_today"))
	_refresh()

func _on_scene_changed(key: StringName) -> void:
	visible = key != &"boot" and key != &"main_menu"
	if not visible:
		resume()

func _find_node(unique_path: String, fallback_path: String) -> Node:
	var found: Node = get_node_or_null(unique_path)
	if found != null:
		return found
	return get_node_or_null(fallback_path)

func _bind_button(button_name: String, callback: Callable) -> void:
	# The authored scene nests the buttons in a VBoxContainer; tests may attach
	# them directly. Search the whole pause panel so both shapes stay wired.
	var pause_panel: Node = get_node_or_null("PausePanel")
	if pause_panel == null:
		return
	var button: Button = pause_panel.find_child(button_name, true, false) as Button
	if button != null:
		button.pressed.connect(callback)
