## The family's 3-day log equals the saved baseline (sprint 003, P0, task S3-D1): presentation
## work (the stairs, the monocle light, the art) must not change the simulation. When a change to
## the simulation is intended, regenerate the fixture with tools/qa/day_log_baseline.gd and record why.
extends GdUnitTestSuite

const BASELINE: String = "res://tests/unit/fixtures/day_log_baseline.txt"


func test_three_undisturbed_days_match_the_baseline_log() -> void:
	# Arrange
	var expected: PackedStringArray = FileAccess.get_file_as_string(BASELINE).strip_edges().split("\n")
	# Act
	var actual: PackedStringArray = DayLog.record(3)
	# Assert
	var first: int = -1
	for i: int in mini(expected.size(), actual.size()):
		if expected[i] != actual[i]:
			first = i
			break
	var where: String = "" if first < 0 else "line %d: expected '%s', got '%s'" % [first + 1, expected[first], actual[first]]
	assert_int(first).override_failure_message("the day log changed at " + where).is_equal(-1)
	assert_int(actual.size()).is_equal(expected.size())
	assert_int(actual.size()).override_failure_message("the log is too short to guard anything").is_greater(200)
