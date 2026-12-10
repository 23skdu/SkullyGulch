extends GutTest

func after_each() -> void:
	assert_no_new_orphans()

func test_calibers_and_dimensions_by_tier() -> void:
	assert_eq(BulletRules.caliber_for(WeaponUpgrades.TIER_PISTOL), BulletRules.CALIBER_REVOLVER)
	assert_eq(BulletRules.caliber_for(WeaponUpgrades.TIER_RIFLE), BulletRules.CALIBER_RIFLE)
	assert_eq(BulletRules.caliber_for(WeaponUpgrades.TIER_GATLING), BulletRules.CALIBER_GATLING)
	assert_eq(BulletRules.caliber_for(WeaponUpgrades.TIER_SHOTGUN), BulletRules.CALIBER_SHOTGUN)

	assert_gt(BulletRules.length_for(WeaponUpgrades.TIER_GATLING), BulletRules.length_for(WeaponUpgrades.TIER_PISTOL))
	assert_gt(BulletRules.length_for(WeaponUpgrades.TIER_RIFLE), BulletRules.length_for(WeaponUpgrades.TIER_SHOTGUN))
	assert_gt(BulletRules.radius_for(WeaponUpgrades.TIER_GATLING), 0.0)
	assert_gt(BulletRules.radius_for(WeaponUpgrades.TIER_SHOTGUN), 0.0)

func test_speeds_and_muzzle_flash_by_tier() -> void:
	assert_gt(BulletRules.speed_for(WeaponUpgrades.TIER_RIFLE), BulletRules.speed_for(WeaponUpgrades.TIER_PISTOL))
	assert_gt(BulletRules.speed_for(WeaponUpgrades.TIER_GATLING), BulletRules.speed_for(WeaponUpgrades.TIER_RIFLE))
	assert_gt(BulletRules.speed_for(WeaponUpgrades.TIER_PISTOL), BulletRules.speed_for(WeaponUpgrades.TIER_SHOTGUN))

	assert_gt(BulletRules.muzzle_flash_radius(WeaponUpgrades.TIER_SHOTGUN), BulletRules.muzzle_flash_radius(WeaponUpgrades.TIER_PISTOL))
	assert_gt(BulletRules.muzzle_flash_radius(WeaponUpgrades.TIER_GATLING), BulletRules.muzzle_flash_radius(WeaponUpgrades.TIER_RIFLE))

func test_casing_kind_for_each_weapon() -> void:
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_PISTOL), BulletRules.CASING_BRASS)
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_RIFLE), BulletRules.CASING_RIFLE_BRASS)
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_GATLING), BulletRules.CASING_RIFLE_BRASS)
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_SHOTGUN), BulletRules.CASING_SHOTGUN_HULL)
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_BULLWHIP), BulletRules.CASING_NONE)
	assert_eq(BulletRules.casing_kind_for(WeaponUpgrades.TIER_BOWIE), BulletRules.CASING_NONE)
