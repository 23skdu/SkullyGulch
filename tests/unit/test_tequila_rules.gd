extends GutTest

## 100% public API unit coverage for TequilaRules.


func test_should_trigger_drunk_at_threshold() -> void:
	assert_false(TequilaRules.should_trigger_drunk(0))
	assert_false(TequilaRules.should_trigger_drunk(1))
	assert_false(TequilaRules.should_trigger_drunk(2))
	assert_true(TequilaRules.should_trigger_drunk(TequilaRules.DRUNK_THRESHOLD))
	assert_true(TequilaRules.should_trigger_drunk(TequilaRules.DRUNK_THRESHOLD + 2))


func test_advance_timer_counts_down_and_clamps_to_zero() -> void:
	assert_almost_eq(TequilaRules.advance_timer(60.0, 15.0), 45.0, 0.001)
	assert_almost_eq(TequilaRules.advance_timer(10.0, 25.0), 0.0, 0.001)
	assert_almost_eq(TequilaRules.advance_timer(30.0, -5.0), 30.0, 0.001)
	assert_almost_eq(TequilaRules.advance_timer(0.0, 5.0), 0.0, 0.001)


func test_walk_sway_is_bounded_and_oscillates() -> void:
	var s0: Vector2 = TequilaRules.walk_sway(0.0)
	var s1: Vector2 = TequilaRules.walk_sway(0.75)
	assert_ne(s0, s1)
	assert_lte(absf(s1.x), TequilaRules.WALK_SWAY_X + 0.01)
	assert_lte(absf(s1.y), TequilaRules.WALK_SWAY_Y + 0.01)


func test_aim_scatter_and_lane_drift_vary_across_shots() -> void:
	var seen_drift: Dictionary = {}
	for i in range(12):
		var y_off: float = TequilaRules.aim_scatter_y(float(i) * 0.4, i)
		assert_lte(absf(y_off), TequilaRules.AIM_SCATTER_MAX_Y + 0.01)
		var drift: int = TequilaRules.drunk_lane_drift(float(i) * 0.4, i)
		assert_true(drift >= -1 and drift <= 1)
		seen_drift[drift] = true
	assert_true(seen_drift.has(-1) and seen_drift.has(1))
