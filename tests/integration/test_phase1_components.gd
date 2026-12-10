extends GutTest

const SkullyPrefab = preload("res://scenes/actors/skully.tscn")
const MacaroniPrefab = preload("res://scenes/actors/macaroni.tscn")
const WandererPrefab = preload("res://scenes/actors/wanderer.tscn")
const BossPrefab = preload("res://scenes/actors/boss.tscn")
const TumbleweedPrefab = preload("res://scenes/actors/tumbleweed.tscn")
const PickupPrefab = preload("res://scenes/pickups/pickup.tscn")

const TEMP_SAVE_PATH: String = "user://test_phase1_save.json"

func before_each() -> void:
	GameState.reset()

func after_each() -> void:
	if FileAccess.file_exists(TEMP_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE_PATH))
	GameState.reset()
	assert_no_new_orphans()

func test_all_resource_tres_files_load() -> void:
	var paths: Array[String] = [
		"res://resources/weapons/peacemaker.tres",
		"res://resources/weapons/repeater_rifle.tres",
		"res://resources/weapons/gatling.tres",
		"res://resources/weapons/double_barrel_shotgun.tres",
		"res://resources/weapons/bullwhip.tres",
		"res://resources/weapons/big_bowie_knife.tres",
		"res://resources/enemies/sand_rat.tres",
		"res://resources/enemies/sneklet.tres",
		"res://resources/enemies/grave_hound.tres",
		"res://resources/enemies/cactus_goolem.tres",
		"res://resources/enemies/dust_devil.tres",
		"res://resources/enemies/gilded_vulture.tres",
		"res://resources/bosses/snek.tres",
		"res://resources/bosses/hooch.tres",
		"res://resources/loot/level1_drops.tres",
		"res://resources/loot/level2_drops.tres",
		"res://resources/loot/boss_drops.tres",
		"res://resources/rooms/trail_01.tres",
		"res://resources/rooms/level_02.tres",
	]
	for path: String in paths:
		var res: Resource = load(path)
		assert_not_null(res, "resource should load: %s" % path)

func test_all_actor_and_pickup_prefabs_instantiate_cleanly() -> void:
	for packed: PackedScene in [
		SkullyPrefab, MacaroniPrefab, WandererPrefab, BossPrefab, TumbleweedPrefab, PickupPrefab
	]:
		var node: Node = packed.instantiate()
		add_child_autofree(node)
		assert_not_null(node)

func test_health_component_applies_damage_math_and_invulnerability() -> void:
	var health := HealthComponent.new()
	health.invulnerability_duration = 0.5
	add_child_autofree(health)
	health.configure(20, 2, 0.5)
	watch_signals(health)
	# DamageMath.resolve(10, 1.0, false, 2, 0.5, false) = round((10 - 2) * 0.5) = 4
	var applied: int = health.apply_damage(10)
	assert_eq(applied, 4)
	assert_eq(health.health, 16)
	assert_true(health.is_invulnerable())
	assert_eq(health.apply_damage(10), 0, "invulnerable actor should ignore follow-up hit")
	health._physics_process(0.6)
	assert_false(health.is_invulnerable())
	assert_signal_emitted(health, "damaged")

func test_pickup_and_loot_component_replenish_game_state() -> void:
	GameState.spend_ammo(8)
	assert_eq(GameState.ammo, 4)
	var loot := LootComponent.new()
	loot.loot_table = load("res://resources/loot/level1_drops.tres") as LootTable
	loot.spawn_pickups = false
	add_child_autofree(loot)
	var rolled: Dictionary = loot.roll_and_spawn(self, Vector2.ZERO, GameState.ammo)
	assert_eq(rolled.get("kind"), LootRules.KIND_AMMO, "low ammo triggers guaranteed ammo drop")
	var pickup: Area2D = PickupPrefab.instantiate() as Area2D
	pickup.set("kind", LootRules.KIND_AMMO)
	pickup.set("amount", 6)
	add_child_autofree(pickup)
	assert_true(pickup.call("collect"))
	assert_eq(GameState.ammo, 10)

func test_save_manager_persists_and_restores_game_state() -> void:
	var mgr := SaveManager.new()
	mgr.save_path = TEMP_SAVE_PATH
	add_child_autofree(mgr)
	GameState.apply_damage(15)
	GameState.add_bounty(35)
	GameState.set_level(2)
	assert_true(mgr.save_game(GameState))
	assert_true(mgr.has_save())
	GameState.reset()
	assert_eq(GameState.health, GameState.DEFAULT_MAX_HEALTH)
	assert_eq(GameState.level, 1)
	assert_true(mgr.load_game(GameState))
	assert_eq(GameState.health, 85)
	assert_eq(GameState.bounty, 35)
	assert_eq(GameState.level, 2)
	assert_true(mgr.delete_save())
	assert_false(mgr.has_save())

func test_boss_prefab_emits_phase_changes_on_damage() -> void:
	watch_signals(EventBus)
	var boss: Node2D = BossPrefab.instantiate() as Node2D
	boss.set("data", load("res://resources/bosses/snek.tres"))
	add_child_autofree(boss)
	boss.call("reveal")
	assert_eq(boss.get("current_phase"), &"coil")
	boss.call("apply_damage", 8)  # 8/16 = 0.5 -> &"lair"
	assert_eq(boss.get("current_phase"), &"lair")
	assert_signal_emitted_with_parameters(EventBus, "snek_phase_changed", [&"lair"])

