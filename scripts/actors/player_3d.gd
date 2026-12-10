class_name Player3D
extends CharacterBody3D

## Compact 3D FPS rig for interior vignettes (mine_shaft, mission_house, snek_lair).
## Shares RevolverComponent, WeaponData, DamageMath, and GameState with the 2D crawl lens.

signal shot_hit_3d(target: Node, damage: int)

@export var weapon_data: WeaponData
@export var move_speed: float = 5.5
@export var range_3d: float = 60.0
@export var damage: int = 4

var camera: Camera3D = null
var shots_fired: int = 0
var weapon_tier: int = WeaponUpgrades.TIER_PISTOL

func _ready() -> void:
	collision_layer = 2  # bit 2: player
	collision_mask = 1   # bit 1: world
	if weapon_data != null:
		range_3d = weapon_data.range_3d
		damage = weapon_data.damage
		weapon_tier = weapon_data.tier
	camera = get_node_or_null("Camera3D") as Camera3D
	EventBus.revolver_fired.connect(_on_revolver_fired)
	EventBus.weapon_tier_changed.connect(_on_weapon_tier_changed)

func _on_weapon_tier_changed(tier: int) -> void:
	weapon_tier = tier

func _physics_process(_delta: float) -> void:
	var forward: float = Input.get_axis(&"lane_down", &"lane_up")
	var strafe: float = Input.get_axis(&"move_left", &"move_right")
	var basis_dir: Vector3 = (transform.basis * Vector3(strafe, 0.0, -forward)).normalized()
	velocity.x = basis_dir.x * move_speed
	velocity.z = basis_dir.z * move_speed
	move_and_slide()

func _on_revolver_fired(_chambers_remaining: int) -> void:
	fire_hitscan_3d()

func fire_hitscan_3d() -> Dictionary:
	shots_fired += 1
	if camera == null:
		return {}
	var world: World3D = get_world_3d()
	if world == null or world.direct_space_state == null:
		return {}
	var from: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_transform.basis.z
	var right: Vector3 = camera.global_transform.basis.x
	var pellets: Array[float] = [-0.08, 0.0, 0.08] if weapon_tier == WeaponUpgrades.TIER_SHOTGUN else [0.0]
	var eff_damage: int = damage
	if weapon_tier == WeaponUpgrades.TIER_BOWIE:
		eff_damage = maxi(damage * 2, 8)
	elif weapon_tier == WeaponUpgrades.TIER_SHOTGUN:
		eff_damage = maxi(damage - 1, 3)
	var first_hit: Dictionary = {}
	for spread_x: float in pellets:
		var dir: Vector3 = (forward + right * spread_x).normalized()
		var to: Vector3 = from + dir * range_3d
		var query := PhysicsRayQueryParameters3D.create(from, to, 4)  # bit 3: enemy
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if first_hit.is_empty() and not hit.is_empty():
			first_hit = hit
		if hit.is_empty():
			continue
		var collider: Object = hit.get("collider", null)
		if collider is Node and (collider as Node).has_method("apply_damage"):
			var resolved: int = DamageMath.resolve(eff_damage, 1.0, false, 0, 0.0, false)
			(collider as Node).call("apply_damage", resolved)
			shot_hit_3d.emit(collider as Node, resolved)
	return first_hit

