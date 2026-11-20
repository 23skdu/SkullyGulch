extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_can_throw_respects_stock_and_cooldown() -> void:
	assert_true(DynamiteRules.can_throw(3, 0.0))
	assert_false(DynamiteRules.can_throw(0, 0.0))
	assert_false(DynamiteRules.can_throw(2, 0.2))

func test_arc_position_peaks_at_midpoint_and_lands_at_target() -> void:
	var start := Vector2(100.0, 200.0)
	var target := Vector2(440.0, 200.0)
	assert_eq(DynamiteRules.arc_position(start, target, 0.0, 100.0), start)
	assert_eq(DynamiteRules.arc_position(start, target, 1.0, 100.0), target)
	var mid: Vector2 = DynamiteRules.arc_position(start, target, 0.5, 100.0)
	assert_almost_eq(mid.x, 270.0, 0.01)
	assert_almost_eq(mid.y, 100.0, 0.01)

func test_blast_damage_falls_off_with_distance_and_zeroes_outside_radius() -> void:
	assert_eq(DynamiteRules.blast_damage(20, 0.0, 200.0), 20)
	var edge: int = DynamiteRules.blast_damage(20, 190.0, 200.0)
	assert_gt(edge, 0)
	assert_lt(edge, 20)
	assert_eq(DynamiteRules.blast_damage(20, 250.0, 200.0), 0)
	assert_eq(DynamiteRules.blast_damage(0, 10.0, 200.0), 0)
