extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_roll_x_wraps_across_the_view() -> void:
	var first: float = TumbleweedRules.roll_x(0.0, 0.0, 200.0, 0.0, 1200.0)
	assert_almost_eq(first, 0.0, 0.001)
	var later: float = TumbleweedRules.roll_x(0.0, 2.0, 200.0, 0.0, 1200.0)
	assert_almost_eq(later, 400.0, 0.001)
	var wrapped: float = TumbleweedRules.roll_x(0.0, 10.0, 200.0, 0.0, 1200.0)
	assert_true(wrapped >= -TumbleweedRules.WRAP_MARGIN)
	assert_true(wrapped <= 1200.0 + TumbleweedRules.WRAP_MARGIN)
	assert_almost_eq(TumbleweedRules.roll_x(0.0, 6.0, 200.0, 0.0, 1200.0), TumbleweedRules.roll_x(0.0, 6.0, 200.0, 0.0, 1200.0), 0.001)

func test_spin_and_bob_are_deterministic() -> void:
	assert_almost_eq(TumbleweedRules.spin_angle(1.0, 100.0, 24.0), -10.0, 0.001)
	assert_almost_eq(TumbleweedRules.bob_y(96.0, 0.0, 0.0), 96.0, 0.001)
	assert_true(absf(TumbleweedRules.bob_y(96.0, 0.5, 0.0) - 96.0) <= TumbleweedRules.BOB_AMPLITUDE)
	assert_almost_eq(TumbleweedRules.bob_y(96.0, 1.0, 0.5), TumbleweedRules.bob_y(96.0, 1.0, 0.5), 0.001)

func test_tumbleweeds_never_deal_damage() -> void:
	assert_true(TumbleweedRules.is_harmless())
