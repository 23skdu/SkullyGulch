extends GutTest

## Phase 12 Step 1: the full 8-level campaign chain must be walkable.
## Every level's TrailDirector must hand off to the next level (Level 7 used
## to skip straight to the menu, making Level 8 unreachable), every boss
## must reward the following level, every BossData.next_scene_key must
## agree, and the HUD must name the right boss for levels 7 and 8.

const HudScript = preload("res://scripts/ui/hud.gd")

# scene path, scene key, boss node, boss id, reward level, next key, HUD boss state
const CHAIN: Array = [
	["res://scenes/trail/segments/trail_01.tscn", &"trail_01", "Snek", &"boss.snek", 2, &"level_02", "SNEK AWAITS"],
	["res://scenes/trail/segments/level_02.tscn", &"level_02", "Hooch", &"boss.hooch", 3, &"level_03", "HOOCH AWAITS"],
	["res://scenes/trail/segments/level_03.tscn", &"level_03", "Ironjaw", &"boss.ironjaw", 4, &"level_04", "IRONJAW AWAITS"],
	["res://scenes/trail/segments/level_04.tscn", &"level_04", "ElVesper", &"boss.el_vesper", 5, &"level_05", "EL VESPER AWAITS"],
	["res://scenes/trail/segments/level_05.tscn", &"level_05", "PaleMarshal", &"boss.pale_marshal", 6, &"level_06", "PALE MARSHAL AWAITS"],
	["res://scenes/trail/segments/level_06.tscn", &"level_06", "BigRed", &"boss.big_red", 7, &"level_07", "BIG RED AWAITS"],
	["res://scenes/trail/segments/level_07.tscn", &"level_07", "SunlessWarden", &"boss.sunless_warden", 8, &"level_08", "SUNLESS WARDEN AWAITS"],
	["res://scenes/trail/segments/level_08.tscn", &"level_08", "ObsidianKing", &"boss.obsidian_king", 9, &"main_menu", "OBSIDIAN KING AWAITS"],
]

const BOSS_DATA_FILES: Dictionary = {
	&"boss.snek": "res://resources/bosses/snek.tres",
	&"boss.hooch": "res://resources/bosses/hooch.tres",
	&"boss.ironjaw": "res://resources/bosses/ironjaw.tres",
	&"boss.el_vesper": "res://resources/bosses/el_vesper.tres",
	&"boss.pale_marshal": "res://resources/bosses/pale_marshal.tres",
	&"boss.big_red": "res://resources/bosses/big_red.tres",
	&"boss.sunless_warden": "res://resources/bosses/sunless_warden.tres",
	&"boss.obsidian_king": "res://resources/bosses/obsidian_king.tres",
}


func before_each() -> void:
	GameState.reset()
	SceneDirector.current_key = &"boot"


func after_each() -> void:
	SceneDirector.current_key = &"boot"
	SceneDirector.is_transitioning = false
	GameState.reset()
	assert_no_new_orphans()


func _make_hud() -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.set_script(HudScript)
	var top := PanelContainer.new()
	top.name = "TopBar"
	var stack := VBoxContainer.new()
	stack.name = "Stack"
	for label_name: String in ["AmmoLabel", "WeaponLabel", "ProgressLabel", "StatusLabel", "HealthLabel", "BountyLabel"]:
		var label := Label.new()
		label.name = label_name
		stack.add_child(label)
	top.add_child(stack)
	hud.add_child(top)
	var pause := PanelContainer.new()
	pause.name = "PausePanel"
	var pause_stack := VBoxContainer.new()
	pause_stack.name = "Stack"
	for button_name: String in ["Resume", "ExitToMenu", "Quit"]:
		var button := Button.new()
		button.name = button_name
		pause_stack.add_child(button)
	pause.add_child(pause_stack)
	hud.add_child(pause)
	add_child_autofree(hud)
	return hud


func test_every_level_hands_off_to_the_next() -> void:
	for row: Array in CHAIN:
		var path: String = row[0]
		var key: StringName = row[1]
		var boss_node_name: String = row[2]
		var boss_id: StringName = row[3]
		var reward_level: int = row[4]
		var next_key: StringName = row[5]
		var packed: PackedScene = load(path) as PackedScene
		assert_not_null(packed, path)
		var level: Node = packed.instantiate()
		add_child_autofree(level)
		var director: Node = level.get_node_or_null("TrailDirector")
		assert_not_null(director, "%s has a TrailDirector" % path)
		assert_eq(StringName(String(director.get("next_scene_key"))), next_key, path)
		assert_true(
			SceneRoute.can_transition(key, next_key),
			"%s -> %s must be a legal transition" % [key, next_key]
		)
		var boss: Node = level.get_node_or_null("DepthSorted/%s" % boss_node_name)
		assert_not_null(boss, "%s boss node" % path)
		assert_eq(StringName(String(boss.get("boss_id"))), boss_id, path)
		assert_eq(int(boss.get("reward_level")), reward_level, path)


func test_boss_data_next_scene_keys_agree_with_the_chain() -> void:
	for row: Array in CHAIN:
		var boss_id: StringName = row[3]
		var next_key: StringName = row[5]
		var data: Resource = load(BOSS_DATA_FILES[boss_id]) as Resource
		assert_not_null(data, BOSS_DATA_FILES[boss_id])
		assert_eq(StringName(String(data.get("next_scene_key"))), next_key, boss_id)
		assert_eq(StringName(String(data.get("boss_id"))), boss_id, boss_id)


func test_hud_names_the_boss_for_levels_seven_and_eight() -> void:
	var hud: CanvasLayer = _make_hud()
	var status_label: Label = hud.get_node("TopBar/Stack/StatusLabel") as Label
	for row: Array in CHAIN:
		var level_number: int = CHAIN.find(row) + 1
		GameState.set_level(level_number)
		assert_string_contains(status_label.text, row[6], "level %d HUD boss state" % level_number)
	GameState.set_level(1)
