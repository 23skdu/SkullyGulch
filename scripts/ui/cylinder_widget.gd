class_name CylinderWidget
extends Control

## Visual 6-chamber revolver cylinder + reload progress arc for the HUD.
## Animates recoil/dry-fire shakes with Godot 4.7 Control.offset_transform_*.

@export var capacity: int = Revolver.CAPACITY

var loaded: int = Revolver.CAPACITY
var reload_ratio: float = 0.0
var infinite_mode: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(54.0, 54.0)
	accessibility_name = "Revolver cylinder"
	EventBus.chambers_changed.connect(_on_chambers_changed)
	EventBus.weapon_tier_changed.connect(_on_weapon_tier_changed)
	EventBus.revolver_dry_fired.connect(_on_dry_fired)
	EventBus.revolver_reload_started.connect(_on_reload_started)
	EventBus.revolver_reload_finished.connect(_on_reload_finished)
	EventBus.reload_progress.connect(_on_reload_progress)
	EventBus.state_reset.connect(_on_state_reset)
	queue_redraw()

func _on_weapon_tier_changed(tier: int) -> void:
	infinite_mode = not WeaponUpgrades.uses_ammo(tier)
	queue_redraw()

func set_chambers(count: int, max_count: int = Revolver.CAPACITY) -> void:
	loaded = clampi(count, 0, maxi(1, max_count))
	capacity = maxi(1, max_count)
	queue_redraw()

func _on_chambers_changed(new_loaded: int, new_capacity: int) -> void:
	set_chambers(new_loaded, new_capacity)
	_animate_kick(1.12)

func _on_dry_fired() -> void:
	_animate_kick(0.92)

func _on_reload_started(_needed: int) -> void:
	reload_ratio = 0.0
	queue_redraw()


func _on_reload_progress(ratio: float) -> void:
	reload_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()

func _on_reload_finished(_count: int) -> void:
	reload_ratio = 0.0
	queue_redraw()

func _on_state_reset() -> void:
	loaded = Revolver.CAPACITY
	capacity = Revolver.CAPACITY
	reload_ratio = 0.0
	infinite_mode = false
	queue_redraw()

func _animate_kick(scale_val: float) -> void:
	if not is_inside_tree():
		return
	offset_transform_enabled = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	offset_transform_scale = Vector2(scale_val, scale_val)
	var tw: Tween = create_tween()
	tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.12)

func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.44
	draw_circle(center, radius, Color(0.16, 0.13, 0.12, 0.95))
	draw_arc(center, radius, 0.0, TAU, 24, Color(0.76, 0.56, 0.30, 0.92), 2.2)
	if infinite_mode:
		# Steel infinity-loop emblem for Big Bowie Knife / Bullwhip
		draw_arc(center + Vector2(-radius * 0.28, 0.0), radius * 0.24, 0.0, TAU, 16, Color(0.86, 0.92, 0.98, 0.95), 2.5)
		draw_arc(center + Vector2(radius * 0.28, 0.0), radius * 0.24, 0.0, TAU, 16, Color(0.86, 0.92, 0.98, 0.95), 2.5)
		return
	var ring_r: float = radius * 0.58
	for i: int in range(capacity):
		var angle: float = -PI * 0.5 + (float(i) / float(capacity)) * TAU
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * ring_r
		var fill: Color = (
			Color(0.98, 0.80, 0.34, 1.0) if i < loaded else Color(0.08, 0.07, 0.07, 0.95)
		)
		draw_circle(pos, radius * 0.19, fill)
	if reload_ratio > 0.0:
		draw_arc(
			center,
			radius + 3.0,
			-PI * 0.5,
			-PI * 0.5 + TAU * clampf(reload_ratio, 0.0, 1.0),
			24,
			Color(1.0, 0.88, 0.52, 0.95),
			2.5
		)

