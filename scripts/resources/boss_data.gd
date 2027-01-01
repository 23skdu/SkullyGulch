class_name BossData
extends Resource

## Data-driven boss specification for Snek, Hooch, and future bosses.

@export var boss_id: StringName = &"boss.snek"
@export var display_name: String = "SNEK"
@export var max_health: int = 16
@export var armor: int = 0
@export var resist_percent: float = 0.0
@export var attack_damage: int = 16
@export var attack_cooldown: float = 1.8
@export var attack_range: float = 520.0
@export var bounty_reward: int = 50
@export var reward_level: int = 2
@export var next_scene_key: StringName = &"level_02"
@export var sprite_texture: Texture2D
@export var sprite_scale: Vector2 = Vector2(0.52, 0.52)
@export var loot_table: Resource

