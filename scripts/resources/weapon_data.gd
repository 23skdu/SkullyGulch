class_name WeaponData
extends Resource

## Data-driven weapon specification shared by both 2D crawl and 3D FPS lenses.

@export var weapon_id: StringName = &"peacemaker"
@export var display_name: String = "PEACEMAKER"
@export var tier: int = WeaponUpgrades.TIER_PISTOL
@export var damage: int = 4
@export var fire_interval: float = 0.34
@export var automatic: bool = false
@export var magazine_size: int = Revolver.CAPACITY
@export var reload_duration: float = Revolver.RELOAD_DURATION
@export var spread_degrees: float = 0.0
@export var range_2d: float = 900.0
@export var range_3d: float = 60.0
@export var crit_chance: float = 0.0

