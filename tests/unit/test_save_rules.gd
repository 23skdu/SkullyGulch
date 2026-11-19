extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_encode_decode_round_trip() -> void:
	var snapshot: Dictionary = {
		"version": 1,
		"health": 80,
		"max_health": 100,
		"ammo": 18,
		"max_ammo": 24,
		"bounty": 12,
		"checkpoint": "trail_01",
		"markers": {"iron": true},
		"level": 2,
		"cleared_in_level": 1,
	}
	var encoded: String = SaveRules.encode(snapshot, 1700000000)
	assert_false(encoded.is_empty())
	var decoded: Dictionary = SaveRules.decode(encoded)
	assert_true(SaveRules.is_valid_envelope(decoded))
	var extracted: Dictionary = SaveRules.extract_state(decoded)
	assert_eq(int(extracted.get("health", 0)), 80)
	assert_eq(int(extracted.get("level", 0)), 2)

func test_decode_rejects_invalid_and_corrupt_payloads() -> void:
	assert_eq(SaveRules.decode(""), {})
	assert_eq(SaveRules.decode("not json"), {})
	assert_eq(SaveRules.decode("[]"), {})
	assert_eq(SaveRules.decode('{"schema": 99, "state": {"version": 1}}'), {})
	assert_eq(SaveRules.decode('{"schema": 1, "state": {"version": 99}}'), {})
	assert_false(SaveRules.is_valid_envelope({}))
	assert_eq(SaveRules.extract_state({}), {})

