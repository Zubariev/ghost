## A painted window's opening and closing (user decision 2026-12-04, WindowSwing): its progress
## follows the object state over the configured seconds both ways, with time injected; a window
## first seen (or seen again after another room) starts settled; a reversal turns back from where
## it is; the leaves narrow toward their hinges; the light follows the swing.
extends GdUnitTestSuite

const CONFIG := {"seconds": 0.6, "open_light_gain": 1.3, "forget_after": 0.5}
const KEY := "living_room/living_window"


func test_a_window_first_seen_is_settled() -> void:
	var swing := WindowSwing.new(CONFIG)
	assert_float(swing.progress(KEY, true, 10.0)).is_equal(1.0)
	assert_float(swing.progress("kitchen/kitchen_window", false, 10.0)).is_equal(0.0)


func test_it_opens_over_the_configured_seconds() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, false, 1.0)
	assert_float(swing.progress(KEY, true, 1.0)).is_equal(0.0)   # the state just changed: still shut
	assert_float(swing.progress(KEY, true, 1.3)).is_equal_approx(0.5, 0.0001)
	assert_float(swing.progress(KEY, true, 1.6)).is_equal_approx(1.0, 0.0001)
	assert_float(swing.progress(KEY, true, 1.9)).is_equal(1.0)


func test_it_closes_the_same_way() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, true, 2.0)
	swing.progress(KEY, false, 2.0)
	assert_float(swing.progress(KEY, false, 2.15)).is_equal_approx(0.75, 0.0001)
	assert_float(swing.progress(KEY, false, 2.6)).is_equal(0.0)


func test_a_reversal_mid_way_turns_back_from_where_it_is() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, false, 0.0)
	swing.progress(KEY, true, 0.0)
	assert_float(swing.progress(KEY, true, 0.24)).is_equal_approx(0.4, 0.0001)
	assert_float(swing.progress(KEY, false, 0.24)).is_equal_approx(0.4, 0.0001)   # no jump
	assert_float(swing.progress(KEY, false, 0.36)).is_equal_approx(0.2, 0.0001)
	assert_float(swing.progress(KEY, false, 0.48)).is_equal(0.0)


func test_a_window_not_drawn_for_a_while_is_shown_settled() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, false, 0.0)
	# opened while the ghost was in another room: no swing replayed on coming back
	assert_float(swing.progress(KEY, true, 5.0)).is_equal(1.0)


func test_windows_are_tracked_apart() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, false, 0.0)
	swing.progress("kitchen/kitchen_window", false, 0.0)
	swing.progress(KEY, true, 0.1)
	assert_float(swing.progress(KEY, true, 0.4)).is_equal_approx(0.5, 0.0001)
	assert_float(swing.progress("kitchen/kitchen_window", false, 0.4)).is_equal(0.0)


func test_zero_seconds_switches_at_once() -> void:
	var swing := WindowSwing.new({"seconds": 0.0})
	swing.progress(KEY, false, 0.0)
	assert_float(swing.progress(KEY, true, 0.01)).is_equal(1.0)


func test_the_leaves_narrow_toward_their_hinges() -> void:
	var sash := Rect2(100, 50, 80, 120)
	var shut: Array[Rect2] = WindowSwing.leaf_rects(sash, 0.0)
	assert_object(shut[0]).is_equal(Rect2(100, 50, 40, 120))
	assert_object(shut[1]).is_equal(Rect2(140, 50, 40, 120))
	var half: Array[Rect2] = WindowSwing.leaf_rects(sash, 0.5)
	assert_float(half[0].position.x).is_equal(100.0)   # pinned at the left hinge
	assert_float(half[1].end.x).is_equal_approx(180.0, 0.0001)   # pinned at the right hinge
	assert_float(half[0].size.x).is_between(20.0, 35.0)
	assert_float(WindowSwing.leaf_rects(sash, 1.0)[0].size.x).is_equal_approx(0.0, 0.0001)


func test_the_open_painting_fades_in_over_the_first_half() -> void:
	assert_float(WindowSwing.open_alpha(0.0)).is_equal(0.0)
	assert_float(WindowSwing.open_alpha(0.25)).is_between(0.3, 0.7)
	assert_float(WindowSwing.open_alpha(0.5)).is_equal(1.0)


func test_the_light_follows_the_swing() -> void:
	var swing := WindowSwing.new(CONFIG)
	assert_float(swing.light_gain(0.0)).is_equal(1.0)
	assert_float(swing.light_gain(0.5)).is_equal_approx(1.15, 0.0001)
	assert_float(swing.light_gain(1.0)).is_equal_approx(1.3, 0.0001)


func test_settle_shows_every_window_as_it_is() -> void:
	var swing := WindowSwing.new(CONFIG)
	swing.progress(KEY, false, 0.0)
	swing.progress(KEY, true, 0.1)   # swinging open
	swing.settle()   # the view shows another room
	assert_float(swing.progress(KEY, true, 0.2)).is_equal(1.0)
