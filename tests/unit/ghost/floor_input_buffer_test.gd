## Changing floor with Space and W/S in either order (user request 2026-12-04; FloorInputBuffer):
## held together, pressed together, or one after the other within the window; too late does nothing.
extends GdUnitTestSuite

const WINDOW_S: float = 0.4
const UP: int = 1
const DOWN: int = -1


func _buffer() -> FloorInputBuffer:
	return FloorInputBuffer.new(WINDOW_S)


func test_w_held_then_space_goes_up() -> void:
	assert_int(_buffer().press_floor(10.0, true, false)).is_equal(UP)


func test_s_held_then_space_goes_down() -> void:
	assert_int(_buffer().press_floor(10.0, false, true)).is_equal(DOWN)


func test_w_and_s_held_then_space_waits() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_floor(10.0, true, true)).is_equal(0)
	assert_bool(buffer.is_waiting(10.0)).is_true()


func test_w_tapped_then_space_goes_up() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_direction(10.0, UP)).is_equal(0)
	assert_int(buffer.press_floor(10.3, false, false)).is_equal(UP)


func test_s_tapped_then_space_goes_down() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_direction(10.0, DOWN)).is_equal(0)
	assert_int(buffer.press_floor(10.3, false, false)).is_equal(DOWN)


func test_space_then_w_goes_up() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_floor(10.0, false, false)).is_equal(0)
	assert_int(buffer.press_direction(10.3, UP)).is_equal(UP)


func test_space_then_s_goes_down() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_floor(10.0, false, false)).is_equal(0)
	assert_int(buffer.press_direction(10.3, DOWN)).is_equal(DOWN)


func test_simultaneous_space_first_goes_up() -> void:
	var buffer := _buffer()
	assert_int(buffer.press_floor(10.0, false, false)).is_equal(0)
	assert_int(buffer.press_direction(10.0, UP)).is_equal(UP)


func test_simultaneous_w_first_goes_up() -> void:
	# the W event arrives first and W is held when the Space event arrives in the same frame
	var buffer := _buffer()
	assert_int(buffer.press_direction(10.0, UP)).is_equal(0)
	assert_int(buffer.press_floor(10.0, true, false)).is_equal(UP)


func test_space_exactly_at_window_edge_still_counts() -> void:
	# from 0.0 so the sum is exact in floating point (10.0 + 0.4 - 10.0 is a hair over 0.4)
	var buffer := _buffer()
	buffer.press_floor(0.0, false, false)
	assert_int(buffer.press_direction(WINDOW_S, DOWN)).is_equal(DOWN)


func test_space_then_w_too_late_does_nothing() -> void:
	var buffer := _buffer()
	buffer.press_floor(10.0, false, false)
	assert_int(buffer.press_direction(10.0 + WINDOW_S + 0.1, UP)).is_equal(0)


func test_w_tapped_then_space_too_late_does_nothing() -> void:
	var buffer := _buffer()
	buffer.press_direction(10.0, UP)
	assert_int(buffer.press_floor(10.0 + WINDOW_S + 0.1, false, false)).is_equal(0)


func test_a_change_uses_up_both_keys() -> void:
	var buffer := _buffer()
	buffer.press_floor(10.0, false, false)
	assert_int(buffer.press_direction(10.1, UP)).is_equal(UP)
	# a second W right after must not change floor again, nor a Space that follows it count twice
	assert_int(buffer.press_direction(10.2, UP)).is_equal(0)
	assert_bool(buffer.is_waiting(10.2)).is_false()


func test_held_change_forgets_an_earlier_tap() -> void:
	var buffer := _buffer()
	buffer.press_direction(10.0, DOWN)
	assert_int(buffer.press_floor(10.1, true, false)).is_equal(UP)
	assert_int(buffer.press_floor(10.2, false, false)).is_equal(0)


func test_lone_space_reports_unanswered_once_after_window() -> void:
	var buffer := _buffer()
	buffer.press_floor(10.0, false, false)
	assert_bool(buffer.take_unanswered_floor(10.0 + WINDOW_S * 0.5)).is_false()
	assert_bool(buffer.take_unanswered_floor(10.0 + WINDOW_S + 0.1)).is_true()
	assert_bool(buffer.take_unanswered_floor(10.0 + WINDOW_S + 0.2)).is_false()


func test_answered_space_is_not_reported_unanswered() -> void:
	var buffer := _buffer()
	buffer.press_floor(10.0, false, false)
	buffer.press_direction(10.1, UP)
	assert_bool(buffer.take_unanswered_floor(11.0)).is_false()


func test_window_comes_from_the_constructor() -> void:
	var buffer := FloorInputBuffer.new(1.0)
	buffer.press_floor(10.0, false, false)
	assert_int(buffer.press_direction(10.9, DOWN)).is_equal(DOWN)
