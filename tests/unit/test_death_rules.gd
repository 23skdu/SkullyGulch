extends GutTest

## 100% public API unit coverage for DeathRules.


func after_each() -> void:
	assert_no_new_orphans()


func test_penalty_is_a_quarter_of_bounty() -> void:
	assert_eq(DeathRules.penalty_for_bounty(100), 25)
	assert_eq(DeathRules.penalty_for_bounty(40), 10)
	assert_eq(DeathRules.penalty_for_bounty(8), 2)


func test_penalty_is_capped_and_never_negative() -> void:
	assert_eq(DeathRules.penalty_for_bounty(10000), DeathRules.PENALTY_CAP)
	assert_eq(DeathRules.penalty_for_bounty(0), 0)
	assert_eq(DeathRules.penalty_for_bounty(-50), 0)
	assert_eq(DeathRules.penalty_for_bounty(1), 1)
	assert_eq(DeathRules.penalty_for_bounty(3), 1)
