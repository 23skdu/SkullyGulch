class_name LootComponent
extends Node

## Rolls deterministic drops from a LootTable resource and spawns Pickup nodes.

signal drop_rolled(kind: StringName, amount: int)

const PickupScene = preload("res://scenes/pickups/pickup.tscn")

@export var loot_table: LootTable
@export var seed_value: int = 101
@export var spawn_pickups: bool = true

func roll_and_spawn(parent: Node, world_position: Vector2, current_ammo: int = 24) -> Dictionary:
	var table: LootTable = loot_table if loot_table != null else LootTable.new()
	var result: Dictionary
	if LootRules.guaranteed_ammo_needed(current_ammo, table.low_ammo_threshold):
		result = {"kind": LootRules.KIND_AMMO, "amount": maxi(1, table.low_ammo_grant)}
	else:
		result = LootRules.roll_drop(table.entries, seed_value)
	seed_value += 17
	var kind: StringName = StringName(String(result.get("kind", "none")))
	var amount: int = int(result.get("amount", 0))
	drop_rolled.emit(kind, amount)
	if spawn_pickups and parent != null and kind != LootRules.KIND_NONE and amount > 0:
		var pickup: Node2D = PickupScene.instantiate() as Node2D
		if pickup != null:
			pickup.set("kind", kind)
			pickup.set("amount", amount)
			pickup.global_position = world_position
			parent.call_deferred("add_child", pickup)
	return result

