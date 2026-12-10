class_name DodgeRules
extends RefCounted

## Pure deterministic rules for Skully's quick-draw dodge dash.

const DODGE_DURATION: float = 0.22
const DODGE_COOLDOWN: float = 0.75
const DODGE_SPEED: float = 540.0


static func can_dodge(active_remaining: float, cooldown_remaining: float) -> bool:
	return active_remaining <= 0.0 and cooldown_remaining <= 0.0


static func dodge_velocity(axis_x: float, lane_delta: int) -> Vector2:
	var dir_x: float = axis_x
	if absf(dir_x) < 0.05 and lane_delta == 0:
		dir_x = 1.0
	var dir := Vector2(dir_x, float(lane_delta) * 0.65)
	if dir.length_squared() <= 0.0001:
		return Vector2(DODGE_SPEED, 0.0)
	return dir.normalized() * DODGE_SPEED


static func advance_timer(remaining: float, delta: float) -> float:
	if remaining <= 0.0 or delta <= 0.0:
		return maxf(0.0, remaining)
	return maxf(0.0, remaining - delta)
