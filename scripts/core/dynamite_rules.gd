class_name DynamiteRules
extends RefCounted

## Pure deterministic rules for thrown sticks of dynamite (arc, fuse, AoE falloff).

const DEFAULT_STICKS: int = 3
const MAX_STICKS: int = 6
const FUSE_SECONDS: float = 1.05
const FLIGHT_SECONDS: float = 0.45
const THROW_DISTANCE: float = 340.0
const ARC_HEIGHT: float = 110.0
const BLAST_RADIUS: float = 190.0
const BASE_DAMAGE: int = 18
const COOLDOWN: float = 0.75

static func can_throw(sticks_remaining: int, cooldown_remaining: float) -> bool:
	return sticks_remaining > 0 and cooldown_remaining <= 0.0

static func arc_position(
	start: Vector2,
	target: Vector2,
	progress: float,
	arc_height: float = ARC_HEIGHT
) -> Vector2:
	var t: float = clampf(progress, 0.0, 1.0)
	var linear: Vector2 = start.lerp(target, t)
	var lift: float = 4.0 * maxf(0.0, arc_height) * t * (1.0 - t)
	return Vector2(linear.x, linear.y - lift)

static func blast_damage(base_damage: int, distance: float, radius: float = BLAST_RADIUS) -> int:
	if base_damage <= 0 or radius <= 0.0 or distance > radius:
		return 0
	var falloff: float = clampf(1.0 - (maxf(0.0, distance) / radius) * 0.55, 0.45, 1.0)
	return maxi(1, int(roundf(float(base_damage) * falloff)))
