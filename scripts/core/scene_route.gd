class_name SceneRoute
extends RefCounted

## Pure routing rules for scene keys. No scene tree, no side effects.

const ROUTES: Dictionary = {
	&"boot": "res://scenes/boot/boot.tscn",
	&"main_menu": "res://scenes/ui/main_menu.tscn",
	&"trail_01": "res://scenes/trail/segments/trail_01.tscn",
	&"trail_02": "res://scenes/trail/segments/trail_02.tscn",
	&"trail_03": "res://scenes/trail/segments/trail_03.tscn",
	&"trail_04": "res://scenes/trail/segments/trail_04.tscn",
	&"trail_05": "res://scenes/trail/segments/trail_05.tscn",
	&"trail_06": "res://scenes/trail/segments/trail_06.tscn",
	&"mine_shaft": "res://scenes/interiors/mine_shaft.tscn",
	&"mission_house": "res://scenes/interiors/mission_house.tscn",
	&"snek_approach": "res://scenes/trail/segments/snek_approach.tscn",
	&"snek_lair": "res://scenes/interiors/snek_lair.tscn",
	&"level_02": "res://scenes/trail/segments/level_02.tscn",
	&"level_03": "res://scenes/trail/segments/level_03.tscn",
	&"level_04": "res://scenes/trail/segments/level_04.tscn",
	&"level_05": "res://scenes/trail/segments/level_05.tscn",
	&"level_06": "res://scenes/trail/segments/level_06.tscn",
	&"level_07": "res://scenes/trail/segments/level_07.tscn",
	&"level_08": "res://scenes/trail/segments/level_08.tscn",
}

const ADJACENT: Dictionary = {
	&"boot": [&"main_menu", &"trail_01"],
	# The menu is a hub: Play starts at trail_01, Continue may resume at any
	# campaign checkpoint a TrailDirector stamped into GameState.
	&"main_menu": [&"trail_01", &"level_02", &"level_03", &"level_04", &"level_05", &"level_06", &"level_07", &"level_08"],
	&"trail_01": [&"trail_02", &"level_02", &"main_menu"],
	&"trail_02": [&"trail_03", &"mine_shaft", &"main_menu"],
	&"mine_shaft": [&"trail_02", &"main_menu"],
	&"trail_03": [&"trail_04", &"main_menu"],
	&"trail_04": [&"trail_05", &"mission_house", &"main_menu"],
	&"mission_house": [&"trail_04", &"main_menu"],
	&"trail_05": [&"trail_06", &"main_menu"],
	&"trail_06": [&"snek_approach", &"main_menu"],
	&"snek_approach": [&"snek_lair", &"main_menu"],
	&"snek_lair": [&"level_02", &"main_menu"],
	&"level_02": [&"level_03", &"main_menu"],
	&"level_03": [&"level_04", &"main_menu"],
	&"level_04": [&"level_05", &"main_menu"],
	&"level_05": [&"level_06", &"main_menu"],
	&"level_06": [&"level_07", &"main_menu"],
	&"level_07": [&"level_08", &"main_menu"],
	&"level_08": [&"main_menu"],
}

static func has_route(key: StringName) -> bool:
	return ROUTES.has(key)

static func path_for(key: StringName) -> String:
	return String(ROUTES.get(key, ""))

static func can_transition(from_key: StringName, to_key: StringName) -> bool:
	if from_key == to_key or not has_route(from_key) or not has_route(to_key):
		return false
	var destinations: Array = ADJACENT.get(from_key, [])
	return destinations.has(to_key)

static func all_keys() -> Array[StringName]:
	var keys: Array[StringName] = []
	for key: StringName in ROUTES.keys():
		keys.append(key)
	return keys

static func destinations_for(key: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for destination: StringName in ADJACENT.get(key, []):
		result.append(destination)
	return result
