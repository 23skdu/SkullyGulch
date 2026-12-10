extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_can_dodge_respects_active_and_cooldown_timers() -> void:
	assert_true(DodgeRules.can_dodge(0.0, 0.0))
	assert_false(DodgeRules.can_dodge(0.1, 0.0))
	assert_false(DodgeRules.can_dodge(0.0, 0.3))
	assert_false(DodgeRules.can_dodge(0.1, 0.3))

func test_dodge_velocity_normalizes_and_defaults_rightward() -> void:
	var def_vel: Vector2 = DodgeRules.dodge_velocity(0.0, 0)
	assert_almost_eq(def_vel.length(), DodgeRules.DODGE_SPEED, 0.1)
	assert_gt(def_vel.x, 0.0)

	var left_vel: Vector2 = DodgeRules.dodge_velocity(-1.0, 0)
	assert_almost_eq(left_vel.x, -DodgeRules.DODGE_SPEED, 0.1)

	var diag_vel: Vector2 = DodgeRules.dodge_velocity(1.0, 1)
	assert_almost_eq(diag_vel.length(), DodgeRules.DODGE_SPEED, 0.1)
	assert_gt(diag_vel.y, 0.0)

func test_advance_timer_clamps_to_zero() -> void:
	assert_eq(DodgeRules.advance_timer(0.5, 0.2), 0.3)
	assert_eq(DodgeRules.advance_timer(0.1, 0.5), 0.0)
	assert_eq(DodgeRules.advance_timer(-1.0, 0.2), 0.0)
	assert_eq(DodgeRules.advance_timer(0.4, -0.2), 0.4)
