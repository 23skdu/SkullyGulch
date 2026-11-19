extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_hours_wrap_into_the_24_hour_clock() -> void:
	assert_almost_eq(DayCycle.wrap_hour(6.5), 6.5, 0.001)
	assert_almost_eq(DayCycle.wrap_hour(25.5), 1.5, 0.001)
	assert_almost_eq(DayCycle.wrap_hour(-1.5), 22.5, 0.001)
	assert_almost_eq(DayCycle.progressed_hour(18.0, 0.5), 20.0, 0.001)
	assert_almost_eq(DayCycle.progressed_hour(23.0, 1.0), 3.0, 0.001)
	assert_almost_eq(DayCycle.progressed_hour(12.0, -3.0), 12.0, 0.001)
	assert_almost_eq(DayCycle.progressed_hour(12.0, 9.0), 16.0, 0.001)

func test_phase_boundaries_follow_local_sun_times() -> void:
	assert_eq(DayCycle.phase_for_hour(4.99), DayCycle.PHASE_NIGHT)
	assert_eq(DayCycle.phase_for_hour(DayCycle.DAWN_START), DayCycle.PHASE_DAWN)
	assert_eq(DayCycle.phase_for_hour(6.0), DayCycle.PHASE_DAWN)
	assert_eq(DayCycle.phase_for_hour(DayCycle.SUNRISE), DayCycle.PHASE_DAY)
	assert_eq(DayCycle.phase_for_hour(12.0), DayCycle.PHASE_DAY)
	assert_eq(DayCycle.phase_for_hour(DayCycle.DUSK_START), DayCycle.PHASE_DUSK)
	assert_eq(DayCycle.phase_for_hour(18.5), DayCycle.PHASE_DUSK)
	assert_eq(DayCycle.phase_for_hour(DayCycle.SUNSET), DayCycle.PHASE_NIGHT)
	assert_eq(DayCycle.phase_for_hour(-2.0), DayCycle.PHASE_NIGHT)
	assert_eq(DayCycle.phase_for_progress(17.0, 1.0), DayCycle.PHASE_NIGHT)

func test_transition_kind_names_only_sunrise_and_sunset() -> void:
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_NIGHT, DayCycle.PHASE_DAWN), &"sunrise")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_NIGHT, DayCycle.PHASE_DAY), &"sunrise")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_DAWN, DayCycle.PHASE_DAY), &"sunrise")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_DAY, DayCycle.PHASE_DUSK), &"sunset")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_DAY, DayCycle.PHASE_NIGHT), &"sunset")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_DUSK, DayCycle.PHASE_NIGHT), &"sunset")
	assert_eq(DayCycle.transition_kind(DayCycle.PHASE_DAY, DayCycle.PHASE_DAY), &"none")
	assert_eq(DayCycle.transition_kind(&"unknown", DayCycle.PHASE_DAY), &"none")

func test_phase_tints_and_labels_are_distinct() -> void:
	var night: Color = DayCycle.tint_for_phase(DayCycle.PHASE_NIGHT)
	var dawn: Color = DayCycle.tint_for_phase(DayCycle.PHASE_DAWN)
	var day: Color = DayCycle.tint_for_phase(DayCycle.PHASE_DAY)
	var dusk: Color = DayCycle.tint_for_phase(DayCycle.PHASE_DUSK)
	assert_true(night.b > night.r)
	assert_true(dawn.r > dawn.b)
	assert_true(day.g > dusk.g)
	assert_true(dusk.r > dusk.b)
	assert_eq(DayCycle.tint_for_phase(&"unknown"), day)
	assert_eq(DayCycle.label_for(DayCycle.PHASE_NIGHT), "NIGHT")
	assert_eq(DayCycle.label_for(DayCycle.PHASE_DAWN), "DAWN")
	assert_eq(DayCycle.label_for(DayCycle.PHASE_DAY), "DAY")
	assert_eq(DayCycle.label_for(DayCycle.PHASE_DUSK), "DUSK")
	assert_eq(DayCycle.label_for(&"unknown"), "UNKNOWN")

func test_sun_height_peaks_at_noon_and_dips_at_midnight() -> void:
	assert_almost_eq(DayCycle.sun_height(12.0), 1.0, 0.001)
	assert_almost_eq(DayCycle.sun_height(0.0), -1.0, 0.001)
	assert_almost_eq(DayCycle.sun_height(6.0), 0.0, 0.001)
	assert_almost_eq(DayCycle.sun_height(18.0), 0.0, 0.001)
	assert_almost_eq(DayCycle.sun_height(30.0), DayCycle.sun_height(6.0), 0.001)
