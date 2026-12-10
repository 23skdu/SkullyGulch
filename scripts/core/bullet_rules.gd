class_name BulletRules
extends RefCounted

## Pure ballistic and visual rules for firearm projectiles and ejected casings.

const CALIBER_REVOLVER: StringName = &"revolver_45"
const CALIBER_RIFLE: StringName = &"rifle_30_30"
const CALIBER_GATLING: StringName = &"gatling_45_70"
const CALIBER_SHOTGUN: StringName = &"shotgun_12g"

const CASING_NONE: StringName = &"none"
const CASING_BRASS: StringName = &"brass"
const CASING_RIFLE_BRASS: StringName = &"rifle_brass"
const CASING_SHOTGUN_HULL: StringName = &"shotgun_hull"


static func caliber_for(tier: int) -> StringName:
	match tier:
		WeaponUpgrades.TIER_RIFLE:
			return CALIBER_RIFLE
		WeaponUpgrades.TIER_GATLING:
			return CALIBER_GATLING
		WeaponUpgrades.TIER_SHOTGUN:
			return CALIBER_SHOTGUN
		_:
			return CALIBER_REVOLVER


static func length_for(tier: int) -> float:
	match tier:
		WeaponUpgrades.TIER_RIFLE:
			return 18.0
		WeaponUpgrades.TIER_GATLING:
			return 20.0
		WeaponUpgrades.TIER_SHOTGUN:
			return 10.0
		_:
			return 14.0


static func radius_for(tier: int) -> float:
	match tier:
		WeaponUpgrades.TIER_RIFLE:
			return 2.6
		WeaponUpgrades.TIER_GATLING:
			return 3.0
		WeaponUpgrades.TIER_SHOTGUN:
			return 2.2
		_:
			return 2.8


static func speed_for(tier: int) -> float:
	match tier:
		WeaponUpgrades.TIER_RIFLE:
			return 2150.0
		WeaponUpgrades.TIER_GATLING:
			return 2250.0
		WeaponUpgrades.TIER_SHOTGUN:
			return 1550.0
		_:
			return 1750.0


static func casing_kind_for(tier: int) -> StringName:
	if not WeaponUpgrades.uses_ammo(tier):
		return CASING_NONE
	if tier == WeaponUpgrades.TIER_SHOTGUN:
		return CASING_SHOTGUN_HULL
	if tier == WeaponUpgrades.TIER_RIFLE or tier == WeaponUpgrades.TIER_GATLING:
		return CASING_RIFLE_BRASS
	return CASING_BRASS


static func muzzle_flash_radius(tier: int) -> float:
	match tier:
		WeaponUpgrades.TIER_SHOTGUN:
			return 24.0
		WeaponUpgrades.TIER_GATLING:
			return 20.0
		WeaponUpgrades.TIER_RIFLE:
			return 17.0
		_:
			return 15.0
