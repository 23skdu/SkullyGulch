extends Node2D

## A lane-bound wandering monster (desert rat, hatchling Snek, Grave Hound, etc.).
## Supports data-driven EnemyData resources and optional HealthComponent / LootComponent.

signal defeated(enemy_id: StringName)

@export var data: EnemyData
@export var enemy_id: StringName = &"enemy.sand_rat"
@export var max_health: int = 1
@export var armor: int = 0
@export var resist_percent: float = 0.0
@export var bounty_reward: int = 2
@export var screen_index: int = 0
@export var activation_x: float = -1.0
@export var leader_path: NodePath = NodePath("../Skully")
@export var patrol_width: float = 120.0
@export var speed: float = 42.0
@export var seed_value: int = 7

var health: int = 1
var active: bool = true
var ai_state: StringName = &"patrol"

var _leader: Node2D = null
var _origin_x: float = 0.0
var _phase: float = 0.0
var _attack_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _health_comp: HealthComponent = null
var _hitbox_comp: HitboxComponent = null
var _loot_comp: LootComponent = null
var _snake_anim: SnakeAnimator = null

func _ready() -> void:
	_apply_data()
	health = max_health
	if enemy_id == &"enemy.sneklet":
		_snake_anim = get_node_or_null("SnakeAnimator") as SnakeAnimator
		if _snake_anim == null:
			_snake_anim = SnakeAnimator.new()
			_snake_anim.name = "SnakeAnimator"
			_snake_anim.is_boss = false
			add_child(_snake_anim)
	if get_node_or_null("BaseShadow") == null:
		var shadow := BaseShadow.new()
		shadow.name = "BaseShadow"
		shadow.position = Vector2(0.0, 24.0)
		shadow.radius_x = 28.0
		shadow.radius_y = 10.0
		add_child(shadow)
	_health_comp = get_node_or_null("HealthComponent") as HealthComponent
	if _health_comp != null:
		_health_comp.configure(max_health, armor, resist_percent)
	_hitbox_comp = get_node_or_null("HitboxComponent") as HitboxComponent
	if _hitbox_comp != null:
		_hitbox_comp.damage = data.attack_damage if data != null else 8
		_hitbox_comp.active = false
	_loot_comp = get_node_or_null("LootComponent") as LootComponent
	if _loot_comp != null and data != null and data.loot_table is LootTable:
		_loot_comp.loot_table = data.loot_table as LootTable
		_loot_comp.seed_value = seed_value
	active = activation_x < 0.0
	visible = active
	_leader = get_node_or_null(leader_path) as Node2D
	add_to_group("shootable")
	add_to_group("screen_enemy")
	_origin_x = global_position.x
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_phase = rng.randf_range(0.0, TAU)
	z_index = DepthSort.z_index_for_y(global_position.y)

func _apply_data() -> void:
	if data == null:
		return
	enemy_id = data.enemy_id
	max_health = data.max_health
	armor = data.armor
	resist_percent = data.resist_percent
	bounty_reward = data.bounty_reward
	var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null and data.sprite_texture != null:
		sprite.texture = data.sprite_texture
		sprite.scale = data.sprite_scale

func _process(delta: float) -> void:
	if not active:
		if _leader == null or _leader.global_position.x < activation_x:
			return
		active = true
		visible = true
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_update_combat_ai(delta)
	if _snake_anim != null:
		_snake_anim.sync_wanderer_state(ai_state, delta)
	_phase += delta * speed / maxf(patrol_width, 1.0)
	global_position.x = _origin_x + sin(_phase) * patrol_width
	z_index = DepthSort.z_index_for_y(global_position.y)

func _update_combat_ai(delta: float) -> void:
	if _leader == null or not is_instance_valid(_leader):
		ai_state = &"patrol"
		return
	var alert_range: float = data.alert_range if data != null else 320.0
	var attack_range: float = data.attack_range if data != null else 84.0
	var dist_x: float = absf(_leader.global_position.x - global_position.x)
	var same_or_adj: bool = DepthSort.can_interact_lanes(
		lane(), DepthSort.lane_for_y(_leader.global_position.y)
	)
	if ai_state == &"telegraph":
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			ai_state = &"attack"
			_perform_attack()
		return
	if _hitbox_comp != null:
		_hitbox_comp.active = false
	if dist_x <= attack_range and same_or_adj and _attack_timer <= 0.0:
		ai_state = &"telegraph"
		_telegraph_timer = data.telegraph_duration if data != null else 0.35
	elif dist_x <= alert_range:
		ai_state = &"alert"
		if data != null and data.can_change_lanes and not same_or_adj:
			global_position.y = move_toward(
				global_position.y, _leader.global_position.y, delta * speed * 1.1
			)
	else:
		ai_state = &"patrol"

func _perform_attack() -> void:
	_attack_timer = data.attack_cooldown if data != null else 1.4
	if _hitbox_comp != null:
		_hitbox_comp.active = true
	if _leader != null and _leader.has_method("apply_damage"):
		var attack_range: float = data.attack_range if data != null else 84.0
		var dist_x: float = absf(_leader.global_position.x - global_position.x)
		var same_or_adj: bool = DepthSort.can_interact_lanes(
			lane(), DepthSort.lane_for_y(_leader.global_position.y)
		)
		if dist_x <= attack_range * 1.25 and same_or_adj:
			var dmg: int = data.attack_damage if data != null else 8
			_leader.call("apply_damage", dmg)
	ai_state = &"alert"

func lane() -> int:
	return DepthSort.lane_for_y(global_position.y)

func apply_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return
	health = maxi(0, health - amount)
	if _health_comp != null:
		_health_comp.health = health
	EventBus.damage_dealt.emit(amount, self)
	if health > 0:
		return
	if _loot_comp != null and get_parent() != null:
		_loot_comp.roll_and_spawn(get_parent(), global_position, GameState.ammo)
	defeated.emit(enemy_id)
	EventBus.enemy_defeated.emit(enemy_id)
	GameState.add_bounty(bounty_reward)
	queue_free()
