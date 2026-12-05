## The flight is a hurried run (user feedback 2026-12-05, sprint 004 anomaly capture): from the fled
## room to the refuge the target walks flee_speed times her pace, and the walk cycle takes quicker
## steps; the walk back to work afterwards is her normal pace. Only the target keeps out of the room:
## a non-target worker comes and fixes the aftermath while she is still away.
## Fixture: bedroom — kitchen — dining, each door LONG_WALK minutes (long enough to tell the paces
## apart); the tester cooks in the kitchen from 09:00 + LONG_WALK.
extends GdUnitTestSuite

const Fx := preload("res://tests/unit/fixtures/sim_fixtures.gd")

const LONG_WALK: int = 10
const FLEE_SPEED: float = 2.0
const AVOID: int = 30
const FRIGHT: int = Fx.COOK_START + LONG_WALK + 5   # 09:15, cooking

var _house: HouseState
var _board: TaskBoard
var _routine: NpcRoutine


func before_test() -> void:
	var data: Dictionary = Fx.house_data()
	for door: Dictionary in data["doors"]:
		door["walk_minutes"] = LONG_WALK
	_house = HouseState.from_dict(data)
	_board = TaskBoard.new(_house, Fx.task_config())
	_routine = NpcRoutine.new(Schedule.from_dict(Fx.schedule_data()), _house, Fx.STEP, _board)
	_routine.flee_speed = FLEE_SPEED
	_routine.begin(Fx.COOK_START)
	Fx.run(_routine, Fx.COOK_START, FRIGHT)


## Steps from [param from_minute] until the routine is in [param room_id]; returns the minutes taken.
func _minutes_until_in(room_id: String, from_minute: int) -> int:
	for minute: int in range(from_minute, from_minute + 3 * LONG_WALK):
		_routine.step(minute)
		if _routine.room_id == room_id:
			return minute - from_minute + 1
	return -1


func test_the_normal_walk_takes_the_door_minutes() -> void:
	# Assert: her own walk to the stove was at her normal pace (no flight, not fleeing)
	assert_str(_routine.room_id).is_equal("kitchen")
	assert_bool(_routine.is_fleeing()).is_false()
	assert_float(_routine.walk_pace_in("kitchen")).is_equal(_routine.pace_in("kitchen"))


func test_the_flight_is_faster_than_a_normal_walk() -> void:
	assert_bool(_routine.flee("kitchen", "dining", 0, AVOID)).is_true()
	# Act
	var taken: int = _minutes_until_in("dining", FRIGHT)
	# Assert: LONG_WALK / FLEE_SPEED minutes, not LONG_WALK; fleeing all the way
	assert_int(taken).is_equal(roundi(LONG_WALK / FLEE_SPEED))
	assert_bool(_routine.is_fleeing()).is_true()


func test_the_walk_back_after_the_avoid_time_is_normal_pace() -> void:
	_routine.flee("kitchen", "dining", 0, AVOID)
	Fx.run(_routine, FRIGHT, FRIGHT + AVOID)
	assert_str(_routine.avoided_room()).is_empty()
	# Act: she sets off back to the stove
	var taken: int = _minutes_until_in("kitchen", FRIGHT + AVOID)
	# Assert: the door's full minutes, at her own pace
	assert_int(taken).is_equal(LONG_WALK)
	assert_bool(_routine.is_fleeing()).is_false()


func test_with_no_flee_speed_the_flight_is_a_normal_walk() -> void:
	_routine.flee_speed = 1.0
	_routine.flee("kitchen", "dining", 0, AVOID)
	assert_int(_minutes_until_in("dining", FRIGHT)).is_equal(LONG_WALK)


func test_the_flight_survives_save_and_load() -> void:
	_routine.flee("kitchen", "dining", 0, AVOID)
	Fx.run(_routine, FRIGHT, FRIGHT + 2)
	var copy := NpcRoutine.new(Schedule.from_dict(Fx.schedule_data()), _house, Fx.STEP, _board)
	copy.load_state(_routine.save_state())
	assert_bool(copy.is_fleeing()).is_true()


func test_a_non_target_worker_fixes_the_aftermath_while_the_target_keeps_out() -> void:
	var worker: NpcRoutine = Fx.worker(_house, _board, "fixer", TaskBoard.ROLE_REPAIR, "dining")
	worker.begin(FRIGHT)
	# Arrange: the target flees; the anomaly's aftermath puts the kitchen lamp out
	_routine.flee("kitchen", "dining", 0, AVOID)
	_house.set_object_state("kitchen_lamp", &"out")
	# Assert: the task is on the board for the worker's role
	var keys: Array = _board.tasks_for_role(TaskBoard.ROLE_REPAIR).map(func(t: HouseTask) -> String: return t.key)
	assert_array(keys).contains(["repair:kitchen_lamp"])
	# Act: both live on; the worker looks for a task at his step boundary
	var fixed_at: int = -1
	for minute: int in range(FRIGHT, Fx.COOK_START + 60):
		_routine.step(minute)
		worker.step(minute)
		if worker.room_id == "kitchen" and worker.state == NpcRoutine.State.PERFORMING and worker.current_task != null \
				and worker.current_task.key == "repair:kitchen_lamp":
			fixed_at = minute
			break
	# Assert: he works in the kitchen inside his window while she still keeps out of it
	assert_int(fixed_at).is_between(FRIGHT, Fx.COOK_START + 59)
	assert_str(_routine.avoided_room()).is_equal("kitchen")
	assert_str(_routine.room_id).is_not_equal("kitchen")


func test_the_walk_cycle_takes_quicker_steps_with_a_walk_rate() -> void:
	var rig := CharacterRig.new({"id": "t", "height_m": 1.6, "stride_m": 1.0, "views": {
		"front": {"foot": [50, 100], "px_per_m": 75.0, "parts": {}}},
		"clips": {"walk_front": {"view": "front", "length": 1.0, "loop": true, "tracks": {}}}})
	var calm := CharacterAnimator.new(rig, 1.0)
	var run := CharacterAnimator.new(rig, 1.0)
	var size := Vector2(4, 4)
	# Act: the same metres walked, the second with a walk rate
	for k: int in 3:
		var uv := Vector2(0.1 + 0.1 * k, 0.5)
		calm.update(0.1, {"pose": "walk", "uv": uv, "facing": Vector2(1, 0), "room_size": size})
		run.update(0.1, {"pose": "walk", "uv": uv, "facing": Vector2(1, 0), "room_size": size, "walk_rate": 1.5})
	# Assert: 0.8 m in both; the run's cycle advanced 1.5 times as far
	assert_float(calm._walk_phase).is_equal_approx(0.8, 0.0001)
	assert_float(run._walk_phase).is_equal_approx(1.2, 0.0001)
