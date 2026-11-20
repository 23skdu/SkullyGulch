class_name MacaroniRules
extends RefCounted

## Deterministic wander and meow cadence for Macaroni the black tabby.
##
## Pure functions keep the sidekick reproducible in tests and replays: given a
## seed, elapsed time, and Skully's position, every target and meow is fixed.

const MEOW_BASE_INTERVAL: float = 7.0
const MEOW_JITTER: float = 4.0
const WANDER_RADIUS: float = 190.0
const LEAD_DISTANCE: float = 72.0
const SCREEN_MARGIN: float = 96.0
const STEP_SPEED: float = 92.0

static func meow_interval(seed_value: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return MEOW_BASE_INTERVAL + rng.randf_range(0.0, MEOW_JITTER)

static func should_meow(elapsed: float, next_meow_at: float) -> bool:
	return elapsed >= next_meow_at

static func wander_target(
	seed_value: int,
	player_position: Vector2,
	view_left: float,
	view_width: float,
	lane_count: int
) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (roundi(player_position.x) * 7919)
	var lanes: int = maxi(1, lane_count)
	var target_x: float = player_position.x + LEAD_DISTANCE + rng.randf_range(-WANDER_RADIUS, WANDER_RADIUS)
	var target_y: float = DepthSort.y_for_lane(rng.randi_range(0, lanes - 1)) + rng.randf_range(-12.0, 12.0)
	var min_x: float = view_left + SCREEN_MARGIN
	var max_x: float = view_left + maxf(SCREEN_MARGIN * 2.0, view_width - SCREEN_MARGIN)
	return Vector2(clampf(target_x, min_x, max_x), DepthSort.clamp_to_band(target_y))

static func step_toward(
	current: Vector2,
	target: Vector2,
	delta: float,
	speed: float = STEP_SPEED
) -> Vector2:
	if delta <= 0.0 or speed <= 0.0:
		return current
	return current.move_toward(target, speed * delta)

static func is_on_screen(
	position: Vector2,
	view_left: float,
	view_width: float,
	margin: float = SCREEN_MARGIN
) -> bool:
	return position.x >= view_left - margin and position.x <= view_left + view_width + margin

static func pick_noise_index(seed_value: int, count: int) -> int:
	if count <= 1:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.randi_range(0, count - 1)
