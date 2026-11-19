class_name HitboxComponent
extends Area2D

## Active damage volume on layer 4 (player_hitbox) or layer 5 (enemy_hitbox).

@export var damage: int = 10
@export var stance_multiplier: float = 1.0
@export var is_crit: bool = false
@export var is_headshot: bool = false
@export var active: bool = true

func source_lane() -> int:
	return DepthSort.lane_for_y(global_position.y)

