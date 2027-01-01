extends Actor2D

## Skully in the 2D crawl lens. Movement stays on the physics tick; depth order
## is refreshed from the lane Y so sprites and hit tests agree.

signal player_damaged(amount: int, remaining: int)
signal player_died()
signal dodged(direction: Vector2)

@export var move_speed: float = 260.0
@export var lane_change_speed: float = 320.0
@export var lane_count: int = DepthSort.LANE_COUNT
@export var camera_path: NodePath = NodePath("../../Camera2D")

var lane: int = 1
var camera: Camera2D = null

var _motion: MotionComponent = null
var _health: HealthComponent = null
var _animator: SkullyAnimator = null
var _ordnance: OrdnanceComponent = null
var _drunk_elapsed: float = 0.0
var _dodge_active: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_vel: Vector2 = Vector2.ZERO

func _ready() -> void:
	camera = get_node_or_null(camera_path) as Camera2D
	_motion = get_node_or_null("MotionComponent") as MotionComponent
	_health = get_node_or_null("HealthComponent") as HealthComponent
	_animator = get_node_or_null("SkullyAnimator") as SkullyAnimator
	if _animator == null:
		_animator = SkullyAnimator.new()
		_animator.name = "SkullyAnimator"
		add_child(_animator)
	_ordnance = get_node_or_null("OrdnanceComponent") as OrdnanceComponent
	if _ordnance == null:
		_ordnance = OrdnanceComponent.new()
		_ordnance.name = "OrdnanceComponent"
		add_child(_ordnance)
	if get_node_or_null("BaseShadow") == null:
		var shadow := BaseShadow.new()
		shadow.name = "BaseShadow"
		shadow.position = Vector2(0.0, 38.0)
		shadow.radius_x = 34.0
		shadow.radius_y = 11.0
		add_child(shadow)
	if _health != null:
		_health.configure(GameState.max_health)
		_health.health = GameState.health
		_health.damaged.connect(_on_health_damaged)
		_health.died.connect(_on_health_died)
	refresh_depth()

func _physics_process(delta: float) -> void:
	GameState.advance_drunk(delta)
	_dodge_active = DodgeRules.advance_timer(_dodge_active, delta)
	_dodge_cooldown = DodgeRules.advance_timer(_dodge_cooldown, delta)
	var axis: float = Input.get_axis(&"move_left", &"move_right")
	var lane_delta: int = 0
	if Input.is_action_just_pressed(&"lane_up"):
		lane = clampi(lane - 1, 0, lane_count - 1)
		lane_delta = -1
	if Input.is_action_just_pressed(&"lane_down"):
		lane = clampi(lane + 1, 0, lane_count - 1)
		lane_delta = 1
	if Input.is_action_just_pressed(&"dodge"):
		try_dodge(axis, lane_delta)
	if _dodge_active > 0.0:
		velocity = _dodge_vel
	elif _motion != null:
		_motion.move_speed = move_speed
		_motion.lane_change_speed = lane_change_speed
		_motion.lane_count = lane_count
		velocity = _motion.compute_velocity(position.y, axis, lane, delta)
	else:
		velocity.x = axis * move_speed
		var target_y: float = DepthSort.y_for_lane(lane)
		velocity.y = clampf(
			(target_y - position.y) / maxf(delta, 0.0001),
			-lane_change_speed,
			lane_change_speed
		)
	if GameState.is_drunk():
		_drunk_elapsed += delta
		velocity += TequilaRules.walk_sway(_drunk_elapsed)
	else:
		_drunk_elapsed = 0.0
	move_and_slide()
	if _dodge_active > 0.0 or GameState.is_drunk():
		position.y = clampf(position.y, DepthSort.y_for_lane(0) - 24.0, DepthSort.y_for_lane(lane_count - 1) + 24.0)
	refresh_depth()
	if _animator != null:
		_animator.update_motion(velocity, delta)
	if camera != null:
		camera.position.x = lerpf(
			camera.position.x, global_position.x, clampf(delta * 4.0, 0.0, 1.0)
		)

func try_dodge(axis_x: float = 1.0, lane_delta: int = 0) -> bool:
	if not DodgeRules.can_dodge(_dodge_active, _dodge_cooldown):
		return false
	_dodge_active = DodgeRules.DODGE_DURATION
	_dodge_cooldown = DodgeRules.DODGE_COOLDOWN
	_dodge_vel = DodgeRules.dodge_velocity(axis_x, lane_delta)
	if lane_delta != 0:
		lane = clampi(lane + lane_delta, 0, lane_count - 1)
	dodged.emit(_dodge_vel.normalized())
	return true

func is_dodging() -> bool:
	return _dodge_active > 0.0

func apply_damage(amount: int) -> int:
	if is_dodging():
		return 0
	if _health != null:
		return _health.apply_damage(amount)
	var before: int = GameState.health
	GameState.apply_damage(amount)
	var applied: int = before - GameState.health
	if applied > 0:
		player_damaged.emit(applied, GameState.health)
		EventBus.player_damaged.emit(applied, GameState.health)
		if GameState.health <= 0:
			# Shipped trail scenes inline Skully without a HealthComponent,
			# so this fallback must respawn too (it previously left Skully
			# dead at 0 HP forever).
			player_died.emit()
			EventBus.player_died.emit()
			respawn_at_checkpoint()
	return applied

func _on_health_damaged(amount: int, _remaining: int) -> void:
	var remaining: int = GameState.apply_damage(amount)
	player_damaged.emit(amount, remaining)
	EventBus.player_damaged.emit(amount, remaining)

func _on_health_died() -> void:
	player_died.emit()
	EventBus.player_died.emit()
	respawn_at_checkpoint()

func respawn_at_checkpoint() -> void:
	# Death is never free: bounty penalty + death counter (DeathRules).
	GameState.apply_death_penalty()
	GameState.heal(GameState.max_health)
	if _health != null:
		_health.health = GameState.health
	if SceneDirector.current_key != GameState.checkpoint and SceneRoute.can_transition(
		SceneDirector.current_key, GameState.checkpoint
	):
		SceneDirector.request_transition(GameState.checkpoint)
