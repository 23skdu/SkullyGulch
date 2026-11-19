extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_body_swaps_at_sunrise_and_sunset() -> void:
	assert_eq(Celestial.wrap_hour(-1.0), 23.0)
	assert_eq(Celestial.wrap_hour(25.0), 1.0)
	assert_eq(Celestial.body_for_hour(6.4), Celestial.BODY_MOON)
	assert_eq(Celestial.body_for_hour(DayCycle.SUNRISE), Celestial.BODY_SUN)
	assert_eq(Celestial.body_for_hour(12.0), Celestial.BODY_SUN)
	assert_eq(Celestial.body_for_hour(DayCycle.SUNSET), Celestial.BODY_MOON)
	assert_eq(Celestial.body_for_hour(23.0), Celestial.BODY_MOON)

func test_arc_runs_left_to_right_and_resets_at_nightfall() -> void:
	assert_almost_eq(Celestial.arc_ratio(DayCycle.SUNRISE), 0.0, 0.001)
	assert_almost_eq(Celestial.arc_ratio(12.75), 0.5, 0.001)
	assert_almost_eq(Celestial.arc_ratio(DayCycle.SUNSET), 0.0, 0.001)
	assert_almost_eq(Celestial.arc_ratio(0.75), 0.5, 0.001)
	assert_almost_eq(Celestial.x_for_hour(12.75, 1280.0), 640.0, 0.001)
	assert_almost_eq(Celestial.x_for_hour(DayCycle.SUNRISE, 1280.0), 0.0, 0.001)

func test_height_arcs_above_the_horizon() -> void:
	assert_almost_eq(Celestial.height_for_hour(DayCycle.SUNRISE, 200.0), 0.0, 0.001)
	assert_almost_eq(Celestial.height_for_hour(12.75, 200.0), 200.0, 0.001)
	assert_gt(Celestial.height_for_hour(2.0, 200.0), 150.0)
	assert_false(Celestial.is_above_horizon(DayCycle.SUNRISE))
	assert_true(Celestial.is_above_horizon(12.0))
