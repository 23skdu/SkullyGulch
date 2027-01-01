extends Node

## Runtime scene swapping (autoload name: SceneDirector). All rules come from the pure SceneRoute class.

signal transition_started(key: StringName)
signal transition_finished(key: StringName)
signal transition_rejected(key: StringName)

@export var host_path: NodePath = NodePath("/root/Main/WorldHost")

var current_key: StringName = &"boot"
var is_transitioning: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func request_transition(key: StringName, payload: Dictionary = {}) -> bool:
	if is_transitioning or not SceneRoute.can_transition(current_key, key):
		transition_rejected.emit(key)
		return false
	if not ResourceLoader.exists(SceneRoute.path_for(key)):
		transition_rejected.emit(key)
		return false
	is_transitioning = true
	transition_started.emit(key)
	call_deferred("_perform_transition", key, payload.duplicate(true))
	return true

func _perform_transition(key: StringName, payload: Dictionary) -> void:
	var host: Node = get_node_or_null(host_path)
	if host == null:
		is_transitioning = false
		transition_rejected.emit(key)
		return
	var packed: PackedScene = load(SceneRoute.path_for(key)) as PackedScene
	if packed == null:
		is_transitioning = false
		transition_rejected.emit(key)
		return
	for child: Node in host.get_children():
		child.queue_free()
	var next: Node = packed.instantiate()
	# Publish the new key BEFORE _ready runs so scenes entering now (e.g.
	# TrailDirector stamping its checkpoint) see themselves, not the old scene.
	current_key = key
	host.add_child(next)
	if next.has_method("apply_transition_payload"):
		next.call("apply_transition_payload", payload)
	is_transitioning = false
	transition_finished.emit(key)
