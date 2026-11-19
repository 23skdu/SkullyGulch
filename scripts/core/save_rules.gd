class_name SaveRules
extends RefCounted

## Pure JSON save-file encoding, decoding, and schema validation.

const SCHEMA_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://skully_gulch_save.json"

static func encode(state_snapshot: Dictionary, saved_at_unix: int = 0) -> String:
	var envelope: Dictionary = {
		"schema": SCHEMA_VERSION,
		"saved_at": maxi(0, saved_at_unix),
		"state": state_snapshot.duplicate(true),
	}
	return JSON.stringify(envelope)

static func decode(raw_json: String) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {}
	var parser := JSON.new()
	if parser.parse(raw_json) != OK:
		return {}
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return {}
	var envelope: Dictionary = parsed as Dictionary
	if not is_valid_envelope(envelope):
		return {}
	return envelope

static func is_valid_envelope(envelope: Dictionary) -> bool:
	if int(envelope.get("schema", 0)) != SCHEMA_VERSION:
		return false
	var state: Variant = envelope.get("state", null)
	if not (state is Dictionary):
		return false
	var state_dict: Dictionary = state as Dictionary
	return int(state_dict.get("version", 0)) == 1

static func extract_state(envelope: Dictionary) -> Dictionary:
	if not is_valid_envelope(envelope):
		return {}
	return (envelope.get("state", {}) as Dictionary).duplicate(true)
