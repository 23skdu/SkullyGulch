class_name HdrController
extends Node

## Manages Godot 4.7 HDR output on Forward+/Mobile and applies an explicit SDR
## fallback when running on the Compatibility/Web renderer.

const DESERT_ENV = preload("res://resources/environments/desert_hdr.tres")

var is_sdr_fallback: bool = false
var world_env: WorldEnvironment = null

func _ready() -> void:
	is_sdr_fallback = _detect_sdr_fallback()
	world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env == null:
		world_env = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		add_child(world_env)
	var env: Environment = DESERT_ENV.duplicate() as Environment
	if is_sdr_fallback:
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 1.0
	world_env.environment = env

func _detect_sdr_fallback() -> bool:
	var method: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	if OS.has_feature("web") or method == "gl_compatibility":
		return true
	return false

