class_name DamageMath
extends RefCounted

## Pure damage resolution shared by the 2D crawl and 3D FPS lenses.

const MIN_DAMAGE: int = 1
const HEADSHOT_MULTIPLIER: float = 1.5
const CRIT_MULTIPLIER: float = 2.0

static func resolve(
	raw: int,
	stance_multiplier: float,
	crit: bool,
	armor: int,
	resist_percent: float,
	headshot: bool
) -> int:
	if raw <= 0:
		return MIN_DAMAGE
	var value: float = float(raw) * maxf(0.0, stance_multiplier)
	if headshot:
		value *= HEADSHOT_MULTIPLIER
	if crit:
		value *= CRIT_MULTIPLIER
	value -= float(maxi(0, armor))
	var resist: float = clampf(resist_percent, 0.0, 1.0)
	value *= 1.0 - resist
	return maxi(MIN_DAMAGE, int(roundf(value)))
