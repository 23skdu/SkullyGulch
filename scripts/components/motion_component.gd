class_name MotionComponent
extends Node

## Encapsulates horizontal movement speed and smooth lane-band Y interpolation.

@export var move_speed: float = 260.0
@export var lane_change_speed: float = 360.0
@export var lane_count: int = DepthSort.LANE_COUNT

func compute_velocity(
	current_y: float,
	horizontal_axis: float,
	target_lane: int,
	delta: float
) -> Vector2:
	var clamped_lane: int = clampi(target_lane, 0, maxi(1, lane_count) - 1)
	var target_y: float = DepthSort.y_for_lane(clamped_lane)
	var vx: float = clampf(horizontal_axis, -1.0, 1.0) * move_speed
	var vy: float = clampf(
		(target_y - current_y) / maxf(delta, 0.0001),
		-lane_change_speed,
		lane_change_speed
	)
	return Vector2(vx, vy)

