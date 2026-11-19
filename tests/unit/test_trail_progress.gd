extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_screen_indices_follow_viewport_width() -> void:
	assert_eq(TrailProgress.screen_for_x(0.0), 0)
	assert_eq(TrailProgress.screen_for_x(1279.9), 0)
	assert_eq(TrailProgress.screen_for_x(1280.0), 1)
	assert_eq(TrailProgress.screen_for_x(6399.0), 4)
	assert_eq(TrailProgress.screen_for_x(-50.0), 0)

func test_screen_bounds_and_boss_gate() -> void:
	assert_almost_eq(TrailProgress.screen_start_x(2), 2560.0, 0.001)
	assert_almost_eq(TrailProgress.screen_end_x(2), 3840.0, 0.001)
	assert_almost_eq(TrailProgress.boss_gate_x(), 6400.0, 0.001)
	assert_almost_eq(TrailProgress.screen_start_x(-1), 0.0, 0.001)

func test_level_two_has_its_own_shorter_run() -> void:
	assert_eq(TrailProgress.screens_for_level(1), 5)
	assert_eq(TrailProgress.screens_for_level(2), 3)
	assert_eq(TrailProgress.screens_for_level(3), 3)


func test_boss_unlocks_only_after_five_screens() -> void:
	assert_false(TrailProgress.is_boss_unlocked(4))
	assert_true(TrailProgress.is_boss_unlocked(5))
	assert_true(TrailProgress.is_boss_unlocked(9))
	assert_eq(TrailProgress.label_for(0), "SCREEN 1 / 5")
	assert_eq(TrailProgress.label_for(4), "SCREEN 5 / 5")
	assert_eq(TrailProgress.label_for(5), "SCREEN 5 / 5")
	assert_eq(TrailProgress.label_for(-2), "SCREEN 1 / 5")
