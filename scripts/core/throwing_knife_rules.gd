class_name ThrowingKnifeRules
extends RefCounted

## Pure deterministic rules for silent spinning throwing knives.

const DEFAULT_KNIVES: int = 6
const MAX_KNIVES: int = 12
const KNIFE_DAMAGE: int = 9
const CLOSE_BONUS_MULTIPLIER: float = 1.5
const KNIFE_SPEED: float = 1180.0
const KNIFE_RANGE: float = 680.0
const SPIN_RAD_PER_SEC: float = 22.0
const COOLDOWN: float = 0.28

static func can_throw(knives_remaining: int, cooldown_remaining: float) -> bool:
	return knives_remaining > 0 and cooldown_remaining <= 0.0

static func effective_damage(base_damage: int, is_close_range: bool) -> int:
	if base_damage <= 0:
		return 1
	var mult: float = CLOSE_BONUS_MULTIPLIER if is_close_range else 1.0
	return maxi(1, int(roundf(float(base_damage) * mult)))

static func spin_angle(elapsed: float) -> float:
	return fposmod(maxf(0.0, elapsed) * SPIN_RAD_PER_SEC, TAU)
