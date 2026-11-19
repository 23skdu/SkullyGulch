extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_lane_mapping_is_bounded() -> void:
	assert_almost_eq(DepthSort.y_for_lane(-3), 0.0, 0.001)
	assert_almost_eq(DepthSort.y_for_lane(0), 0.0, 0.001)
	assert_almost_eq(DepthSort.y_for_lane(1), 96.0, 0.001)
	assert_almost_eq(DepthSort.y_for_lane(2), 192.0, 0.001)
	assert_almost_eq(DepthSort.y_for_lane(9), 192.0, 0.001)
	assert_eq(DepthSort.lane_for_y(-40.0), 0)
	assert_eq(DepthSort.lane_for_y(50.0), 1)
	assert_eq(DepthSort.lane_for_y(180.0), 2)
	assert_eq(DepthSort.lane_for_y(900.0), 2)

func test_clamp_band_and_z_index_follow_screen_depth() -> void:
	assert_almost_eq(DepthSort.clamp_to_band(-10.0), 0.0, 0.001)
	assert_almost_eq(DepthSort.clamp_to_band(500.0), 192.0, 0.001)
	assert_eq(DepthSort.z_index_for_y(10.0), 10)
	assert_eq(DepthSort.z_index_for_y(180.0), 180)
	assert_eq(DepthSort.z_index_for_y(-999.0), 0)
	assert_true(DepthSort.z_index_for_y(180.0) > DepthSort.z_index_for_y(10.0))

func test_front_and_lane_interaction_rules() -> void:
	assert_true(DepthSort.is_in_front(180.0, 192.0))
	assert_false(DepthSort.is_in_front(180.0, 96.0))
	assert_false(DepthSort.is_in_front(96.0, 96.0))
	assert_true(DepthSort.can_interact_lanes(1, 1))
	assert_true(DepthSort.can_interact_lanes(1, 2))
	assert_false(DepthSort.can_interact_lanes(0, 2))
	assert_false(DepthSort.can_interact_lanes(0, 2, 0))
	assert_true(DepthSort.can_interact_lanes(0, 2, 2))
