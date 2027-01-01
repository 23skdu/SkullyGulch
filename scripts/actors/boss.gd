extends Node2D

## Shared boss shell: hidden until its screens are cleared, then shootable.
## Level 1 uses Snek; Level 2 uses the giant ghost rat, Hooch.
## Supports BossData resources and multi-phase tracking via EncounterRules.
## Once revealed the boss also FIGHTS BACK: a telegraphed, lane-gated strike
## (BossAttackRules scaling its BossData attack stats per phase) that the
## player can dodge through with quick-draw i-frames.

signal defeated(boss_id: StringName)
signal phase_changed(phase: StringName)

@export var data: BossData
@export var boss_id: StringName = &"boss.snek"
@export var display_name: String = "SNEK"
@export var max_health: int = 12
@export var armor: int = 0
@export var resist_percent: float = 0.0
@export var bounty_reward: int = 50
@export var reward_level: int = 1
@export var attack_damage: int = 16
@export var attack_cooldown: float = 1.8
@export var attack_range: float = 520.0
@export var leader_path: NodePath = NodePath("../Skully")

var health: int = 0
var revealed: bool = false
var current_phase: StringName = &"coil"
var is_telegraphing: bool = false

var _health_comp: HealthComponent = null
var _loot_comp: LootComponent = null
var _phase_tween: Tween = null
var _snake_anim: SnakeAnimator = null
var _leader: Node2D = null
var _attack_cooldown_remaining: float = 0.0
var _telegraph_remaining: float = 0.0

func _ready() -> void:
	_apply_data()
	health = max_health
	current_phase = EncounterRules.phase_for_hp_ratio(1.0)
	if boss_id == &"boss.snek":
		_snake_anim = get_node_or_null("SnakeAnimator") as SnakeAnimator
		if _snake_anim == null:
			_snake_anim = SnakeAnimator.new()
			_snake_anim.name = "SnakeAnimator"
			_snake_anim.is_boss = true
			add_child(_snake_anim)
	if get_node_or_null("BaseShadow") == null:
		var shadow := BaseShadow.new()
		shadow.name = "BaseShadow"
		shadow.position = Vector2(0.0, 66.0)
		shadow.radius_x = 76.0
		shadow.radius_y = 24.0
		add_child(shadow)
	_health_comp = get_node_or_null("HealthComponent") as HealthComponent
	if _health_comp != null:
		_health_comp.configure(max_health, armor, resist_percent)
	_loot_comp = get_node_or_null("LootComponent") as LootComponent
	if _loot_comp != null and data != null and data.loot_table is LootTable:
		_loot_comp.loot_table = data.loot_table as LootTable
	visible = false
	add_to_group("shootable")
	_leader = get_node_or_null(leader_path) as Node2D

func _exit_tree() -> void:
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
		_phase_tween = null

func _apply_data() -> void:
	if data == null:
		return
	boss_id = data.boss_id
	display_name = data.display_name
	max_health = data.max_health
	armor = data.armor
	resist_percent = data.resist_percent
	bounty_reward = data.bounty_reward
	reward_level = data.reward_level
	attack_damage = data.attack_damage
	attack_cooldown = data.attack_cooldown
	attack_range = data.attack_range
	var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null and data.sprite_texture != null:
		sprite.texture = data.sprite_texture
		sprite.scale = data.sprite_scale

func reveal() -> void:
	revealed = true
	visible = true
	is_telegraphing = false
	_telegraph_remaining = 0.0
	_attack_cooldown_remaining = 0.0
	z_index = DepthSort.z_index_for_y(global_position.y)
	_start_phase_choreography()


func _process(delta: float) -> void:
	if not revealed or health <= 0:
		return
	_attack_cooldown_remaining = maxf(0.0, _attack_cooldown_remaining - delta)
	if is_telegraphing:
		_telegraph_remaining -= delta
		modulate = Color(1.35, 0.72, 0.62, 1.0)
		if _telegraph_remaining <= 0.0:
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			is_telegraphing = false
			_perform_attack()
		return
	if BossAttackRules.can_attack(_attack_cooldown_remaining, _telegraph_remaining):
		try_start_attack()


## Begins a telegraphed strike if the leader is in range/lanes right now.
## Returns true when the telegraph started (the hit lands a moment later,
## unless the player dodges out of reach or through i-frames).
func try_start_attack() -> bool:
	if not revealed or health <= 0 or is_telegraphing:
		return false
	if not BossAttackRules.can_attack(_attack_cooldown_remaining, _telegraph_remaining):
		return false
	if not _leader_reachable(attack_range):
		return false
	is_telegraphing = true
	_telegraph_remaining = BossAttackRules.telegraph_for_phase(current_phase)
	modulate = Color(1.35, 0.72, 0.62, 1.0)
	return true


func _perform_attack() -> void:
	_attack_cooldown_remaining = BossAttackRules.cooldown_for_phase(attack_cooldown, current_phase)
	# A small fudge past the telegraph-start range, mirroring Wanderer:
	# stepping just out of reach during the telegraph still avoids the hit.
	if _leader_reachable(attack_range * 1.15):
		var dmg: int = BossAttackRules.damage_for_phase(attack_damage, current_phase)
		if dmg > 0 and _leader.has_method("apply_damage"):
			_leader.call("apply_damage", dmg)


func _leader_reachable(range_limit: float) -> bool:
	_resolve_leader()
	if _leader == null or not is_instance_valid(_leader):
		return false
	var dist_x: float = absf(_leader.global_position.x - global_position.x)
	var in_lanes: bool = DepthSort.can_interact_lanes(
		DepthSort.lane_for_y(global_position.y),
		DepthSort.lane_for_y(_leader.global_position.y)
	)
	return BossAttackRules.attack_reaches(dist_x, range_limit, in_lanes)


func _resolve_leader() -> void:
	if _leader != null and is_instance_valid(_leader):
		return
	_leader = get_node_or_null(leader_path) as Node2D

func _start_phase_choreography() -> void:
	if not is_inside_tree():
		return
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	# Godot 4.7 Tween.tween_await() pauses the choreography until the next boss phase signal.
	_phase_tween = create_tween()
	_phase_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)
	_phase_tween.tween_await(EventBus.snek_phase_changed)
	_phase_tween.tween_property(self, "modulate", Color(1.25, 0.82, 0.68, 1.0), 0.12)
	_phase_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)

## Full reset for a player death: HP, phase, telegraph and visibility all
## return to their pre-reveal state so the fight can be re-earned.
func reset_encounter() -> void:
	health = max_health
	if _health_comp != null:
		_health_comp.health = health
	current_phase = EncounterRules.phase_for_hp_ratio(1.0)
	revealed = false
	visible = false
	is_telegraphing = false
	_telegraph_remaining = 0.0
	_attack_cooldown_remaining = 0.0
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _snake_anim != null:
		_snake_anim.sync_boss_phase(current_phase)


func hp_ratio() -> float:
	return float(health) / float(maxi(1, max_health))

func apply_damage(amount: int) -> void:
	if not revealed or amount <= 0 or health <= 0:
		return
	health = maxi(0, health - amount)
	if _health_comp != null:
		_health_comp.health = health
	EventBus.damage_dealt.emit(amount, self)
	var next_phase: StringName = EncounterRules.phase_for_hp_ratio(hp_ratio())
	if next_phase != current_phase:
		current_phase = next_phase
		if _snake_anim != null:
			_snake_anim.sync_boss_phase(current_phase)
		phase_changed.emit(current_phase)
		EventBus.snek_phase_changed.emit(current_phase)
	elif _snake_anim != null:
		_snake_anim.trigger_strike(0.28)
	if health > 0:
		return
	if _loot_comp != null and get_parent() != null:
		_loot_comp.roll_and_spawn(get_parent(), global_position, GameState.ammo)
	defeated.emit(boss_id)
	EventBus.enemy_defeated.emit(boss_id)
	EventBus.boss_defeated.emit()
	GameState.add_bounty(bounty_reward)
	if reward_level > GameState.level:
		GameState.set_level(reward_level)
	queue_free()
