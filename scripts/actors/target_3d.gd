class_name Target3D
extends StaticBody3D

## Shootable 3D enemy/target on layer 3 (enemy) for 3D FPS interior vignettes.

signal defeated(target_id: StringName)

@export var target_id: StringName = &"enemy.sand_rat"
@export var max_health: int = 8
@export var bounty_reward: int = 5

var health: int = 8

func _ready() -> void:
	collision_layer = 4  # bit 3: enemy
	collision_mask = 0
	health = maxi(1, max_health)

func apply_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return
	health = maxi(0, health - amount)
	EventBus.damage_dealt.emit(amount, self)
	if health > 0:
		return
	defeated.emit(target_id)
	EventBus.enemy_defeated.emit(target_id)
	GameState.add_bounty(bounty_reward)
	queue_free()

