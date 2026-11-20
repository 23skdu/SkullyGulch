extends Actor2D

## Macaroni, the black tabby sidekick. Drifts around Skully as he pushes right,
## keeps to the three depth lanes, and calls out on a seeded cadence.

signal meowed()
signal ate_mouse(enemy_id: StringName)
signal playfight_started(partner: Node2D)

const NOISE_PATHS: Array[String] = [
	"res://assets/audio/sfx_macaroni_meow.wav",
	"res://assets/audio/sfx_macaroni_purr.wav",
	"res://assets/audio/sfx_macaroni_chirp.wav",
	"res://assets/audio/sfx_macaroni_mrrp.wav",
	"res://assets/audio/sfx_macaroni_play_yowl.wav",
]

@export var leader_path: NodePath = NodePath("../Skully")
@export var meow_player_path: NodePath = NodePath("MeowPlayer")
@export var seed_value: int = 20261118
@export var move_speed: float = MacaroniRules.STEP_SPEED
@export var view_width: float = 1280.0
@export var camera_path: NodePath = NodePath("../../Camera2D")
@export var eat_range: float = 78.0

var target: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var next_meow_at: float = 0.0
var mice_eaten: int = 0
var is_playfighting: bool = false
var last_noise_index: int = 0
var leader: Node2D = null
var camera: Camera2D = null
var meow_player: AudioStreamPlayer2D = null
var _animator: MacaroniAnimator = null
var _noise_streams: Array[AudioStream] = []
var _playfight_timer: float = 0.0
var _playfight_partner: Node2D = null

func _ready() -> void:
	leader = get_node_or_null(leader_path) as Node2D
	camera = get_node_or_null(camera_path) as Camera2D
	meow_player = get_node_or_null(meow_player_path) as AudioStreamPlayer2D
	_load_noises()
	_animator = get_node_or_null("MacaroniAnimator") as MacaroniAnimator
	if _animator == null:
		_animator = MacaroniAnimator.new()
		_animator.name = "MacaroniAnimator"
		add_child(_animator)
	if get_node_or_null("BaseShadow") == null:
		var shadow := BaseShadow.new()
		shadow.name = "BaseShadow"
		shadow.position = Vector2(0.0, 20.0)
		shadow.radius_x = 22.0
		shadow.radius_y = 8.0
		add_child(shadow)
	next_meow_at = MacaroniRules.meow_interval(seed_value)
	target = global_position
	z_index = DepthSort.z_index_for_y(global_position.y)

func _load_noises() -> void:
	_noise_streams.clear()
	for path: String in NOISE_PATHS:
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				_noise_streams.append(stream)

func start_playfight(partner: Node2D) -> void:
	if is_playfighting or partner == null:
		return
	is_playfighting = true
	_playfight_partner = partner
	_playfight_timer = ZagreusRules.PLAYFIGHT_DURATION_SEC
	playfight_started.emit(partner)
	# Playful yowl/chirp at the start of a cat wrestle!
	_play_noise(_noise_streams.size() - 1 if _noise_streams.size() > 0 else 0)
	if _animator != null:
		_animator.trigger_eat()

func _physics_process(delta: float) -> void:
	elapsed += delta
	if is_playfighting:
		_playfight_timer -= delta
		if _playfight_timer <= 0.0 or not is_instance_valid(_playfight_partner):
			is_playfighting = false
			_playfight_partner = null
		else:
			var angle: float = elapsed * 9.5
			var orbit: Vector2 = Vector2(cos(angle) * 28.0, sin(angle) * 14.0)
			target = _playfight_partner.global_position + orbit
	else:
		_refresh_target()
	var eff_speed: float = move_speed * (1.7 if is_playfighting else 1.0)
	var step: Vector2 = MacaroniRules.step_toward(global_position, target, delta, eff_speed)
	velocity = (step - global_position) / maxf(delta, 0.0001)
	move_and_slide()
	z_index = DepthSort.z_index_for_y(global_position.y)
	if not is_playfighting:
		_try_eat_nearby_mouse()
	if _animator != null:
		_animator.update_motion(velocity, delta)
	if MacaroniRules.should_meow(elapsed, next_meow_at):
		force_meow()

func force_meow() -> void:
	meowed.emit()
	EventBus.macaroni_meowed.emit()
	if _animator != null:
		_animator.trigger_meow()
	var idx: int = MacaroniRules.pick_noise_index(seed_value, maxi(1, _noise_streams.size()))
	_play_noise(idx)
	seed_value += 1
	next_meow_at = elapsed + MacaroniRules.meow_interval(seed_value)

func _play_noise(index: int) -> void:
	last_noise_index = index
	if meow_player == null:
		return
	if index >= 0 and index < _noise_streams.size():
		meow_player.stream = _noise_streams[index]
	if meow_player.stream != null:
		meow_player.pitch_scale = 1.0 + float((seed_value % 7) - 3) * 0.025
		meow_player.play()

func _try_eat_nearby_mouse() -> bool:
	if not is_inside_tree():
		return false
	var my_lane: int = lane()
	for node in get_tree().get_nodes_in_group("shootable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var rat: Node2D = node as Node2D
		if not rat.visible:
			continue
		var eid: Variant = rat.get("enemy_id")
		if eid != &"enemy.sand_rat":
			continue
		if not DepthSort.can_interact_lanes(my_lane, DepthSort.lane_for_y(rat.global_position.y)):
			continue
		if global_position.distance_to(rat.global_position) <= eat_range:
			mice_eaten += 1
			if _animator != null:
				_animator.trigger_eat()
			ate_mouse.emit(&"enemy.sand_rat")
			if rat.has_method("apply_damage"):
				rat.call("apply_damage", 999)
			return true
	return false

func lane() -> int:
	return DepthSort.lane_for_y(global_position.y)

func _refresh_target() -> void:
	if leader == null:
		return
	if global_position.distance_to(target) < 12.0:
		var view_left: float = leader.global_position.x - view_width * 0.5
		if camera != null:
			view_left = camera.global_position.x - view_width * 0.5
		target = MacaroniRules.wander_target(
			seed_value, leader.global_position, view_left, view_width, DepthSort.LANE_COUNT
		)
		seed_value += 101
