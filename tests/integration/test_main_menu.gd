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
	for button_name: String in ["Play", "Controls", "Story", "About", "Exit"]:
		var button: Button = menu.get_node("Menu/%s" % button_name) as Button
		assert_not_null(button, "missing menu button %s" % button_name)
		assert_false(button.text.strip_edges().is_empty())
	assert_eq(menu.get_node("Tumbleweeds").get_child_count(), 2)

func test_info_buttons_show_controls_story_and_about() -> void:
	var panel: PanelContainer = menu.get_node("InfoPanel") as PanelContainer
	var title: Label = menu.get_node("InfoPanel/Margin/Stack/Title") as Label
	var body: RichTextLabel = menu.get_node("InfoPanel/Margin/Stack/Body") as RichTextLabel
	var sections: Array = [
		["Controls", "CONTROLS", "[b]MOVE[/b]"],
		["Story", "STORY", "Macaroni"],
		["About", "ABOUT THE AUTHOR", "github.com/23skdu/SkullyGulch"],
	]
	for entry: Array in sections:
		var button: Button = menu.get_node("Menu/%s" % entry[0]) as Button
		button.pressed.emit()
		assert_true(panel.visible, "%s should open the info panel" % entry[0])
		assert_eq(title.text, entry[1])
		assert_true(body.text.contains(entry[2]), "%s copy is missing" % entry[0])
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
	assert_false(menu.show_info(&"unknown"))
