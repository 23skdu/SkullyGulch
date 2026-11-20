extends GutTest

const RevolverScript = preload("res://scripts/core/revolver.gd")

var revolver: RefCounted

func before_each() -> void:
	revolver = RevolverScript.new()
	watch_signals(revolver)
	revolver.reset()

func after_each() -> void:
	assert_no_new_orphans()

func test_starts_with_six_rounds_and_reset_is_bounded() -> void:
	assert_eq(revolver.chambers, 6)
	assert_eq(RevolverScript.CAPACITY, 6)
	assert_true(revolver.can_fire())
	assert_signal_emitted(revolver, "chambers_changed")
	revolver.reset(2)
	assert_eq(revolver.chambers, 2)
	revolver.reset(99)
	assert_eq(revolver.chambers, 6)
	revolver.reset(-4)
	assert_eq(revolver.chambers, 0)

func test_fire_empties_cylinder_then_dry_fires() -> void:
	for expected in range(5, -1, -1):
		assert_true(revolver.fire())
		assert_eq(revolver.chambers, expected)
	assert_eq(revolver.chambers, 0)
	assert_false(revolver.can_fire())
	assert_false(revolver.fire())
	assert_signal_emitted(revolver, "fired")
	assert_signal_emitted(revolver, "dry_fired")
	assert_eq(get_signal_emit_count(revolver, "dry_fired"), 1)

func test_reload_is_timed_partial_and_reserve_clamped() -> void:
	for _i in range(4):
		revolver.fire()
	assert_eq(revolver.chambers, 2)
	assert_true(revolver.start_reload(3))
	assert_eq(revolver.reload_target, 3)
	assert_true(revolver.is_reloading)
	assert_false(revolver.can_fire())
	assert_false(revolver.fire())
	assert_signal_emitted(revolver, "reload_started")
	assert_signal_emitted(revolver, "reload_progress")
	assert_eq(revolver.advance_reload(0.5, 3), 0)
	assert_almost_eq(revolver.reload_ratio(), 0.3125, 0.001)
	assert_eq(revolver.advance_reload(RevolverScript.RELOAD_DURATION, 1), 1)
	assert_eq(revolver.chambers, 3)
	assert_false(revolver.is_reloading)
	assert_eq(revolver.reload_ratio(), 0.0)
	assert_signal_emitted(revolver, "reload_finished")
	assert_signal_emitted(revolver, "chambers_changed")

func test_reload_rejects_invalid_requests() -> void:
	assert_false(revolver.start_reload(0))
	assert_false(revolver.start_reload(-3))
	assert_false(revolver.start_reload(99))
	revolver.fire()
	assert_true(revolver.start_reload(24))
	assert_false(revolver.start_reload(24))
	assert_eq(revolver.advance_reload(-1.0, 24), 0)
	assert_eq(revolver.advance_reload(0.1, 0), 0)

func test_cancel_reload_keeps_chambers_and_emits() -> void:
	revolver.fire()
	assert_true(revolver.start_reload(24))
	assert_true(revolver.cancel_reload())
	assert_false(revolver.is_reloading)
	assert_eq(revolver.reload_target, 0)
	assert_eq(revolver.chambers, 5)
	assert_signal_emitted(revolver, "reload_cancelled")
	assert_false(revolver.cancel_reload())

func test_set_capacity_supports_eight_shot_shotgun() -> void:
	revolver.set_capacity(8)
	assert_eq(revolver.capacity, 8)
	revolver.reset(8)
	assert_eq(revolver.chambers, 8)
	for _i in range(8):
		assert_true(revolver.fire())
	assert_eq(revolver.chambers, 0)
	assert_false(revolver.fire())
