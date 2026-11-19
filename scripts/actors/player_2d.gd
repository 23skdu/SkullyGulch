extends CharacterBody2D

## Skully in the 2D crawl lens. Movement stays on the physics tick; depth order
## is refreshed from the lane Y so sprites and hit tests agree.

@export var move_speed: float = 260.0
@export var lane_change_speed: float = 320.0
@export var lane_count: int = DepthSort.LANE_COUNT
@export var camera_path: NodePath = NodePath("../../Camera2D")

var lane: int = 1
var camera: Camera2D = null

func _ready() -> void:
	camera = get_node_or_null(camera_path) as Camera2D
	z_index = DepthSort.z_index_for_y(global_position.y)

func _physics_process(delta: float) -> void:
	var axis: float = Input.get_axis(&"move_left", &"move_right")
	velocity.x = axis * move_speed
	if Input.is_action_just_pressed(&"lane_up"):
		lane = clampi(lane - 1, 0, lane_count - 1)
	if Input.is_action_just_pressed(&"lane_down"):
		lane = clampi(lane + 1, 0, lane_count - 1)
	var target_y: float = DepthSort.y_for_lane(lane)
	velocity.y = clampf(
		(target_y - position.y) / maxf(delta, 0.0001),
		-lane_change_speed,
		lane_change_speed
	)
	move_and_slide()
	z_index = DepthSort.z_index_for_y(global_position.y)
	if camera != null:
		camera.position.x = lerpf(
			camera.position.x, global_position.x, clampf(delta * 4.0, 0.0, 1.0)
		)
