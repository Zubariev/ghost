## The prop layout editor's document (2026-12-06): dragging maps the screen back to the floor,
## a piece's gameplay moves and grows with it, wall pieces stay on the wall, undo restores in
## place, unchanged entries stay unchanged, and the no-go warnings.
extends GdUnitTestSuite

const ROOM: String = "room"
const SIZE := Vector2(4, 4)
const EPS := Vector2(0.0001, 0.0001)
const TABLE: int = 0
const PAINTING: int = 1
const BOX: int = 2
const STAIRS: int = 3


func _model() -> PropEditorModel:
	var furniture: Dictionary = {
		"rooms": {ROOM: [
			{"kind": "table", "u": 0.5, "v": 0.5, "object": "meal"},
			{"kind": "painting", "u": 0.3, "v": 0.0, "decor": true},
			{"kind": "box", "u": 0.2, "v": 0.8},
			{"kind": "stairs", "u": 0.8, "v": 0.15},
			{"kind": "spider", "u": 0.1, "v": 0.1}]},
		"object_seats": {"meal": [[2.0, 2.5], [], [2.5, 2.0, 1.0, 0.0]]}}
	var movement: Dictionary = {"clearance": 0.1, "door_inset": 0.5, "cell_m": 0.125,
		"footprints": {"table": [0.5, 0.25], "box": [0.2, 0.2], "stairs": [0.4, 0.3]},
		"stairs": {ROOM: {"path": [[0.8, 0.3, 0.0, 1.0], [0.8, 0.1, 1.0, 1.0]]}}}
	var doors: Dictionary = {ROOM: [{"to": "west", "uv": Vector2(0.0, 0.5), "stairs": false},
		{"to": "east", "uv": Vector2(1.0, 0.5), "stairs": false}]}
	return PropEditorModel.new(furniture, movement, {ROOM: SIZE}, {"kind": "spider", "reach_m": 1.0}, doors)


func after_test() -> void:
	RoomView.reset()


func test_screen_to_uv_inverts_the_floor_projection() -> void:
	# Arrange: a room that is not square, so width and depth cannot be mixed up
	RoomGeometry.set_room(Vector2(5.0, 3.5))
	for uv: Vector2 in [Vector2(0.5, 0.5), Vector2(0.1, 0.9), Vector2(0.95, 0.05), Vector2(0.3, 1.0)]:
		# Act
		var back: Vector2 = PropEditorModel.screen_to_uv(RoomGeometry.to_screen(uv))
		# Assert
		assert_vector(back).is_equal_approx(uv, EPS)
	assert_float(PropEditorModel.wall_u(RoomGeometry.back_wall_point(0.7, 0.5).x)).is_equal_approx(0.7, 0.0001)


func test_moving_a_piece_moves_its_footprint_and_use_places() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	var before: Rect2 = model.footprint(ROOM, TABLE)
	# Act
	var moved: bool = model.move_to(ROOM, TABLE, Vector2(0.6, 0.4))
	# Assert: 0.1 floor units = 0.4 m each way
	assert_bool(moved).is_true()
	assert_vector(model.footprint(ROOM, TABLE).get_center()).is_equal_approx(Vector2(0.6, 0.4), EPS)
	assert_vector(model.footprint(ROOM, TABLE).size).is_equal_approx(before.size, EPS)
	var seats: Array = model.object_seats["meal"]
	assert_vector(Vector2(seats[0][0], seats[0][1])).is_equal_approx(Vector2(2.4, 2.1), EPS)
	assert_array(seats[1]).is_empty()
	assert_vector(Vector2(seats[2][0], seats[2][1])).is_equal_approx(Vector2(2.9, 1.6), EPS)


func test_scaling_grows_the_footprint_and_spreads_the_use_places() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.scale_by(ROOM, TABLE, 2.0)
	# Assert: footprint 1.0 x 0.5 m -> 2.0 x 1.0 m; a seat 0.5 m from the centre now 1.0 m away
	assert_float(PropPose.scale_of(model.piece(ROOM, TABLE))).is_equal(2.0)
	assert_vector(model.footprint(ROOM, TABLE).size * SIZE).is_equal_approx(Vector2(2.0, 1.0), EPS)
	assert_vector(model.footprint(ROOM, TABLE).get_center()).is_equal_approx(Vector2(0.5, 0.5), EPS)
	var seat: Array = model.object_seats["meal"][0]
	assert_vector(Vector2(seat[0], seat[1])).is_equal_approx(Vector2(2.0, 3.0), EPS)


func test_mirroring_mirrors_the_use_places_and_their_facing() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.toggle_flip(ROOM, TABLE)
	# Assert
	assert_bool(model.piece(ROOM, TABLE)["flip"]).is_true()
	assert_array(model.object_seats["meal"][2]).is_equal([1.5, 2.0, -1.0, 0.0])


func test_turning_keeps_the_footprint_axis_aligned() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	var before: Rect2 = model.footprint(ROOM, TABLE)
	# Act
	model.rotate_by(ROOM, TABLE, 90.0)
	model.rotate_by(ROOM, TABLE, 100.0)
	# Assert: wraps to -170; the footprint is untouched
	assert_float(PropPose.rot_deg(model.piece(ROOM, TABLE))).is_equal_approx(-170.0, 0.001)
	assert_vector(model.footprint(ROOM, TABLE).size).is_equal_approx(before.size, EPS)


func test_wall_piece_slides_along_the_wall_and_keeps_its_height() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.begin_drag(ROOM, PAINTING)
	model.drag_to(ROOM, PAINTING, Vector2(0.7, 0.6))
	model.end_drag()
	# Assert
	assert_float(float(model.piece(ROOM, PAINTING)["u"])).is_equal(0.7)
	assert_float(float(model.piece(ROOM, PAINTING)["v"])).is_equal(0.0)


func test_moving_the_stairs_moves_their_climb_path() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.move_to(ROOM, STAIRS, Vector2(0.7, 0.15))
	# Assert
	var path: Array = model.stairs[ROOM]["path"]
	assert_float(float(path[0][0])).is_equal_approx(0.7, 0.0001)
	assert_float(float(path[1][2])).is_equal(1.0)
	assert_bool(model.changed_stairs().has(ROOM)).is_true()


func test_undo_and_redo_restore_the_same_entry_in_place() -> void:
	# Arrange: the room view's layout holds these very dictionaries
	var model: PropEditorModel = _model()
	var held: Dictionary = model.piece(ROOM, BOX)
	model.move_to(ROOM, BOX, Vector2(0.3, 0.7))
	# Act / Assert
	assert_bool(model.undo()).is_true()
	assert_float(float(held["u"])).is_equal(0.2)
	assert_bool(model.redo()).is_true()
	assert_float(float(held["u"])).is_equal(0.3)
	assert_bool(model.redo()).is_false()


func test_a_drag_is_one_undo_step() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.begin_drag(ROOM, BOX)
	for x: float in [0.25, 0.3, 0.35]:
		model.drag_to(ROOM, BOX, Vector2(x, 0.8))
	model.end_drag()
	model.undo()
	# Assert
	assert_float(float(model.piece(ROOM, BOX)["u"])).is_equal(0.2)
	assert_bool(model.can_undo()).is_false()


func test_only_changed_entries_are_listed_and_a_round_trip_is_no_change() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.nudge(ROOM, BOX, Vector2(0.05, 0.0))
	model.scale_by(ROOM, PAINTING, 1.05)
	model.nudge(ROOM, BOX, Vector2(-0.05, 0.0))
	# Assert: the box is back exactly; only the painting changed
	var changes: Array[Dictionary] = model.changed_entries()
	assert_int(changes.size()).is_equal(1)
	assert_int(int(changes[0]["index"])).is_equal(PAINTING)
	assert_bool(model.is_dirty()).is_true()


func test_scaling_back_to_one_removes_the_field() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.scale_by(ROOM, BOX, 2.0)
	model.scale_by(ROOM, BOX, 0.5)
	# Assert
	assert_bool(model.piece(ROOM, BOX).has("scale")).is_false()
	assert_bool(model.is_dirty()).is_false()


func test_reset_puts_the_piece_and_its_use_places_back() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	model.move_to(ROOM, TABLE, Vector2(0.3, 0.3))
	model.toggle_flip(ROOM, TABLE)
	# Act
	model.reset_piece(ROOM, TABLE)
	# Assert
	assert_bool(model.is_dirty()).is_false()
	assert_bool(model.piece(ROOM, TABLE).has("flip")).is_false()


func test_saved_layout_gives_no_warning_for_the_box() -> void:
	assert_array(_model().warnings(ROOM, BOX)).is_empty()


func test_piece_pushed_into_a_doorway_warns() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.move_to(ROOM, BOX, Vector2(0.05, 0.5))
	# Assert
	assert_str(", ".join(model.warnings(ROOM, BOX))).contains("in front of the door to west")


func test_piece_pushed_onto_the_stairs_warns() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.move_to(ROOM, BOX, Vector2(0.8, 0.2))
	# Assert
	assert_str(", ".join(model.warnings(ROOM, BOX, false))).contains("on the stairs")


func test_piece_pushed_into_the_spider_zone_warns() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.move_to(ROOM, BOX, Vector2(0.2, 0.2))
	# Assert
	assert_str(", ".join(model.warnings(ROOM, BOX, false))).contains("spider")


func test_new_overlap_with_another_footprint_warns() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	# Act
	model.move_to(ROOM, BOX, Vector2(0.55, 0.55))
	# Assert
	assert_str(", ".join(model.warnings(ROOM, BOX, false))).contains("overlaps the footprint of table #0")


func test_piece_pushed_onto_the_family_walk_warns() -> void:
	# Arrange: a point the family walks over today (door to door, round the table)
	var model: PropEditorModel = _model()
	var walk: PackedVector2Array = model.saved_routes(ROOM)[0]["points"]
	var on_walk: Vector2 = walk[0].lerp(walk[1], 0.5) if walk.size() == 2 else walk[1]
	# Act
	model.move_to(ROOM, BOX, on_walk)
	# Assert
	assert_str(", ".join(model.warnings(ROOM, BOX))).contains("walking path")


## A painting hung with its picture 1.0..1.6 m up the wall (as the editor measures it from the art).
static func _span(_piece: Dictionary) -> Vector2:
	return Vector2(1.0, 1.6)


func test_dragging_a_wall_piece_up_changes_its_height_and_clamps_to_the_wall() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	model.picture_span = _span
	# Act: drag along the wall and 0.4 m up
	model.begin_drag(ROOM, PAINTING)
	model.drag_to(ROOM, PAINTING, Vector2(0.6, 0.0), 0.4)
	model.end_drag()
	# Assert
	var p: Dictionary = model.piece(ROOM, PAINTING)
	assert_float(float(p["u"])).is_equal(0.6)
	assert_float(float(p["v"])).is_equal(0.0)
	assert_float(PropPose.lift_m(p)).is_equal_approx(0.4, 0.0001)
	# Act: far above the ceiling, then far below the floor
	model.drag_to(ROOM, PAINTING, Vector2(0.6, 0.0), 9.0)
	var top: float = PropPose.lift_m(model.piece(ROOM, PAINTING))
	model.drag_to(ROOM, PAINTING, Vector2(0.6, 0.0), -9.0)
	var bottom: float = PropPose.lift_m(model.piece(ROOM, PAINTING))
	model.end_drag()
	# Assert: picture top at the ceiling (2.9 m), picture bottom on the floor
	assert_float(top).is_equal_approx(RoomGeometry.WALL_HEIGHT_M - 1.6, 0.0001)
	assert_float(bottom).is_equal_approx(-1.0, 0.0001)


func test_nudging_a_wall_piece_up_and_back_removes_the_field() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	model.picture_span = _span
	# Act
	var up: bool = model.lift_by(ROOM, PAINTING, 0.05)
	var lifted: float = PropPose.lift_m(model.piece(ROOM, PAINTING))
	model.lift_by(ROOM, PAINTING, -0.05)
	# Assert
	assert_bool(up).is_true()
	assert_float(lifted).is_equal_approx(0.05, 0.0001)
	assert_bool(model.piece(ROOM, PAINTING).has("lift_m")).is_false()
	assert_bool(model.can_lift(model.piece(ROOM, TABLE))).is_false()
	assert_bool(model.lift_by(ROOM, TABLE, 0.05)).is_false()


static func _floor_span(_piece: Dictionary) -> Vector2:
	return Vector2(0.0, 2.2)


func test_a_window_painted_down_to_the_floor_still_moves_up_and_down() -> void:
	# Arrange: the dining room's tall window starts at the floor (bug 2026-12-06: it only slid)
	var model := PropEditorModel.new({"rooms": {ROOM: [{"kind": "window", "u": 0.5, "v": 0.0, "object": "window_room"},
		{"kind": "fireplace", "u": 0.3, "v": 0.0}]}}, {}, {ROOM: SIZE})
	model.picture_span = _floor_span
	# Act
	var up: bool = model.lift_by(ROOM, 0, 0.2)
	# Assert: the window rises; a floor-standing wall piece still only slides
	assert_bool(up).is_true()
	assert_float(PropPose.lift_m(model.piece(ROOM, 0))).is_equal_approx(0.2, 0.0001)
	assert_bool(model.can_lift(model.piece(ROOM, 1))).is_false()


func test_a_moved_and_raised_window_keeps_its_object_place() -> void:
	# Arrange: a window the game opens and closes, read through the same entries the game reads
	var model := PropEditorModel.new({"rooms": {ROOM: [{"kind": "window", "u": 0.3, "v": 0.0, "object": "window_room"}]}}, {}, {ROOM: SIZE})
	model.picture_span = _span
	var layout := RoomLayout.new(model.rooms, null)
	# Act
	model.begin_drag(ROOM, 0)
	model.drag_to(ROOM, 0, Vector2(0.7, 0.3), 0.3)
	model.end_drag()
	# Assert: the swing and gameplay follow its floor point; the object is the same
	assert_vector(layout.object_uv(ROOM, "window_room")).is_equal(Vector2(0.7, 0.0))
	assert_float(PropPose.lift_m(layout.pieces(ROOM)[0])).is_equal_approx(0.3, 0.0001)
	assert_str(String(layout.pieces(ROOM)[0]["object"])).is_equal("window_room")


func test_deleting_decor_removes_it_and_undo_restores_it() -> void:
	# Arrange
	var model: PropEditorModel = _model()
	var layout := RoomLayout.new(model.rooms, null)
	var before: int = model.count(ROOM)
	# Act
	var refused: Array[String] = model.delete_piece(ROOM, PAINTING)
	# Assert: gone from the drawing, listed for saving, the others unchanged
	assert_array(refused).is_empty()
	assert_int(layout.pieces(ROOM).size()).is_equal(before - 1)
	assert_str(String(model.piece(ROOM, PAINTING)["kind"])).is_equal("box")
	assert_int(model.deleted_entries().size()).is_equal(1)
	assert_int(int(model.deleted_entries()[0]["index"])).is_equal(PAINTING)
	assert_bool(model.changed_entries().is_empty()).is_true()
	assert_bool(model.is_dirty()).is_true()
	# Act: undo
	model.undo()
	# Assert
	assert_int(layout.pieces(ROOM).size()).is_equal(before)
	assert_str(String(model.piece(ROOM, PAINTING)["kind"])).is_equal("painting")
	assert_bool(model.is_dirty()).is_false()
	# Act: redo, then move the box that slid into its place: it is still found as the box
	model.redo()
	model.move_to(ROOM, PAINTING, Vector2(0.25, 0.8))
	assert_int(int(model.changed_entries()[0]["saved_index"])).is_equal(BOX)


func test_deleting_a_referenced_piece_is_refused_with_its_reason() -> void:
	# Arrange: the table is the object "meal"; the stairs have a climb path
	var model: PropEditorModel = _model()
	model.refs = PropEditorRefs.new({"rooms.json": {"objects": [{"id": "meal"}]}})
	# Act
	var table: Array[String] = model.delete_piece(ROOM, TABLE)
	var stairs: Array[String] = model.delete_piece(ROOM, STAIRS)
	# Assert
	assert_str(", ".join(table)).contains("object meal").contains("rooms.json")
	assert_str(", ".join(stairs)).contains("movement.json")
	assert_int(model.count(ROOM)).is_equal(5)
	assert_bool(model.can_undo()).is_false()
