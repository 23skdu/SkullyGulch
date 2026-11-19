extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_valid_kinds() -> void:
	assert_true(LootRules.is_valid_kind(LootRules.KIND_AMMO))
	assert_true(LootRules.is_valid_kind(LootRules.KIND_BOUNTY))
	assert_true(LootRules.is_valid_kind(LootRules.KIND_HEALTH))
	assert_true(LootRules.is_valid_kind(LootRules.KIND_NONE))
	assert_false(LootRules.is_valid_kind(&"cursed_hat"))

func test_roll_drop_is_deterministic_and_bounded() -> void:
	var table: Array = [
		{"kind": "ammo", "weight": 5, "min_amount": 3, "max_amount": 6},
		{"kind": "bounty", "weight": 3, "min_amount": 2, "max_amount": 5},
		{"kind": "health", "weight": 2, "min_amount": 10, "max_amount": 20},
	]
	var first: Dictionary = LootRules.roll_drop(table, 12345)
	var second: Dictionary = LootRules.roll_drop(table, 12345)
	assert_eq(first, second)
	assert_true(LootRules.is_valid_kind(first.get("kind", &"")))
	assert_gt(int(first.get("amount", 0)), 0)

func test_roll_drop_handles_empty_and_invalid_entries() -> void:
	assert_eq(LootRules.roll_drop([], 1), {"kind": LootRules.KIND_NONE, "amount": 0})
	var bad: Array = [
		"not_a_dict",
		{"kind": "ammo", "weight": 0, "min_amount": 2, "max_amount": 2},
		{"kind": "unknown", "weight": 10, "min_amount": 1, "max_amount": 1},
	]
	assert_eq(LootRules.roll_drop(bad, 7), {"kind": LootRules.KIND_NONE, "amount": 0})

func test_guaranteed_ammo_needed_threshold() -> void:
	assert_true(LootRules.guaranteed_ammo_needed(0, 6))
	assert_true(LootRules.guaranteed_ammo_needed(6, 6))
	assert_false(LootRules.guaranteed_ammo_needed(7, 6))
	assert_true(LootRules.guaranteed_ammo_needed(0, -5))

