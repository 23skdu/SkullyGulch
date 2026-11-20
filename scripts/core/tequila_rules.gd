class_name TequilaRules
extends RefCounted

## Pure rules for Tequila bottle healing and 1-minute drunkenness impairment.
## Drinking tequila heals Skully, but drinking too many bottles (>= DRUNK_THRESHOLD)
## makes him drunk for 60 seconds so he cannot walk or shoot straight.

const HEAL_AMOUNT: int = 25
const DRUNK_THRESHOLD: int = 3
const DRUNK_DURATION: float = 60.0
const WALK_SWAY_X: float = 78.0
const WALK_SWAY_Y: float = 64.0
const AIM_SCATTER_MAX_Y: float = 95.0


static func should_trigger_drunk(drink_count: int) -> bool:
	return drink_count >= DRUNK_THRESHOLD


static func advance_timer(current_timer: float, delta: float) -> float:
	if current_timer <= 0.0 or delta <= 0.0:
		return maxf(0.0, current_timer)
	return maxf(0.0, current_timer - delta)


static func walk_sway(elapsed: float) -> Vector2:
	var sx: float = sin(elapsed * 2.7) * WALK_SWAY_X
	var sy: float = cos(elapsed * 3.9) * WALK_SWAY_Y
	return Vector2(sx, sy)


static func aim_scatter_y(elapsed: float, shot_index: int) -> float:
	var phase: float = elapsed * 5.3 + float(shot_index) * 1.9
	return sin(phase) * AIM_SCATTER_MAX_Y


static func drunk_lane_drift(elapsed: float, shot_index: int) -> int:
	var scatter: float = aim_scatter_y(elapsed, shot_index)
	if scatter > 28.0:
		return 1
	if scatter < -28.0:
		return -1
	return 0
