class_name DecalLayer
extends Node2D

## Persistent per-segment decal surface backed by Godot 4.7's DrawableTexture2D.
## Paints bullet craters, hoof scuffs, and Snek oil decals without spawning
## hundreds of Sprite2D nodes; cleared cleanly when the segment unloads.

@export var canvas_width: int = 1024
@export var canvas_height: int = 256
@export var world_origin: Vector2 = Vector2(0.0, -32.0)

var drawable_texture: DrawableTexture2D = null
var stamp_count: int = 0

var _sprite: Sprite2D = null
var _stamps: Dictionary = {}

func _ready() -> void:
	_build_stamps()
	_init_drawable()

func _exit_tree() -> void:
	clear_decals()

func _init_drawable() -> void:
	drawable_texture = DrawableTexture2D.new()
	drawable_texture.setup(
		maxi(16, canvas_width),
		maxi(16, canvas_height),
		DrawableTexture2D.DRAWABLE_FORMAT_RGBA8,
		Color(0.0, 0.0, 0.0, 0.0),
		false
	)
	_sprite = get_node_or_null("DecalSprite") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "DecalSprite"
		_sprite.centered = false
		_sprite.position = world_origin
		add_child(_sprite)
	_sprite.texture = drawable_texture

func stamp_decal(kind: StringName, world_pos: Vector2) -> bool:
	if drawable_texture == null:
		return false
	var stamp_tex: ImageTexture = _stamps.get(kind, _stamps.get(&"bullet", null)) as ImageTexture
	if stamp_tex == null:
		return false
	var local_pos: Vector2 = world_pos - world_origin
	var rect := Rect2i(
		int(local_pos.x) - 8,
		int(local_pos.y) - 8,
		16,
		16
	)
	if rect.position.x < -16 or rect.position.y < -16:
		return false
	if rect.position.x >= canvas_width or rect.position.y >= canvas_height:
		return false
	drawable_texture.blit_rect(rect, stamp_tex)
	stamp_count += 1
	return true

func clear_decals() -> void:
	stamp_count = 0
	if _sprite != null:
		_sprite.texture = null
	drawable_texture = null

func _build_stamps() -> void:
	_stamps[&"bullet"] = _make_disc_stamp(Color(0.14, 0.10, 0.08, 0.85), 5.0)
	_stamps[&"scuff"] = _make_disc_stamp(Color(0.28, 0.20, 0.14, 0.55), 6.0)
	_stamps[&"oil"] = _make_disc_stamp(Color(0.08, 0.09, 0.07, 0.78), 7.5)

func _make_disc_stamp(color: Color, radius: float) -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(7.5, 7.5)
	for y: int in range(16):
		for x: int in range(16):
			var d: float = Vector2(float(x), float(y)).distance_to(center)
			if d <= radius:
				var alpha: float = color.a * clampf(1.0 - (d / maxf(radius, 0.1)) * 0.45, 0.0, 1.0)
				img.set_pixel(x, y, Color(color.r, color.g, color.b, alpha))
	return ImageTexture.create_from_image(img)
