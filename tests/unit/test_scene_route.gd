extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_all_routes_exist() -> void:
	for key: StringName in SceneRoute.all_keys():
		assert_true(SceneRoute.has_route(key), "route %s should exist" % key)
		assert_true(SceneRoute.path_for(key).begins_with("res://scenes/"), "bad path for %s" % key)
	assert_false(SceneRoute.has_route(&"nowhere"))
	assert_eq(SceneRoute.path_for(&"nowhere"), "")

func test_transition_rules() -> void:
	assert_true(SceneRoute.can_transition(&"boot", &"main_menu"))
	assert_true(SceneRoute.can_transition(&"boot", &"trail_01"))
	assert_true(SceneRoute.can_transition(&"main_menu", &"trail_01"))
	# Continue may resume at any campaign checkpoint from the menu hub.
	assert_true(SceneRoute.can_transition(&"main_menu", &"level_05"))
	assert_true(SceneRoute.can_transition(&"main_menu", &"level_08"))
	assert_true(SceneRoute.can_transition(&"trail_01", &"level_02"))
	assert_false(SceneRoute.can_transition(&"main_menu", &"boot"))
	assert_true(SceneRoute.can_transition(&"trail_02", &"mine_shaft"))
	assert_false(SceneRoute.can_transition(&"boot", &"snek_lair"))
	assert_false(SceneRoute.can_transition(&"trail_01", &"trail_01"))
	assert_false(SceneRoute.can_transition(&"nowhere", &"trail_01"))

func test_destination_lists_are_consistent() -> void:
	for key: StringName in SceneRoute.all_keys():
		for destination: StringName in SceneRoute.destinations_for(key):
			assert_true(SceneRoute.can_transition(key, destination))
			assert_true(SceneRoute.has_route(destination))
	assert_eq(SceneRoute.destinations_for(&"level_02").size(), 2)
	assert_true(SceneRoute.destinations_for(&"level_02").has(&"level_03"))
	assert_true(SceneRoute.destinations_for(&"level_02").has(&"main_menu"))
	assert_true(SceneRoute.can_transition(&"level_03", &"level_04"))
	assert_true(SceneRoute.can_transition(&"level_04", &"level_05"))
	assert_true(SceneRoute.can_transition(&"level_05", &"level_06"))
	assert_true(SceneRoute.can_transition(&"level_06", &"level_07"))
	assert_true(SceneRoute.can_transition(&"level_07", &"main_menu"))
