extends GutTest

const TrailScene = preload("res://scenes/trail/segments/trail_01.tscn")

var trail: Node

func before_each() -> void:
	GameState.reset()
	trail = TrailScene.instantiate()
	add_child_autofree(trail)

func after_each() -> void:
	GameState.reset()
	assert_no_new_orphans()

func test_trail_uses_y_sort_and_depth_matching_z() -> void:
	var depth: Node2D = trail.get_node("DepthSorted") as Node2D
	assert_true(depth.y_sort_enabled)
	var skully: Node2D = trail.get_node("DepthSorted/Skully") as Node2D
	var mac: Node2D = trail.get_node("DepthSorted/Macaroni") as Node2D
	assert_eq(skully.z_index, DepthSort.z_index_for_y(skully.global_position.y))
	assert_eq(mac.z_index, DepthSort.z_index_for_y(mac.global_position.y))
	assert_false(DepthSort.is_in_front(skully.global_position.y, mac.global_position.y))
	assert_true(DepthSort.can_interact_lanes(
		DepthSort.lane_for_y(skully.global_position.y),
		DepthSort.lane_for_y(mac.global_position.y)
	))

func test_camera_follows_skully_rightward() -> void:
	var skully: CharacterBody2D = trail.get_node("DepthSorted/Skully") as CharacterBody2D
	var camera: Camera2D = trail.get_node("Camera2D") as Camera2D
	var start_x: float = camera.position.x
	skully.global_position.x = 900.0
	skully._physics_process(0.5)
	assert_true(camera.position.x > start_x)

func test_revolver_dry_fires_then_reloads_from_reserve() -> void:
	watch_signals(EventBus)
	var gun: Node = trail.get_node("DepthSorted/Skully/Revolver")
	assert_eq(gun.chambers(), 6)
	for _i in range(Revolver.CAPACITY):
		assert_true(gun.try_fire())
	assert_eq(gun.chambers(), 0)
	assert_false(gun.try_fire())
	assert_signal_emitted(EventBus, "revolver_dry_fired")
	assert_true(gun.try_reload())
	gun.advance(Revolver.RELOAD_DURATION)
	assert_eq(gun.chambers(), Revolver.CAPACITY)
	assert_eq(GameState.ammo, GameState.DEFAULT_STARTING_AMMO - Revolver.CAPACITY)
	assert_signal_emitted(EventBus, "revolver_reload_finished")

func test_macaroni_wanders_and_meows() -> void:
	watch_signals(EventBus)
	var mac: CharacterBody2D = trail.get_node("DepthSorted/Macaroni") as CharacterBody2D
	var start_x: float = mac.global_position.x
	mac.target = Vector2(start_x + 200.0, mac.global_position.y)
	for _i in range(20):
		mac._physics_process(0.05)
	assert_true(mac.global_position.x > start_x)
	var meow_player: AudioStreamPlayer2D = mac.get_node("MeowPlayer") as AudioStreamPlayer2D
	assert_not_null(meow_player)
	assert_eq(meow_player.stream.resource_path, "res://assets/audio/sfx_macaroni_meow.wav")
	mac.force_meow()
	assert_signal_emitted(EventBus, "macaroni_meowed")
	assert_true(meow_player.playing, "the meow should actually be audible, not typed")
	assert_null(mac.get_node_or_null("MeowBubble"), "no on-screen meow text")

func test_tumbleweeds_roll_without_any_hitbox() -> void:
	var weed: Node2D = trail.get_node("DepthSorted/TumbleweedA") as Node2D
	var start_x: float = weed.global_position.x
	weed._process(0.5)
	assert_ne(weed.global_position.x, start_x)
	assert_eq(weed.get_child_count(), 1)
	assert_true(weed.get_child(0) is Sprite2D)
	assert_true((weed.get_child(0) as Sprite2D).scale.x <= 0.13, "tumbleweeds should be small scenery")
	assert_eq(weed.z_index, DepthSort.z_index_for_y(weed.global_position.y))
