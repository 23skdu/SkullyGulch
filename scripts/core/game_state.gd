extends Node

## Single source of truth for run state (autoload name: GameState).

signal health_changed(current: int, maximum: int)
signal ammo_changed(current: int)
signal bounty_changed(total: int)
signal checkpoint_changed(key: StringName)
signal marker_collected(marker: StringName)
signal state_reset()
signal level_changed(level: int)
signal level_progress_changed(cleared: int)
signal dynamite_changed(current: int)
signal knives_changed(current: int)
signal shotgun_shells_changed(current: int)
signal flaming_turds_changed(current: int)
signal drunk_changed(is_drunk: bool, remaining: float)
signal deaths_changed(total: int)

const DEFAULT_MAX_HEALTH: int = 100
const DEFAULT_STARTING_AMMO: int = 12  # +6 in cylinder = 18 total starting bullets
const DEFAULT_MAX_AMMO: int = 36
const DEFAULT_SHOTGUN_SHELLS: int = 0
const DEFAULT_MAX_SHOTGUN_SHELLS: int = 24
const DEFAULT_MAX_FLAMING_TURDS: int = ZagreusRules.MAX_FLAMING_TURDS
const DEFAULT_CHECKPOINT: StringName = &"trail_01"
const DEFAULT_LEVEL: int = 1
const DEFAULT_DYNAMITE: int = DynamiteRules.DEFAULT_STICKS
const DEFAULT_MAX_DYNAMITE: int = DynamiteRules.MAX_STICKS
const DEFAULT_KNIVES: int = ThrowingKnifeRules.DEFAULT_KNIVES
const DEFAULT_MAX_KNIVES: int = ThrowingKnifeRules.MAX_KNIVES

var max_health: int = DEFAULT_MAX_HEALTH
var health: int = DEFAULT_MAX_HEALTH
var max_ammo: int = DEFAULT_MAX_AMMO
var ammo: int = DEFAULT_STARTING_AMMO
var max_shotgun_shells: int = DEFAULT_MAX_SHOTGUN_SHELLS
var shotgun_shells: int = DEFAULT_SHOTGUN_SHELLS
var max_flaming_turds: int = DEFAULT_MAX_FLAMING_TURDS
var flaming_turds: int = 0
var dynamite: int = DEFAULT_DYNAMITE
var max_dynamite: int = DEFAULT_MAX_DYNAMITE
var knives: int = DEFAULT_KNIVES
var max_knives: int = DEFAULT_MAX_KNIVES
var tequila_drinks: int = 0
var drunk_timer: float = 0.0
var deaths: int = 0
var bounty: int = 0
var checkpoint: StringName = DEFAULT_CHECKPOINT
var markers: Dictionary = {}
var level: int = DEFAULT_LEVEL
var cleared_in_level: int = 0

func _init() -> void:
	reset()

func reset() -> void:
	max_health = DEFAULT_MAX_HEALTH
	health = DEFAULT_MAX_HEALTH
	max_ammo = DEFAULT_MAX_AMMO
	ammo = DEFAULT_STARTING_AMMO
	max_shotgun_shells = DEFAULT_MAX_SHOTGUN_SHELLS
	shotgun_shells = DEFAULT_SHOTGUN_SHELLS
	max_flaming_turds = DEFAULT_MAX_FLAMING_TURDS
	flaming_turds = 0
	max_dynamite = DEFAULT_MAX_DYNAMITE
	dynamite = DEFAULT_DYNAMITE
	max_knives = DEFAULT_MAX_KNIVES
	knives = DEFAULT_KNIVES
	tequila_drinks = 0
	drunk_timer = 0.0
	deaths = 0
	bounty = 0
	checkpoint = DEFAULT_CHECKPOINT
	markers = {}
	level = DEFAULT_LEVEL
	cleared_in_level = 0
	state_reset.emit()
	if is_inside_tree() and get_node_or_null("/root/GameState") == self:
		var bus: Node = get_node_or_null("/root/EventBus")
		if bus != null:
			bus.state_reset.emit()
	health_changed.emit(health, max_health)
	ammo_changed.emit(ammo)
	shotgun_shells_changed.emit(shotgun_shells)
	flaming_turds_changed.emit(flaming_turds)
	dynamite_changed.emit(dynamite)
	knives_changed.emit(knives)
	drunk_changed.emit(false, 0.0)
	deaths_changed.emit(deaths)
	bounty_changed.emit(bounty)
	checkpoint_changed.emit(checkpoint)
	level_changed.emit(level)
	level_progress_changed.emit(cleared_in_level)

func set_level(value: int) -> bool:
	var next_level: int = maxi(1, value)
	if next_level == level:
		return false
	level = next_level
	cleared_in_level = 0
	level_changed.emit(level)
	level_progress_changed.emit(cleared_in_level)
	return true

func note_screen_cleared() -> int:
	cleared_in_level += 1
	level_progress_changed.emit(cleared_in_level)
	return cleared_in_level

func apply_damage(amount: int) -> int:
	if amount <= 0:
		return health
	health = clampi(health - amount, 0, max_health)
	health_changed.emit(health, max_health)
	return health

func heal(amount: int) -> int:
	if amount <= 0:
		return health
	health = clampi(health + amount, 0, max_health)
	health_changed.emit(health, max_health)
	return health

func add_ammo(amount: int) -> int:
	if amount <= 0:
		return ammo
	ammo = mini(ammo + amount, max_ammo)
	ammo_changed.emit(ammo)
	return ammo

func spend_ammo(amount: int) -> bool:
	if amount <= 0 or ammo < amount:
		return false
	ammo -= amount
	ammo_changed.emit(ammo)
	return true

func add_shotgun_shells(amount: int) -> int:
	if amount <= 0:
		return shotgun_shells
	shotgun_shells = mini(shotgun_shells + amount, max_shotgun_shells)
	shotgun_shells_changed.emit(shotgun_shells)
	return shotgun_shells

func spend_shotgun_shells(amount: int) -> bool:
	if amount <= 0 or shotgun_shells < amount:
		return false
	shotgun_shells -= amount
	shotgun_shells_changed.emit(shotgun_shells)
	return true

func add_flaming_turds(amount: int) -> int:
	if amount <= 0:
		return flaming_turds
	flaming_turds = mini(flaming_turds + amount, max_flaming_turds)
	flaming_turds_changed.emit(flaming_turds)
	return flaming_turds

func craft_dynamite_from_turds() -> int:
	var result: Dictionary = ZagreusRules.craft_yield(flaming_turds, dynamite, max_dynamite)
	var crafted: int = int(result["crafted"])
	var spent: int = int(result["turds_spent"])
	if crafted <= 0:
		return 0
	flaming_turds -= spent
	dynamite = mini(dynamite + crafted, max_dynamite)
	flaming_turds_changed.emit(flaming_turds)
	dynamite_changed.emit(dynamite)
	return crafted

func drink_tequila(heal_amount: int = TequilaRules.HEAL_AMOUNT) -> bool:
	heal(heal_amount)
	tequila_drinks += 1
	if TequilaRules.should_trigger_drunk(tequila_drinks):
		drunk_timer = TequilaRules.DRUNK_DURATION
		tequila_drinks = 0
		drunk_changed.emit(true, drunk_timer)
		return true
	return false

func advance_drunk(delta: float) -> void:
	if drunk_timer <= 0.0 or delta <= 0.0:
		return
	var next_timer: float = TequilaRules.advance_timer(drunk_timer, delta)
	drunk_timer = next_timer
	drunk_changed.emit(drunk_timer > 0.0, drunk_timer)

func is_drunk() -> bool:
	return drunk_timer > 0.0

func add_dynamite(amount: int) -> int:
	if amount <= 0:
		return dynamite
	dynamite = mini(dynamite + amount, max_dynamite)
	dynamite_changed.emit(dynamite)
	return dynamite

func spend_dynamite(amount: int = 1) -> bool:
	if amount <= 0 or dynamite < amount:
		return false
	dynamite -= amount
	dynamite_changed.emit(dynamite)
	return true

func add_knives(amount: int) -> int:
	if amount <= 0:
		return knives
	knives = mini(knives + amount, max_knives)
	knives_changed.emit(knives)
	return knives

func spend_knife(amount: int = 1) -> bool:
	if amount <= 0 or knives < amount:
		return false
	knives -= amount
	knives_changed.emit(knives)
	return true

func add_bounty(value: int) -> int:
	if value <= 0:
		return bounty
	bounty += value
	bounty_changed.emit(bounty)
	return bounty

func spend_bounty(amount: int) -> bool:
	if amount <= 0 or bounty < amount:
		return false
	bounty -= amount
	bounty_changed.emit(bounty)
	return true

## Death cost (DeathRules): drop part of the carried bounty and count
## the death. Returns the bounty actually lost.
func apply_death_penalty() -> int:
	var penalty: int = DeathRules.penalty_for_bounty(bounty)
	deaths += 1
	deaths_changed.emit(deaths)
	if penalty > 0:
		bounty = maxi(0, bounty - penalty)
		bounty_changed.emit(bounty)
	return penalty

func set_checkpoint(key: StringName) -> bool:
	if key.is_empty():
		return false
	checkpoint = key
	checkpoint_changed.emit(checkpoint)
	return true

func add_marker(marker: StringName) -> bool:
	if marker.is_empty() or markers.has(marker):
		return false
	markers[marker] = true
	marker_collected.emit(marker)
	return true

func has_marker(marker: StringName) -> bool:
	return markers.get(marker, false) == true

func serialize() -> Dictionary:
	return {
		"version": 1,
		"health": health,
		"max_health": max_health,
		"ammo": ammo,
		"max_ammo": max_ammo,
		"shotgun_shells": shotgun_shells,
		"max_shotgun_shells": max_shotgun_shells,
		"flaming_turds": flaming_turds,
		"dynamite": dynamite,
		"knives": knives,
		"deaths": deaths,
		"tequila_drinks": tequila_drinks,
		"bounty": bounty,
		"checkpoint": String(checkpoint),
		"markers": markers.duplicate(),
		"level": level,
		"cleared_in_level": cleared_in_level,
	}

func deserialize(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != 1:
		return false
	max_health = maxi(1, int(data.get("max_health", DEFAULT_MAX_HEALTH)))
	health = clampi(int(data.get("health", DEFAULT_MAX_HEALTH)), 0, max_health)
	max_ammo = maxi(1, int(data.get("max_ammo", DEFAULT_MAX_AMMO)))
	ammo = clampi(int(data.get("ammo", DEFAULT_STARTING_AMMO)), 0, max_ammo)
	max_shotgun_shells = maxi(1, int(data.get("max_shotgun_shells", DEFAULT_MAX_SHOTGUN_SHELLS)))
	shotgun_shells = clampi(int(data.get("shotgun_shells", DEFAULT_SHOTGUN_SHELLS)), 0, max_shotgun_shells)
	flaming_turds = clampi(int(data.get("flaming_turds", 0)), 0, max_flaming_turds)
	dynamite = clampi(int(data.get("dynamite", DEFAULT_DYNAMITE)), 0, max_dynamite)
	knives = clampi(int(data.get("knives", DEFAULT_KNIVES)), 0, max_knives)
	deaths = maxi(0, int(data.get("deaths", 0)))
	tequila_drinks = maxi(0, int(data.get("tequila_drinks", 0)))
	bounty = maxi(0, int(data.get("bounty", 0)))
	checkpoint = StringName(String(data.get("checkpoint", String(DEFAULT_CHECKPOINT))))
	var loaded_markers: Dictionary = data.get("markers", {})
	markers = loaded_markers.duplicate() if loaded_markers is Dictionary else {}
	level = maxi(1, int(data.get("level", DEFAULT_LEVEL)))
	cleared_in_level = maxi(0, int(data.get("cleared_in_level", 0)))
	health_changed.emit(health, max_health)
	ammo_changed.emit(ammo)
	shotgun_shells_changed.emit(shotgun_shells)
	flaming_turds_changed.emit(flaming_turds)
	dynamite_changed.emit(dynamite)
	knives_changed.emit(knives)
	deaths_changed.emit(deaths)
	bounty_changed.emit(bounty)
	checkpoint_changed.emit(checkpoint)
	level_changed.emit(level)
	level_progress_changed.emit(cleared_in_level)
	return true
