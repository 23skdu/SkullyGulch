class_name BossAttackRules
extends RefCounted

## Pure boss-attack rules: telegraphed, lane-gated strikes that get faster
## and harder as a boss drops through its EncounterRules phases
## (coil -> burrow -> lair -> collapse). BossData authors the base
## damage/cooldown/range; these rules scale them per phase so the boss
## actor stays a thin shell. The player always gets a telegraph window
## (and dodge i-frames) before a hit lands.

const MIN_COOLDOWN: float = 0.25
const DEFAULT_TELEGRAPH: float = 0.55

const TELEGRAPHS: Dictionary = {
	&"coil": 0.65,
	&"burrow": 0.55,
	&"lair": 0.45,
	&"collapse": 0.35,
}

const COOLDOWN_MULTIPLIERS: Dictionary = {
	&"coil": 1.0,
	&"burrow": 0.9,
	&"lair": 0.78,
	&"collapse": 0.62,
}

const DAMAGE_MULTIPLIERS: Dictionary = {
	&"coil": 1.0,
	&"burrow": 1.1,
	&"lair": 1.2,
	&"collapse": 1.35,
}


static func telegraph_for_phase(phase: StringName) -> float:
	return float(TELEGRAPHS.get(phase, DEFAULT_TELEGRAPH))


static func cooldown_for_phase(base_cooldown: float, phase: StringName) -> float:
	var scaled: float = base_cooldown * float(COOLDOWN_MULTIPLIERS.get(phase, 1.0))
	return maxf(MIN_COOLDOWN, scaled)


static func damage_for_phase(base_damage: int, phase: StringName) -> int:
	if base_damage <= 0:
		return 0
	return maxi(1, roundi(float(base_damage) * float(DAMAGE_MULTIPLIERS.get(phase, 1.0))))


static func can_attack(cooldown_remaining: float, telegraph_remaining: float) -> bool:
	return cooldown_remaining <= 0.0 and telegraph_remaining <= 0.0


static func attack_reaches(distance_x: float, attack_range: float, in_interactable_lanes: bool) -> bool:
	if not in_interactable_lanes or attack_range <= 0.0:
		return false
	return absf(distance_x) <= attack_range
