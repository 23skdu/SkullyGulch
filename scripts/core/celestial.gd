class_name Celestial
extends RefCounted

## Pure horizon rules. Exactly one body crosses the sky at a time: the sun
## rides from sunrise to sunset, then the moon takes the arc through the night.
## Runtime sky nodes only turn an hour into a drawn position.

const BODY_SUN: StringName = &"sun"
const BODY_MOON: StringName = &"moon"


static func wrap_hour(hour: float) -> float:
	var wrapped: float = fmod(hour, 24.0)
	return wrapped + 24.0 if wrapped < 0.0 else wrapped


static func body_for_hour(hour: float) -> StringName:
	var normalized: float = wrap_hour(hour)
	if normalized >= DayCycle.SUNRISE and normalized < DayCycle.SUNSET:
		return BODY_SUN
	return BODY_MOON


static func arc_ratio(hour: float) -> float:
	var normalized: float = wrap_hour(hour)
	if body_for_hour(normalized) == BODY_SUN:
		return clampf(
			(normalized - DayCycle.SUNRISE) / (DayCycle.SUNSET - DayCycle.SUNRISE), 0.0, 1.0
		)
	var night_length: float = 24.0 - DayCycle.SUNSET + DayCycle.SUNRISE
	var night_elapsed: float = (
		normalized - DayCycle.SUNSET if normalized >= DayCycle.SUNSET
		else normalized + 24.0 - DayCycle.SUNSET
	)
	return clampf(night_elapsed / night_length, 0.0, 1.0)


static func x_for_hour(hour: float, width: float) -> float:
	return arc_ratio(hour) * maxf(0.0, width)


static func height_for_hour(hour: float, amplitude: float) -> float:
	return sin(arc_ratio(hour) * PI) * maxf(0.0, amplitude)


static func is_above_horizon(hour: float) -> bool:
	return height_for_hour(hour, 1.0) > 0.0
