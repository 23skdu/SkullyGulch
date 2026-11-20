class_name DailyHighScoreStore
extends RefCounted

## File persistence wrapper for DailyHighScoreRules (user://daily_high_scores.json).

const DEFAULT_PATH: String = "user://daily_high_scores.json"
const Rules = preload("res://scripts/core/daily_high_score_rules.gd")

var store_path: String = DEFAULT_PATH


func _init(path: String = DEFAULT_PATH) -> void:
	store_path = path


func today_key() -> String:
	return Rules.date_key_from_dict(Time.get_datetime_dict_from_system(false))


func load_board(day_override: String = "") -> Dictionary:
	var today: String = today_key() if day_override.is_empty() else day_override
	if not FileAccess.file_exists(store_path):
		return Rules.empty_board(today)
	var f: FileAccess = FileAccess.open(store_path, FileAccess.READ)
	if f == null:
		return Rules.empty_board(today)
	var raw: String = f.get_as_text()
	f.close()
	var decoded: Dictionary = Rules.decode(raw, today)
	if not Rules.is_same_day(String(decoded.get("date", "")), today):
		return Rules.empty_board(today)
	return decoded


func submit(score: int, level: int, day_override: String = "") -> Dictionary:
	var today: String = today_key() if day_override.is_empty() else day_override
	var board: Dictionary = load_board(today)
	var updated: Dictionary = Rules.record_score(board, score, level, today)
	var f: FileAccess = FileAccess.open(store_path, FileAccess.WRITE)
	if f != null:
		f.store_string(Rules.encode(updated))
		f.close()
	return updated


func best_today(day_override: String = "") -> int:
	var today: String = today_key() if day_override.is_empty() else day_override
	return Rules.best_for_day(load_board(today), today)


func banner_text(day_override: String = "") -> String:
	var today: String = today_key() if day_override.is_empty() else day_override
	return Rules.format_banner(load_board(today), today)
