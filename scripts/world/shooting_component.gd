extends Node2D

## Hitscan & melee combat resolution for Skully's active weapon:
## - Firearms (Peacemaker, Repeater, Gatling): single bullet hitscan.
## - Double-Barrel Shotgun (8 shots): 3-pellet spread fan.
## - Bullwhip (infinite ammo): mid-range leather whip crack.
## - Big Bowie Knife (infinite ammo): close-range heavy steel slash.
## - Drunk impairment (Tequila): shots scatter wildly off-lane for 60s.
## - Accidentally shooting Zagreus makes him mad and hurl a flaming turd!

signal target_hit(target: Node2D, damage: int)

const BULLWHIP_RANGE: float = 360.0
const BOWIE_RANGE: float = 185.0
const SHOTGUN_SPREAD_Y: Array[float] = [-46.0, 0.0, 46.0]

@export var weapon_data: WeaponData
@export var shooter_path: NodePath = NodePath("../DepthSorted/Skully")
@export var target_parent_path: NodePath = NodePath("../DepthSorted")
@export var range: float = 900.0
@export var damage: int = 4
@export var stance_multiplier: float = 1.0
@export var bullet_speed: float = 1650.0
@export var tracer_lifetime: float = 0.09

var shots_fired: int = 0
var hits_landed: int = 0
var last_bullet: Bullet2D = null
var last_casing: ShellCasing2D = null
var last_popup: DamagePopup2D = null
var weapon_tier: int = WeaponUpgrades.TIER_PISTOL

var _shooter: Node2D = null
var _target_parent: Node = null
var _tracer_from: Vector2 = Vector2.ZERO
var _tracer_to: Vector2 = Vector2.ZERO
var _tracer_timer: float = 0.0
var _tracer_style: int = WeaponUpgrades.TIER_PISTOL
var _elapsed: float = 0.0

func _ready() -> void:
	if weapon_data != null:
		range = weapon_data.range_2d
		damage = weapon_data.damage
	_shooter = get_node_or_null(shooter_path) as Node2D
	_target_parent = get_node_or_null(target_parent_path)
	EventBus.revolver_fired.connect(_on_revolver_fired)
	EventBus.weapon_tier_changed.connect(_on_weapon_tier_changed)
	EventBus.state_reset.connect(_on_state_reset)

func _on_weapon_tier_changed(tier: int) -> void:
	weapon_tier = tier

func _on_state_reset() -> void:
	weapon_tier = WeaponUpgrades.TIER_PISTOL

func _on_revolver_fired(_chambers_remaining: int) -> void:
	fire_hitscan()

func fire_hitscan() -> void:
	shots_fired += 1
	if _shooter == null:
		return
	var from: Vector2 = _shooter.global_position
	var eff_range: float = _effective_range()
	var eff_damage: int = _effective_damage()
	var drunk: bool = GameState.is_drunk()
	var drunk_drift: int = TequilaRules.drunk_lane_drift(_elapsed, shots_fired) if drunk else 0
	var drunk_y: float = TequilaRules.aim_scatter_y(_elapsed, shots_fired) if drunk else 0.0
	# aim_up (Q / gamepad LB) deliberately aims one lane up; combined with
	# (and clamped against) drunk drift so tequila still owns the shot.
	var aim_offset: int = -1 if Input.is_action_pressed(&"aim_up") else 0
	var lane_offset: int = clampi(drunk_drift + aim_offset, -1, 1)
	var aim_y: float = float(aim_offset) * DepthSort.LANE_SPACING

	_tracer_from = from + Vector2(22.0, -6.0)
	_tracer_style = weapon_tier
	_tracer_timer = tracer_lifetime

	if weapon_tier == WeaponUpgrades.TIER_SHOTGUN:
		var pellets: int = WeaponUpgrades.pellet_count_for(weapon_tier)
		for p: int in range(pellets):
			var spread_y: float = SHOTGUN_SPREAD_Y[mini(p, SHOTGUN_SPREAD_Y.size() - 1)] + drunk_y + aim_y
			var lane_off: int = clampi((p - 1) + lane_offset, -2, 2)
			var pellet_from: Vector2 = from + Vector2(0.0, spread_y * 0.35)
			var target: Node2D = _resolve_target(pellet_from, eff_range, lane_off)
			var dest: Vector2 = from + Vector2(eff_range, spread_y)
			if target != null:
				dest = target.global_position
				_apply_hit(target, eff_damage)
			_tracer_to = dest
			_spawn_bullet(_tracer_from, dest)
		_eject_casing(_tracer_from - Vector2(14.0, 2.0))
		queue_redraw()
		return

	var target: Node2D = _resolve_target(from, eff_range, lane_offset)
	var to: Vector2 = from + Vector2(eff_range, drunk_y + aim_y)
	if target != null:
		to = target.global_position
		_apply_hit(target, eff_damage)
	_tracer_to = to
	if WeaponUpgrades.uses_ammo(weapon_tier):
		_spawn_bullet(_tracer_from, _tracer_to)
		_eject_casing(_tracer_from - Vector2(14.0, 2.0))
	queue_redraw()

func _effective_range() -> float:
	if weapon_tier == WeaponUpgrades.TIER_BULLWHIP:
		return BULLWHIP_RANGE
	if weapon_tier == WeaponUpgrades.TIER_BOWIE:
		return BOWIE_RANGE
	return range

func _effective_damage() -> int:
	if weapon_tier == WeaponUpgrades.TIER_BOWIE:
		return maxi(damage * 2, 8)
	if weapon_tier == WeaponUpgrades.TIER_BULLWHIP:
		return maxi(damage, 5)
	if weapon_tier == WeaponUpgrades.TIER_SHOTGUN:
		return maxi(damage - 1, 3)
	return damage

func _resolve_target(from: Vector2, eff_range: float, lane_offset: int) -> Node2D:
	var target: Node2D = null
	if lane_offset == 0:
		target = _find_target_physics(from, eff_range)
	if target == null:
		target = _find_target_lane_group(from, eff_range, lane_offset)
	if target == null:
		target = _find_zagreus_in_line(from, eff_range, lane_offset)
	return target

func _apply_hit(target: Node2D, raw_damage: int) -> void:
	if not target.has_method("apply_damage"):
		return
	var target_armor: int = int(target.get("armor")) if target.get("armor") != null else 0
	var target_resist: float = (
		float(target.get("resist_percent"))
		if target.get("resist_percent") != null
		else 0.0
	)
	var resolved: int = DamageMath.resolve(
		raw_damage, stance_multiplier, false, target_armor, target_resist, false
	)
	target.call("apply_damage", resolved)
	hits_landed += 1
	var popup := DamagePopup2D.new()
	add_child(popup)
	popup.show_damage(target.global_position, resolved)
	last_popup = popup
	target_hit.emit(target, resolved)

func _spawn_bullet(from: Vector2, to: Vector2) -> void:
	var bullet := Bullet2D.new()
	add_child(bullet)
	var spd: float = BulletRules.speed_for(weapon_tier)
	bullet.launch(from, to, spd, weapon_tier)
	last_bullet = bullet

func _eject_casing(origin: Vector2) -> void:
	var kind: StringName = BulletRules.casing_kind_for(weapon_tier)
	if kind == BulletRules.CASING_NONE:
		return
	var casing := ShellCasing2D.new()
	add_child(casing)
	casing.eject(origin, kind, shots_fired)
	last_casing = casing

func _find_target_physics(from: Vector2, eff_range: float) -> Node2D:
	var world: World2D = get_world_2d()
	if world == null:
		return null
	var space: PhysicsDirectSpaceState2D = world.direct_space_state
	if space == null:
		return null
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(eff_range, 0.0), 4)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit.get("collider", null)
	if not (collider is Node):
		return null
	var node: Node = collider as Node
	var actor: Node2D = node as Node2D
	if actor != null and not actor.has_method("apply_damage") and actor.get_parent() is Node2D:
		actor = actor.get_parent() as Node2D
	if actor == null or not actor.visible or not actor.has_method("apply_damage"):
		return null
	if _target_parent != null and actor.get_parent() != _target_parent:
		return null
	if not DepthSort.can_interact_lanes(
		DepthSort.lane_for_y(from.y), DepthSort.lane_for_y(actor.global_position.y)
	):
		return null
	return actor

func _find_target_lane_group(from: Vector2, eff_range: float, lane_offset: int) -> Node2D:
	var best: Node2D = null
	var best_x: float = INF
	var aim_lane: int = clampi(DepthSort.lane_for_y(from.y) + lane_offset, 0, DepthSort.LANE_COUNT - 1)
	for node in get_tree().get_nodes_in_group("shootable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var candidate: Node2D = node as Node2D
		if _target_parent != null and candidate.get_parent() != _target_parent:
			continue
		if not candidate.visible:
			continue
		var offset: float = candidate.global_position.x - from.x
		if offset <= 0.0 or offset > eff_range:
			continue
		if not DepthSort.can_interact_lanes(
			aim_lane, DepthSort.lane_for_y(candidate.global_position.y)
		):
			continue
		if candidate.global_position.x < best_x:
			best_x = candidate.global_position.x
			best = candidate
	return best

func _find_zagreus_in_line(from: Vector2, eff_range: float, lane_offset: int) -> Node2D:
	var aim_lane: int = clampi(DepthSort.lane_for_y(from.y) + lane_offset, 0, DepthSort.LANE_COUNT - 1)
	for node in get_tree().get_nodes_in_group("zagreus"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var cat: Node2D = node as Node2D
		if _target_parent != null and cat.get_parent() != _target_parent:
			continue
		if not cat.visible:
			continue
		var offset: float = cat.global_position.x - from.x
		if offset <= 0.0 or offset > eff_range:
			continue
		if DepthSort.can_interact_lanes(aim_lane, DepthSort.lane_for_y(cat.global_position.y)):
			return cat
	return null

func _process(delta: float) -> void:
	_elapsed += delta
	if _tracer_timer <= 0.0:
		return
	_tracer_timer -= delta
	if _tracer_timer <= 0.0:
		queue_redraw()

func _draw() -> void:
	if _tracer_timer <= 0.0:
		return
	var alpha: float = clampf(_tracer_timer / maxf(tracer_lifetime, 0.001), 0.0, 1.0)
	if _tracer_style == WeaponUpgrades.TIER_BULLWHIP:
		var mid: Vector2 = _tracer_from.lerp(_tracer_to, 0.5) + Vector2(0.0, -28.0)
		draw_line(_tracer_from, mid, Color(0.45, 0.25, 0.12, alpha), 4.0)
		draw_line(mid, _tracer_to, Color(0.55, 0.32, 0.16, alpha), 3.0)
		draw_circle(_tracer_to, 8.0, Color(1.0, 0.92, 0.65, alpha))
	elif _tracer_style == WeaponUpgrades.TIER_BOWIE:
		var slash_center: Vector2 = _tracer_from + Vector2(36.0, 0.0)
		draw_arc(slash_center, 46.0, -1.1, 1.1, 14, Color(0.92, 0.96, 1.0, alpha), 5.0)
		draw_arc(slash_center, 38.0, -0.9, 0.9, 12, Color(0.74, 0.84, 0.95, alpha * 0.7), 3.0)
	else:
		# Realistic firearm muzzle flash + barrel smoke puff (actual bullets fly via Bullet2D)
		var flash_r: float = BulletRules.muzzle_flash_radius(_tracer_style) * alpha
		draw_circle(_tracer_from + Vector2(8.0, -2.0), flash_r * 0.72, Color(0.84, 0.80, 0.72, alpha * 0.32))
		for ray_angle: float in [-0.48, -0.18, 0.0, 0.18, 0.48]:
			var ray_len: float = flash_r * (1.25 if absf(ray_angle) < 0.05 else 0.78)
			draw_line(
				_tracer_from,
				_tracer_from + Vector2(cos(ray_angle), sin(ray_angle)) * ray_len,
				Color(1.0, 0.84, 0.38, alpha * 0.92),
				2.4
			)
		draw_circle(_tracer_from + Vector2(3.0, 0.0), flash_r * 0.34, Color(1.0, 0.96, 0.78, alpha))
