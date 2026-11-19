class_name EnemyData
extends Resource

## Data-driven enemy archetype configuration.

@export var enemy_id: StringName = &"enemy.sand_rat"
@export var display_name: String = "Sand Rat"
@export var max_health: int = 1
@export var armor: int = 0
@export var resist_percent: float = 0.0
@export var move_speed: float = 52.0
@export var patrol_width: float = 110.0
@export var alert_range: float = 340.0
@export var attack_range: float = 84.0
@export var attack_damage: int = 10
@export var attack_cooldown: float = 1.4
@export var telegraph_duration: float = 0.35
@export var bounty_reward: int = 2
@export var can_change_lanes: bool = false
@export var sprite_texture: Texture2D
@export var sprite_scale: Vector2 = Vector2(0.2, 0.2)
@export var loot_table: Resource

