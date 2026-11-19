class_name Actor2D
extends CharacterBody2D

## Single-layer 2D actor base class. Keeps depth sorting and lane lookup
## consistent across Skully, Macaroni, and future physics-driven enemies.

func refresh_depth() -> void:
	z_index = DepthSort.z_index_for_y(global_position.y)

func current_lane() -> int:
	return DepthSort.lane_for_y(global_position.y)
