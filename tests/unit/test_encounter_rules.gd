extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_encounter_is_deterministic_and_capped() -> void:
	var first: Array[StringName] = EncounterRules.encounter_for(&"mesa", 42, 5)
	var second: Array[StringName] = EncounterRules.encounter_for(&"mesa", 42, 5)
	assert_eq(first, second)
	assert_eq(first.size(), 3)
	assert_eq(EncounterRules.encounter_for(&"mesa", 42, 0).size(), 0)
	assert_eq(EncounterRules.encounter_for(&"unknown_zone", 1, 3).size(), 0)
	assert_true(EncounterRules.encounter_for(&"cactus_graveyard", 7, 2).size() <= 3)

func test_level1_wanderers_are_rodents_or_baby_sneks() -> void:
	for zone: StringName in EncounterRules.ZONE_TABLES.keys():
		for enemy_id: StringName in EncounterRules.encounter_for(zone, 11, 4):
			assert_true(EncounterRules.is_level1_monster(enemy_id), "unexpected monster %s" % enemy_id)
	assert_true(EncounterRules.is_level1_monster(EncounterRules.RODENT_ID))
	assert_true(EncounterRules.is_level1_monster(EncounterRules.MINI_SNEK_ID))
	assert_false(EncounterRules.is_level1_monster(EncounterRules.TUMBLEWEED_ID))
	assert_false(EncounterRules.is_level1_monster(&"boss.snek"))

func test_snek_gate_requires_all_three_markers() -> void:
	assert_false(EncounterRules.can_summon_snek({}))
	assert_false(EncounterRules.can_summon_snek({"iron": true, "brass": true}))
	assert_false(EncounterRules.can_summon_snek({"iron": true, "brass": true, "bone": false}))
	assert_true(EncounterRules.can_summon_snek({"iron": true, "brass": true, "bone": true}))

func test_snek_phases() -> void:
	assert_eq(EncounterRules.phase_for_hp_ratio(1.0), &"coil")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.61), &"coil")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.60), &"burrow")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.56), &"burrow")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.55), &"lair")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.26), &"lair")
	assert_eq(EncounterRules.phase_for_hp_ratio(0.25), &"collapse")
	assert_eq(EncounterRules.phase_for_hp_ratio(-1.0), &"collapse")

func test_phase_thresholds_and_zone_caps() -> void:
	var thresholds: Dictionary = EncounterRules.phase_thresholds()
	assert_almost_eq(float(thresholds[&"coil"]), 1.0, 0.001)
	assert_almost_eq(float(thresholds[&"collapse"]), 0.25, 0.001)
	var caps: Dictionary = EncounterRules.zone_caps()
	assert_eq(int(caps[&"railcut"]), 3)
	assert_eq(int(caps[&"sinkhole"]), 4)
