class_name Weather
extends RefCounted

## Pure desert-weather rules. A seed and the current day phase pick one of
## four readable variants; runtime controllers animate it without deciding it.

const WEATHER_CLEAR: StringName = &"clear"
const WEATHER_RAIN: StringName = &"rain"
const WEATHER_LIGHTNING: StringName = &"lightning"
const WEATHER_HEAT: StringName = &"heat"


static func weather_for(seed_value: int, phase: StringName) -> StringName:
	var roll: int = absi(seed_value) % 100
	if phase == DayCycle.PHASE_DAY:
		if roll < 45:
			return WEATHER_HEAT
		if roll < 72:
			return WEATHER_CLEAR
		return WEATHER_RAIN
	if phase == DayCycle.PHASE_NIGHT:
		if roll < 28:
			return WEATHER_CLEAR
		if roll < 62:
			return WEATHER_RAIN
		return WEATHER_LIGHTNING
	if roll < 38:
		return WEATHER_CLEAR
	if roll < 72:
		return WEATHER_RAIN
	return WEATHER_LIGHTNING


static func intensity_for(weather: StringName, seed_value: int) -> float:
	var variation: float = float(absi(seed_value) % 40) / 100.0
	match weather:
		WEATHER_RAIN:
			return 0.55 + variation
		WEATHER_LIGHTNING:
			return 0.75 + variation * 0.5
		WEATHER_HEAT:
			return 0.4 + variation
		_:
			return 0.0


static func label_for(weather: StringName) -> String:
	match weather:
		WEATHER_RAIN:
			return "RAIN"
		WEATHER_LIGHTNING:
			return "LIGHTNING"
		WEATHER_HEAT:
			return "DESERT HEAT"
		_:
			return "CLEAR"


static func tint_for(weather: StringName) -> Color:
	match weather:
		WEATHER_RAIN:
			return Color(0.66, 0.74, 0.86, 0.32)
		WEATHER_LIGHTNING:
			return Color(0.72, 0.78, 0.92, 0.40)
		WEATHER_HEAT:
			return Color(1.0, 0.78, 0.52, 0.22)
		_:
			return Color(1.0, 1.0, 1.0, 0.0)
