class_name LootRules
extends RefCounted

## Pure deterministic loot roll rules for defeated enemies and bosses.

const KIND_NONE: StringName = &"none"
const KIND_AMMO: StringName = &"ammo"
const KIND_SHELLS: StringName = &"shells"
const KIND_TEQUILA: StringName = &"tequila"
const KIND_FLAMING_TURD: StringName = &"flaming_turd"
const KIND_DYNAMITE: StringName = &"dynamite"
const KIND_KNIVES: StringName = &"knives"
const KIND_BOUNTY: StringName = &"bounty"
const KIND_HEALTH: StringName = &"health"

const VALID_KINDS: Array[StringName] = [
	KIND_NONE,
	KIND_AMMO,
	KIND_SHELLS,
	KIND_TEQUILA,
	KIND_FLAMING_TURD,
	KIND_DYNAMITE,
	KIND_KNIVES,
	KIND_BOUNTY,
	KIND_HEALTH,
]

static func is_valid_kind(kind: StringName) -> bool:
	return VALID_KINDS.has(kind)

static func roll_drop(entries: Array, seed_value: int) -> Dictionary:
	var total_weight: int = 0
	var valid: Array[Dictionary] = []
	for raw in entries:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw as Dictionary
		var weight: int = int(entry.get("weight", 0))
		var kind: StringName = StringName(String(entry.get("kind", "none")))
		if weight <= 0 or not is_valid_kind(kind):
			continue
		total_weight += weight
		valid.append(entry)
	if total_weight <= 0 or valid.is_empty():
		return {"kind": KIND_NONE, "amount": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pick: int = rng.randi_range(0, total_weight - 1)
	var cursor: int = 0
	for entry: Dictionary in valid:
		cursor += int(entry.get("weight", 0))
		if pick < cursor:
			var kind: StringName = StringName(String(entry.get("kind", "none")))
			if kind == KIND_NONE:
				return {"kind": KIND_NONE, "amount": 0}
			var min_amt: int = maxi(1, int(entry.get("min_amount", 1)))
			var max_amt: int = maxi(min_amt, int(entry.get("max_amount", min_amt)))
			var amount: int = rng.randi_range(min_amt, max_amt)
			return {"kind": kind, "amount": amount}
	return {"kind": KIND_NONE, "amount": 0}

static func guaranteed_ammo_needed(current_ammo: int, low_threshold: int) -> bool:
	return current_ammo <= maxi(0, low_threshold)

