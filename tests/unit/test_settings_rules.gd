extends GutTest

## 100% public API unit coverage for SettingsRules.


func after_each() -> void:
	assert_no_new_orphans()


func test_defaults_and_clamping() -> void:
	var defaults: Dictionary = SettingsRules.default_settings()
	assert_eq(defaults.get("volume"), SettingsRules.DEFAULT_VOLUME)
	assert_false(bool(defaults.get("muted")))
	assert_eq(SettingsRules.clamp_volume(-1.0), 0.0)
	assert_eq(SettingsRules.clamp_volume(2.5), 1.0)
	assert_almost_eq(SettingsRules.clamp_volume(0.42), 0.42, 0.0001)
	assert_eq(SettingsRules.clamp_volume(NAN), SettingsRules.DEFAULT_VOLUME)


func test_percent_conversion_round_trips() -> void:
	assert_eq(SettingsRules.volume_percent(0.8), 80)
	assert_eq(SettingsRules.volume_percent(0.0), 0)
	assert_eq(SettingsRules.volume_percent(5.0), 100)
	assert_almost_eq(SettingsRules.percent_to_volume(80), 0.8, 0.0001)
	assert_eq(SettingsRules.percent_to_volume(-20), 0.0)
	assert_eq(SettingsRules.percent_to_volume(250), 1.0)


func test_gain_to_db_silence_floor() -> void:
	assert_eq(SettingsRules.gain_to_db(0.0), SettingsRules.SILENCE_DB)
	assert_eq(SettingsRules.gain_to_db(-3.0), SettingsRules.SILENCE_DB)
	assert_almost_eq(SettingsRules.gain_to_db(1.0), 0.0, 0.001)
	assert_lt(SettingsRules.gain_to_db(0.5), 0.0)
	assert_gt(SettingsRules.gain_to_db(0.5), SettingsRules.SILENCE_DB)


func test_sanitize_rejects_garbage_types() -> void:
	var cleaned: Dictionary = SettingsRules.sanitize({"volume": "loud", "muted": 1})
	assert_eq(cleaned.get("volume"), SettingsRules.DEFAULT_VOLUME)
	assert_true(bool(cleaned.get("muted")))
	var clamped: Dictionary = SettingsRules.sanitize({"volume": 7.5})
	assert_eq(clamped.get("volume"), 1.0)
	assert_false(bool(clamped.get("muted")))


func test_encode_decode_round_trip_and_garbage() -> void:
	var encoded: String = SettingsRules.encode({"volume": 0.25, "muted": true})
	var decoded: Dictionary = SettingsRules.decode(encoded)
	assert_almost_eq(float(decoded.get("volume")), 0.25, 0.0001)
	assert_true(bool(decoded.get("muted")))
	assert_eq(SettingsRules.decode(""), SettingsRules.default_settings())
	assert_eq(SettingsRules.decode("{not json"), SettingsRules.default_settings())
	assert_eq(SettingsRules.decode("[1,2,3]"), SettingsRules.default_settings())
