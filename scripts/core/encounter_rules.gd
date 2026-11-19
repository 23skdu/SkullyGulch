class_name EncounterRules
extends RefCounted

## Deterministic level-1 encounter and boss phase rules.
##
## Level 1's wandering monsters are deliberately small: desert rodents and
## hatchling Sneks. The larger cast is reserved for later levels.

const LEVEL1_MARKERS: Array[StringName] = [&"iron", &"brass", &"bone"]
const RODENT_ID: StringName = &"enemy.sand_rat"
const MINI_SNEK_ID: StringName = &"enemy.sneklet"
const LEVEL1_MONSTERS: Array[StringName] = [RODENT_ID, MINI_SNEK_ID]
const TUMBLEWEED_ID: StringName = &"environment.tumbleweed"

const ZONE_TABLES: Dictionary = {
	&"mesa": {"pool": [RODENT_ID], "cap": 3},
	&"railcut": {"pool": [RODENT_ID, MINI_SNEK_ID], "cap": 3},
	&"cactus_graveyard": {
		"pool": [MINI_SNEK_ID, RODENT_ID],
		"cap": 3,
	},
	&"sinkhole": {
		"pool": [MINI_SNEK_ID, RODENT_ID, MINI_SNEK_ID],
		"cap": 4,
	},
}

const PHASE_THRESHOLDS: Dictionary = {
	&"coil": 1.0,
	&"burrow": 0.6,
	&"lair": 0.55,
	&"collapse": 0.25,
}

static func encounter_for(zone: StringName, seed_value: int, count: int) -> Array[StringName]:
	var result: Array[StringName] = []
	var table: Dictionary = ZONE_TABLES.get(zone, {})
	if table.is_empty() or count <= 0:
		return result
	var pool: Array = table.get("pool", [])
	if pool.is_empty():
		return result
	var cap: int = int(table.get("cap", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _i in range(mini(count, cap)):
		result.append(StringName(String(pool[rng.randi_range(0, pool.size() - 1)])))
	return result

static func can_summon_snek(markers: Dictionary) -> bool:
	for marker: StringName in LEVEL1_MARKERS:
		if markers.get(marker, false) != true:
			return false
	return true

static func phase_for_hp_ratio(ratio: float) -> StringName:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped > float(PHASE_THRESHOLDS[&"burrow"]):
		return &"coil"
	if clamped > float(PHASE_THRESHOLDS[&"lair"]):
		return &"burrow"
	if clamped > float(PHASE_THRESHOLDS[&"collapse"]):
		return &"lair"
	return &"collapse"

static func phase_thresholds() -> Dictionary:
	return PHASE_THRESHOLDS.duplicate()

static func zone_caps() -> Dictionary:
	var caps: Dictionary = {}
	for zone: StringName in ZONE_TABLES.keys():
		caps[zone] = int((ZONE_TABLES[zone] as Dictionary).get("cap", 0))
	return caps

static func is_level1_monster(enemy_id: StringName) -> bool:
	return LEVEL1_MONSTERS.has(enemy_id)
