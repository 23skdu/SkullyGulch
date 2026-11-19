extends GutTest

const EventBusScript = preload("res://scripts/core/event_bus.gd")

var bus: Node

func before_each() -> void:
	bus = EventBusScript.new()
	add_child_autofree(bus)
	watch_signals(bus)

func after_each() -> void:
	assert_no_new_orphans()

func test_all_cross_cutting_signals_emit() -> void:
	bus.damage_dealt.emit(12, self)
	bus.enemy_defeated.emit(&"enemy.dust_devil")
	bus.room_entered.emit(&"mine_shaft")
	bus.snek_phase_changed.emit(&"burrow")
	bus.scene_transition_requested.emit(&"snek_lair", {"from": &"snek_approach"})
	bus.state_reset.emit()
	assert_signal_emitted(bus, "damage_dealt")
	assert_signal_emitted(bus, "enemy_defeated")
	assert_signal_emitted(bus, "room_entered")
	assert_signal_emitted(bus, "snek_phase_changed")
	assert_signal_emitted(bus, "scene_transition_requested")
	assert_signal_emitted(bus, "state_reset")
	assert_eq(get_signal_emit_count(bus, "damage_dealt"), 1)
