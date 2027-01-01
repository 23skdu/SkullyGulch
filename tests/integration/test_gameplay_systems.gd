extends GutTest

const TrailScene = preload("res://scenes/trail/segments/trail_01.tscn")
const LevelTwoScene = preload("res://scenes/trail/segments/level_02.tscn")
const HudScript = preload("res://scripts/ui/hud.gd")
const UpgradeScript = preload("res://scripts/world/weapon_upgrade_controller.gd")

var trail: Node

func before_each() -> void:
	GameState.reset()
	SceneDirector.current_key = &"trail_01"

func after_each() -> void:
	SceneDirector.current_key = &"boot"
	SceneDirector.is_transitioning = false
	GameState.reset()
	assert_no_new_orphans()

func _make_trail() -> Node:
	trail = TrailScene.instantiate()
	add_child_autofree(trail)
	return trail

func _make_hud() -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.set_script(HudScript)
	var top := PanelContainer.new()
	top.name = "TopBar"
	var stack := VBoxContainer.new()
	stack.name = "Stack"
	for label_name: String in ["AmmoLabel", "WeaponLabel", "ProgressLabel", "StatusLabel"]:
		var label := Label.new()
		label.name = label_name
		stack.add_child(label)
	top.add_child(stack)
	hud.add_child(top)
	var pause := PanelContainer.new()
	pause.name = "PausePanel"
	var pause_stack := VBoxContainer.new()
	pause_stack.name = "Stack"
	for button_name: String in ["Resume", "ExitToMenu", "Quit"]:
		var button := Button.new()
		button.name = button_name
		pause_stack.add_child(button)
	pause.add_child(pause_stack)
	hud.add_child(pause)
	var boss_bar := ProgressBar.new()
	boss_bar.name = "BossHealthBar"
	boss_bar.visible = false
	hud.add_child(boss_bar)
	add_child_autofree(hud)
	return hud

func test_road_runs_down_the_center_of_the_trail() -> void:
	_make_trail()
	var road: Node2D = trail.get_node("Road") as Node2D
	assert_not_null(road)
	assert_eq(float(road.get("center_y")), 96.0)
	assert_gt(float(road.get("width")), 200.0)
	assert_gt(float(road.get("length")), TrailProgress.boss_gate_x())

func test_sneklets_stay_hidden_until_their_screen() -> void:
	_make_trail()
	var sneklet: Node2D = trail.get_node("DepthSorted/SnekletA") as Node2D
	var rider: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	assert_false(sneklet.visible, "snakes should not be on screen at the start")
	rider.global_position.x = 1400.0
	sneklet._process(0.1)
	assert_true(sneklet.visible)
	assert_true(sneklet.active)

func test_shots_hit_the_nearest_lane_reachable_target() -> void:
	watch_signals(EventBus)
	_make_trail()
	var shooting: Node2D = trail.get_node("ShootingComponent") as Node2D
	watch_signals(shooting)
	var rat: Node2D = trail.get_node("DepthSorted/SandRatA") as Node2D
	rat.set("health", 10)
	shooting.fire_hitscan()
	assert_eq(shooting.get("shots_fired"), 1)
	assert_eq(shooting.get("hits_landed"), 1)
	assert_not_null(shooting.get("last_popup"), "hit should spawn floating DamagePopup2D")
	assert_signal_emitted(EventBus, "damage_dealt")
	assert_signal_emitted(shooting, "target_hit")
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	assert_true(skully.call("try_dodge", 1.0, 0))
	assert_true(skully.call("is_dodging"))
	assert_eq(skully.call("apply_damage", 10), 0, "Skully must be invulnerable during quick-draw dodge")

func test_gun_tiers_change_firing_cadence() -> void:
	_make_trail()
	var gun: Node = trail.get_node("DepthSorted/Skully/Revolver")
	gun.set_tier(WeaponUpgrades.TIER_GATLING)
	assert_eq(gun.tier, WeaponUpgrades.TIER_GATLING)
	assert_true(gun.try_fire())
	assert_false(gun.try_fire(), "the Gatling must respect its fire interval")
	gun._physics_process(0.1)
	assert_true(gun.try_fire())

func test_upgrade_controller_unlocks_only_after_snek() -> void:
	watch_signals(EventBus)
	var controller: Node = UpgradeScript.new()
	add_child_autofree(controller)
	assert_eq(controller.last_tier, WeaponUpgrades.TIER_PISTOL)
	GameState.set_level(2)
	assert_eq(controller.last_tier, WeaponUpgrades.TIER_RIFLE)
	GameState.note_screen_cleared()
	GameState.note_screen_cleared()
	assert_eq(controller.last_tier, WeaponUpgrades.TIER_GATLING)
	assert_signal_emitted(EventBus, "weapon_tier_changed")

func test_five_cleared_screens_reveal_snek() -> void:
	watch_signals(EventBus)
	_make_trail()
	var director: Node = trail.get_node("TrailDirector")
	director._collect_enemies()
	var rider: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	for screen: int in range(TrailProgress.SCREENS_TO_BOSS):
		for enemy: Node in get_tree().get_nodes_in_group("screen_enemy"):
			if int(enemy.get("screen_index")) == screen:
				enemy.defeated.emit(StringName(enemy.get("enemy_id")))
		rider.global_position.x = TrailProgress.screen_end_x(screen)
		director._process(0.0)
	assert_eq(director.cleared_screens, TrailProgress.SCREENS_TO_BOSS)
	assert_eq(GameState.cleared_in_level, TrailProgress.SCREENS_TO_BOSS)
	assert_true(director.boss_is_revealed)
	assert_true(boss.visible)
	assert_signal_emitted(EventBus, "boss_ready")

func test_hud_shows_ammo_and_can_pause_and_exit() -> void:
	watch_signals(EventBus)
	var hud: CanvasLayer = _make_hud()
	var ammo_label: Label = hud.get_node("TopBar/Stack/AmmoLabel") as Label
	assert_eq(ammo_label.text, "AMMO  6 / 12")
	EventBus.chambers_changed.emit(4, 6)
	assert_eq(ammo_label.text, "AMMO  4 / 12")
	assert_true(hud.visible)
	hud.toggle_pause()
	assert_true(hud.is_paused())
	assert_true((hud.get_node("PausePanel") as PanelContainer).visible)
	var resume_button: Button = hud.get_node("PausePanel/Stack/Resume") as Button
	assert_not_null(resume_button, "the authored pause panel nests buttons in Stack")
	resume_button.pressed.emit()
	assert_false(hud.is_paused())
	GameState.set_level(2)
	GameState.apply_damage(5)
	SceneDirector.is_transitioning = true
	var exit_button: Button = hud.get_node("PausePanel/Stack/ExitToMenu") as Button
	assert_not_null(exit_button, "the authored pause panel nests buttons in Stack")
	exit_button.pressed.emit()
	assert_eq(GameState.level, GameState.DEFAULT_LEVEL)
	assert_false(hud.is_paused())
	SceneDirector.is_transitioning = false

func test_sky_swaps_sun_for_moon_and_draws_a_horizon() -> void:
	_make_trail()
	var sky: Node2D = trail.get_node("Sky/SkyView") as Node2D
	sky.set("use_fixed_hour", true)
	sky.set("fixed_hour", 12.0)
	sky.refresh()
	assert_eq(sky.body(), Celestial.BODY_SUN)
	assert_gt(sky.horizon_y(), 100.0)
	assert_gt(sky.body_position().y, 0.0)
	sky.set("fixed_hour", 1.0)
	sky.refresh()
	assert_eq(sky.body(), Celestial.BODY_MOON)

func test_weather_can_be_rain_lightning_or_heat() -> void:
	watch_signals(EventBus)
	_make_trail()
	var weather: Node2D = trail.get_node("Weather/WeatherView") as Node2D
	weather.set("use_fixed_weather", true)
	for kind: StringName in [Weather.WEATHER_RAIN, Weather.WEATHER_LIGHTNING, Weather.WEATHER_HEAT]:
		weather.set("fixed_weather", kind)
		weather.refresh()
		assert_eq(weather.get("weather"), kind)
	assert_signal_emitted(EventBus, "weather_changed")

func test_level_two_features_the_ghost_rat_hooch() -> void:
	var level_two: Node = LevelTwoScene.instantiate()
	add_child_autofree(level_two)
	var boss: Node2D = level_two.get_node("DepthSorted/Hooch") as Node2D
	assert_not_null(boss)
	assert_eq(boss.get("boss_id"), StringName("boss.hooch"))
	assert_eq(boss.get("display_name"), "HOOCH")
	assert_false(boss.visible)
	boss.reveal()
	assert_true(boss.visible)
	var director: Node = level_two.get_node("TrailDirector")
	assert_eq(director.total_screens, 3)
	assert_eq(director.next_scene_key, StringName("level_03"))

func test_levels_three_four_five_have_themed_bosses_and_scenery() -> void:
	var specs: Array[Dictionary] = [
		{
			"path": "res://scenes/trail/segments/level_03.tscn",
			"boss_node": "DepthSorted/Ironjaw",
			"boss_id": &"boss.ironjaw",
			"next": &"level_04",
		},
		{
			"path": "res://scenes/trail/segments/level_04.tscn",
			"boss_node": "DepthSorted/ElVesper",
			"boss_id": &"boss.el_vesper",
			"next": &"level_05",
		},
		{
			"path": "res://scenes/trail/segments/level_05.tscn",
			"boss_node": "DepthSorted/PaleMarshal",
			"boss_id": &"boss.pale_marshal",
			"next": &"level_06",
		},
	]
	for spec: Dictionary in specs:
		var packed: PackedScene = load(String(spec["path"])) as PackedScene
		var lvl: Node = packed.instantiate()
		add_child_autofree(lvl)
		var boss: Node2D = lvl.get_node(String(spec["boss_node"])) as Node2D
		assert_not_null(boss)
		assert_eq(boss.get("boss_id"), spec["boss_id"])
		assert_false(boss.visible)
		var director: Node = lvl.get_node("TrailDirector")
		assert_eq(director.next_scene_key, spec["next"])
		var scenery: Node = lvl.get_node_or_null("DesertScenery")
		assert_not_null(scenery)
		assert_gt(int(scenery.get("prop_count")), 0)

func test_visible_bullet_and_skully_animations() -> void:
	_make_trail()
	var shooting: Node2D = trail.get_node("ShootingComponent") as Node2D
	shooting.fire_hitscan()
	var bullet: Bullet2D = shooting.get("last_bullet") as Bullet2D
	assert_not_null(bullet, "firing must spawn a visible Bullet2D projectile")
	assert_eq(bullet.caliber, BulletRules.CALIBER_REVOLVER)
	var casing: ShellCasing2D = shooting.get("last_casing") as ShellCasing2D
	assert_not_null(casing, "firing a firearm must eject a brass ShellCasing2D")
	assert_eq(casing.casing_kind, BulletRules.CASING_BRASS)
	var start_x: float = bullet.global_position.x
	bullet._process(0.05)
	assert_gt(bullet.global_position.x, start_x, "bullet must fly forward toward target")
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	var anim: SkullyAnimator = skully.get_node("SkullyAnimator") as SkullyAnimator
	assert_not_null(anim)
	anim.update_motion(Vector2.ZERO, 0.016)
	assert_eq(anim.current_anim, &"idle")
	anim.update_motion(Vector2(200.0, 0.0), 0.016)
	assert_eq(anim.current_anim, &"walk")
	EventBus.revolver_fired.emit(5)
	assert_eq(anim.current_anim, &"shoot")
	EventBus.revolver_reload_started.emit(1)
	assert_eq(anim.current_anim, &"reload")
	EventBus.revolver_reload_finished.emit(1)
	assert_eq(anim.current_anim, &"idle")

func test_snake_poses_and_macaroni_eats_nearby_mouse() -> void:
	_make_trail()
	var sneklet: Node2D = trail.get_node("DepthSorted/SnekletA") as Node2D
	var snek_anim: SnakeAnimator = sneklet.get_node("SnakeAnimator") as SnakeAnimator
	assert_not_null(snek_anim)
	assert_eq(snek_anim.current_pose, &"slither")
	snek_anim.sync_wanderer_state(&"telegraph", 0.016)
	assert_eq(snek_anim.current_pose, &"coil")
	snek_anim.sync_wanderer_state(&"attack", 0.016)
	assert_eq(snek_anim.current_pose, &"strike")

	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	var boss_anim: SnakeAnimator = boss.get_node("SnakeAnimator") as SnakeAnimator
	assert_not_null(boss_anim)
	assert_eq(boss_anim.current_pose, &"coil")
	boss_anim.sync_boss_phase(&"burrow")
	assert_eq(boss_anim.current_pose, &"burrow")

	var mac: CharacterBody2D = trail.get_node("DepthSorted/Macaroni") as CharacterBody2D
	var mac_anim: MacaroniAnimator = mac.get_node("MacaroniAnimator") as MacaroniAnimator
	assert_not_null(mac_anim)
	var rat: Node2D = trail.get_node("DepthSorted/SandRatA") as Node2D
	watch_signals(mac)
	mac.global_position = rat.global_position + Vector2(10.0, 0.0)
	mac._physics_process(0.016)
	assert_signal_emitted_with_parameters(mac, "ate_mouse", [&"enemy.sand_rat"])
	assert_eq(int(mac.get("mice_eaten")), 1)
	assert_eq(mac_anim.current_anim, &"pounce_eat")

func test_defeating_snek_requests_legal_transition_to_level_two() -> void:
	watch_signals(SceneDirector)
	_make_trail()
	var director: Node = trail.get_node("TrailDirector")
	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	director.reveal_boss()
	assert_true(SceneRoute.can_transition(&"trail_01", director.next_scene_key))
	boss.apply_damage(100)
	assert_signal_emitted_with_parameters(SceneDirector, "transition_started", [&"level_02"])
	assert_signal_not_emitted(SceneDirector, "transition_rejected")
	assert_eq(GameState.level, 2)
	SceneDirector.is_transitioning = false

func test_bosses_fight_back_with_telegraph_and_dodge_counterplay() -> void:
	_make_trail()
	var director: Node = trail.get_node("TrailDirector")
	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	director.reveal_boss()
	# Out of range at trail start: no attack.
	assert_false(boss.call("try_start_attack"))
	# Step into range (one lane up from the boss, adjacent = interactable).
	skully.global_position = boss.global_position + Vector2(-200.0, -96.0)
	assert_true(boss.call("try_start_attack"))
	assert_true(bool(boss.get("is_telegraphing")))
	boss.call("_process", 0.2)
	assert_eq(GameState.health, 100, "telegraph must warn before damage lands")
	boss.call("_process", 1.0)
	assert_false(bool(boss.get("is_telegraphing")))
	assert_eq(GameState.health, 84, "coil-phase Snek strike deals its authored 16 damage")
	# Cooldown blocks an instant re-attack.
	assert_false(boss.call("try_start_attack"))
	# A quick-draw dodge through the telegraphed strike negates it.
	boss.set("_attack_cooldown_remaining", 0.0)
	assert_true(boss.call("try_start_attack"))
	assert_true(bool(skully.call("try_dodge", 1.0, 0)))
	boss.call("_process", 1.0)
	assert_eq(GameState.health, 84, "dodging through a boss strike negates its damage")
	# Two lanes away is never reachable, even point blank.
	boss.set("_attack_cooldown_remaining", 0.0)
	skully.global_position = boss.global_position + Vector2(-120.0, -192.0)
	assert_false(boss.call("try_start_attack"))


func test_boss_health_bar_tracks_damage_live() -> void:
	_make_trail()
	var hud: CanvasLayer = _make_hud()
	var bar: ProgressBar = hud.get_node("BossHealthBar") as ProgressBar
	var director: Node = trail.get_node("TrailDirector")
	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	assert_false(bar.visible)
	director.reveal_boss()
	assert_true(bar.visible)
	assert_almost_eq(bar.value, 100.0, 0.1)
	boss.apply_damage(4)
	assert_almost_eq(bar.value, 75.0, 0.1, "16 HP boss at 12 HP must read 75%")
	boss.apply_damage(4)
	assert_almost_eq(bar.value, 50.0, 0.1)
	# Non-boss damage must not move the bar.
	var rat: Node2D = trail.get_node("DepthSorted/SandRatA") as Node2D
	rat.apply_damage(1)
	assert_almost_eq(bar.value, 50.0, 0.1)
	boss.apply_damage(100)
	assert_false(bar.visible, "boss defeat hides the bar")
	assert_almost_eq(bar.value, 0.0, 0.1)


func test_death_costs_bounty_resets_boss_and_respawns() -> void:
	_make_trail()
	var director: Node = trail.get_node("TrailDirector")
	var boss: Node2D = trail.get_node("DepthSorted/Snek") as Node2D
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	# TrailDirector stamped this trail as the checkpoint on entry.
	assert_eq(GameState.checkpoint, &"trail_01")
	GameState.add_bounty(100)
	director.reveal_boss()
	boss.apply_damage(8)
	assert_eq(int(boss.get("health")), 8)
	# A lethal hit respawns instead of leaving Skully at 0 HP...
	skully.apply_damage(200)
	assert_eq(GameState.health, GameState.max_health)
	# ...at DeathRules cost: 25% of the carried bounty, counted.
	assert_eq(GameState.bounty, 75)
	assert_eq(GameState.deaths, 1)
	# The boss encounter resets to full and hides while the gate re-locks.
	assert_eq(int(boss.get("health")), 16)
	assert_false(bool(boss.get("revealed")))
	assert_false(bool(boss.get("visible")))
	# With screens already cleared, the next director tick re-reveals it.
	director.set("cleared_screens", 5)
	director.call("_process", 0.016)
	assert_true(bool(boss.get("revealed")))


func test_player_damage_and_death_reach_hud_and_audio() -> void:
	_make_trail()
	var hud: CanvasLayer = _make_hud()
	var status_label: Label = hud.get_node("TopBar/Stack/StatusLabel") as Label
	var audio := AudioDirector.new()
	add_child_autofree(audio)
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	watch_signals(EventBus)
	skully.call("apply_damage", 10)
	assert_signal_emitted_with_parameters(EventBus, "player_damaged", [10, 90])
	assert_eq(audio.last_sfx_cue, &"hit_impact")
	skully.call("apply_damage", 500)
	assert_signal_emitted(EventBus, "player_died")
	assert_eq(get_signal_emit_count(EventBus, "player_died"), 1)
	assert_string_contains(status_label.text, "SKULLY DOWN")
	# Clearing the next screen (or a reset) puts the boss status back.
	EventBus.screen_cleared.emit(1, 5)
	assert_string_not_contains(status_label.text, "SKULLY DOWN")


func test_aim_up_aims_one_lane_up() -> void:
	_make_trail()
	var shooting: Node2D = trail.get_node("ShootingComponent") as Node2D
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	skully.global_position = Vector2(220.0, 96.0)
	var low_rat: Node2D = trail.get_node("DepthSorted/SandRatA") as Node2D
	var high_rat: Node2D = trail.get_node("DepthSorted/SandRatB") as Node2D
	for pair: Array in [[low_rat, 420.0, 192.0], [high_rat, 620.0, 0.0]]:
		var rat: Node2D = pair[0] as Node2D
		rat.set("patrol_width", 0.0)
		rat.set("_origin_x", float(pair[1]))
		rat.global_position = Vector2(float(pair[1]), float(pair[2]))
		rat.set("active", true)
		rat.visible = true
		rat.set("health", 50)
	# Unaimed: the nearest interactable varmint (low lane) takes the shot.
	shooting.fire_hitscan()
	assert_lt(int(low_rat.get("health")), 50)
	assert_eq(int(high_rat.get("health")), 50)
	# Holding aim_up: the lane-two-away low rat is fenced off, high rat hit.
	Input.action_press(&"aim_up")
	shooting.fire_hitscan()
	Input.action_release(&"aim_up")
	assert_lt(int(high_rat.get("health")), 50, "aim_up must retarget one lane up")


func test_hud_pause_sound_toggle_persists_mute() -> void:
	var hud: CanvasLayer = _make_hud()
	var store := SettingsStore.new("user://test_hud_settings_tmp.json")
	store.delete_settings()
	hud.set("_settings_store", store)
	hud.call("_refresh_sound_toggle")
	var toggle: Button = hud.get_node("PausePanel/Stack/SoundToggle") as Button
	assert_not_null(toggle)
	assert_eq(toggle.text, "SOUND: ON")
	hud.call("_toggle_sound")
	assert_true(store.is_muted())
	assert_eq(toggle.text, "SOUND: OFF")
	hud.call("_toggle_sound")
	assert_false(store.is_muted())
	store.delete_settings()
	# Leave buses neutral for later tests that emit settings changes.
	EventBus.settings_changed.emit(SettingsRules.default_settings())


func test_game_state_reset_broadcasts_event_bus_and_resets_hud() -> void:
	watch_signals(EventBus)
	var hud: CanvasLayer = _make_hud()
	EventBus.chambers_changed.emit(1, 6)
	var ammo_label: Label = hud.get_node("TopBar/Stack/AmmoLabel") as Label
	assert_eq(ammo_label.text, "AMMO  1 / 12")
	GameState.reset()
	assert_signal_emitted(EventBus, "state_reset")
	assert_eq(ammo_label.text, "AMMO  6 / 12")

func test_shooting_resolves_damage_through_damage_math() -> void:
	_make_trail()
	var shooting: Node2D = trail.get_node("ShootingComponent") as Node2D
	shooting.set("damage", 10)
	shooting.set("stance_multiplier", 1.5)
	var rat: Node2D = trail.get_node("DepthSorted/SandRatA") as Node2D
	rat.set("health", 50)
	shooting.fire_hitscan()
	var expected: int = 50 - DamageMath.resolve(10, 1.5, false, 0, 0.0, false)
	assert_eq(int(rat.get("health")), expected)
