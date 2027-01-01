extends Node

## Bridges the pure Revolver rules to GameState reserve ammo, weapon switching,
## input, and EventBus. Supports:
## - Peacemaker (6-shot semi-auto), Repeater Rifle (auto), Gatling (rapid auto),
## - Double-Barrel Shotgun (8-shot 3-pellet spread),
## - Bullwhip & Big Bowie Knife (infinite ammo — never run out or dry-fire).

const FIRE_ACTION: StringName = &"draw"
const RELOAD_ACTION: StringName = &"reload"
const SWITCH_ACTION: StringName = &"switch_weapon"

signal reload_progress(ratio: float)

var revolver: Revolver = Revolver.new()
var tier: int = WeaponUpgrades.TIER_PISTOL
var _cooldown: float = 0.0
var _bullet_chambers: int = Revolver.CAPACITY
var _shotgun_chambers: int = 8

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
	if WeaponUpgrades.is_automatic(tier) and revolver.can_fire():
		if Input.is_action_pressed(FIRE_ACTION):
			try_fire()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(SWITCH_ACTION):
		cycle_weapon(1)
	elif event.is_action_pressed(RELOAD_ACTION):
		try_reload()
	elif event.is_action_pressed(FIRE_ACTION) and not WeaponUpgrades.is_automatic(tier):
		try_fire()

func cycle_weapon(step: int = 1) -> int:
	var next_tier: int = WeaponUpgrades.cycle_tier(
		tier, step, GameState.level, GameState.cleared_in_level
	)
	if next_tier != tier:
		set_tier(next_tier)
		EventBus.weapon_tier_changed.emit(tier)
	return tier

func try_fire() -> bool:
	if _cooldown > 0.0 and (WeaponUpgrades.is_automatic(tier) or not WeaponUpgrades.uses_ammo(tier)):
		return false
	if not WeaponUpgrades.uses_ammo(tier):
		# Bullwhip and Big Bowie Knife never run out of ammo.
		_cooldown = WeaponUpgrades.fire_interval_for(tier)
		EventBus.revolver_fired.emit(revolver.chambers)
		return true
	if not revolver.fire():
		return false
	_cooldown = WeaponUpgrades.fire_interval_for(tier)
	EventBus.revolver_fired.emit(revolver.chambers)
	return true

func _reserve_for_tier() -> int:
	return GameState.shotgun_shells if WeaponUpgrades.uses_shells(tier) else GameState.ammo

func _spend_reserve_for_tier(amount: int) -> bool:
	if WeaponUpgrades.uses_shells(tier):
		return GameState.spend_shotgun_shells(amount)
	return GameState.spend_ammo(amount)

func try_reload() -> bool:
	if not WeaponUpgrades.uses_ammo(tier):
		return false
	if not revolver.start_reload(_reserve_for_tier()):
		return false
	EventBus.revolver_reload_started.emit(revolver.reload_target)
	return true

func cancel_reload() -> bool:
	return revolver.cancel_reload()

func advance(delta: float) -> void:
	if not revolver.is_reloading:
		return
	var loaded: int = revolver.advance_reload(delta, _reserve_for_tier())
	if loaded > 0:
		_spend_reserve_for_tier(loaded)
		EventBus.revolver_reload_finished.emit(loaded)

func chambers() -> int:
	return revolver.chambers

func reload_ratio() -> float:
	return revolver.reload_ratio()

func set_tier(value: int) -> void:
	var prev_tier: int = tier
	if WeaponUpgrades.uses_ammo(prev_tier):
		if WeaponUpgrades.uses_shells(prev_tier):
			_shotgun_chambers = revolver.chambers
		else:
			_bullet_chambers = revolver.chambers
	tier = clampi(value, WeaponUpgrades.TIER_PISTOL, WeaponUpgrades.TIER_BOWIE)
	_cooldown = 0.0
	if WeaponUpgrades.uses_ammo(tier):
		var target_cap: int = WeaponUpgrades.capacity_for(tier)
		revolver.set_capacity(target_cap)
		var saved: int = _shotgun_chambers if WeaponUpgrades.uses_shells(tier) else _bullet_chambers
		revolver.chambers = clampi(saved, 0, target_cap)
		EventBus.chambers_changed.emit(revolver.chambers, revolver.capacity)

func _on_reload_progress(ratio: float) -> void:
	reload_progress.emit(ratio)
	EventBus.reload_progress.emit(ratio)

func _on_dry_fired() -> void:
	EventBus.revolver_dry_fired.emit()

func _on_chambers_changed(loaded: int, capacity: int) -> void:
	EventBus.chambers_changed.emit(loaded, capacity)

func _on_state_reset() -> void:
	revolver.set_capacity(Revolver.CAPACITY)
	revolver.reset()
	_bullet_chambers = Revolver.CAPACITY
	_shotgun_chambers = WeaponUpgrades.capacity_for(WeaponUpgrades.TIER_SHOTGUN)
	tier = WeaponUpgrades.TIER_PISTOL
	_cooldown = 0.0
