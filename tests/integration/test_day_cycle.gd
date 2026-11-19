extends GutTest

const TrailScene = preload("res://scenes/trail/segments/trail_01.tscn")

var trail: Node

func after_each() -> void:
	GameState.reset()
	assert_no_new_orphans()

func _make_trail_at(local_hour: float) -> Node:
	var instance: Node = TrailScene.instantiate()
	var controller: Node = instance.get_node("DayCycleController")
	controller.set("use_local_time", false)
	controller.set("fixed_local_hour", local_hour)
	add_child_autofree(instance)
	return instance

func test_local_clock_and_progress_drive_the_initial_tint() -> void:
	trail = _make_trail_at(18.0)
	var controller: Node = trail.get_node("DayCycleController")
	var tint: CanvasModulate = trail.get_node("DayTint") as CanvasModulate
	assert_eq(controller.current_phase(), DayCycle.PHASE_DUSK)
	assert_eq(tint.color, DayCycle.tint_for_phase(DayCycle.PHASE_DUSK))

func test_crossing_sunset_announces_sun_event() -> void:
	watch_signals(EventBus)
	trail = _make_trail_at(17.5)
	var controller: Node = trail.get_node("DayCycleController")
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	skully.global_position.x = 3200.0
	controller.refresh()
	assert_eq(controller.current_phase(), DayCycle.PHASE_NIGHT)
	assert_eq(controller.last_sun_event, &"sunset")
	assert_signal_emitted(EventBus, "day_phase_changed")
	assert_signal_emitted(EventBus, "sun_event")

func test_crossing_sunrise_announces_sun_event() -> void:
	watch_signals(EventBus)
	trail = _make_trail_at(4.5)
	var controller: Node = trail.get_node("DayCycleController")
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	skully.global_position.x = 6400.0
	controller.refresh()
	assert_eq(controller.current_phase(), DayCycle.PHASE_DAY)
	assert_eq(controller.last_sun_event, &"sunrise")
	assert_almost_eq(controller.current_hour(), DayCycle.progressed_hour(4.5, 1.0), 0.001)
