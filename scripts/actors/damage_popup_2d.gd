class_name DamagePopup2D
extends Node2D

## Floating Western-styled damage readout spawned on bullet/melee impact.

@export var lifetime: float = 0.55

var amount: int = 1
var _elapsed: float = 0.0
var _label: Label = null


func show_damage(world_pos: Vector2, value: int, color: Color = Color(1.0, 0.88, 0.42, 1.0)) -> void:
	amount = maxi(1, value)
	global_position = world_pos + Vector2(-12.0, -34.0)
	z_index = DepthSort.z_index_for_y(world_pos.y) + 30
	_label = Label.new()
	_label.text = "-%d" % amount
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.02, 0.95))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	position.y -= 42.0 * delta
	if _label != null:
		_label.modulate.a = clampf(1.0 - (_elapsed / maxf(lifetime, 0.01)), 0.0, 1.0)
