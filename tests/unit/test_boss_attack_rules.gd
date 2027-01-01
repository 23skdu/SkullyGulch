extends GutTest

## 100% public API unit coverage for BossAttackRules.


func after_each() -> void:
	assert_no_new_orphans()


func test_telegraph_shrinks_as_phases_escalate() -> void:
	assert_gt(BossAttackRules.telegraph_for_phase(&"coil"), BossAttackRules.telegraph_for_phase(&"burrow"))
	assert_gt(BossAttackRules.telegraph_for_phase(&"burrow"), BossAttackRules.telegraph_for_phase(&"lair"))
	assert_gt(BossAttackRules.telegraph_for_phase(&"lair"), BossAttackRules.telegraph_for_phase(&"collapse"))
	assert_eq(BossAttackRules.telegraph_for_phase(&"unknown"), BossAttackRules.DEFAULT_TELEGRAPH)
	assert_gt(BossAttackRules.telegraph_for_phase(&"collapse"), 0.0)


func test_cooldown_scales_per_phase_and_respects_floor() -> void:
	assert_almost_eq(BossAttackRules.cooldown_for_phase(2.0, &"coil"), 2.0, 0.001)
	assert_lt(BossAttackRules.cooldown_for_phase(2.0, &"collapse"), BossAttackRules.cooldown_for_phase(2.0, &"coil"))
	assert_almost_eq(BossAttackRules.cooldown_for_phase(2.0, &"mystery"), 2.0, 0.001)
	assert_eq(BossAttackRules.cooldown_for_phase(0.1, &"collapse"), BossAttackRules.MIN_COOLDOWN)
	assert_eq(BossAttackRules.cooldown_for_phase(-5.0, &"coil"), BossAttackRules.MIN_COOLDOWN)


func test_damage_scales_per_phase() -> void:
	assert_eq(BossAttackRules.damage_for_phase(16, &"coil"), 16)
	assert_gt(BossAttackRules.damage_for_phase(16, &"lair"), 16)
	assert_eq(BossAttackRules.damage_for_phase(16, &"collapse"), 22)
	assert_eq(BossAttackRules.damage_for_phase(0, &"collapse"), 0)
	assert_eq(BossAttackRules.damage_for_phase(-3, &"coil"), 0)
	assert_eq(BossAttackRules.damage_for_phase(1, &"burrow"), 1)


func test_can_attack_requires_both_timers_elapsed() -> void:
	assert_true(BossAttackRules.can_attack(0.0, 0.0))
	assert_true(BossAttackRules.can_attack(-1.0, -0.5))
	assert_false(BossAttackRules.can_attack(0.1, 0.0))
	assert_false(BossAttackRules.can_attack(0.0, 0.1))
	assert_false(BossAttackRules.can_attack(0.1, 0.1))


func test_attack_reaches_gates_on_range_and_lanes() -> void:
	assert_true(BossAttackRules.attack_reaches(100.0, 200.0, true))
	assert_true(BossAttackRules.attack_reaches(-200.0, 200.0, true))
	assert_false(BossAttackRules.attack_reaches(200.1, 200.0, true))
	assert_false(BossAttackRules.attack_reaches(0.0, 200.0, false))
	assert_false(BossAttackRules.attack_reaches(0.0, 0.0, true))
	assert_false(BossAttackRules.attack_reaches(0.0, -10.0, true))
