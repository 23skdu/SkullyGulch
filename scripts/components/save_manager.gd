class_name SaveManager
extends Node

## Disk persistence wrapper around GameState + SaveRules (JSON in user://).

signal save_completed(path: String)
signal load_completed(path: String)

@export var save_path: String = SaveRules.DEFAULT_SAVE_PATH

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func save_game(state: Node = null) -> bool:
	var target: Node = state if state != null else get_node_or_null("/root/GameState")
	if target == null or not target.has_method("serialize"):
		return false
	var snapshot: Dictionary = target.call("serialize")
	var payload: String = SaveRules.encode(snapshot, int(Time.get_unix_time_from_system()))
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(payload)
	file.close()
	save_completed.emit(save_path)
	return true

func load_game(state: Node = null) -> bool:
	if not has_save():
		return false
	var target: Node = state if state != null else get_node_or_null("/root/GameState")
	if target == null or not target.has_method("deserialize"):
		return false
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var raw: String = file.get_as_text()
	file.close()
	var envelope: Dictionary = SaveRules.decode(raw)
	if envelope.is_empty():
		return false
	var ok: bool = bool(target.call("deserialize", SaveRules.extract_state(envelope)))
	if ok:
		load_completed.emit(save_path)
	return ok

func delete_save() -> bool:
	if not has_save():
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path)) == OK

