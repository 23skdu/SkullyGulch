extends GutTest

const MainMenuScene = preload("res://scenes/ui/main_menu.tscn")
const MainMenuScript = preload("res://scripts/ui/main_menu.gd")

var menu: Control

func before_each() -> void:
	menu = MainMenuScene.instantiate() as Control
	menu.set("start_scene_on_play", false)
	menu.set("quit_on_exit", false)
	menu.set("open_links", false)
	add_child_autofree(menu)
	watch_signals(menu)

func after_each() -> void:
	assert_no_new_orphans()

func test_menu_has_all_options_and_a_sunset_backdrop() -> void:
	var backdrop: TextureRect = menu.get_node("Backdrop") as TextureRect
	assert_not_null(backdrop)
	assert_eq(backdrop.texture.resource_path, "res://assets/sprites/ui/main_menu_background.png")
	assert_eq(backdrop.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	assert_null(menu.get_node_or_null("Subtitle"), "the sunset tagline should be gone")
	assert_null(menu.get_node_or_null("Footer"), "the old six-shots footer should be removed")
	assert_null(menu.get_node_or_null("Menu/Story"), "Story is combined into Aboot Skully Gulch")
	var menu_box: VBoxContainer = menu.get_node("Menu") as VBoxContainer
	assert_almost_eq(menu_box.anchor_left, 0.5, 0.001, "menu options should be centered")
	assert_almost_eq(menu_box.anchor_right, 0.5, 0.001, "menu options should be centered")
	for button_name: String in ["Play", "Controls", "Aboot", "Exit"]:
		var button: Button = menu.get_node("Menu/%s" % button_name) as Button
		assert_not_null(button, "missing menu button %s" % button_name)
		assert_false(button.text.strip_edges().is_empty())
	var aboot: Button = menu.get_node("Menu/Aboot") as Button
	assert_eq(aboot.text, "Aboot Skully Gulch 🥾💀")
	assert_eq(aboot.icon.resource_path, "res://assets/sprites/ui/aboot_boot.png")
	var version_label: Label = menu.get_node("VersionLabel") as Label
	assert_not_null(version_label)
	assert_true(version_label.text.begins_with("v"))
	var unlicense_btn: Button = menu.get_node("UnlicenseLink") as Button
	assert_not_null(unlicense_btn)
	assert_eq(unlicense_btn.icon.resource_path, "res://assets/sprites/ui/unlicense_logo.png")
	var intro_music: AudioStreamPlayer = menu.get_node("IntroMusic") as AudioStreamPlayer
	assert_not_null(intro_music)
	assert_eq(intro_music.bus, &"Music")
	assert_eq(intro_music.stream.resource_path, "res://assets/audio/music_menu_cowboy.wav")
	assert_eq(menu.get_node("Tumbleweeds").get_child_count(), 2)
	var weed: Sprite2D = menu.get_node("Tumbleweeds/TumbleweedA/Sprite2D") as Sprite2D
	assert_true(weed.scale.x <= 0.06, "menu tumbleweeds should stay small")

func test_info_buttons_show_controls_story_and_about() -> void:
	var panel: PanelContainer = menu.get_node("InfoPanel") as PanelContainer
	var title: Label = menu.get_node("InfoPanel/Margin/Stack/Title") as Label
	var body: RichTextLabel = menu.get_node("InfoPanel/Margin/Stack/Body") as RichTextLabel
	var controls_btn: Button = menu.get_node("Menu/Controls") as Button
	controls_btn.pressed.emit()
	assert_true(panel.visible)
	assert_eq(title.text, "CONTROLS")
	assert_true(body.text.contains("[b]MOVE[/b]"))
	var aboot_btn: Button = menu.get_node("Menu/Aboot") as Button
	aboot_btn.pressed.emit()
	assert_true(panel.visible)
	assert_eq(title.text, "ABOOT SKULLY GULCH")
	assert_true(body.text.contains("Macaroni"), "combined panel includes Story copy")
	assert_true(body.text.contains("github.com/23skdu/SkullyGulch"), "combined panel includes GitHub link")
	(menu.get_node("InfoPanel/Margin/Stack/Back") as Button).pressed.emit()
	assert_false(panel.visible)

func test_play_and_exit_emit_requests_without_leaving_the_test() -> void:
	(menu.get_node("Menu/Play") as Button).pressed.emit()
	assert_signal_emitted(menu, "play_requested")
	(menu.get_node("Menu/Exit") as Button).pressed.emit()
	assert_signal_emitted(menu, "exit_requested")

func test_github_link_is_available_and_reported_without_opening_a_browser() -> void:
	assert_true(menu.show_info(&"about"))
	var body: RichTextLabel = menu.get_node("InfoPanel/Margin/Stack/Body") as RichTextLabel
	assert_true(body.text.contains(MainMenuScript.GITHUB_URL))
	menu.open_github()
	assert_eq(menu.last_opened_url, MainMenuScript.GITHUB_URL)
	assert_signal_emitted(menu, "link_opened")
	(menu.get_node("UnlicenseLink") as Button).pressed.emit()
	assert_eq(menu.last_opened_url, MainMenuScript.UNLICENSE_URL)
	assert_false(menu.show_info(&"unknown"))

func _make_menu() -> Control:
	var m: Control = MainMenuScene.instantiate() as Control
	m.set("start_scene_on_play", false)
	m.set("quit_on_exit", false)
	m.set("open_links", false)
	add_child_autofree(m)
	return m


func test_continue_button_disabled_without_save_and_resumes_checkpoint() -> void:
	var mgr := SaveManager.new()
	add_child_autofree(mgr)
	mgr.delete_save()
	var empty_menu: Control = _make_menu()
	var empty_btn: Button = empty_menu.get_node("Menu/Continue") as Button
	assert_not_null(empty_btn)
	assert_true(empty_btn.disabled, "Continue must be disabled with no save")
	assert_false(bool(empty_menu.call("continue_run")))
	# Autosave a Level 5 checkpoint run, then wipe live state.
	GameState.set_level(5)
	GameState.set_checkpoint(&"level_05")
	GameState.add_bounty(40)
	assert_true(mgr.save_game(GameState))
	GameState.reset()
	assert_eq(GameState.level, 1)
	var menu3: Control = _make_menu()
	watch_signals(menu3)
	var cont_btn: Button = menu3.get_node("Menu/Continue") as Button
	assert_false(cont_btn.disabled, "Continue must enable once a save exists")
	assert_true(bool(menu3.call("continue_run")))
	assert_signal_emitted(menu3, "continue_requested")
	assert_eq(GameState.level, 5)
	assert_eq(GameState.checkpoint, &"level_05")
	assert_eq(GameState.bounty, 40)
	assert_true(mgr.delete_save())
	GameState.reset()


func test_main_menu_has_shaded_3d_desert_diorama() -> void:
	var container: SubViewportContainer = menu.get_node_or_null("Menu3DContainer") as SubViewportContainer
	assert_not_null(container)
	var scene_3d: Node3D = menu.get_node_or_null("Menu3DContainer/SubViewport/Menu3DBackdrop") as Node3D
	assert_not_null(scene_3d)
	assert_not_null(scene_3d.get_node_or_null("WorldEnvironment"))
	assert_not_null(scene_3d.get_node_or_null("DesertDunes"))
	assert_not_null(scene_3d.get_node_or_null("CowSkull"))
	assert_not_null(scene_3d.get_node_or_null("SaguaroLeft"))
	var shade: ColorRect = menu.get_node("Shade") as ColorRect
	assert_true(shade.material is ShaderMaterial)
