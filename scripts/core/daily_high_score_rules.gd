class_name DailyHighScoreRules
extends RefCounted

## Pure daily high score rules. Tracks top bounties for the current calendar day
## (YYYY-MM-DD) and automatically resets when a new day begins.

const MAX_ENTRIES: int = 5
const FORMAT_VERSION: int = 1


static func date_key_from_dict(dt: Dictionary) -> String:
	var y: int = clampi(int(dt.get("year", 1970)), 1970, 9999)
	var m: int = clampi(int(dt.get("month", 1)), 1, 12)
	var d: int = clampi(int(dt.get("day", 1)), 1, 31)
	return "%04d-%02d-%02d" % [y, m, d]


static func is_same_day(saved_date: String, today: String) -> bool:
	return not saved_date.is_empty() and saved_date == today


static func empty_board(today: String) -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"date": today,
		"best": 0,
		"best_level": 1,
		"entries": [],
	}


static func record_score(
	board: Dictionary,
	score: int,
	level: int,
	today: String
) -> Dictionary:
	var active: Dictionary = (
		board.duplicate(true)
		if is_same_day(String(board.get("date", "")), today)
		else empty_board(today)
	)
	if score <= 0:
		return active
	var raw_entries: Variant = active.get("entries", [])
	var entries: Array[Dictionary] = []
	if raw_entries is Array:
		for item in raw_entries:
			if item is Dictionary:
				entries.append((item as Dictionary).duplicate())
	entries.append({
		"score": score,
		"level": maxi(1, level),
	})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("score", 0))
		var sb: int = int(b.get("score", 0))
		if sa != sb:
			return sa > sb
		return int(a.get("level", 1)) > int(b.get("level", 1))
	)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	active["date"] = today
	active["entries"] = entries
	active["best"] = int(entries[0].get("score", 0))
	active["best_level"] = int(entries[0].get("level", 1))
	return active


static func best_for_day(board: Dictionary, today: String) -> int:
	if not is_same_day(String(board.get("date", "")), today):
		return 0
	return maxi(0, int(board.get("best", 0)))


static func format_banner(board: Dictionary, today: String) -> String:
	var best: int = best_for_day(board, today)
	if best <= 0:
		return "DAILY HIGH SCORE (%s): $0" % today
	var lvl: int = maxi(1, int(board.get("best_level", 1)))
	return "DAILY HIGH SCORE (%s): $%d  ·  LVL %d" % [today, best, lvl]


static func encode(board: Dictionary) -> String:
	return JSON.stringify(board)


static func decode(raw: String, fallback_today: String = "") -> Dictionary:
	if raw.strip_edges().is_empty():
		return empty_board(fallback_today)
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return empty_board(fallback_today)
	if not (parser.data is Dictionary):
		return empty_board(fallback_today)
	var data: Dictionary = parser.data as Dictionary
	if int(data.get("version", 0)) != FORMAT_VERSION:
		return empty_board(fallback_today)
	return data
