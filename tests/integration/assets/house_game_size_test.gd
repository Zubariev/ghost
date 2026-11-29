## house_game.gd stays small (sprint 003 P5): each feature gets its own class, and capture runs live
## in src/game/captures/. The sprint started at 1807 lines; it may grow by about 120 net lines a
## sprint. Raise LIMIT on purpose at a sprint's start, never to make a feature fit.
extends GdUnitTestSuite

const PATH: String = "res://src/game/house_game.gd"
## 1807 (sprint 003 start) + 138 (sprint 003, measured 2026-11-29) + a little slack.
const LIMIT: int = 1960


func test_the_game_class_does_not_keep_growing() -> void:
	var lines: int = FileAccess.get_file_as_string(PATH).split("\n").size()
	assert_int(lines).override_failure_message("house_game.gd has %d lines (limit %d): move the feature into its own class" % [lines, LIMIT]).is_less_equal(LIMIT)
