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
	bus.enemy_defeated.emit(&"enemy.sand_rat")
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

func test_combat_and_sidekick_signals_emit() -> void:
	bus.revolver_fired.emit(5)
	bus.revolver_dry_fired.emit()
	bus.revolver_reload_started.emit(6)
	bus.revolver_reload_finished.emit(6)
	bus.macaroni_meowed.emit()
	bus.day_phase_changed.emit(&"dusk", 18.5)
	bus.sun_event.emit(&"sunset")
	bus.screen_cleared.emit(3, 5)
	bus.boss_ready.emit()
	bus.boss_defeated.emit()
	bus.weapon_tier_changed.emit(1)
	bus.chambers_changed.emit(5, 6)
	bus.weather_changed.emit(&"rain")
	bus.dynamite_thrown.emit(Vector2(100, 200))
	bus.dynamite_exploded.emit(Vector2(200, 200), 2)
	bus.knife_thrown.emit(Vector2(50, 100))
	assert_signal_emitted(bus, "revolver_fired")
	assert_signal_emitted(bus, "revolver_dry_fired")
	assert_signal_emitted(bus, "revolver_reload_started")
	assert_signal_emitted(bus, "revolver_reload_finished")
	assert_signal_emitted(bus, "macaroni_meowed")
	assert_signal_emitted(bus, "day_phase_changed")
	assert_signal_emitted(bus, "sun_event")
	assert_signal_emitted(bus, "screen_cleared")
	assert_signal_emitted(bus, "boss_ready")
	assert_signal_emitted(bus, "boss_defeated")
	assert_signal_emitted(bus, "weapon_tier_changed")
	assert_signal_emitted(bus, "chambers_changed")
	assert_signal_emitted(bus, "weather_changed")
	assert_signal_emitted(bus, "dynamite_thrown")
	assert_signal_emitted(bus, "dynamite_exploded")
	assert_signal_emitted(bus, "knife_thrown")
	assert_eq(get_signal_emit_count(bus, "macaroni_meowed"), 1)
