extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_day_leans_heat_and_night_can_thunder() -> void:
	assert_eq(Weather.weather_for(1, DayCycle.PHASE_DAY), Weather.WEATHER_HEAT)
	assert_eq(Weather.weather_for(50, DayCycle.PHASE_DAY), Weather.WEATHER_CLEAR)
	assert_eq(Weather.weather_for(90, DayCycle.PHASE_DAY), Weather.WEATHER_RAIN)
	assert_eq(Weather.weather_for(10, DayCycle.PHASE_NIGHT), Weather.WEATHER_CLEAR)
	assert_eq(Weather.weather_for(40, DayCycle.PHASE_NIGHT), Weather.WEATHER_RAIN)
	assert_eq(Weather.weather_for(90, DayCycle.PHASE_NIGHT), Weather.WEATHER_LIGHTNING)
	assert_eq(Weather.weather_for(-90, DayCycle.PHASE_NIGHT), Weather.WEATHER_LIGHTNING)
	assert_eq(Weather.weather_for(0, DayCycle.PHASE_DUSK), Weather.WEATHER_CLEAR)
	assert_eq(Weather.weather_for(50, DayCycle.PHASE_DAWN), Weather.WEATHER_RAIN)
	assert_eq(Weather.weather_for(90, DayCycle.PHASE_DUSK), Weather.WEATHER_LIGHTNING)

func test_intensity_label_and_tint_are_distinct() -> void:
	assert_almost_eq(Weather.intensity_for(Weather.WEATHER_CLEAR, 7), 0.0, 0.001)
	assert_gt(Weather.intensity_for(Weather.WEATHER_RAIN, 7), 0.5)
	assert_gt(Weather.intensity_for(Weather.WEATHER_LIGHTNING, 7), 0.75)
	assert_gt(Weather.intensity_for(Weather.WEATHER_HEAT, 7), 0.4)
	assert_eq(Weather.label_for(Weather.WEATHER_RAIN), "RAIN")
	assert_eq(Weather.label_for(Weather.WEATHER_LIGHTNING), "LIGHTNING")
	assert_eq(Weather.label_for(Weather.WEATHER_HEAT), "DESERT HEAT")
	assert_eq(Weather.label_for(Weather.WEATHER_CLEAR), "CLEAR")
	assert_eq(Weather.tint_for(Weather.WEATHER_CLEAR).a, 0.0)
	assert_gt(Weather.tint_for(Weather.WEATHER_RAIN).a, 0.0)
	assert_gt(Weather.tint_for(Weather.WEATHER_HEAT).r, 0.9)
