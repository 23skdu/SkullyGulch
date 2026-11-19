extends Node2D

## Shared boss shell: hidden until its screens are cleared, then shootable.
## Level 1 uses Snek; Level 2 uses the giant ghost rat, Hooch.

signal defeated(boss_id: StringName)

@export var boss_id: StringName = &"boss.snek"
@export var display_name: String = "SNEK"
@export var max_health: int = 12
@export var reward_level: int = 1

var health: int = 0
var revealed: bool = false

func _ready() -> void:
	health = max_health
	visible = false
	add_to_group("shootable")

func reveal() -> void:
	revealed = true
	visible = true
	z_index = DepthSort.z_index_for_y(global_position.y)

func apply_damage(amount: int) -> void:
	if not revealed or amount <= 0 or health <= 0:
		return
	health -= amount
	EventBus.damage_dealt.emit(amount, self)
	if health > 0:
		return
	defeated.emit(boss_id)
	EventBus.enemy_defeated.emit(boss_id)
	EventBus.boss_defeated.emit()
	GameState.add_bounty(50)
	if reward_level > GameState.level:
		GameState.set_level(reward_level)
	queue_free()
