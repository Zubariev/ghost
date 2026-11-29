## Using a spider nest (sprint 003, task S3-F1): a use that dirties the room fires nest_used once,
## with the room and where the ghost is; a refused use (already dirty, outdoors) fires nothing and
## says why; the effect on the house is the one SpiderTrade.dirty_room always had.
extends GdUnitTestSuite

const Fx := preload("res://tests/unit/fixtures/sim_fixtures.gd")

var _house: HouseState
var _nest: NestUse
var _fired: Array = []


func before_test() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	_nest = NestUse.new()
	_fired = []
	_nest.nest_used.connect(func(room_id: String, at: Vector2) -> void: _fired.append([room_id, at]))


func _indoor_clean() -> String:
	for id: String in _house.rooms:
		var room: RoomState = _house.rooms[id]
		if not room.outdoor and room.cleanliness != RoomState.Cleanliness.DIRTY:
			return id
	return ""


func test_a_use_in_a_clean_room_dirties_it_and_fires_once() -> void:
	var room_id: String = _indoor_clean()
	assert_bool(_nest.use(_house, room_id, Vector2(0.4, 0.6))).is_true()
	assert_int(_house.rooms[room_id].cleanliness).is_equal(RoomState.Cleanliness.DIRTY)
	assert_int(_fired.size()).is_equal(1)
	assert_str(String(_fired[0][0])).is_equal(room_id)
	assert_vector(_fired[0][1]).is_equal(Vector2(0.4, 0.6))


func test_a_second_use_in_the_now_dirty_room_is_refused_and_fires_nothing() -> void:
	var room_id: String = _indoor_clean()
	_nest.use(_house, room_id, Vector2(0.5, 0.5))
	assert_bool(_nest.use(_house, room_id, Vector2(0.5, 0.5))).is_false()
	assert_int(_fired.size()).is_equal(1)
	assert_str(NestUse.refusal_key(_house, room_id)).is_equal("LOG_NEST_REFUSED_DIRTY")


func test_outdoors_is_refused_with_its_own_reason() -> void:
	var yard: String = ""
	for id: String in _house.rooms:
		if _house.rooms[id].outdoor:
			yard = id
	assert_bool(_nest.use(_house, yard, Vector2(0.5, 0.5))).is_false()
	assert_int(_fired.size()).is_equal(0)
	assert_str(NestUse.refusal_key(_house, yard)).is_equal("LOG_NEST_REFUSED_OUTDOORS")


func test_a_usable_room_has_no_refusal() -> void:
	assert_str(NestUse.refusal_key(_house, _indoor_clean())).is_empty()
