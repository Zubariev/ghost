## The stealth system with the ghost's recoveries (sprint 003, task S3-B2; decision D1): catches
## 1–3 return the ghost, the 4th ends the game without moving it; two catches in one game minute
## count once; with no recovery counter given, every catch returns the ghost as before.
extends GdUnitTestSuite

const Fx := preload("res://tests/unit/fixtures/sim_fixtures.gd")
const RETURN_ROOM: String = "bedroom"
const RETURN_UV := Vector2(0.5, 0.9)

var _house: HouseState
var _routine: NpcRoutine
var _nav: GhostNavigator
var _stealth: StealthSystem
var _exhausted: Array[int] = [0]


func _setup(respawns: GhostRespawns) -> void:
	_house = Fx.house()
	_routine = Fx.routine(_house)
	var routines: Array[NpcRoutine] = [_routine]
	var morale := MoraleSystem.new(Fx.morale_rules(), _house, routines)
	var layout := RoomLayout.new(Fx.furniture_data(), _house)
	_nav = GhostNavigator.new(_house)
	_stealth = StealthSystem.new(Fx.stealth_config(), _house, routines, morale, layout, _nav, RETURN_ROOM, RETURN_UV)
	_stealth.respawns = respawns
	_exhausted = [0]
	_stealth.respawns_exhausted.connect(func() -> void: _exhausted[0] += 1)
	_routine.begin(Fx.COOK_START)


## The ghost somewhere away from the return point, then caught at game minute [param minute].
func _catch_at(minute: int) -> void:
	_nav.place("kitchen", Vector2(0.3, 0.3))
	_stealth.on_minute(minute)
	_stealth._contact(_routine, "deep")


func test_three_catches_return_the_ghost_and_the_fourth_ends_the_game_where_it_is() -> void:
	_setup(GhostRespawns.new({"max_respawns": 3}))
	for minute: int in [600, 610, 620]:
		_catch_at(minute)
		assert_str(_nav.room_id).is_equal(RETURN_ROOM)
	assert_int(_exhausted[0]).is_equal(0)
	_catch_at(630)
	assert_str(_nav.room_id).override_failure_message("the 4th catch must not move the ghost").is_equal("kitchen")
	assert_int(_exhausted[0]).is_equal(1)


func test_two_catches_in_one_minute_use_one_recovery() -> void:
	var respawns := GhostRespawns.new({"max_respawns": 3})
	_setup(respawns)
	_catch_at(600)
	_stealth._contact(_routine, "deep")   # another person, the same minute
	assert_int(respawns.left()).is_equal(2)


func test_the_same_minute_on_another_day_is_another_catch() -> void:
	var respawns := GhostRespawns.new({"max_respawns": 3})
	_setup(respawns)
	_catch_at(600)
	for minute: int in range(601, 601 + GameClock.MINUTES_PER_DAY):
		_stealth.on_minute(minute % GameClock.MINUTES_PER_DAY)
	_catch_at(600)
	assert_int(respawns.left()).is_equal(1)


func test_without_a_counter_every_catch_returns_the_ghost() -> void:
	_setup(null)
	for i: int in 6:
		_catch_at(600 + i * 10)
		assert_str(_nav.room_id).is_equal(RETURN_ROOM)
	assert_int(_exhausted[0]).is_equal(0)
