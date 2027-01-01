extends GutTest

## Deterministic property & fuzz suite across all pure scripts/core/ modules.
## Uses fixed seeds so failures are 100% reproducible in CI and local runs.

const GameStateScript = preload("res://scripts/core/game_state.gd")
const DailyHighScoreRulesScript = preload("res://scripts/core/daily_high_score_rules.gd")

func after_each() -> void:
	assert_no_new_orphans()

func test_fuzz_damage_math_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260101
	for _i: int in range(250):
		var raw: int = rng.randi_range(-100, 500)
		var stance: float = rng.randf_range(-2.0, 4.0)
		var crit: bool = rng.randi_range(0, 1) == 1
		var armor: int = rng.randi_range(-20, 200)
		var resist: float = rng.randf_range(-1.0, 2.0)
		var headshot: bool = rng.randi_range(0, 1) == 1
		var dmg: int = DamageMath.resolve(raw, stance, crit, armor, resist, headshot)
		assert_gte(dmg, DamageMath.MIN_DAMAGE)

func test_fuzz_revolver_state_machine_never_corrupts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260102
	var rev := Revolver.new()
	var reserve: int = 36
	for _i: int in range(300):
		var action: int = rng.randi_range(0, 4)
		match action:
			0:
				rev.fire()
			1:
				rev.start_reload(reserve)
			2:
				var loaded: int = rev.advance_reload(rng.randf_range(-0.2, 2.0), reserve)
				reserve = maxi(0, reserve - loaded)
			3:
				rev.cancel_reload()
			4:
				reserve = rng.randi_range(0, 24)
		assert_gte(rev.chambers, 0)
		assert_lte(rev.chambers, Revolver.CAPACITY)
		assert_gte(rev.reload_ratio(), 0.0)
		assert_lte(rev.reload_ratio(), 1.0)

func test_fuzz_day_cycle_celestial_and_weather_bounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260103
	for _i: int in range(200):
		var raw_hour: float = rng.randf_range(-72.0, 96.0)
		var progress: float = rng.randf_range(-1.0, 2.0)
		var h: float = DayCycle.progressed_hour(raw_hour, progress)
		assert_gte(h, 0.0)
		assert_lt(h, 24.0)
		var phase: StringName = DayCycle.phase_for_hour(h)
		assert_false(DayCycle.label_for(phase).is_empty())
		var body: StringName = Celestial.body_for_hour(h)
		assert_true(body == Celestial.BODY_SUN or body == Celestial.BODY_MOON)
		var height: float = Celestial.height_for_hour(h, 190.0)
		assert_gte(height, 0.0)
		var seed_val: int = rng.randi_range(-100000, 100000)
		var weather_kind: StringName = Weather.weather_for(seed_val, phase)
		var intensity: float = Weather.intensity_for(weather_kind, seed_val)
		assert_gte(intensity, 0.0)
		assert_lte(intensity, 1.0)

func test_fuzz_depth_sort_trail_progress_and_weapon_upgrades() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260104
	for _i: int in range(200):
		var y: float = rng.randf_range(-500.0, 1000.0)
		var lane_a: int = DepthSort.lane_for_y(y)
		var lane_b: int = DepthSort.lane_for_y(rng.randf_range(-500.0, 1000.0))
		assert_gte(lane_a, 0)
		assert_lt(lane_a, DepthSort.LANE_COUNT)
		assert_eq(DepthSort.can_interact_lanes(lane_a, lane_b), absi(lane_a - lane_b) <= 1)
		var level: int = rng.randi_range(-5, 10)
		var cleared: int = rng.randi_range(-5, 12)
		var tier: int = WeaponUpgrades.tier_for_progress(level, cleared)
		assert_gte(tier, WeaponUpgrades.TIER_PISTOL)
		assert_lte(tier, WeaponUpgrades.TIER_SHOTGUN)
		assert_gt(WeaponUpgrades.fire_interval_for(tier), 0.0)
		var screens: int = TrailProgress.screens_for_level(level)
		assert_gt(screens, 0)

func test_fuzz_loot_save_and_input_router_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260105
	var state: Node = GameStateScript.new()
	add_child_autofree(state)
	var table: Array = [
		{"kind": "ammo", "weight": 50, "min_amount": 1, "max_amount": 8},
		{"kind": "bounty", "weight": 30, "min_amount": 1, "max_amount": 12},
		{"kind": "health", "weight": 20, "min_amount": 5, "max_amount": 25},
	]
	for i: int in range(150):
		var drop: Dictionary = LootRules.roll_drop(table, rng.randi())
		assert_true(LootRules.is_valid_kind(StringName(String(drop.get("kind", "")))))
		assert_gte(int(drop.get("amount", 0)), 0)
		state.apply_damage(rng.randi_range(-10, 50))
		state.heal(rng.randi_range(-10, 40))
		state.add_ammo(rng.randi_range(-5, 15))
		state.spend_ammo(rng.randi_range(-5, 15))
		state.add_bounty(rng.randi_range(-10, 30))
		assert_gte(state.health, 0)
		assert_lte(state.health, state.max_health)
		assert_gte(state.ammo, 0)
		assert_lte(state.ammo, state.max_ammo)
		assert_gte(state.bounty, 0)
		var encoded: String = SaveRules.encode(state.serialize(), i)
		var decoded: Dictionary = SaveRules.decode(encoded)
		assert_true(SaveRules.is_valid_envelope(decoded))
		var dev_a: int = rng.randi_range(0, 4)
		var dev_b: int = rng.randi_range(0, 4)
		var accepted: bool = InputRouterRules.should_accept(
			InputRouterRules.KIND_GAMEPAD, InputRouterRules.KIND_GAMEPAD, dev_a, dev_b
		)
		assert_eq(accepted, dev_a == dev_b)
	# Corrupt/random JSON fuzz inputs must never crash or validate.
	for bad: String in ["", "{", "}", "null", "42", '"str"', '{"schema":1}', '{"schema":1,"state":null}']:
		assert_eq(SaveRules.decode(bad), {})

func test_fuzz_bullets_ordnance_tequila_zagreus_and_daily_scores() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260106
	var board: Dictionary = DailyHighScoreRulesScript.empty_board("2026-12-09")
	for i: int in range(180):
		var tier: int = rng.randi_range(-3, 8)
		assert_gt(BulletRules.length_for(tier), 0.0)
		assert_gt(BulletRules.radius_for(tier), 0.0)
		assert_gt(BulletRules.speed_for(tier), 0.0)
		assert_gt(BulletRules.muzzle_flash_radius(tier), 0.0)
		assert_false(String(BulletRules.caliber_for(tier)).is_empty())
		assert_false(String(BulletRules.casing_kind_for(tier)).is_empty())

		var pos: Vector2 = DynamiteRules.arc_position(
			Vector2.ZERO,
			Vector2(rng.randf_range(50.0, 500.0), rng.randf_range(-100.0, 100.0)),
			rng.randf_range(-0.5, 1.5),
			rng.randf_range(-20.0, 200.0)
		)
		assert_false(is_nan(pos.x))
		assert_false(is_nan(pos.y))
		var blast: int = DynamiteRules.blast_damage(
			rng.randi_range(-5, 30),
			rng.randf_range(-10.0, 300.0),
			rng.randf_range(-10.0, 250.0)
		)
		assert_gte(blast, 0)

		var knife_dmg: int = ThrowingKnifeRules.effective_damage(
			rng.randi_range(-5, 25),
			rng.randi_range(0, 1) == 1
		)
		assert_gte(knife_dmg, 1)
		var spin: float = ThrowingKnifeRules.spin_angle(rng.randf_range(-10.0, 100.0))
		assert_gte(spin, 0.0)
		assert_lt(spin, TAU)

		var drunk_timer: float = TequilaRules.advance_timer(
			rng.randf_range(-5.0, 70.0),
			rng.randf_range(-1.0, 10.0)
		)
		assert_gte(drunk_timer, 0.0)
		var drift: int = TequilaRules.drunk_lane_drift(rng.randf_range(0.0, 120.0), i)
		assert_gte(drift, -1)
		assert_lte(drift, 1)

		var craft: Dictionary = ZagreusRules.craft_yield(
			rng.randi_range(-2, 12),
			rng.randi_range(-1, 8),
			DynamiteRules.MAX_STICKS
		)
		assert_gte(int(craft.get("crafted", 0)), 0)
		assert_gte(int(craft.get("turds_spent", 0)), 0)

		board = DailyHighScoreRulesScript.record_score(
			board,
			rng.randi_range(-10, 500),
			rng.randi_range(1, 8),
			"2026-12-09"
		)
		assert_lte((board.get("entries", []) as Array).size(), DailyHighScoreRulesScript.MAX_ENTRIES)

		var active_t: float = rng.randf_range(-0.5, 1.0)
		var cd_t: float = rng.randf_range(-0.5, 1.5)
		assert_eq(DodgeRules.can_dodge(active_t, cd_t), active_t <= 0.0 and cd_t <= 0.0)
		var dvel: Vector2 = DodgeRules.dodge_velocity(rng.randf_range(-1.0, 1.0), rng.randi_range(-1, 1))
		assert_almost_eq(dvel.length(), DodgeRules.DODGE_SPEED, 0.2)
		assert_gte(DodgeRules.advance_timer(active_t, rng.randf_range(-0.5, 1.0)), 0.0)


func test_fuzz_boss_attack_rules_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261231
	var phases: Array[StringName] = [&"coil", &"burrow", &"lair", &"collapse", &"unknown"]
	var last_telegraph: float = INF
	for phase: StringName in phases.slice(0, 4):
		var tele: float = BossAttackRules.telegraph_for_phase(phase)
		assert_gt(tele, 0.0)
		assert_lte(tele, last_telegraph)
		last_telegraph = tele
	for _i: int in range(250):
		var base_dmg: int = rng.randi_range(-5, 60)
		var base_cd: float = rng.randf_range(-1.0, 3.0)
		var phase: StringName = phases[rng.randi_range(0, phases.size() - 1)]
		var tele: float = BossAttackRules.telegraph_for_phase(phase)
		assert_gt(tele, 0.0)
		assert_gte(BossAttackRules.cooldown_for_phase(base_cd, phase), BossAttackRules.MIN_COOLDOWN)
		var dmg: int = BossAttackRules.damage_for_phase(base_dmg, phase)
		if base_dmg <= 0:
			assert_eq(dmg, 0)
		else:
			assert_gte(dmg, 1)
		var dist: float = rng.randf_range(-800.0, 800.0)
		var reach: float = rng.randf_range(-50.0, 800.0)
		var lanes: bool = rng.randi_range(0, 1) == 1
		assert_eq(
			BossAttackRules.attack_reaches(dist, reach, lanes),
			lanes and reach > 0.0 and absf(dist) <= reach
		)


func test_fuzz_settings_rules_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261233
	for _i: int in range(250):
		var v: float = rng.randf_range(-2.0, 3.0)
		var clamped: float = SettingsRules.clamp_volume(v)
		assert_gte(clamped, 0.0)
		assert_lte(clamped, 1.0)
		var pct: int = SettingsRules.volume_percent(v)
		assert_gte(pct, 0)
		assert_lte(pct, 100)
		assert_lte(absf(SettingsRules.percent_to_volume(pct) - clamped), 0.0051)
		var db: float = SettingsRules.gain_to_db(v)
		assert_lte(db, 0.0)
		assert_gte(db, SettingsRules.SILENCE_DB)
		var round_trip: Dictionary = SettingsRules.decode(SettingsRules.encode({"volume": v, "muted": rng.randi_range(0, 1) == 1}))
		assert_almost_eq(float(round_trip.get("volume")), clamped, 0.0001)


func test_fuzz_death_rules_penalty_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261232
	for _i: int in range(250):
		var bounty: int = rng.randi_range(-100, 100000)
		var penalty: int = DeathRules.penalty_for_bounty(bounty)
		if bounty <= 0:
			assert_eq(penalty, 0)
		else:
			assert_gte(penalty, 1)
			assert_lte(penalty, DeathRules.PENALTY_CAP)
			assert_lte(penalty, bounty)


