extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_classify_device_prioritizes_touch_then_gamepad_then_keyboard() -> void:
	assert_eq(InputRouterRules.classify_device(true, false), InputRouterRules.KIND_TOUCH)
	assert_eq(InputRouterRules.classify_device(true, true), InputRouterRules.KIND_TOUCH)
	assert_eq(InputRouterRules.classify_device(false, true), InputRouterRules.KIND_GAMEPAD)
	assert_eq(InputRouterRules.classify_device(false, false), InputRouterRules.KIND_KEYBOARD)

func test_should_accept_prevents_other_gamepad_collision() -> void:
	assert_true(InputRouterRules.should_accept(&"", InputRouterRules.KIND_KEYBOARD, 0, 0))
	assert_true(InputRouterRules.should_accept(InputRouterRules.KIND_GAMEPAD, InputRouterRules.KIND_GAMEPAD, 0, 0))
	assert_false(InputRouterRules.should_accept(InputRouterRules.KIND_GAMEPAD, InputRouterRules.KIND_GAMEPAD, 0, 1))
	assert_true(InputRouterRules.should_accept(InputRouterRules.KIND_GAMEPAD, InputRouterRules.KIND_KEYBOARD, 0, 0))

func test_show_virtual_controls_respects_touch_and_override() -> void:
	assert_false(InputRouterRules.show_virtual_controls(false, false))
	assert_true(InputRouterRules.show_virtual_controls(true, false))
	assert_true(InputRouterRules.show_virtual_controls(false, true))

