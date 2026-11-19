class_name DepthSort
extends RefCounted

## Deterministic depth rules for every 2D sprite and lane-based interaction.
##
## Trail scenes enable [code]y_sort_enabled[/code] on a common parent; these
## helpers make the same ordering explicit for props, HUD markers, and hit
## tests, so an actor that looks in front of another actor is also the one that
## can hit it.

const LANE_COUNT: int = 3
const LANE_SPACING: float = 96.0
const Z_INDEX_LIMIT: int = 4096
const MAX_INTERACTION_LANES: int = 1

static func y_for_lane(lane: int) -> float:
	return float(clampi(lane, 0, LANE_COUNT - 1)) * LANE_SPACING

static func lane_for_y(y: float) -> int:
	return clampi(roundi(y / LANE_SPACING), 0, LANE_COUNT - 1)

static func clamp_to_band(y: float) -> float:
	return clampf(y, 0.0, float(LANE_COUNT - 1) * LANE_SPACING)

static func z_index_for_y(y: float) -> int:
	return clampi(roundi(clamp_to_band(y)), -Z_INDEX_LIMIT, Z_INDEX_LIMIT)

static func is_in_front(observer_y: float, other_y: float) -> bool:
	return other_y > observer_y

static func can_interact_lanes(
	first_lane: int,
	second_lane: int,
	reach: int = MAX_INTERACTION_LANES
) -> bool:
	return absi(first_lane - second_lane) <= maxi(0, reach)
