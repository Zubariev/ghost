## A decor piece the ghost pushes (user request 2026-12-06: the back yard's tricycle rolls away from
## the side the ghost touches it, mirrored to face the way it rolls). Presentation only.
extends GdUnitTestSuite

const ROOM := "hall"
const SIZE := Vector2(4.0, 4.0)   # metres: 0.1 u = 0.4 m
const STEP: float = 0.05


func _push() -> Dictionary:
	return {"radius_m": 0.4, "roll_m": 0.8, "seconds": 0.9, "edge_m": 0.3, "faces": "right", "reduced_seconds": 0.0}


func _trike(u: float = 0.5, flip: bool = true) -> Dictionary:
	return {"kind": "tricycle", "u": u, "v": 0.5, "decor": true, "flip": flip, "push": _push()}


## Runs [param seconds] of frames with the ghost standing at [param ghost].
func _run(push: PropPush, pieces: Array, ghost: Vector2, seconds: float, reduced: bool = false, room: String = ROOM) -> void:
	for i: int in roundi(seconds / STEP):
		push.update(room, pieces, ghost, SIZE, STEP, reduced)


func test_touched_from_the_left_it_rolls_right_and_faces_right() -> void:
	var push := PropPush.new()
	var piece := _trike()
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)
	var posed: Dictionary = push.posed(ROOM, piece)
	assert_float(float(posed["u"])).is_equal_approx(0.7, 0.0001)   # 0.8 m in a 4 m room
	assert_float(float(posed["v"])).is_equal(0.5)
	assert_bool(PropPose.flipped(posed)).is_false()   # painted facing right: not mirrored


func test_touched_from_the_right_it_rolls_left_and_faces_left() -> void:
	var push := PropPush.new()
	var piece := _trike(0.5, false)
	_run(push, [piece], Vector2(0.55, 0.5), 1.5)
	var posed: Dictionary = push.posed(ROOM, piece)
	assert_float(float(posed["u"])).is_equal_approx(0.3, 0.0001)
	assert_bool(PropPose.flipped(posed)).is_true()


func test_a_piece_painted_facing_left_mirrors_the_other_way() -> void:
	var push := PropPush.new()
	var piece := _trike()
	piece["push"]["faces"] = "left"
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)
	assert_bool(PropPose.flipped(push.posed(ROOM, piece))).is_true()


func test_it_eases_out_and_stops_after_roll_m() -> void:
	var push := PropPush.new()
	var piece := _trike()
	_run(push, [piece], Vector2(0.45, 0.5), 0.45)   # half the roll's time
	var half: float = float(push.posed(ROOM, piece)["u"])
	assert_float(half).is_greater(0.6)   # more than half the way: decelerating
	assert_float(half).is_less(0.7)
	assert_bool(push.is_rolling(ROOM, piece)).is_true()
	_run(push, [piece], Vector2(0.45, 0.5), 3.0)
	assert_float(float(push.posed(ROOM, piece)["u"])).is_equal_approx(0.7, 0.0001)
	assert_bool(push.is_rolling(ROOM, piece)).is_false()


func test_a_new_touch_pushes_it_again() -> void:
	var push := PropPush.new()
	var piece := _trike(0.3)
	_run(push, [piece], Vector2(0.25, 0.5), 1.5)
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)   # the ghost follows it and touches it again
	assert_float(float(push.posed(ROOM, piece)["u"])).is_equal_approx(0.7, 0.0001)


func test_it_stays_inside_the_room() -> void:
	var push := PropPush.new()
	var piece := _trike(0.85)
	_run(push, [piece], Vector2(0.8, 0.5), 3.0)
	var u: float = float(push.posed(ROOM, piece)["u"])
	assert_float(u).is_equal_approx(1.0 - 0.3 / 4.0, 0.0001)   # edge_m from the right wall
	var left := _trike(0.15)
	_run(push, [left], Vector2(0.2, 0.5), 3.0)
	assert_float(float(push.posed(ROOM, left)["u"])).is_equal_approx(0.3 / 4.0, 0.0001)


func test_a_piece_without_push_never_moves() -> void:
	var push := PropPush.new()
	var chest := {"kind": "chest", "u": 0.5, "v": 0.5, "flip": true}
	_run(push, [chest], Vector2(0.45, 0.5), 1.5)
	assert_dict(push.posed(ROOM, chest)).is_equal(chest)
	assert_bool(push.is_rolling(ROOM, chest)).is_false()


func test_untouched_it_is_drawn_as_laid_out() -> void:
	var push := PropPush.new()
	var piece := _trike()
	_run(push, [piece], Vector2(0.1, 0.9), 1.0)   # far away
	assert_dict(push.posed(ROOM, piece)).is_equal(piece)


func test_a_ghost_in_another_room_does_not_push_it() -> void:
	var push := PropPush.new()
	var piece := _trike()
	_run(push, [piece], Vector2(0.45, 0.5), 1.0, false, "kitchen")
	assert_float(float(push.posed(ROOM, piece)["u"])).is_equal(0.5)


func test_reduced_motion_moves_it_at_once() -> void:
	var push := PropPush.new()
	var piece := _trike()
	push.update(ROOM, [piece], Vector2(0.45, 0.5), SIZE, STEP, true)
	assert_float(float(push.posed(ROOM, piece)["u"])).is_equal_approx(0.7, 0.0001)
	assert_bool(PropPose.flipped(push.posed(ROOM, piece))).is_false()


func test_reset_puts_it_back_where_it_was_laid_out() -> void:
	var push := PropPush.new()
	var piece := _trike()
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)
	push.reset(ROOM, piece)
	assert_dict(push.posed(ROOM, piece)).is_equal(piece)


func test_the_data_piece_is_never_changed() -> void:
	var push := PropPush.new()
	var piece := _trike()
	var before: Dictionary = piece.duplicate(true)
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)
	assert_dict(piece).is_equal(before)


func test_it_goes_back_to_its_place_when_she_rides_it() -> void:
	# Arrange: pushed, then the daughter takes it out (hidden_during)
	var push := PropPush.new()
	var piece := _trike()
	piece["hidden_during"] = ["daughter_tricycle"]
	_run(push, [piece], Vector2(0.45, 0.5), 1.5)
	var house := HouseState.from_dict({"rooms": [{"id": "hall"}]})
	var schedule := Schedule.from_dict({"npc_id": "daughter", "start_room": "hall", "activities": [
		{"id": "daughter_tricycle", "start": "00:00", "end": "23:59", "room": "hall", "animation": "stand"}]})
	var routine := NpcRoutine.new(schedule, house, 15)
	var routines: Array[NpcRoutine] = [routine]
	# Act / Assert: not riding yet: stays pushed; riding: back at its place
	push.reset_hidden(routines)
	assert_float(float(push.posed(ROOM, piece)["u"])).is_equal_approx(0.7, 0.0001)
	routine.current = schedule.activities[0]
	push.reset_hidden(routines)
	assert_dict(push.posed(ROOM, piece)).is_equal(piece)


func test_only_the_back_yards_tricycle_is_pushable_in_the_real_data() -> void:
	# user correction 2026-12-06: the ghost has no effect on the hall's tricycle, only on the back yard's
	var furniture: Dictionary = JsonData.read(RoomLayout.FURNITURE_PATH)
	var push: Dictionary = {}
	for room_id: String in furniture["rooms"]:
		for piece: Dictionary in furniture["rooms"][room_id]:
			if piece.has("push"):
				assert_str(room_id + "/" + String(piece["kind"])).is_equal("back_yard/tricycle_toy")
				push = piece["push"]
	for field: String in ["radius_m", "roll_m", "seconds", "edge_m", "faces", "reduced_seconds"]:
		assert_bool(push.has(field)).override_failure_message("push." + field).is_true()
