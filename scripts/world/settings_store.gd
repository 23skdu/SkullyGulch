class_name SettingsStore
extends RefCounted

## File persistence wrapper for SettingsRules (user://settings.json),
## following the DailyHighScoreStore pattern.

const DEFAULT_PATH: String = "user://settings.json"
const Rules = preload("res://scripts/core/settings_rules.gd")

var store_path: String = DEFAULT_PATH


func _init(path: String = DEFAULT_PATH) -> void:
	store_path = path


func load_settings() -> Dictionary:
	if not FileAccess.file_exists(store_path):
		return Rules.default_settings()
	var f: FileAccess = FileAccess.open(store_path, FileAccess.READ)
	if f == null:
		return Rules.default_settings()
	var raw: String = f.get_as_text()
	f.close()
	return Rules.decode(raw)


func save_settings(data: Dictionary) -> Dictionary:
	var cleaned: Dictionary = Rules.sanitize(data)
	var f: FileAccess = FileAccess.open(store_path, FileAccess.WRITE)
	if f != null:
		f.store_string(Rules.encode(cleaned))
		f.close()
	return cleaned


func is_muted() -> bool:
	return bool(load_settings().get("muted", false))


func delete_settings() -> bool:
	if not FileAccess.file_exists(store_path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path)) == OK
