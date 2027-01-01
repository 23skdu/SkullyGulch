extends GutTest

const MineShaftScene = preload("res://scenes/interiors/mine_shaft.tscn")
const MissionHouseScene = preload("res://scenes/interiors/mission_house.tscn")
const SnekLairScene = preload("res://scenes/interiors/snek_lair.tscn")

func before_each() -> void:
	GameState.reset()
	SceneDirector.current_key = &"trail_02"
	SceneDirector.is_transitioning = false

func after_each() -> void:
	SceneDirector.current_key = &"boot"
	SceneDirector.is_transitioning = false
	GameState.reset()
	assert_no_new_orphans()

func test_state_machine_transitions_cleanly() -> void:
	var sm := StateMachine.new()
	var idle := AIState.new()
	idle.state_name = &"idle"
	var attack := AIState.new()
	attack.state_name = &"attack"
	sm.states = [idle, attack]
	sm.initial_state = &"idle"
	add_child_autofree(sm)
	assert_eq(sm.current_name, &"idle")
	watch_signals(sm)
	assert_true(sm.transition_to(&"attack"))
	assert_eq(sm.current_name, &"attack")
	assert_signal_emitted_with_parameters(sm, "state_changed", [&"idle", &"attack"])

func test_canyon_ledge_configures_one_way_collision_direction() -> void:
	var ledge := CanyonLedge.new()
	ledge.one_way_direction = Vector2(0.0, -1.0)
	add_child_autofree(ledge)
	assert_not_null(ledge.collider)
	assert_true(ledge.collider.one_way_collision)
	assert_almost_eq(ledge.collider.one_way_collision_direction.y, -1.0, 0.001)

func test_decal_layer_uses_drawable_texture_2d() -> void:
	var decals := DecalLayer.new()
	decals.canvas_width = 128
	decals.canvas_height = 64
	add_child_autofree(decals)
	assert_not_null(decals.drawable_texture)
	assert_true(decals.stamp_decal(&"bullet", Vector2(32.0, 0.0)))
	assert_true(decals.stamp_decal(&"oil", Vector2(64.0, 10.0)))
	assert_eq(decals.stamp_count, 2)
	decals.clear_decals()
	assert_eq(decals.stamp_count, 0)

func test_all_three_shaders_compile_and_load() -> void:
	for path: String in [
		"res://shaders/sand_conic.gdshader",
		"res://shaders/heat_haze.gdshader",
		"res://shaders/emissive_flash.gdshader",
	]:
		var shader: Shader = load(path) as Shader
		assert_not_null(shader, "shader should load: %s" % path)

func test_audio_director_routes_events_and_interior_reverb() -> void:
	var audio := AudioDirector.new()
	add_child_autofree(audio)
	watch_signals(audio)
	EventBus.revolver_dry_fired.emit()
	assert_eq(audio.last_sfx_cue, &"dry_fire_click")
	EventBus.boss_ready.emit()
	assert_eq(audio.current_music_state, &"boss_leitmotif")
	EventBus.room_entered.emit(&"mine_shaft")
	assert_true(audio.interior_reverb_active)
	assert_eq(audio.current_music_state, &"interior_drone")
	assert_signal_emitted(audio, "sfx_triggered")
	assert_signal_emitted(audio, "music_state_changed")

func test_input_router_and_touch_controls_virtual_joystick() -> void:
	var router := InputRouter.new()
	add_child_autofree(router)
	watch_signals(router)
	var joy_event := InputEventJoypadButton.new()
	joy_event.device = 2
	joy_event.button_index = JOY_BUTTON_A
	assert_true(router.route_event(joy_event))
	assert_eq(router.active_kind, InputRouterRules.KIND_GAMEPAD)
	assert_eq(router.active_device_id, 2)
	var other_joy := InputEventJoypadButton.new()
	other_joy.device = 3
	assert_false(router.route_event(other_joy), "other gamepad device should not collide")
	var touch := TouchControls.new()
	touch.force_visible = true
	add_child_autofree(touch)
	assert_true(touch.visible)
	assert_not_null(touch.joystick)
	assert_true(touch.joystick is VirtualJoystick)

func test_3d_interiors_have_player3d_and_area_light_3d() -> void:
	for packed: PackedScene in [MineShaftScene, MissionHouseScene, SnekLairScene]:
		var arena: Node3D = packed.instantiate() as Node3D
		add_child_autofree(arena)
		assert_not_null(arena)
		var player: Node = arena.get_node_or_null("Player3D")
		assert_not_null(player)
		assert_true(player is Player3D)
		var found_area_light: bool = false
		for child: Node in arena.get_children():
			if child is AreaLight3D:
				found_area_light = true
		assert_true(found_area_light, "3D interior should include a Godot 4.7 AreaLight3D")

func test_portal_and_interior_arena_round_trip() -> void:
	var portal := Portal2D.new()
	portal.destination_key = &"mine_shaft"
	portal.return_scene_key = &"trail_02"
	add_child_autofree(portal)
	SceneDirector.is_transitioning = true
	watch_signals(portal)
	portal.enter_portal()
	assert_signal_emitted_with_parameters(portal, "portal_triggered", [&"mine_shaft"])
	SceneDirector.is_transitioning = false
	var arena: InteriorArena = MineShaftScene.instantiate() as InteriorArena
	add_child_autofree(arena)
	arena.apply_transition_payload({"return_scene_key": "trail_02", "return_position": Vector2(400, 96)})
	SceneDirector.current_key = &"mine_shaft"
	SceneDirector.is_transitioning = true
	arena.complete_and_exit()
	assert_true(GameState.has_marker(&"iron"))
	assert_eq(GameState.bounty, 15)
	SceneDirector.is_transitioning = false

func test_hdr_controller_and_cylinder_widget_and_target3d() -> void:
	var hdr := HdrController.new()
	add_child_autofree(hdr)
	assert_not_null(hdr.world_env)
	assert_not_null(hdr.world_env.environment)
	var cyl := CylinderWidget.new()
	add_child_autofree(cyl)
	EventBus.chambers_changed.emit(3, 6)
	assert_eq(cyl.loaded, 3)
	var target := Target3D.new()
	target.max_health = 8
	target.bounty_reward = 5
	add_child_autofree(target)
	target.apply_damage(8)
	assert_eq(GameState.bounty, 5)

func test_settings_store_drives_audio_bus_gain_and_mute() -> void:
	var tmp_path: String = "user://test_settings_tmp.json"
	var store := SettingsStore.new(tmp_path)
	store.delete_settings()
	assert_eq(store.load_settings(), SettingsRules.default_settings())
	var saved: Dictionary = store.save_settings({"volume": 0.5, "muted": true})
	assert_true(bool(saved.get("muted")))
	assert_true(store.is_muted())
	var audio := AudioDirector.new()
	add_child_autofree(audio)
	audio.call("apply_settings", store.load_settings())
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	assert_true(AudioServer.is_bus_muted(sfx_idx))
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_idx), linear_to_db(0.5), 0.01)
	EventBus.settings_changed.emit({"volume": 1.0, "muted": false})
	assert_false(AudioServer.is_bus_muted(sfx_idx))
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_idx), 0.0, 0.01)
	# Restore neutral bus state for the rest of the suite.
	EventBus.settings_changed.emit(SettingsRules.default_settings())
	assert_true(store.delete_settings())
	assert_false(store.is_muted())


func test_player3d_drunk_timer_damage_and_death_parity() -> void:
	var arena: Node3D = MineShaftScene.instantiate() as Node3D
	add_child_autofree(arena)
	var player: Node = arena.get_node("Player3D")
	# Drunk timer advances inside interiors too (2D parity).
	for _i: int in range(3):
		GameState.drink_tequila()
	assert_true(GameState.is_drunk())
	player.call("_physics_process", 0.5)
	assert_almost_eq(GameState.drunk_timer, 59.5, 0.01)
	var cam: Camera3D = player.get_node("Camera3D") as Camera3D
	assert_ne(cam.h_offset, 0.0, "drunk camera sway must show in 3D")
	# Drunk shots still fire (with scatter applied internally).
	player.call("fire_hitscan_3d")
	assert_eq(int(player.get("shots_fired")), 1)
	# Interior damage goes through GameState; death pays the DeathRules cost.
	assert_eq(int(player.call("apply_damage", 30)), 30)
	assert_eq(GameState.health, 70)
	GameState.add_bounty(100)
	player.call("apply_damage", 500)
	assert_eq(GameState.health, GameState.max_health)
	assert_eq(GameState.bounty, 75)
	assert_eq(GameState.deaths, 1)


func test_reload_arc_tracks_committed_reload_progress() -> void:
	var cyl := CylinderWidget.new()
	add_child_autofree(cyl)
	EventBus.revolver_reload_started.emit(6)
	assert_almost_eq(cyl.reload_ratio, 0.0, 0.001)
	EventBus.reload_progress.emit(0.5)
	assert_almost_eq(cyl.reload_ratio, 0.5, 0.001, "arc must follow reload progress")
	EventBus.reload_progress.emit(1.7)
	assert_almost_eq(cyl.reload_ratio, 1.0, 0.001, "progress clamps to a full arc")
	EventBus.revolver_reload_finished.emit(6)
	assert_almost_eq(cyl.reload_ratio, 0.0, 0.001)
	# And the component forwards real reload ticks onto the bus.
	var gun_script: GDScript = preload("res://scripts/components/revolver_component.gd")
	var gun: Node = gun_script.new()
	add_child_autofree(gun)
	watch_signals(EventBus)
	gun.call("_on_reload_progress", 0.25)
	assert_signal_emitted_with_parameters(EventBus, "reload_progress", [0.25])


func test_snek_reference_fight_fits_under_four_minutes() -> void:
	# §10 Risk Mitigation: assert a reference Snek fight completes well under 240s.
	var boss_data: BossData = load("res://resources/bosses/snek.tres") as BossData
	var pistol_data: WeaponData = load("res://resources/weapons/peacemaker.tres") as WeaponData
	var shots_needed: int = ceili(
		float(boss_data.max_health) / float(maxi(1, pistol_data.damage))
	)
	var reloads_needed: int = maxi(0, (shots_needed - 1) / Revolver.CAPACITY)
	var estimated_seconds: float = (
		float(shots_needed) * pistol_data.fire_interval
		+ float(reloads_needed) * Revolver.RELOAD_DURATION
	)
	assert_lt(estimated_seconds, 240.0, "reference Snek fight must fit under 4 minutes")

func test_ui_atlas_texture_sprite_animator_and_props() -> void:
	var atlas: AtlasTexture = load("res://resources/ui/hud_frame_atlas.tres") as AtlasTexture
	assert_not_null(atlas)
	assert_not_null(atlas.atlas)
	var anim := SpriteAnimator.new()
	add_child_autofree(anim)
	watch_signals(anim)
	anim.play_state(&"walk")
	assert_eq(anim.current_state, &"walk")
	assert_signal_emitted_with_parameters(anim, "animation_state_changed", [&"walk"])
	for path: String in [
		"res://scenes/props/cactus_prop.tscn",
		"res://scenes/props/rubble_prop.tscn",
	]:
		var prop: Node = (load(path) as PackedScene).instantiate()
		add_child_autofree(prop)
		assert_not_null(prop)

