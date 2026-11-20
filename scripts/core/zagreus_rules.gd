class_name ZagreusRules
extends RefCounted

## Pure rules for Zagreus, the small flaming cat who leaves flaming cat turds
## that Skully can collect and craft into sticks of dynamite.

const TURDS_PER_DYNAMITE: int = 2
const MAX_FLAMING_TURDS: int = 12
const DROP_INTERVAL_SEC: float = 5.5
const FOLLOW_SPEED: float = 135.0
const FOLLOW_OFFSET: Vector2 = Vector2(-68.0, 26.0)
const APPEARANCE_CHANCE: float = 0.55
const ANGER_DURATION_SEC: float = 5.0
const TURD_THROW_DAMAGE: int = 15
const PLAYFIGHT_RANGE: float = 95.0
const PLAYFIGHT_DURATION_SEC: float = 2.6
const PLAYFIGHT_COOLDOWN_SEC: float = 12.0
const PLAYFIGHT_CHANCE: float = 0.45


static func should_playfight(distance: float, cooldown: float, seed_value: int) -> bool:
	if distance > PLAYFIGHT_RANGE or cooldown > 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.randf() < PLAYFIGHT_CHANCE


static func should_appear(seed_value: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.randf() < APPEARANCE_CHANCE


static func retaliation_damage() -> int:
	return TURD_THROW_DAMAGE


static func can_craft_dynamite(
	turds: int,
	current_dynamite: int,
	max_dynamite: int
) -> bool:
	return turds >= TURDS_PER_DYNAMITE and current_dynamite < max_dynamite


static func craft_yield(
	turds: int,
	current_dynamite: int,
	max_dynamite: int
) -> Dictionary:
	if not can_craft_dynamite(turds, current_dynamite, max_dynamite):
		return {"crafted": 0, "turds_spent": 0}
	return {"crafted": 1, "turds_spent": TURDS_PER_DYNAMITE}


static func should_drop_turd(elapsed: float, interval: float = DROP_INTERVAL_SEC) -> bool:
	if interval <= 0.0:
		return false
	return elapsed >= interval


static func flame_flicker_scale(elapsed: float) -> float:
	return 1.0 + sin(elapsed * 14.0) * 0.16 + cos(elapsed * 23.0) * 0.08
