class_name TrailProgress
extends RefCounted

## Pure rules for the five-screen Level 1 trail and its boss gate.
## One screen is one viewport width; the gate opens only after every enemy in
## each screen is defeated and Skully has ridden past that screen's edge.

const SCREEN_WIDTH: float = 1280.0
const SCREENS_TO_BOSS: int = 5

static func screen_for_x(x: float) -> int:
	return maxi(0, int(floor(maxf(0.0, x) / SCREEN_WIDTH)))

static func screen_start_x(index: int) -> float:
	return float(maxi(0, index)) * SCREEN_WIDTH

static func screen_end_x(index: int) -> float:
	return screen_start_x(index + 1)

static func boss_gate_x() -> float:
	return screen_end_x(SCREENS_TO_BOSS - 1)

static func is_boss_unlocked(cleared_screens: int) -> bool:
	return cleared_screens >= SCREENS_TO_BOSS

static func screens_for_level(level: int) -> int:
	return SCREENS_TO_BOSS if level <= 1 else 3


static func label_for(cleared_screens: int) -> String:
	return "SCREEN %d / %d" % [
		clampi(cleared_screens, 0, SCREENS_TO_BOSS - 1) + 1,
		SCREENS_TO_BOSS,
	]
