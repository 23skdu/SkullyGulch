extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_meow_interval_is_seeded_and_bounded() -> void:
	var first: float = MacaroniRules.meow_interval(42)
	assert_almost_eq(first, MacaroniRules.meow_interval(42), 0.0001)
	assert_true(first >= MacaroniRules.MEOW_BASE_INTERVAL)
	assert_true(first <= MacaroniRules.MEOW_BASE_INTERVAL + MacaroniRules.MEOW_JITTER)
	assert_false(is_equal_approx(first, MacaroniRules.meow_interval(43)))

func test_should_meow_threshold() -> void:
	assert_false(MacaroniRules.should_meow(3.0, 9.0))
	assert_true(MacaroniRules.should_meow(9.0, 9.0))
	assert_true(MacaroniRules.should_meow(12.0, 9.0))

func test_wander_target_tracks_player_and_stays_visible() -> void:
	var player := Vector2(600.0, 192.0)
	var first: Vector2 = MacaroniRules.wander_target(7, player, 0.0, 1280.0, 3)
	var second: Vector2 = MacaroniRules.wander_target(7, player, 0.0, 1280.0, 3)
	assert_eq(first, second)
	assert_true(first.x >= MacaroniRules.SCREEN_MARGIN)
	assert_true(first.x <= 1280.0 - MacaroniRules.SCREEN_MARGIN)
	assert_true(first.y >= 0.0)
	assert_true(first.y <= 192.0)
	var ahead: Vector2 = MacaroniRules.wander_target(7, Vector2(900.0, 192.0), 0.0, 1280.0, 3)
	assert_ne(first, ahead)

func test_step_toward_is_limited_by_delta_and_speed() -> void:
	var start := Vector2(0.0, 0.0)
	var target := Vector2(100.0, 0.0)
	assert_eq(MacaroniRules.step_toward(start, target, 0.0, 92.0), start)
	assert_eq(MacaroniRules.step_toward(start, target, 1.0, 0.0), start)
	var stepped: Vector2 = MacaroniRules.step_toward(start, target, 0.5, 92.0)
	assert_almost_eq(stepped.x, 46.0, 0.001)
	assert_almost_eq(MacaroniRules.step_toward(start, target, 9.0, 92.0).x, 100.0, 0.001)

func test_on_screen_bounds() -> void:
	assert_true(MacaroniRules.is_on_screen(Vector2(640.0, 96.0), 0.0, 1280.0))
	assert_true(MacaroniRules.is_on_screen(Vector2(-50.0, 96.0), 0.0, 1280.0))
	assert_false(MacaroniRules.is_on_screen(Vector2(-200.0, 96.0), 0.0, 1280.0))
	assert_false(MacaroniRules.is_on_screen(Vector2(1500.0, 96.0), 0.0, 1280.0))
	assert_true(MacaroniRules.is_on_screen(Vector2(-200.0, 96.0), 0.0, 1280.0, 400.0))

func test_pick_noise_index_covers_multiple_noises() -> void:
	assert_eq(MacaroniRules.pick_noise_index(12, 1), 0)
	var seen: Dictionary = {}
	for s in range(1, 40):
		var idx: int = MacaroniRules.pick_noise_index(s, 5)
		assert_gte(idx, 0)
		assert_lt(idx, 5)
		seen[idx] = true
	assert_gte(seen.size(), 4)
