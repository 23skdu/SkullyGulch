extends Node

## Runtime progression for a trail segment. A screen counts as cleared only
## once every monster on it is defeated and the rider has ridden past its edge.
## Clearing all screens reveals the boss and removes the soft gate at its lair.

@export var leader_path: NodePath = NodePath("../DepthSorted/Skully")
@export var boss_path: NodePath = NodePath("../DepthSorted/Snek")
@export var enemy_parent_path: NodePath = NodePath("../DepthSorted")
@export var screen_width: float = TrailProgress.SCREEN_WIDTH
@export var total_screens: int = TrailProgress.SCREENS_TO_BOSS
@export var gate_x: float = 6400.0
@export var next_scene_key: StringName = &"level_02"
@export var enable_random_zagreus: bool = true

var cleared_screens: int = 0
var boss_is_revealed: bool = false
var zagreus: ZagreusCat = null

var _leader: Node2D = null
var _boss: Node2D = null
var _enemy_parent: Node = null
var _remaining: Dictionary = {}

func _ready() -> void:
	_leader = get_node_or_null(leader_path) as Node2D
	_boss = get_node_or_null(boss_path) as Node2D
	_enemy_parent = get_node_or_null(enemy_parent_path)
	EventBus.state_reset.connect(_on_state_reset)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	if _leader != null and _leader.has_signal("player_died"):
		_leader.player_died.connect(_on_player_died)
	# Entering a trail stamps it as the respawn checkpoint (DeathRules cost
	# applies on death; see Player2D.respawn_at_checkpoint).
	var entered_key: StringName = SceneDirector.current_key
	if entered_key != &"boot" and entered_key != &"main_menu" and SceneRoute.has_route(entered_key):
		GameState.set_checkpoint(entered_key)
	call_deferred("_collect_enemies")
	# Zagreus makes a delayed appearance: never on the first screen, only
	# after Skully has cleared at least one screen of the trail.

func _maybe_spawn_zagreus(seed_value: int) -> void:
	if _enemy_parent == null or is_instance_valid(zagreus):
		return
	if not ZagreusRules.should_appear(seed_value):
		return
	var cat := ZagreusCat.new()
	cat.name = "Zagreus"
	var base_pos: Vector2 = _leader.global_position if _leader != null else Vector2(260.0, 560.0)
	cat.global_position = base_pos + Vector2(180.0, 18.0)
	_enemy_parent.add_child(cat)
	zagreus = cat

func _collect_enemies() -> void:
	_remaining.clear()
	for node in get_tree().get_nodes_in_group("screen_enemy"):
		if not is_instance_valid(node):
			continue
		if _enemy_parent != null and node.get_parent() != _enemy_parent:
			continue
		var index: int = int(node.get("screen_index"))
		_remaining[index] = int(_remaining.get(index, 0)) + 1
		if node.has_signal("defeated"):
			node.defeated.connect(_on_enemy_defeated.bind(node))

func _process(_delta: float) -> void:
	if _leader == null:
		return
	var x: float = _leader.global_position.x
	if not boss_is_revealed and x > gate_x:
		_leader.global_position.x = gate_x
		x = gate_x
	if cleared_screens >= total_screens:
		# After a death reset the boss encounter re-opens here.
		if not boss_is_revealed:
			reveal_boss()
		return
	if int(_remaining.get(cleared_screens, 0)) > 0:
		return
	if x < float(cleared_screens + 1) * screen_width:
		return
	cleared_screens += 1
	GameState.note_screen_cleared()
	EventBus.screen_cleared.emit(cleared_screens, total_screens)
	if enable_random_zagreus:
		_maybe_spawn_zagreus(GameState.level * 101 + cleared_screens * 31 + 17)
	if cleared_screens >= total_screens:
		reveal_boss()

func reveal_boss() -> void:
	if boss_is_revealed:
		return
	boss_is_revealed = true
	if _boss != null and _boss.has_method("reveal"):
		_boss.call("reveal")
	EventBus.boss_ready.emit()

func apply_transition_payload(payload: Dictionary) -> void:
	if _leader == null:
		_leader = get_node_or_null(leader_path) as Node2D
	if _leader != null and payload.has("return_position"):
		var pos: Variant = payload.get("return_position")
		if pos is Vector2:
			_leader.global_position = pos as Vector2

func _on_enemy_defeated(_enemy_id: StringName, enemy: Node) -> void:
	if not is_instance_valid(enemy):
		return
	var index: int = int(enemy.get("screen_index"))
	_remaining[index] = maxi(0, int(_remaining.get(index, 0)) - 1)

func _on_player_died() -> void:
	# Death re-locks the boss gate: the boss resets to full and must be
	# re-revealed (screens already cleared stay cleared).
	boss_is_revealed = false
	if _boss != null and is_instance_valid(_boss) and _boss.has_method("reset_encounter"):
		_boss.call("reset_encounter")


func _on_boss_defeated() -> void:
	if not boss_is_revealed or next_scene_key.is_empty():
		return
	SceneDirector.request_transition(next_scene_key)

func _on_state_reset() -> void:
	cleared_screens = 0
	boss_is_revealed = false
	_remaining.clear()
	call_deferred("_collect_enemies")
