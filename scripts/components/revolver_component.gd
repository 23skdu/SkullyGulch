extends Node

## Bridges the pure Revolver rules to GameState reserve ammo, input, and EventBus.
## Skully always carries this component; interiors reuse the same controller.
## Weapon tiers share the reserve but change the firing cadence: the pistol is
## semi-automatic; the rifle and Gatling fire while the button is held.

const FIRE_ACTION: StringName = &"draw"
const RELOAD_ACTION: StringName = &"reload"

signal reload_progress(ratio: float)

var revolver: Revolver = Revolver.new()
var tier: int = WeaponUpgrades.TIER_PISTOL
var _cooldown: float = 0.0

func _ready() -> void:
	revolver.reload_progress.connect(_on_reload_progress)
	revolver.dry_fired.connect(_on_dry_fired)
	revolver.chambers_changed.connect(_on_chambers_changed)
	EventBus.state_reset.connect(_on_state_reset)
	EventBus.weapon_tier_changed.connect(set_tier)
	set_tier(WeaponUpgrades.tier_for_progress(GameState.level, GameState.cleared_in_level))

func _physics_process(delta: float) -> void:
	advance(delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	if tier > WeaponUpgrades.TIER_PISTOL and revolver.can_fire():
		if Input.is_action_pressed(FIRE_ACTION):
			try_fire()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RELOAD_ACTION):
		try_reload()
	elif event.is_action_pressed(FIRE_ACTION) and tier == WeaponUpgrades.TIER_PISTOL:
		try_fire()

func try_fire() -> bool:
	if tier > WeaponUpgrades.TIER_PISTOL and _cooldown > 0.0:
		return false
	if not revolver.fire():
		return false
	_cooldown = WeaponUpgrades.fire_interval_for(tier)
	EventBus.revolver_fired.emit(revolver.chambers)
	return true

func try_reload() -> bool:
	if not revolver.start_reload(GameState.ammo):
		return false
	EventBus.revolver_reload_started.emit(revolver.reload_target)
	return true

func cancel_reload() -> bool:
	return revolver.cancel_reload()

func advance(delta: float) -> void:
	if not revolver.is_reloading:
		return
	var loaded: int = revolver.advance_reload(delta, GameState.ammo)
	if loaded > 0:
		GameState.spend_ammo(loaded)
		EventBus.revolver_reload_finished.emit(loaded)

func chambers() -> int:
	return revolver.chambers

func reload_ratio() -> float:
	return revolver.reload_ratio()

func set_tier(value: int) -> void:
	tier = clampi(value, WeaponUpgrades.TIER_PISTOL, WeaponUpgrades.TIER_GATLING)
	_cooldown = 0.0

func _on_reload_progress(ratio: float) -> void:
	reload_progress.emit(ratio)

func _on_dry_fired() -> void:
	EventBus.revolver_dry_fired.emit()

func _on_chambers_changed(loaded: int, capacity: int) -> void:
	EventBus.chambers_changed.emit(loaded, capacity)

func _on_state_reset() -> void:
	revolver.reset()
	_cooldown = 0.0
