## Per-piece look overrides from furniture.json (prop layout editor, user request 2026-12-06):
## "scale", "rot_deg" and "flip". An entry without them draws, blocks and hides exactly as before;
## scale grows the walking footprint and the sight blocker with the picture.
extends GdUnitTestSuite

const FOOT := Vector2(400, 500)


func test_entry_without_fields_has_the_identity_pose() -> void:
	# Arrange
	var piece: Dictionary = {"kind": "sofa", "u": 0.5, "v": 0.5}
	# Act
	var xf: Transform2D = PropPose.transform(piece, FOOT)
	# Assert
	assert_bool(PropPose.is_default(piece)).is_true()
	assert_bool(xf.is_equal_approx(Transform2D.IDENTITY)).is_true()
	assert_float(PropPose.scale_of(piece)).is_equal(1.0)
	assert_float(PropPose.rot_deg(piece)).is_equal(0.0)
	assert_bool(PropPose.flipped(piece)).is_false()


func test_explicit_defaults_are_still_default() -> void:
	assert_bool(PropPose.is_default({"kind": "sofa", "scale": 1.0, "rot_deg": 0.0, "flip": false})).is_true()


func test_scale_grows_the_picture_about_the_pivot() -> void:
	# Arrange
	var piece: Dictionary = {"kind": "sofa", "scale": 2.0}
	# Act
	var xf: Transform2D = PropPose.transform(piece, FOOT)
	# Assert: the pivot stays put, a point 10 px above it moves to 20 px above
	assert_vector(xf * FOOT).is_equal_approx(FOOT, Vector2(0.001, 0.001))
	assert_vector(xf * (FOOT + Vector2(0, -10))).is_equal_approx(FOOT + Vector2(0, -20), Vector2(0.001, 0.001))


func test_flip_mirrors_about_the_pivot() -> void:
	# Act
	var xf: Transform2D = PropPose.transform({"kind": "chair", "flip": true}, FOOT)
	# Assert
	assert_vector(xf * (FOOT + Vector2(30, -5))).is_equal_approx(FOOT + Vector2(-30, -5), Vector2(0.001, 0.001))


func test_rotation_turns_the_picture_clockwise_on_screen() -> void:
	# Act: 90 degrees: a point to the right of the pivot goes below it (screen y is down)
	var xf: Transform2D = PropPose.transform({"kind": "chair", "rot_deg": 90.0}, FOOT)
	# Assert
	assert_vector(xf * (FOOT + Vector2(10, 0))).is_equal_approx(FOOT + Vector2(0, 10), Vector2(0.001, 0.001))


func test_rug_pose_leaves_scale_to_its_size() -> void:
	# Act: rugs grow their floor size instead (they are drawn in floor perspective)
	var xf: Transform2D = PropPose.transform({"kind": "rug", "scale": 2.0}, FOOT, false)
	# Assert
	assert_bool(xf.is_equal_approx(Transform2D.IDENTITY)).is_true()


func test_wall_hung_piece_pivots_on_its_picture_not_its_floor_point() -> void:
	# Arrange: a painting whose anchor (its floor point) is far below the image
	var rect := Rect2(380, 200, 40, 60)
	# Act / Assert
	assert_vector(PropPose.pivot(FOOT, rect, 3.4)).is_equal(rect.get_center())
	assert_vector(PropPose.pivot(FOOT, rect, 0.98)).is_equal(FOOT)
	assert_vector(PropPose.pivot(FOOT, Rect2(), 3.4)).is_equal(FOOT)


func test_footprint_scales_proportionally_and_ignores_rotation() -> void:
	# Arrange
	var half := Vector2(0.6, 0.3)
	# Act / Assert
	assert_vector(PropPose.footprint_half(half, {"scale": 1.5, "rot_deg": 90.0})).is_equal_approx(Vector2(0.9, 0.45), Vector2(0.0001, 0.0001))
	assert_vector(PropPose.footprint_half(half, {})).is_equal(half)


func test_room_paths_footprint_follows_the_entry_scale() -> void:
	# Arrange: a 1 x 1 m room, a box of half size 0.1 m
	var plain := RoomLayout.new({"room": [{"kind": "box", "u": 0.5, "v": 0.5}]}, null)
	var grown := RoomLayout.new({"room": [{"kind": "box", "u": 0.5, "v": 0.5, "scale": 2.0}]}, null)
	var config: Dictionary = {"grid_cells": [40, 24], "clearance": 0.0, "footprints": {"box": [0.1, 0.1]}}
	# Act
	var before: Rect2 = RoomPaths.new(plain, config).blocked("room")[0]
	var after: Rect2 = RoomPaths.new(grown, config).blocked("room")[0]
	# Assert: unchanged entry exactly as before; the scaled one twice the size, same centre
	assert_vector(before.size).is_equal_approx(Vector2(0.2, 0.2), Vector2(0.0001, 0.0001))
	assert_vector(after.size).is_equal_approx(Vector2(0.4, 0.4), Vector2(0.0001, 0.0001))
	assert_vector(after.get_center()).is_equal_approx(Vector2(0.5, 0.5), Vector2(0.0001, 0.0001))


func test_sight_blocker_follows_the_entry_scale() -> void:
	# Arrange
	var layout := RoomLayout.new({"room": [
		{"kind": "wardrobe", "u": 0.3, "v": 0.3, "blocks_sight": [0.1, 0.05]},
		{"kind": "wardrobe", "u": 0.7, "v": 0.3, "blocks_sight": [0.1, 0.05], "scale": 3.0}]}, null)
	# Act
	var rects: Array[Rect2] = layout.occluders("room")
	# Assert
	assert_vector(rects[0].size).is_equal_approx(Vector2(0.2, 0.1), Vector2(0.0001, 0.0001))
	assert_vector(rects[1].size).is_equal_approx(Vector2(0.6, 0.3), Vector2(0.0001, 0.0001))
	assert_vector(rects[1].get_center()).is_equal_approx(Vector2(0.7, 0.3), Vector2(0.0001, 0.0001))


func test_entry_without_lift_draws_at_todays_height() -> void:
	# Arrange: a wall piece, no "lift_m"
	var piece: Dictionary = {"kind": "window", "u": 0.3, "v": 0.0}
	# Act / Assert
	assert_float(PropPose.lift_m(piece)).is_equal(0.0)
	assert_vector(PropPose.lift_offset(piece)).is_equal(Vector2.ZERO)
	assert_bool(PropPose.is_default(piece)).is_true()


func test_lift_raises_the_whole_drawing_by_metres_on_the_wall() -> void:
	# Arrange: 0.5 m up the back wall
	var piece: Dictionary = {"kind": "window", "u": 0.3, "v": 0.0, "lift_m": 0.5}
	# Act
	var xf: Transform2D = PropPose.transform(piece, FOOT)
	# Assert: the drawing moves straight up by 0.5 m at the back wall's px per metre
	var up: float = 0.5 * RoomGeometry.px_per_m(0.0)
	assert_bool(PropPose.is_default(piece)).is_false()
	assert_vector(xf * FOOT).is_equal_approx(FOOT - Vector2(0, up), Vector2(0.001, 0.001))
	assert_vector(xf * (FOOT + Vector2(30, -40))).is_equal_approx(FOOT + Vector2(30, -40 - up), Vector2(0.001, 0.001))
