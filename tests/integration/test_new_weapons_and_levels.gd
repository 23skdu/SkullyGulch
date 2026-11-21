extends GutTest

## Integration tests for new weapons, ordnance, tequila drunkenness,
## Zagreus the flaming cat, and Levels 6 & 7.

const RevolverComponentScript = preload("res://scripts/components/revolver_component.gd")
const PickupScript = preload("res://scripts/actors/pickup.gd")
const DailyHighScoreStoreScript = preload("res://scripts/world/daily_high_score_store.gd")
const Level06Scene: PackedScene = preload("res://scenes/trail/segments/level_06.tscn")
const Level07Scene: PackedScene = preload("res://scenes/trail/segments/level_07.tscn")
const Level08Scene: PackedScene = preload("res://scenes/trail/segments/level_08.tscn")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	assert_no_new_orphans()


func test_weapon_switching_infinite_melee_and_separate_shotgun_shells() -> void:
	var gun: Node = RevolverComponentScript.new()
	add_child_autofree(gun)

	# Level 1 starts with Peacemaker + Big Bowie Knife, and 18 total bullets (6 + 12)
	assert_eq(gun.tier, WeaponUpgrades.TIER_PISTOL)
	assert_eq(gun.chambers() + GameState.ammo, 18)

	# Switch to Big Bowie Knife (infinite ammo)
	assert_eq(gun.cycle_weapon(1), WeaponUpgrades.TIER_BOWIE)
	for _i in range(5):
		gun._cooldown = 0.0
		assert_true(gun.try_fire())
	assert_eq(GameState.ammo, 12)

	# Level 2 unlocks Bullwhip (infinite ammo)
	GameState.set_level(2)
	gun.set_tier(WeaponUpgrades.TIER_BULLWHIP)
	for _i in range(5):
		gun._cooldown = 0.0
		assert_true(gun.try_fire())
	assert_eq(GameState.ammo, 12)

	# Level 4 unlocks 8-shot Double-Barrel Shotgun using separate shotgun shells
	GameState.set_level(4)
	gun.set_tier(WeaponUpgrades.TIER_SHOTGUN)
	assert_eq(gun.chambers(), 8)
	for _i in range(8):
		assert_true(gun.try_fire())
	assert_eq(gun.chambers(), 0)
	# Cannot reload shotgun from regular bullets when shells == 0
	assert_false(gun.try_reload())
	# Collect shotgun shells and reload
	GameState.add_shotgun_shells(8)
	assert_true(gun.try_reload())
	gun.advance(Revolver.RELOAD_DURATION)
	assert_eq(gun.chambers(), 8)
	assert_eq(GameState.shotgun_shells, 0)
	assert_eq(GameState.ammo, 12)


func test_ordnance_dynamite_knives_and_turd_crafting() -> void:
	var host := Node2D.new()
	add_child_autofree(host)
	var ordnance := OrdnanceComponent.new()
	ordnance.target_parent_path = NodePath("..")
	host.add_child(ordnance)

	var start_dyn: int = GameState.dynamite
	assert_true(ordnance.try_throw_dynamite())
	assert_eq(GameState.dynamite, start_dyn - 1)
	assert_not_null(ordnance.last_dynamite)

	var start_knives: int = GameState.knives
	assert_true(ordnance.try_throw_knife())
	assert_eq(GameState.knives, start_knives - 1)
	assert_not_null(ordnance.last_knife)

	# Collect Zagreus's flaming turds and craft dynamite
	GameState.add_flaming_turds(2)
	var before_dyn: int = GameState.dynamite
	assert_eq(ordnance.try_craft_dynamite(), 1)
	assert_eq(GameState.dynamite, before_dyn + 1)
	assert_eq(GameState.flaming_turds, 0)


func test_tequila_heals_and_causes_60s_drunk_state() -> void:
	GameState.apply_damage(60)
	for _i in range(3):
		var bottle := Area2D.new()
		bottle.set_script(PickupScript)
		bottle.kind = LootRules.KIND_TEQUILA
		bottle.amount = 1
		add_child_autofree(bottle)
		assert_true(bottle.collect())
	assert_eq(GameState.health, GameState.max_health)
	assert_true(GameState.is_drunk())
	assert_almost_eq(GameState.drunk_timer, 60.0, 0.05)


func test_zagreus_drops_flaming_turds_and_retaliates_when_shot() -> void:
	var host := Node2D.new()
	add_child_autofree(host)
	var skully := Node2D.new()
	skully.name = "Skully"
	skully.position = Vector2(200, 96)
	host.add_child(skully)

	var zag := ZagreusCat.new()
	zag.position = Vector2(360, 96)
	host.add_child(zag)

	var turd: Area2D = zag.drop_flaming_turd()
	assert_not_null(turd)
	assert_true(turd.collect())
	assert_eq(GameState.flaming_turds, 1)

	# Shooting Zagreus makes him mad and hurl a flaming turd for damage!
	var hp_before: int = GameState.health
	assert_true(zag.take_hit(4))
	assert_true(zag.is_mad)
	zag._physics_process(0.6)
	assert_eq(GameState.health, hp_before - ZagreusRules.TURD_THROW_DAMAGE)


func test_levels_six_and_seven_instantiate_cleanly() -> void:
	var lvl6: Node = Level06Scene.instantiate()
	add_child_autofree(lvl6)
	assert_not_null(lvl6.get_node_or_null("DepthSorted/BigRed"))
	assert_not_null(lvl6.get_node_or_null("DepthSorted/ShellsPickupA"))
	assert_not_null(lvl6.get_node_or_null("DepthSorted/TequilaPickupA"))

	var lvl7: Node = Level07Scene.instantiate()
	add_child_autofree(lvl7)
	assert_not_null(lvl7.get_node_or_null("DepthSorted/SunlessWarden"))
	assert_not_null(lvl7.get_node_or_null("DepthSorted/ShellsPickupA"))
	assert_not_null(lvl7.get_node_or_null("DepthSorted/TequilaPickupA"))

	var lvl8: Node = Level08Scene.instantiate()
	add_child_autofree(lvl8)
	assert_not_null(lvl8.get_node_or_null("DepthSorted/ObsidianKing"))
	assert_not_null(lvl8.get_node_or_null("DepthSorted/ShellsPickupA"))
	assert_not_null(lvl8.get_node_or_null("DepthSorted/TequilaPickupA"))


func test_phase9_gaps_resolved() -> void:
	# Gap 1 & 2: Levels 2-5 have roadside pickups using canonical scenes/pickups/pickup.tscn
	for path: String in [
		"res://scenes/trail/segments/level_02.tscn",
		"res://scenes/trail/segments/level_03.tscn",
		"res://scenes/trail/segments/level_04.tscn",
		"res://scenes/trail/segments/level_05.tscn",
	]:
		var packed: PackedScene = load(path) as PackedScene
		var lvl: Node = packed.instantiate()
		add_child_autofree(lvl)
		assert_not_null(lvl.get_node_or_null("DepthSorted/RoadsideShellsA"), path)
		assert_not_null(lvl.get_node_or_null("DepthSorted/RoadsideTequilaA"), path)
		assert_not_null(lvl.get_node_or_null("DepthSorted/RoadsideBulletsA"), path)

	# Gap 3: Tequila gulp SFX wired through EventBus -> AudioDirector
	var audio := AudioDirector.new()
	add_child_autofree(audio)
	EventBus.tequila_drunk.emit(false)
	assert_eq(audio.last_sfx_cue, &"tequila_gulp")

	# Gap 4: CylinderWidget switches into infinite_mode for Bowie Knife / Bullwhip
	var cyl := CylinderWidget.new()
	add_child_autofree(cyl)
	EventBus.weapon_tier_changed.emit(WeaponUpgrades.TIER_BOWIE)
	assert_true(cyl.infinite_mode)
	EventBus.weapon_tier_changed.emit(WeaponUpgrades.TIER_PISTOL)
	assert_false(cyl.infinite_mode)

	# Gap 6: TouchControls exposes all 5 action buttons
	var touch := TouchControls.new()
	touch.force_visible = true
	add_child_autofree(touch)
	assert_eq(touch.action_buttons.size(), 5)


func test_every_scene_has_unique_music_track() -> void:
	var audio := AudioDirector.new()
	add_child_autofree(audio)
	var seen_paths: Dictionary = {}
	for key: StringName in SceneRoute.all_keys():
		if key == &"boot":
			continue
		var path: String = audio.play_music_for_scene(key)
		assert_false(path.is_empty(), "scene %s must have a music track" % key)
		assert_false(seen_paths.has(path), "duplicate music track %s on %s" % [path, key])
		assert_true(ResourceLoader.exists(path), "missing music file %s" % path)
		seen_paths[path] = key
	assert_eq(seen_paths.size(), SceneRoute.all_keys().size() - 1)


func test_skully_hat_moves_when_storming_or_windy() -> void:
	var host := Node2D.new()
	add_child_autofree(host)
	var anim := SkullyAnimator.new()
	host.add_child(anim)
	anim.update_motion(Vector2.ZERO, 0.1)
	assert_eq(anim.hat_flutter_angle, 0.0)
	EventBus.weather_changed.emit(Weather.WEATHER_LIGHTNING)
	anim.update_motion(Vector2.ZERO, 0.12)
	assert_true(anim.is_windy_or_storming())
	assert_ne(anim.hat_flutter_angle, 0.0)
	assert_ne(anim.hat_flutter_offset, Vector2.ZERO)


func test_daily_high_score_store_persists_and_rolls_over() -> void:
	var tmp_path: String = "user://test_daily_scores_tmp.json"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	var store: RefCounted = DailyHighScoreStoreScript.new(tmp_path)
	var day1: String = "2026-11-19"
	var day2: String = "2026-11-20"
	assert_eq(int(store.call("best_today", day1)), 0)
	store.call("submit", 125, 2, day1)
	store.call("submit", 260, 4, day1)
	assert_eq(int(store.call("best_today", day1)), 260)
	assert_true(String(store.call("banner_text", day1)).contains("$260"))
	assert_eq(int(store.call("best_today", day2)), 0)
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func test_macaroni_zagreus_playfight_noises_and_character_cast_shadows() -> void:
	var lvl6: Node = Level06Scene.instantiate()
	add_child_autofree(lvl6)
	var skully: Node = lvl6.get_node("DepthSorted/Skully")
	var mac: Node = lvl6.get_node("DepthSorted/Macaroni")
	var enemy: Node = lvl6.get_node("DepthSorted/ObsidianRattlerA")
	var boss: Node = lvl6.get_node("DepthSorted/BigRed")

	# All characters cast 3D-grounded shadows
	for actor: Node in [skully, mac, enemy, boss]:
		assert_not_null(actor.get_node_or_null("BaseShadow"), "missing BaseShadow on %s" % actor.name)
	var shadow: BaseShadow = skully.get_node("BaseShadow") as BaseShadow
	EventBus.day_phase_changed.emit(&"dusk", 18.5)
	assert_gt(shadow.sun_stretch, 1.0)

	# Macaroni has 5 distinct noise paths loaded
	assert_eq(mac._noise_streams.size(), 5)

	# Zagreus & Macaroni playfight when close without harming Skully
	var zag := ZagreusCat.new()
	zag.position = (mac as Node2D).position + Vector2(30.0, 0.0)
	lvl6.get_node("DepthSorted").add_child(zag)
	var hp_before: int = GameState.health
	assert_true(zag.begin_playfight(mac as Node2D))
	assert_true(zag.is_playfighting)
	assert_true(mac.is_playfighting)
	assert_eq(GameState.health, hp_before)
