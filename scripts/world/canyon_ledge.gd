class_name CanyonLedge
extends StaticBody2D

## One-way canyon rim / collapsed beam obstacle utilizing Godot 4.7's
## CollisionShape2D.one_way_collision_direction for arbitrary blocking angles.

@export var one_way_direction: Vector2 = Vector2.UP
@export var size: Vector2 = Vector2(120.0, 24.0)

var collider: CollisionShape2D = null

func _ready() -> void:
	collision_layer = 1  # bit 1: world
	collision_mask = 0
	collider = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider == null:
		collider = CollisionShape2D.new()
		collider.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = size
		collider.shape = rect
		add_child(collider)
	collider.one_way_collision = true
	collider.one_way_collision_direction = one_way_direction.normalized()
	z_index = DepthSort.z_index_for_y(global_position.y)
	queue_redraw()

func _draw() -> void:
	var half: Vector2 = size * 0.5
	draw_rect(Rect2(-half, size), Color(0.34, 0.24, 0.18, 0.92))
	draw_rect(Rect2(-half, Vector2(size.x, 5.0)), Color(0.56, 0.41, 0.28, 0.95))

