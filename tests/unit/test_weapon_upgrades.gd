extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_upgrades_are_locked_through_level_one() -> void:
	assert_eq(WeaponUpgrades.tier_for_progress(1, 0), WeaponUpgrades.TIER_PISTOL)
	assert_eq(WeaponUpgrades.tier_for_progress(1, 99), WeaponUpgrades.TIER_PISTOL)
	assert_false(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_RIFLE, 1))
	assert_false(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_GATLING, 1))

func test_level_two_unlocks_rifle_then_gatling() -> void:
	assert_eq(WeaponUpgrades.tier_for_progress(2, 0), WeaponUpgrades.TIER_RIFLE)
	assert_eq(WeaponUpgrades.tier_for_progress(2, 1), WeaponUpgrades.TIER_RIFLE)
	assert_eq(WeaponUpgrades.tier_for_progress(2, 2), WeaponUpgrades.TIER_GATLING)
	assert_eq(WeaponUpgrades.tier_for_progress(3, 0), WeaponUpgrades.TIER_GATLING)
	assert_true(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_RIFLE, 2))
	assert_true(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_GATLING, 2))

func test_tier_stats_are_distinct_and_clamped() -> void:
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_PISTOL), "PEACEMAKER")
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_RIFLE), "REPEATER RIFLE")
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_GATLING), "GATLING GUN")
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_SHOTGUN), "DOUBLE-BARREL SHOTGUN")
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_BULLWHIP), "BULLWHIP")
	assert_eq(WeaponUpgrades.name_for(WeaponUpgrades.TIER_BOWIE), "BIG BOWIE KNIFE")
	assert_eq(WeaponUpgrades.name_for(-5), "PEACEMAKER")
	assert_eq(WeaponUpgrades.name_for(99), "BIG BOWIE KNIFE")
	assert_true(WeaponUpgrades.fire_interval_for(WeaponUpgrades.TIER_GATLING)
		< WeaponUpgrades.fire_interval_for(WeaponUpgrades.TIER_RIFLE))
	assert_true(WeaponUpgrades.fire_interval_for(WeaponUpgrades.TIER_RIFLE)
		< WeaponUpgrades.fire_interval_for(WeaponUpgrades.TIER_PISTOL))
	assert_false(WeaponUpgrades.is_automatic(WeaponUpgrades.TIER_PISTOL))
	assert_true(WeaponUpgrades.is_automatic(WeaponUpgrades.TIER_RIFLE))
	assert_true(WeaponUpgrades.is_automatic(WeaponUpgrades.TIER_GATLING))

func test_starting_loadout_switching_shotgun_and_infinite_melee() -> void:
	var lvl1: Array[int] = WeaponUpgrades.unlocked_tiers_for(1, 0)
	assert_eq(lvl1, [WeaponUpgrades.TIER_PISTOL, WeaponUpgrades.TIER_BOWIE])
	assert_eq(WeaponUpgrades.cycle_tier(WeaponUpgrades.TIER_PISTOL, 1, 1, 0), WeaponUpgrades.TIER_BOWIE)
	assert_eq(WeaponUpgrades.cycle_tier(WeaponUpgrades.TIER_BOWIE, 1, 1, 0), WeaponUpgrades.TIER_PISTOL)
	assert_eq(WeaponUpgrades.capacity_for(WeaponUpgrades.TIER_SHOTGUN), 8)
	assert_eq(WeaponUpgrades.pellet_count_for(WeaponUpgrades.TIER_SHOTGUN), 3)
	assert_true(WeaponUpgrades.uses_shells(WeaponUpgrades.TIER_SHOTGUN))
	assert_false(WeaponUpgrades.uses_shells(WeaponUpgrades.TIER_PISTOL))
	assert_false(WeaponUpgrades.uses_ammo(WeaponUpgrades.TIER_BULLWHIP))
	assert_false(WeaponUpgrades.uses_ammo(WeaponUpgrades.TIER_BOWIE))
	assert_true(WeaponUpgrades.uses_ammo(WeaponUpgrades.TIER_PISTOL))
	assert_true(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_BULLWHIP, 2))
	assert_true(WeaponUpgrades.is_unlocked(WeaponUpgrades.TIER_SHOTGUN, 4))
