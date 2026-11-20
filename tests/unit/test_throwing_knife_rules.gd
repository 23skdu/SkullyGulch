extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_can_throw_respects_count_and_cooldown() -> void:
	assert_true(ThrowingKnifeRules.can_throw(6, 0.0))
	assert_false(ThrowingKnifeRules.can_throw(0, 0.0))
	assert_false(ThrowingKnifeRules.can_throw(3, 0.1))

func test_effective_damage_applies_close_range_bonus() -> void:
	assert_eq(ThrowingKnifeRules.effective_damage(10, false), 10)
	assert_eq(ThrowingKnifeRules.effective_damage(10, true), 15)
	assert_eq(ThrowingKnifeRules.effective_damage(0, true), 1)

func test_spin_angle_is_wrapped_in_tau() -> void:
	var a: float = ThrowingKnifeRules.spin_angle(0.5)
	assert_gte(a, 0.0)
	assert_lt(a, TAU)
	assert_almost_eq(ThrowingKnifeRules.spin_angle(-2.0), 0.0, 0.001)
