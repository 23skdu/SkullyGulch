class_name HurtboxComponent
extends Area2D

## Receives hits from opposite HitboxComponent volumes when lanes can interact.

signal hit_received(amount: int, source: Node)

@export var health_component_path: NodePath = NodePath("../HealthComponent")

var _health: HealthComponent = null

func _ready() -> void:
	_health = get_node_or_null(health_component_path) as HealthComponent
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if not (area is HitboxComponent):
		return
	var hitbox: HitboxComponent = area as HitboxComponent
	if not hitbox.active:
		return
	var my_lane: int = DepthSort.lane_for_y(global_position.y)
	if not DepthSort.can_interact_lanes(my_lane, hitbox.source_lane()):
		return
	var applied: int = hitbox.damage
	if _health != null:
		applied = _health.apply_damage(
			hitbox.damage, hitbox.stance_multiplier, hitbox.is_crit, hitbox.is_headshot
		)
	if applied > 0:
		hit_received.emit(applied, hitbox)

