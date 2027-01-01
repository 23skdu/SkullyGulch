class_name SettingsRules
extends RefCounted

## Pure persisted-settings rules: one master volume (0.0–1.0 linear gain)
## plus a mute flag, sanitized on the way in and out so a corrupt or
## hand-edited settings file can never produce NaN volumes or crashes.
## AudioDirector turns the gain into bus decibels via gain_to_db().

const DEFAULT_VOLUME: float = 0.8
const MIN_VOLUME: float = 0.0
const MAX_VOLUME: float = 1.0
const SILENCE_DB: float = -60.0


static func default_settings() -> Dictionary:
	return {"volume": DEFAULT_VOLUME, "muted": false}


static func clamp_volume(value: float) -> float:
	if is_nan(value):
		return DEFAULT_VOLUME
	return clampf(value, MIN_VOLUME, MAX_VOLUME)


static func volume_percent(value: float) -> int:
	return roundi(clamp_volume(value) * 100.0)


static func percent_to_volume(percent: int) -> float:
	return clampi(percent, 0, 100) / 100.0


static func gain_to_db(gain: float) -> float:
	var clamped: float = clamp_volume(gain)
	if clamped <= 0.001:
		return SILENCE_DB
	return linear_to_db(clamped)


static func sanitize(data: Dictionary) -> Dictionary:
	var result: Dictionary = default_settings()
	var raw_volume: Variant = data.get("volume", DEFAULT_VOLUME)
	if raw_volume is float or raw_volume is int:
		result["volume"] = clamp_volume(float(raw_volume))
	result["muted"] = bool(data.get("muted", false))
	return result


static func encode(data: Dictionary) -> String:
	return JSON.stringify(sanitize(data))


static func decode(raw: String) -> Dictionary:
	if raw.strip_edges().is_empty():
		return default_settings()
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return default_settings()
	if not (parser.data is Dictionary):
		return default_settings()
	return sanitize(parser.data as Dictionary)
