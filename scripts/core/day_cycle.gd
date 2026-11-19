class_name DayCycle
extends RefCounted

## Pure sunrise/sunset rules. The runtime reads the machine's local clock; the
## player's trail progress nudges that clock forward so a morning start can
## reach noon and an evening start can roll into night by the boss gate.

const PHASE_NIGHT: StringName = &"night"
const PHASE_DAWN: StringName = &"dawn"
const PHASE_DAY: StringName = &"day"
const PHASE_DUSK: StringName = &"dusk"

const DAWN_START: float = 5.0
const SUNRISE: float = 6.5
const DUSK_START: float = 17.0
const SUNSET: float = 19.0
const PROGRESS_HOURS: float = 4.0


static func wrap_hour(hour: float) -> float:
	var wrapped: float = fmod(hour, 24.0)
	return wrapped + 24.0 if wrapped < 0.0 else wrapped


static func progressed_hour(local_hour: float, progress: float) -> float:
	return wrap_hour(local_hour + clampf(progress, 0.0, 1.0) * PROGRESS_HOURS)


static func phase_for_hour(hour: float) -> StringName:
	var normalized: float = wrap_hour(hour)
	if normalized >= SUNSET or normalized < DAWN_START:
		return PHASE_NIGHT
	if normalized < SUNRISE:
		return PHASE_DAWN
	if normalized < DUSK_START:
		return PHASE_DAY
	return PHASE_DUSK


static func phase_for_progress(local_hour: float, progress: float) -> StringName:
	return phase_for_hour(progressed_hour(local_hour, progress))


static func transition_kind(from_phase: StringName, to_phase: StringName) -> StringName:
	if from_phase == to_phase:
		return &"none"
	var enters_light: bool = to_phase == PHASE_DAWN or to_phase == PHASE_DAY
	var enters_dark: bool = to_phase == PHASE_DUSK or to_phase == PHASE_NIGHT
	if from_phase == PHASE_NIGHT and enters_light:
		return &"sunrise"
	if from_phase == PHASE_DAWN and to_phase == PHASE_DAY:
		return &"sunrise"
	if from_phase == PHASE_DAY and enters_dark:
		return &"sunset"
	if from_phase == PHASE_DUSK and to_phase == PHASE_NIGHT:
		return &"sunset"
	return &"none"


static func tint_for_phase(phase: StringName) -> Color:
	match phase:
		PHASE_NIGHT:
			return Color(0.42, 0.44, 0.62)
		PHASE_DAWN:
			return Color(1.0, 0.78, 0.62)
		PHASE_DUSK:
			return Color(1.0, 0.58, 0.38)
		_:
			return Color(1.0, 0.96, 0.85)


static func label_for(phase: StringName) -> String:
	match phase:
		PHASE_NIGHT:
			return "NIGHT"
		PHASE_DAWN:
			return "DAWN"
		PHASE_DUSK:
			return "DUSK"
		PHASE_DAY:
			return "DAY"
		_:
			return "UNKNOWN"


static func sun_height(hour: float) -> float:
	return cos((wrap_hour(hour) - 12.0) / 12.0 * PI)
