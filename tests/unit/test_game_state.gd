extends GutTest

const GameStateScript = preload("res://scripts/core/game_state.gd")

var state: Node

func before_each() -> void:
	state = GameStateScript.new()
	add_child_autofree(state)

func after_each() -> void:
	assert_no_new_orphans()

func test_initial_state_and_reset_signals() -> void:
	watch_signals(state)
	assert_eq(state.health, GameStateScript.DEFAULT_MAX_HEALTH)
	assert_eq(state.ammo, GameStateScript.DEFAULT_STARTING_AMMO)
	assert_eq(state.ammo + Revolver.CAPACITY, 18)
	assert_eq(state.shotgun_shells, GameStateScript.DEFAULT_SHOTGUN_SHELLS)
	state.reset()
	assert_signal_emitted(state, "state_reset")
	assert_signal_emitted(state, "health_changed")
	assert_signal_emitted(state, "ammo_changed")
	assert_signal_emitted(state, "shotgun_shells_changed")
	assert_signal_emitted(state, "flaming_turds_changed")
	assert_signal_emitted(state, "dynamite_changed")
	assert_signal_emitted(state, "knives_changed")
	assert_signal_emitted(state, "drunk_changed")
	assert_signal_emitted(state, "bounty_changed")
	assert_signal_emitted(state, "checkpoint_changed")
	assert_signal_emitted(state, "level_changed")
	assert_signal_emitted(state, "level_progress_changed")

func test_level_progression_is_monotonic() -> void:
	watch_signals(state)
	assert_eq(state.level, GameStateScript.DEFAULT_LEVEL)
	assert_false(state.set_level(1))
	assert_true(state.set_level(2))
	assert_eq(state.level, 2)
	assert_eq(state.note_screen_cleared(), 1)
	assert_eq(state.note_screen_cleared(), 2)
	assert_signal_emitted(state, "level_changed")
	assert_signal_emitted(state, "level_progress_changed")

func test_apply_damage_clamps_and_emits() -> void:
	watch_signals(state)
	assert_eq(state.apply_damage(30), 70)
	assert_eq(state.apply_damage(1000), 0)
	assert_eq(state.apply_damage(-5), 0)
	assert_signal_emitted(state, "health_changed")

func test_heal_clamps_to_maximum() -> void:
	state.apply_damage(40)
	assert_eq(state.heal(20), 80)
	assert_eq(state.heal(999), GameStateScript.DEFAULT_MAX_HEALTH)
	assert_eq(state.heal(0), GameStateScript.DEFAULT_MAX_HEALTH)

func test_ammo_add_and_spend() -> void:
	state.spend_ammo(GameStateScript.DEFAULT_STARTING_AMMO)
	watch_signals(state)
	assert_eq(state.add_ammo(5), 5)
	assert_eq(state.add_ammo(1000), GameStateScript.DEFAULT_MAX_AMMO)
	assert_eq(state.add_ammo(-1), GameStateScript.DEFAULT_MAX_AMMO)
	assert_true(state.spend_ammo(4))
	assert_false(state.spend_ammo(GameStateScript.DEFAULT_MAX_AMMO))
	assert_false(state.spend_ammo(0))
	assert_signal_emitted(state, "ammo_changed")

func test_shotgun_shells_dynamite_knives_turds_and_tequila() -> void:
	watch_signals(state)
	assert_eq(state.add_shotgun_shells(8), 8)
	assert_true(state.spend_shotgun_shells(4))
	assert_eq(state.shotgun_shells, 4)
	assert_false(state.spend_shotgun_shells(99))
	assert_signal_emitted(state, "shotgun_shells_changed")

	assert_true(state.spend_dynamite(1))
	assert_eq(state.add_dynamite(2), mini(GameStateScript.DEFAULT_DYNAMITE + 1, GameStateScript.DEFAULT_MAX_DYNAMITE))
	assert_signal_emitted(state, "dynamite_changed")

	assert_true(state.spend_knife(1))
	assert_eq(state.add_knives(2), mini(GameStateScript.DEFAULT_KNIVES + 1, GameStateScript.DEFAULT_MAX_KNIVES))
	assert_signal_emitted(state, "knives_changed")

	state.spend_dynamite(state.dynamite)
	assert_eq(state.add_flaming_turds(4), 4)
	assert_eq(state.craft_dynamite_from_turds(), 1)
	assert_eq(state.flaming_turds, 2)
	assert_eq(state.dynamite, 1)
	assert_signal_emitted(state, "flaming_turds_changed")

	state.apply_damage(50)
	assert_false(state.is_drunk())
	assert_false(state.drink_tequila())
	assert_false(state.drink_tequila())
	assert_true(state.drink_tequila())
	assert_true(state.is_drunk())
	assert_almost_eq(state.drunk_timer, TequilaRules.DRUNK_DURATION, 0.01)
	state.advance_drunk(60.0)
	assert_false(state.is_drunk())
	assert_signal_emitted(state, "drunk_changed")

func test_bounty_never_decreases() -> void:
	watch_signals(state)
	assert_eq(state.add_bounty(25), 25)
	assert_eq(state.add_bounty(-10), 25)
	assert_signal_emitted(state, "bounty_changed")

func test_spend_bounty_and_death_penalty() -> void:
	watch_signals(state)
	assert_false(state.spend_bounty(1))
	state.add_bounty(100)
	assert_true(state.spend_bounty(30))
	assert_eq(state.bounty, 70)
	assert_false(state.spend_bounty(71))
	assert_false(state.spend_bounty(0))
	assert_false(state.spend_bounty(-5))
	# Death drops a quarter of the carried bounty (DeathRules) and counts.
	assert_eq(state.apply_death_penalty(), 17)
	assert_eq(state.bounty, 53)
	assert_eq(state.deaths, 1)
	assert_signal_emitted(state, "deaths_changed")
	# Dying broke still counts, even when there is nothing to lose.
	state.spend_bounty(53)
	assert_eq(state.apply_death_penalty(), 0)
	assert_eq(state.deaths, 2)
	state.reset()
	assert_eq(state.deaths, 0)


func test_checkpoint_validation_and_markers() -> void:
	watch_signals(state)
	assert_false(state.set_checkpoint(&""))
	assert_true(state.set_checkpoint(&"mine_shaft"))
	assert_eq(state.checkpoint, &"mine_shaft")
	assert_signal_emitted(state, "checkpoint_changed")
	assert_false(state.add_marker(&""))
	assert_true(state.add_marker(&"iron"))
	assert_false(state.add_marker(&"iron"))
	assert_true(state.has_marker(&"iron"))
	assert_false(state.has_marker(&"bone"))
	assert_signal_emitted(state, "marker_collected")

func test_serialize_deserialize_round_trip() -> void:
	state.apply_damage(11)
	state.add_bounty(9)
	state.add_marker(&"brass")
	state.set_level(2)
	state.note_screen_cleared()
	state.apply_death_penalty()
	var saved: Dictionary = state.serialize()
	assert_eq(saved.get("deaths"), 1)
	assert_eq(saved.get("health"), 89)
	assert_eq(saved.get("level"), 2)
	assert_eq(saved.get("cleared_in_level"), 1)
	state.reset()
	assert_true(state.deserialize(saved))
	assert_eq(state.health, 89)
	assert_eq(state.bounty, 7, "death penalty took 2 of the 9 bounty before saving")
	assert_eq(state.deaths, 1)
	assert_true(state.has_marker(&"brass"))
	assert_false(state.deserialize({"version": 99}))
