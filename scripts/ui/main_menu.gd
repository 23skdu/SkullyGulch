extends Control

## Main menu shell. Owns navigation and informational copy; all scene changes
## still go through SceneDirector so transition rules stay in one place.

signal play_requested()
signal continue_requested()
signal exit_requested()
signal link_opened(url: String)

const GITHUB_URL: String = "https://github.com/23skdu/SkullyGulch"
const UNLICENSE_URL: String = "https://github.com/23skdu/SkullyGulch/blob/main/LICENSE"
const DailyHighScoreStoreScript = preload("res://scripts/world/daily_high_score_store.gd")

const CONTROLS_TEXT: String = (
	"[b]MOVE[/b]   A / D or Left / Right — ride the trail\n"
	+ "[b]LANES[/b]   W / S or Up / Down — shift between three depth lanes\n"
	+ "[b]DRAW / STRIKE[/b]   Left mouse or Space — fire weapon, lash bullwhip, or slash Bowie knife\n"
	+ "[b]DODGE[/b]   Shift or gamepad B — quick-draw dash through attacks (brief invulnerability)\n"
	+ "[b]AIM UP[/b]   Q or gamepad LB (hold) — aim one lane up while firing\n"
	+ "[b]SWITCH WEAPON[/b]   Tab — cycle unlocked weapons (Peacemaker, Bowie Knife, Bullwhip, Rifle, Gatling, 8-Shot Shotgun)\n"
	+ "[b]RELOAD[/b]   R — reload bullets or shotgun shells from your reserve\n"
	+ "[b]DYNAMITE[/b]   G — lob a lit stick of dynamite (AoE blast across lanes)\n"
	+ "[b]THROWING KNIVES[/b]   F — throw a spinning silver blade\n"
	+ "[b]CRAFT DYNAMITE[/b]   C — turn 2 of Zagreus's flaming cat turds into dynamite\n"
	+ "[b]INTERACT[/b]   E — doors, pickups, and markers\n"
	+ "[b]PAUSE[/b]   Esc — Resume, Exit to Menu, or Quit\n\n"
	+ "You start with the Big Bowie Knife (infinite) and Peacemaker with 18 bullets. "
	+ "Scavenge bullets, shotgun shells, and bottles of tequila (heals you — but 3+ makes you drunk for 60s!). "
	+ "Watch for cute flaming cat Zagreus: collect his flaming turds, and don't shoot him!"
)

const STORY_TEXT: String = (
	"A lawman made of bone rides the last stagecoach into a desert that forgot "
	+ "the sun. Skully Gulch is a sheriff of the old law in a frontier gone Gothic: "
	+ "brass filigree on cracked leather, mission bells in the dust, and a six-shooter "
	+ "that always seems to be one round short.\n\n"
	+ "At his heel trots Macaroni, a black tabby with a red bandana who has opinions "
	+ "about everything. Westward, small rodents and hatchling Sneks scatter "
	+ "through the three lanes while tumbleweeds roll past like tumbling skulls.\n\n"
	+ "Ride five screens of the hard-packed road, clear every varmint, and face "
	+ "Snek at the sinkhole. Win and the repeater rifle is yours; two more screens "
	+ "earn the Gatling. Beyond waits Hooch, a giant ghost rat with cold green eyes. "
	+ "Bring rounds. Bring nerve."
)

const ABOUT_TEXT: String = (
	STORY_TEXT
	+ "\n\n[b]SKULLY GULCH[/b] is a Godot 4.7.2 side-crawl / FPS vignette hybrid: "
	+ "a spaghetti western with bones, brass, and a reload mechanic that matters. "
	+ "Built by [b]23skdu[/b].\n\n"
	+ "[url=https://github.com/23skdu/SkullyGulch]github.com/23skdu/SkullyGulch[/url]"
)

@export var start_scene_on_play: bool = true
@export var quit_on_exit: bool = true
@export var open_links: bool = true

var info_panel: PanelContainer = null
var info_title: Label = null
var info_body: RichTextLabel = null
var last_opened_url: String = ""
var _save_manager: SaveManager = null


func _ready() -> void:
	_save_manager = SaveManager.new()
	_save_manager.name = "SaveManager"
	add_child(_save_manager)
	info_panel = get_node_or_null("%InfoPanel") as PanelContainer
	if info_panel == null:
		info_panel = get_node_or_null("InfoPanel") as PanelContainer
	info_title = get_node_or_null("InfoPanel/Margin/Stack/Title") as Label
	info_body = get_node_or_null("InfoPanel/Margin/Stack/Body") as RichTextLabel
	_bind_button("Play", play)
	_bind_button("Continue", continue_run)
	_refresh_continue_button()
	_bind_button("Controls", _on_controls_pressed)
	_bind_button("Aboot", _on_about_pressed)
	_bind_button("Exit", request_exit)
	_bind_button("Back", hide_info)
	var version_label: Label = get_node_or_null("%VersionLabel") as Label
	if version_label == null:
		version_label = get_node_or_null("VersionLabel") as Label
	if version_label != null:
		var ver: String = String(ProjectSettings.get_setting("application/config/version", "0.2.0"))
		version_label.text = "v%s" % ver
	var daily_label: Label = get_node_or_null("%DailyBestLabel") as Label
	if daily_label == null:
		daily_label = get_node_or_null("DailyBestLabel") as Label
	if daily_label != null:
		var store: RefCounted = DailyHighScoreStoreScript.new()
		daily_label.text = String(store.call("banner_text"))
		daily_label.accessibility_name = "Daily high score"
	var unlicense_btn: Button = get_node_or_null("%UnlicenseLink") as Button
	if unlicense_btn == null:
		unlicense_btn = get_node_or_null("UnlicenseLink") as Button
	if unlicense_btn != null:
		unlicense_btn.pressed.connect(open_unlicense)
		unlicense_btn.accessibility_name = "Unlicense public domain dedication"
	if info_body != null:
		info_body.meta_clicked.connect(_on_meta_clicked)
	accessibility_name = "Main menu"
	if info_panel != null:
		info_panel.accessibility_name = "Information panel"
	var play_btn: Button = _get_button("Play")
	if play_btn != null:
		play_btn.accessibility_name = "Play Skully Gulch"
		play_btn.grab_focus()
	hide_info()

func play() -> void:
	play_requested.emit()
	if not start_scene_on_play:
		return
	# Play is New Game: any autosaved run is discarded before the reset
	# (boot's transition autosave will write the fresh Level 1 state).
	if _save_manager != null:
		_save_manager.delete_save()
	GameState.reset()
	SceneDirector.request_transition(&"trail_01")


## Continue resumes the autosaved run at its stamped checkpoint.
## Returns false (and requests nothing) when there is no save to load.
func continue_run() -> bool:
	if _save_manager == null or not _save_manager.has_save():
		return false
	if not _save_manager.load_game(GameState):
		return false
	continue_requested.emit()
	if not start_scene_on_play:
		return true
	var target: StringName = GameState.checkpoint
	if target.is_empty() or target == &"main_menu" or target == &"boot" or not SceneRoute.has_route(target):
		target = &"trail_01"
	if not SceneRoute.can_transition(SceneDirector.current_key, target):
		target = &"trail_01"
	return SceneDirector.request_transition(target)


func has_continue_save() -> bool:
	return _save_manager != null and _save_manager.has_save()


func _refresh_continue_button() -> void:
	var continue_btn: Button = _get_button("Continue")
	if continue_btn != null:
		continue_btn.disabled = not has_continue_save()
		continue_btn.accessibility_name = "Continue saved run"

func request_exit() -> void:
	exit_requested.emit()
	if quit_on_exit:
		get_tree().quit()

func open_github() -> void:
	_open_url(GITHUB_URL)

func open_unlicense() -> void:
	_open_url(UNLICENSE_URL)

func show_info(section: StringName) -> bool:
	if info_panel == null or info_title == null or info_body == null:
		return false
	match section:
		&"controls":
			info_title.text = "CONTROLS"
			info_body.text = CONTROLS_TEXT
		&"story", &"about":
			info_title.text = "ABOOT SKULLY GULCH"
			info_body.text = ABOUT_TEXT
		_:
			hide_info()
			return false
	info_panel.visible = true
	return true

func hide_info() -> void:
	if info_panel != null:
		info_panel.visible = false

func _get_button(button_name: String) -> Button:
	var path: String = "Menu/%s" % button_name
	if button_name == "Back":
		path = "InfoPanel/Margin/Stack/Back"
	return get_node_or_null(path) as Button

func _bind_button(button_name: String, callback: Callable) -> void:
	var button: Button = _get_button(button_name)
	if button != null:
		button.pressed.connect(callback)

func _on_controls_pressed() -> void:
	show_info(&"controls")

func _on_story_pressed() -> void:
	show_info(&"story")

func _on_about_pressed() -> void:
	show_info(&"about")

func _on_meta_clicked(meta: Variant) -> void:
	_open_url(String(meta))

func _open_url(url: String) -> void:
	last_opened_url = url
	link_opened.emit(url)
	if open_links and not url.is_empty():
		OS.shell_open(url)
