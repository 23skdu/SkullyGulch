class_name TumbleweedRules
extends RefCounted

## Pure motion rules for harmless tumbleweeds that roll across the trail.
##
## Tumbleweeds are scenery: they never own a hitbox and never enter combat
## resolution. Keeping their math here makes wraparound and spin testable.

const WRAP_MARGIN: float = 96.0
const SPIN_RATE: float = 2.4
const BOB_AMPLITUDE: float = 6.0
const BOB_RATE: float = 3.1

static func roll_x(
	start_x: float,
	elapsed: float,
	speed: float,
	view_left: float,
	view_width: float
) -> float:
	var span: float = maxf(1.0, view_width + WRAP_MARGIN * 2.0)
	var offset: float = start_x - view_left + WRAP_MARGIN + elapsed * speed
	return view_left - WRAP_MARGIN + fmod(fmod(offset, span) + span, span)

static func spin_angle(elapsed: float, speed: float, radius: float = 24.0) -> float:
	return -elapsed * speed / maxf(1.0, radius) * SPIN_RATE

static func bob_y(base_y: float, elapsed: float, phase: float = 0.0) -> float:
	return base_y + sin(elapsed * BOB_RATE + phase) * BOB_AMPLITUDE

static func is_harmless() -> bool:
	return true
