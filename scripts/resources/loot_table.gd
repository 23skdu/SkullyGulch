class_name LootTable
extends Resource

## Weighted drop table consumed by LootComponent + LootRules.

@export var entries: Array[Dictionary] = [
	{"kind": "ammo", "weight": 55, "min_amount": 3, "max_amount": 6},
	{"kind": "bounty", "weight": 30, "min_amount": 2, "max_amount": 5},
	{"kind": "health", "weight": 15, "min_amount": 10, "max_amount": 20},
]
@export var low_ammo_threshold: int = 6
@export var low_ammo_grant: int = 6

