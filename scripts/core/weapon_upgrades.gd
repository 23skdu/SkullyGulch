class_name WeaponUpgrades
extends RefCounted

## Pure weapon-tier and switching rules.
## - Skully starts Level 1 with Peacemaker (6-shot revolver) and Big Bowie Knife
##   (infinite ammo melee slash).
## - Level 2 unlocks Bullwhip (infinite ammo mid-range lash) and Repeater Rifle,
##   then Gatling Gun after 2 cleared screens.
## - Level 4+ unlocks the 8-shot Double-Barrel Shotgun (3-pellet spread, shells).

const TIER_PISTOL: int = 0
const TIER_RIFLE: int = 1
const TIER_GATLING: int = 2
const TIER_SHOTGUN: int = 3
const TIER_BULLWHIP: int = 4
const TIER_BOWIE: int = 5
const UNLOCK_LEVEL: int = 2
const SHOTGUN_UNLOCK_LEVEL: int = 4
const GATLING_SCREENS: int = 2

const NAMES: Array[String] = [
	"PEACEMAKER",
	"REPEATER RIFLE",
	"GATLING GUN",
	"DOUBLE-BARREL SHOTGUN",
	"BULLWHIP",
	"BIG BOWIE KNIFE",
]
const FIRE_INTERVALS: Array[float] = [0.34, 0.12, 0.055, 0.42, 0.36, 0.26]
const CAPACITIES: Array[int] = [6, 6, 6, 8, 0, 0]
const PELLET_COUNTS: Array[int] = [1, 1, 1, 3, 1, 1]


static func tier_for_progress(level: int, cleared_in_level: int) -> int:
	if level < UNLOCK_LEVEL:
		return TIER_PISTOL
	if level >= SHOTGUN_UNLOCK_LEVEL:
		return TIER_SHOTGUN
	if level > UNLOCK_LEVEL:
		return TIER_GATLING
	if cleared_in_level >= GATLING_SCREENS:
		return TIER_GATLING
	return TIER_RIFLE


static func is_unlocked(tier: int, level: int) -> bool:
	if tier == TIER_PISTOL or tier == TIER_BOWIE:
		return true
	if level < UNLOCK_LEVEL:
		return false
	if tier == TIER_SHOTGUN:
		return level >= SHOTGUN_UNLOCK_LEVEL
	return tier == TIER_RIFLE or tier == TIER_GATLING or tier == TIER_BULLWHIP


static func unlocked_tiers_for(level: int, cleared_in_level: int) -> Array[int]:
	var result: Array[int] = [TIER_PISTOL, TIER_BOWIE]
	if level >= UNLOCK_LEVEL:
		result.append(TIER_BULLWHIP)
		result.append(TIER_RIFLE)
		if level > UNLOCK_LEVEL or cleared_in_level >= GATLING_SCREENS:
			result.append(TIER_GATLING)
	if level >= SHOTGUN_UNLOCK_LEVEL:
		result.append(TIER_SHOTGUN)
	return result


static func cycle_tier(
	current_tier: int,
	step: int,
	level: int,
	cleared_in_level: int
) -> int:
	var unlocked: Array[int] = unlocked_tiers_for(level, cleared_in_level)
	if unlocked.is_empty():
		return TIER_PISTOL
	var idx: int = unlocked.find(current_tier)
	if idx < 0:
		return unlocked[0]
	var delta: int = 1 if step >= 0 else -1
	var next_idx: int = posmod(idx + delta, unlocked.size())
	return unlocked[next_idx]


static func name_for(tier: int) -> String:
	return NAMES[clampi(tier, 0, NAMES.size() - 1)]


static func fire_interval_for(tier: int) -> float:
	return FIRE_INTERVALS[clampi(tier, 0, FIRE_INTERVALS.size() - 1)]


static func capacity_for(tier: int) -> int:
	return CAPACITIES[clampi(tier, 0, CAPACITIES.size() - 1)]


static func pellet_count_for(tier: int) -> int:
	return PELLET_COUNTS[clampi(tier, 0, PELLET_COUNTS.size() - 1)]


static func uses_ammo(tier: int) -> bool:
	var clamped: int = clampi(tier, 0, NAMES.size() - 1)
	return clamped != TIER_BULLWHIP and clamped != TIER_BOWIE


static func uses_shells(tier: int) -> bool:
	return tier == TIER_SHOTGUN


static func is_automatic(tier: int) -> bool:
	return tier == TIER_RIFLE or tier == TIER_GATLING
