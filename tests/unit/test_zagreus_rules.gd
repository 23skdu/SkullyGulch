extends GutTest

## 100% public API unit coverage for ZagreusRules.


func test_can_craft_dynamite_requires_enough_turds_and_capacity() -> void:
	assert_false(ZagreusRules.can_craft_dynamite(0, 0, 6))
	assert_false(ZagreusRules.can_craft_dynamite(1, 0, 6))
	assert_true(ZagreusRules.can_craft_dynamite(2, 0, 6))
	assert_true(ZagreusRules.can_craft_dynamite(5, 5, 6))
	assert_false(ZagreusRules.can_craft_dynamite(5, 6, 6))


func test_craft_yield_returns_expected_cost_and_output() -> void:
	var none: Dictionary = ZagreusRules.craft_yield(1, 0, 6)
	assert_eq(int(none["crafted"]), 0)
	assert_eq(int(none["turds_spent"]), 0)
	var one: Dictionary = ZagreusRules.craft_yield(4, 2, 6)
	assert_eq(int(one["crafted"]), 1)
	assert_eq(int(one["turds_spent"]), ZagreusRules.TURDS_PER_DYNAMITE)


func test_should_drop_turd_checks_interval() -> void:
	assert_false(ZagreusRules.should_drop_turd(2.0, 5.5))
	assert_true(ZagreusRules.should_drop_turd(5.5, 5.5))
	assert_true(ZagreusRules.should_drop_turd(7.0, 5.5))
	assert_false(ZagreusRules.should_drop_turd(10.0, 0.0))


func test_flame_flicker_scale_stays_positive_and_bounded() -> void:
	for i in range(10):
		var s: float = ZagreusRules.flame_flicker_scale(float(i) * 0.2)
		assert_gt(s, 0.7)
		assert_lt(s, 1.3)


func test_should_appear_is_deterministic_and_mixed_across_seeds() -> void:
	assert_eq(ZagreusRules.should_appear(42), ZagreusRules.should_appear(42))
	var saw_true: bool = false
	var saw_false: bool = false
	for seed_val in range(1, 30):
		if ZagreusRules.should_appear(seed_val):
			saw_true = true
		else:
			saw_false = true
	assert_true(saw_true and saw_false)
	assert_eq(ZagreusRules.retaliation_damage(), ZagreusRules.TURD_THROW_DAMAGE)


func test_should_playfight_checks_range_cooldown_and_chance() -> void:
	assert_false(ZagreusRules.should_playfight(200.0, 0.0, 1))
	assert_false(ZagreusRules.should_playfight(40.0, 3.0, 1))
	var saw_true: bool = false
	var saw_false: bool = false
	for s in range(1, 30):
		if ZagreusRules.should_playfight(45.0, 0.0, s):
			saw_true = true
		else:
			saw_false = true
	assert_true(saw_true and saw_false)
