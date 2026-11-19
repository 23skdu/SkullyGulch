extends Node

## Turns GameState level progress into the active weapon tier. Snek must fall
## before Level 2 exists; the rifle arrives on entry and the Gatling after two
## cleared screens. All decisions live in the pure WeaponUpgrades rules.

var last_tier: int = -1

func _ready() -> void:
	GameState.level_changed.connect(_refresh)
	GameState.level_progress_changed.connect(_refresh)
	EventBus.state_reset.connect(_refresh)
	_refresh()

func _refresh(_value: int = 0) -> void:
	var tier: int = WeaponUpgrades.tier_for_progress(
		GameState.level, GameState.cleared_in_level
	)
	if tier == last_tier:
		return
	last_tier = tier
	EventBus.weapon_tier_changed.emit(tier)
