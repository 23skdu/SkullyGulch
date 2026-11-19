class_name HealthComponent
extends Node

## Resource-friendly health, armor, and resistance tracker for actors.

signal damaged(amount: int, remaining: int)
signal healed(amount: int, current: int)
signal died()

@export var max_health: int = 10
@export var armor: int = 0
@export var resist_percent: float = 0.0
@export var invulnerability_duration: float = 0.0

var health: int = 10
var _invuln_timer: float = 0.0

func _ready() -> void:
	health = maxi(1, max_health)

func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

func configure(new_max: int, new_armor: int = 0, new_resist: float = 0.0) -> void:
	max_health = maxi(1, new_max)
	health = max_health
	armor = maxi(0, new_armor)
	resist_percent = clampf(new_resist, 0.0, 1.0)

func is_alive() -> bool:
	return health > 0

func is_invulnerable() -> bool:
	return _invuln_timer > 0.0

func hp_ratio() -> float:
	return float(health) / float(maxi(1, max_health))

func apply_damage(
	raw_amount: int,
	stance_multiplier: float = 1.0,
	crit: bool = false,
	headshot: bool = false
) -> int:
	if raw_amount <= 0 or health <= 0 or _invuln_timer > 0.0:
		return 0
	var resolved: int = DamageMath.resolve(
		raw_amount, stance_multiplier, crit, armor, resist_percent, headshot
	)
	health = maxi(0, health - resolved)
	if invulnerability_duration > 0.0:
		_invuln_timer = invulnerability_duration
	damaged.emit(resolved, health)
	if health <= 0:
		died.emit()
	return resolved

func heal(amount: int) -> int:
	if amount <= 0 or health <= 0:
		return 0
	var before: int = health
	health = mini(max_health, health + amount)
	var gained: int = health - before
	if gained > 0:
		healed.emit(gained, health)
	return gained

