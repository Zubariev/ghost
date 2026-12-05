## A fright drives an NPC out of a room (design/anomalies.md rule 7, user feedback 2026-12-05):
## the activity stops at once, she stands frightened for the delay, walks to the refuge, keeps
## out of the room (never entering or crossing it) for the avoid time, then resumes; started work
## keeps its progress and finishes late. Fixture: bedroom — kitchen — dining (WALK each), cooks
## from 09:02 (30 min of work), meal 10:00–11:00 in the dining room, rest in the bedroom after.
extends GdUnitTestSuite

const Fx := preload("res://tests/unit/fixtures/sim_fixtures.gd")

const DELAY: int = 2
const AVOID: int = 20
## Minute of the fright: 10 minutes of cooking done (09:02–09:11).
const FRIGHT: int = Fx.COOK_START + Fx.WALK + 10

var _house: HouseState
var _routine: NpcRoutine
var _entered: Array = []
var _skipped: Array[String] = []


func before_test() -> void:
	_house = Fx.house()
	_routine = Fx.routine(_house)
	_entered = []
	_skipped = []
	_routine.room_entered.connect(_on_entered)
	_routine.activity_skipped.connect(_on_skipped)
	_routine.begin(Fx.COOK_START)
	Fx.run(_routine, Fx.COOK_START, FRIGHT)


func _on_entered(room_id: String) -> void:
	_entered.append(room_id)


func _on_skipped(activity: Activity, _done: int) -> void:
	_skipped.append(activity.id)


## Runs minute by minute, recording the minute of each kitchen entry.
func _run_watching_kitchen(from_minute: int, to_minute: int) -> Array[int]:
	var entries: Array[int] = []
	for minute: int in range(from_minute, to_minute):
		var before: String = _routine.room_id
		_routine.step(minute)
		if _routine.room_id == "kitchen" and before != "kitchen":
			entries.append(minute)
	return entries


func test_a_fright_stops_the_work_at_once() -> void:
	assert_int(_routine.work_done_minutes).is_equal(10)
	assert_bool(_routine.flee("kitchen", "dining", DELAY, AVOID)).is_true()
	assert_bool(_routine.is_doing_activity()).is_false()
	assert_bool(_routine.is_frightened()).is_true()
	# Act: the frightened minutes
	Fx.run(_routine, FRIGHT, FRIGHT + DELAY)
	# Assert: stood still in the kitchen, no work done
	assert_str(_routine.room_id).is_equal("kitchen")
	assert_int(_routine.work_done_minutes).is_equal(10)
	assert_bool(_routine.get_walk_progress().is_empty()).is_true()


func test_after_the_delay_she_walks_to_the_refuge() -> void:
	_routine.flee("kitchen", "dining", DELAY, AVOID)
	Fx.run(_routine, FRIGHT, FRIGHT + DELAY + 1)
	assert_int(_routine.state).is_equal(NpcRoutine.State.MOVING)
	Fx.run(_routine, FRIGHT + DELAY + 1, FRIGHT + DELAY + Fx.WALK)
	assert_str(_routine.room_id).is_equal("dining")
	assert_array(_entered).contains(["dining"])


func test_she_does_not_go_back_before_the_avoid_time_then_resumes_with_progress() -> void:
	_routine.flee("kitchen", "dining", DELAY, AVOID)
	# the avoid time runs from the end of the fright (user decision 2026-12-05)
	var early: Array[int] = _run_watching_kitchen(FRIGHT, FRIGHT + DELAY + AVOID - 1)
	assert_array(early).is_empty()
	assert_str(_routine.room_id).is_equal("dining")
	assert_str(_routine.avoided_room()).is_equal("kitchen")
	assert_int(_routine.work_done_minutes).is_equal(10)
	# Act: the last avoided minute (she sets off), then the walk back
	var back: Array[int] = _run_watching_kitchen(FRIGHT + DELAY + AVOID - 1, FRIGHT + DELAY + AVOID - 1 + Fx.WALK + 1)
	# Assert: back in the kitchen only after the avoid time, cooking resumes from 10 minutes done
	assert_int(back.size()).is_equal(1)
	assert_int(back[0]).is_greater_equal(FRIGHT + DELAY + AVOID)
	assert_str(_routine.avoided_room()).is_empty()
	assert_int(_routine.state).is_equal(NpcRoutine.State.PERFORMING)
	assert_int(_routine.work_done_minutes).is_equal(10)
	Fx.run(_routine, FRIGHT + DELAY + AVOID + Fx.WALK, FRIGHT + DELAY + AVOID + Fx.WALK + Fx.COOK_MINUTES - 10)
	assert_str(String(_house.get_object_state("food"))).is_equal("ready")


func test_work_interrupted_past_its_window_is_finished_late() -> void:
	# Arrange: kept out until 10:12, after the cooking window (10:00)
	var avoid: int = Fx.MEAL_START + 12 - FRIGHT - DELAY   # counted from the end of the fright
	_routine.flee("kitchen", "dining", DELAY, avoid)
	Fx.run(_routine, FRIGHT, Fx.MEAL_START + 5)
	assert_str(_routine.current.id).is_equal("cook")
	assert_array(_skipped).is_empty()
	# Act: back after 10:12, 20 minutes of work left
	Fx.run(_routine, Fx.MEAL_START + 5, Fx.MEAL_START + 12 + Fx.WALK + 1 + Fx.COOK_MINUTES - 10)
	# Assert: the food is ready late, the cooking was not skipped
	assert_str(String(_house.get_object_state("food"))).is_equal("ready")
	assert_array(_skipped).is_empty()


func test_she_never_walks_through_the_avoided_room() -> void:
	# Arrange: eating in the dining room at 10:50; the bedroom (11:00 rest) lies past the kitchen
	Fx.run(_routine, FRIGHT, Fx.MEAL_START + 50)
	assert_str(_routine.room_id).is_equal("dining")
	_routine.flee("kitchen", "", 0, 30)
	# Act: the rest window opens while the kitchen is avoided
	var entries: Array[int] = _run_watching_kitchen(Fx.MEAL_START + 50, Fx.MEAL_START + 79)
	# Assert: she waits in the dining room (to 11:19), then goes once the 30 minutes are up
	assert_array(entries).is_empty()
	assert_str(_routine.room_id).is_equal("dining")
	assert_int(_routine.state).is_equal(NpcRoutine.State.WAITING)
	Fx.run(_routine, Fx.MEAL_START + 79, Fx.MEAL_START + 80 + 2 * Fx.WALK)
	assert_str(_routine.room_id).is_equal("bedroom")


func test_broken_or_held_cannot_flee() -> void:
	_routine.hold()
	assert_bool(_routine.flee("kitchen", "dining", DELAY, AVOID)).is_false()
	_routine.release(FRIGHT)
	_routine.enter_broken()
	assert_bool(_routine.flee("kitchen", "dining", DELAY, AVOID)).is_false()
	assert_str(_routine.avoided_room()).is_empty()


func test_a_flight_survives_save_and_load() -> void:
	_routine.flee("kitchen", "dining", DELAY, AVOID)
	Fx.run(_routine, FRIGHT, FRIGHT + DELAY + Fx.WALK + 3)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_routine.save_state()))   # as a save file stores it
	var house2: HouseState = Fx.house()
	house2.load_state(JSON.parse_string(JSON.stringify(_house.save_state())))
	var loaded: NpcRoutine = Fx.routine(house2)
	loaded.load_state(data)
	assert_str(loaded.avoided_room()).is_equal("kitchen")
	assert_int(loaded.avoid_minutes_left()).is_equal(_routine.avoid_minutes_left())
	# Act: both run on past the return
	Fx.run(_routine, FRIGHT + DELAY + Fx.WALK + 3, FRIGHT + AVOID + 10)
	Fx.run(loaded, FRIGHT + DELAY + Fx.WALK + 3, FRIGHT + AVOID + 10)
	# Assert: the same day
	assert_dict(loaded.save_state()).is_equal(_routine.save_state())
	assert_str(loaded.room_id).is_equal("kitchen")


func test_an_old_save_without_a_flight_loads_with_none() -> void:
	var data: Dictionary = _routine.save_state()
	for key: String in ["avoid_room", "avoid_left", "flee_refuge", "flee_delay", "kept_work"]:
		data.erase(key)
	_routine.flee("kitchen", "dining", DELAY, AVOID)
	_routine.load_state(data)
	assert_str(_routine.avoided_room()).is_empty()
	assert_bool(_routine.is_frightened()).is_false()


func test_ending_the_fright_early_starts_the_avoid_time_then() -> void:
	# Arrange: a long fright (the whole anomaly), ended by the anomaly after 5 minutes
	_routine.flee("kitchen", "dining", 60, AVOID)
	Fx.run(_routine, FRIGHT, FRIGHT + 5)
	assert_bool(_routine.is_frightened()).is_true()
	# Act
	_routine.end_fright()
	# Assert: she leaves at her next minute and keeps out for the whole avoid time from now
	assert_int(_routine.avoid_minutes_left()).is_equal(AVOID)
	_routine.step(FRIGHT + 5)
	assert_int(_routine.state).is_equal(NpcRoutine.State.MOVING)
