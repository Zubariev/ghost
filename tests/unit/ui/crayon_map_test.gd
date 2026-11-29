## The daughter's crayon map (sprint 003, S3-C1, user review 2026-11-29): the drawing stays on the
## real plan (outlines hug their rooms, scribbles stay inside), never jitters between frames (same
## seed, same lines), and the yards are green while rooms take crayons from the box.
extends GdUnitTestSuite

const ROOM := Rect2(20, 30, 40, 24)


func test_the_same_room_is_drawn_the_same_every_frame() -> void:
	assert_array(Array(CrayonMap.outline(ROOM, "kitchen"))).is_equal(Array(CrayonMap.outline(ROOM, "kitchen")))
	assert_array(Array(CrayonMap.scribble(ROOM, "kitchen")[0])).is_equal(Array(CrayonMap.scribble(ROOM, "kitchen")[0]))


func test_different_rooms_wobble_differently() -> void:
	assert_array(Array(CrayonMap.outline(ROOM, "kitchen"))).is_not_equal(Array(CrayonMap.outline(ROOM, "hall")))


func test_the_outline_hugs_the_room() -> void:
	var near: Rect2 = ROOM.grow(CrayonMap.WOBBLE_PX + 0.01)
	for p: Vector2 in CrayonMap.outline(ROOM, "attic"):
		assert_bool(near.has_point(p)).override_failure_message("outline point %s strays from %s" % [p, ROOM]).is_true()


func test_the_scribble_stays_inside_the_room() -> void:
	var strokes: Array[PackedVector2Array] = CrayonMap.scribble(ROOM, "library")
	assert_int(strokes.size()).is_equal(1)
	assert_int(strokes[0].size()).is_greater(4)
	for p: Vector2 in strokes[0]:
		assert_bool(ROOM.grow(0.01).has_point(p)).override_failure_message("scribble point %s outside %s" % [p, ROOM]).is_true()


func test_a_room_too_small_gets_no_scribble() -> void:
	assert_array(CrayonMap.scribble(Rect2(0, 0, 3, 3), "x")).is_empty()


func test_yards_are_green_and_rooms_use_the_crayon_box() -> void:
	assert_that(CrayonMap.room_colour("front_yard", true)).is_equal(CrayonMap.YARD)
	assert_bool(CrayonMap.CRAYONS.has(CrayonMap.room_colour("kitchen", false))).is_true()


func test_the_roof_stands_on_the_top_floor() -> void:
	var rooms: Array[Rect2] = [Rect2(10, 20, 30, 10), Rect2(40, 20, 30, 10)]
	var roof: PackedVector2Array = CrayonMap.roof(rooms, 12.0)
	assert_int(roof.size()).is_equal(3)
	assert_float(roof[0].y).is_equal(20.0)
	assert_float(roof[2].y).is_equal(20.0)
	assert_float(roof[1].y).is_less(20.0 - 10.0)
	assert_bool(CrayonMap.roof([], 12.0).is_empty()).is_true()


func test_a_room_is_outlined_in_a_darker_shade_of_its_own_crayon() -> void:
	var fill: Color = CrayonMap.room_colour("kitchen", false)
	var line: Color = CrayonMap.outline_colour(fill)
	assert_float(line.v).is_less(fill.v)
	assert_float(absf(line.h - fill.h)).is_less(0.02)
