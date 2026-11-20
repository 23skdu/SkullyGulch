extends GutTest

## 100% public API unit coverage for DailyHighScoreRules.


func after_each() -> void:
	assert_no_new_orphans()


func test_date_key_and_same_day_check() -> void:
	var key: String = DailyHighScoreRules.date_key_from_dict({"year": 2026, "month": 4, "day": 7})
	assert_eq(key, "2026-04-07")
	assert_true(DailyHighScoreRules.is_same_day("2026-04-07", "2026-04-07"))
	assert_false(DailyHighScoreRules.is_same_day("2026-04-06", "2026-04-07"))
	assert_false(DailyHighScoreRules.is_same_day("", "2026-04-07"))


func test_record_score_ranks_caps_and_rolls_over_daily() -> void:
	var today: String = "2026-11-19"
	var board: Dictionary = DailyHighScoreRules.empty_board(today)
	assert_eq(DailyHighScoreRules.best_for_day(board, today), 0)
	assert_true(DailyHighScoreRules.format_banner(board, today).contains("$0"))

	for s: int in [50, 220, 140, 310, 90, 450, 0, -10]:
		board = DailyHighScoreRules.record_score(board, s, 3, today)
	assert_eq(DailyHighScoreRules.best_for_day(board, today), 450)
	assert_eq((board["entries"] as Array).size(), DailyHighScoreRules.MAX_ENTRIES)
	assert_true(DailyHighScoreRules.format_banner(board, today).contains("$450"))

	# Next calendar day automatically resets the daily board
	var tomorrow: String = "2026-11-20"
	assert_eq(DailyHighScoreRules.best_for_day(board, tomorrow), 0)
	var next_board: Dictionary = DailyHighScoreRules.record_score(board, 80, 2, tomorrow)
	assert_eq(DailyHighScoreRules.best_for_day(next_board, tomorrow), 80)
	assert_eq((next_board["entries"] as Array).size(), 1)


func test_encode_decode_round_trip_and_invalid_input() -> void:
	var today: String = "2026-11-19"
	var board: Dictionary = DailyHighScoreRules.record_score(
		DailyHighScoreRules.empty_board(today), 175, 4, today
	)
	var encoded: String = DailyHighScoreRules.encode(board)
	var decoded: Dictionary = DailyHighScoreRules.decode(encoded, today)
	assert_eq(DailyHighScoreRules.best_for_day(decoded, today), 175)

	var bad: Dictionary = DailyHighScoreRules.decode("not-json", today)
	assert_eq(DailyHighScoreRules.best_for_day(bad, today), 0)
	var empty_dec: Dictionary = DailyHighScoreRules.decode("", today)
	assert_eq(DailyHighScoreRules.best_for_day(empty_dec, today), 0)
