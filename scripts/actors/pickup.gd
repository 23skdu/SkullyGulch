extends Area2D

## Collectible roadside or enemy-dropped pickup (ammo, bounty, or health).
## Lives on collision layer 6 (pickup) and watches layer 2 (player).

signal collected(kind: StringName, amount: int)

@export var kind: StringName = LootRules.KIND_AMMO
@export var amount: int = 6

var _collected: bool = false

func _ready() -> void:
	collision_layer = 32  # bit 6: pickup
	collision_mask = 2    # bit 2: player
	z_index = DepthSort.z_index_for_y(global_position.y)
	body_entered.connect(_on_body_entered)
	queue_redraw()

func collect() -> bool:
	if _collected or amount <= 0:
		return false
	_collected = true
	match kind:
		LootRules.KIND_AMMO:
			GameState.add_ammo(amount)
		LootRules.KIND_BOUNTY:
			GameState.add_bounty(amount)
		LootRules.KIND_HEALTH:
			GameState.heal(amount)
	collected.emit(kind, amount)
	queue_free()
	return true

func _on_body_entered(body: Node2D) -> void:
	if body == null or body.name != "Skully":
		return
	var my_lane: int = DepthSort.lane_for_y(global_position.y)
	var body_lane: int = DepthSort.lane_for_y(body.global_position.y)
	if DepthSort.can_interact_lanes(my_lane, body_lane):
		collect()

func _draw() -> void:
	var color: Color = Color(0.95, 0.78, 0.28)
	if kind == LootRules.KIND_HEALTH:
		color = Color(0.86, 0.26, 0.28)
	elif kind == LootRules.KIND_BOUNTY:
		color = Color(0.98, 0.86, 0.42)
	draw_circle(Vector2.ZERO, 14.0, Color(0.12, 0.08, 0.06, 0.75))
	draw_circle(Vector2.ZERO, 10.0, color)

