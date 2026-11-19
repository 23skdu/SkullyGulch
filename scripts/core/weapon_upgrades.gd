class_name WeaponUpgrades
extends RefCounted

## Pure gun-tier rules. The upgrades are locked through all of Level 1; the
## Snek fight must be won and Level 2 entered before a rifle, then a Gatling,
## can appear. Runtime components only report progress, never decide unlocks.

const TIER_PISTOL: int = 0
const TIER_RIFLE: int = 1
const TIER_GATLING: int = 2
const UNLOCK_LEVEL: int = 2
const GATLING_SCREENS: int = 2

const NAMES: Array[String] = ["PEACEMAKER", "REPEATER RIFLE", "GATLING GUN"]
const FIRE_INTERVALS: Array[float] = [0.34, 0.12, 0.055]


static func tier_for_progress(level: int, cleared_in_level: int) -> int:
	if level < UNLOCK_LEVEL:
		return TIER_PISTOL
	if level > UNLOCK_LEVEL:
		return TIER_GATLING
	if cleared_in_level >= GATLING_SCREENS:
		return TIER_GATLING
	return TIER_RIFLE


static func is_unlocked(tier: int, level: int) -> bool:
	if level < UNLOCK_LEVEL:
		return false
	return tier == TIER_RIFLE or tier == TIER_GATLING


static func name_for(tier: int) -> String:
	return NAMES[clampi(tier, 0, NAMES.size() - 1)]


static func fire_interval_for(tier: int) -> float:
	return FIRE_INTERVALS[clampi(tier, 0, FIRE_INTERVALS.size() - 1)]


static func is_automatic(tier: int) -> bool:
	return tier > TIER_PISTOL
