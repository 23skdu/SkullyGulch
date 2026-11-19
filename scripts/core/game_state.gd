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

const DEFAULT_MAX_HEALTH: int = 100
const DEFAULT_MAX_AMMO: int = 24
const DEFAULT_CHECKPOINT: StringName = &"trail_01"
const DEFAULT_LEVEL: int = 1

var max_health: int = DEFAULT_MAX_HEALTH
var health: int = DEFAULT_MAX_HEALTH
var max_ammo: int = DEFAULT_MAX_AMMO
var ammo: int = DEFAULT_MAX_AMMO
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
	ammo = DEFAULT_MAX_AMMO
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

func add_bounty(value: int) -> int:
	if value <= 0:
		return bounty
	bounty += value
	bounty_changed.emit(bounty)
	return bounty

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
	ammo = clampi(int(data.get("ammo", DEFAULT_MAX_AMMO)), 0, max_ammo)
	bounty = maxi(0, int(data.get("bounty", 0)))
	checkpoint = StringName(String(data.get("checkpoint", String(DEFAULT_CHECKPOINT))))
	var loaded_markers: Dictionary = data.get("markers", {})
	markers = loaded_markers.duplicate() if loaded_markers is Dictionary else {}
	level = maxi(1, int(data.get("level", DEFAULT_LEVEL)))
	cleared_in_level = maxi(0, int(data.get("cleared_in_level", 0)))
	health_changed.emit(health, max_health)
	ammo_changed.emit(ammo)
	bounty_changed.emit(bounty)
	checkpoint_changed.emit(checkpoint)
	level_changed.emit(level)
	level_progress_changed.emit(cleared_in_level)
	return true
