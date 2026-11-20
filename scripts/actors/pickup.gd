extends Area2D

## Collectible roadside or enemy-dropped pickup:
## ammo (bullets), shells (shotgun shells), tequila (heals, 3+ = 60s drunk),
## flaming_turd (dropped by Zagreus, crafts dynamite), dynamite, knives, bounty, or health.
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
		LootRules.KIND_SHELLS:
			GameState.add_shotgun_shells(amount)
		LootRules.KIND_TEQUILA:
			var became_drunk: bool = GameState.drink_tequila(TequilaRules.HEAL_AMOUNT * amount)
			EventBus.tequila_drunk.emit(became_drunk)
		LootRules.KIND_FLAMING_TURD:
			GameState.add_flaming_turds(amount)
		LootRules.KIND_DYNAMITE:
			GameState.add_dynamite(amount)
		LootRules.KIND_KNIVES:
			GameState.add_knives(amount)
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
	draw_circle(Vector2(0.0, 6.0), 14.0, Color(0.12, 0.08, 0.06, 0.6))
	match kind:
		LootRules.KIND_SHELLS:
			# Red 12-gauge shotgun shells with brass bases
			draw_rect(Rect2(-9.0, -6.0, 7.0, 13.0), Color(0.84, 0.14, 0.12))
			draw_rect(Rect2(-9.0, 3.0, 7.0, 4.0), Color(0.92, 0.76, 0.24))
			draw_rect(Rect2(2.0, -6.0, 7.0, 13.0), Color(0.84, 0.14, 0.12))
			draw_rect(Rect2(2.0, 3.0, 7.0, 4.0), Color(0.92, 0.76, 0.24))
		LootRules.KIND_TEQUILA:
			# Green glass tequila bottle with cork & amber label
			draw_rect(Rect2(-6.0, -4.0, 12.0, 14.0), Color(0.24, 0.68, 0.30))
			draw_rect(Rect2(-2.5, -12.0, 5.0, 8.0), Color(0.20, 0.58, 0.26))
			draw_rect(Rect2(-3.0, -15.0, 6.0, 3.0), Color(0.74, 0.54, 0.30))
			draw_rect(Rect2(-5.0, 0.0, 10.0, 5.0), Color(0.95, 0.85, 0.52))
		LootRules.KIND_FLAMING_TURD:
			# Flaming cat turd left by Zagreus!
			draw_circle(Vector2(0.0, -2.0), 13.0, Color(1.0, 0.42, 0.06, 0.45))
			draw_circle(Vector2(0.0, 4.0), 7.5, Color(0.34, 0.18, 0.08))
			draw_circle(Vector2(0.0, 0.0), 5.5, Color(0.40, 0.22, 0.10))
			draw_circle(Vector2(0.0, -4.0), 3.5, Color(0.45, 0.25, 0.12))
			var flame := PackedVector2Array([
				Vector2(-5.0, -3.0),
				Vector2(0.0, -15.0),
				Vector2(5.0, -3.0),
			])
			draw_colored_polygon(flame, Color(1.0, 0.72, 0.12, 0.92))
		LootRules.KIND_DYNAMITE:
			draw_rect(Rect2(-4.0, -10.0, 8.0, 18.0), Color(0.86, 0.18, 0.12))
			draw_line(Vector2(0.0, -10.0), Vector2(4.0, -15.0), Color(0.85, 0.78, 0.6), 2.0)
			draw_circle(Vector2(4.0, -15.0), 3.0, Color(1.0, 0.88, 0.25))
		LootRules.KIND_KNIVES:
			draw_line(Vector2(-8.0, 6.0), Vector2(8.0, -8.0), Color(0.88, 0.92, 0.98), 3.5)
			draw_line(Vector2(-8.0, 6.0), Vector2(-3.0, 1.0), Color(0.42, 0.24, 0.12), 4.0)
		LootRules.KIND_HEALTH:
			draw_circle(Vector2.ZERO, 10.0, Color(0.86, 0.26, 0.28))
			draw_rect(Rect2(-2.0, -6.0, 4.0, 12.0), Color(0.98, 0.96, 0.94))
			draw_rect(Rect2(-6.0, -2.0, 12.0, 4.0), Color(0.98, 0.96, 0.94))
		LootRules.KIND_BOUNTY:
			draw_circle(Vector2.ZERO, 10.0, Color(0.98, 0.86, 0.42))
		_:
			# Brass bullets
			draw_rect(Rect2(-8.0, -5.0, 4.0, 11.0), Color(0.95, 0.78, 0.28))
			draw_rect(Rect2(-2.0, -5.0, 4.0, 11.0), Color(0.95, 0.78, 0.28))
			draw_rect(Rect2(4.0, -5.0, 4.0, 11.0), Color(0.95, 0.78, 0.28))
