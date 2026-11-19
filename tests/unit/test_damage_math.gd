extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_plain_hit() -> void:
	assert_eq(DamageMath.resolve(10, 1.0, false, 0, 0.0, false), 10)

func test_multiplier_order() -> void:
	assert_eq(DamageMath.resolve(10, 1.5, false, 0, 0.0, false), 15)
	assert_eq(DamageMath.resolve(10, 1.0, true, 0, 0.0, false), 20)
	assert_eq(DamageMath.resolve(10, 1.0, false, 0, 0.0, true), 15)
	assert_eq(DamageMath.resolve(10, 1.0, true, 0, 0.0, true), 30)

func test_armor_resist_and_minimum() -> void:
	assert_eq(DamageMath.resolve(20, 1.0, false, 5, 0.0, false), 15)
	assert_eq(DamageMath.resolve(20, 1.0, false, 0, 0.5, false), 10)
	assert_eq(DamageMath.resolve(1, 1.0, false, 999, 1.0, false), DamageMath.MIN_DAMAGE)
	assert_eq(DamageMath.resolve(0, 1.0, false, 0, 0.0, false), DamageMath.MIN_DAMAGE)
	assert_eq(DamageMath.resolve(-3, 1.0, false, 0, 0.0, false), DamageMath.MIN_DAMAGE)

func test_invalid_modifiers_are_clamped() -> void:
	assert_eq(DamageMath.resolve(10, -1.0, false, 0, 0.0, false), DamageMath.MIN_DAMAGE)
	assert_eq(DamageMath.resolve(10, 1.0, false, -5, -2.0, false), 10)
