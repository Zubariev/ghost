## The minimap's content (sprint 003, task S3-C1): every room once, stacked by floor with the top
## floor first, inside the map area; the yards marked outdoor; exactly one ghost marker, in the
## ghost's room; and nothing about the family at all.
extends GdUnitTestSuite

const AREA := Vector2(236, 120)

var _house: HouseState


func before() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))


func _model(ghost_room: String) -> Dictionary:
	return MinimapModel.build(_house, ghost_room, AREA)


func test_every_room_is_drawn_once_inside_the_area() -> void:
	var model: Dictionary = _model("hall")
	var ids: Array = (model["rooms"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
	assert_int(ids.size()).is_equal(_house.rooms.size())
	for id: String in _house.rooms:
		assert_int(ids.count(id)).is_equal(1)
	var bounds := Rect2(Vector2.ZERO, AREA)
	for room: Dictionary in model["rooms"]:
		assert_bool(bounds.encloses(room["rect"])).override_failure_message("%s outside the map" % room["id"]).is_true()


func test_floors_run_from_the_top_floor_down() -> void:
	var model: Dictionary = _model("hall")
	var top_of: Dictionary = {}
	for room: Dictionary in model["rooms"]:
		var floor: int = _house.rooms[room["id"]].floor_level
		top_of[floor] = minf(float(top_of.get(floor, INF)), (room["rect"] as Rect2).position.y)
	assert_float(top_of[2]).is_less(top_of[1])    # attic above the upper floor
	assert_float(top_of[1]).is_less(top_of[0])
	assert_float(top_of[0]).is_less(top_of[-1])   # basement at the bottom


func test_the_yards_are_outdoor_and_rooms_are_not() -> void:
	for room: Dictionary in _model("hall")["rooms"]:
		assert_bool(bool(room["outdoor"])).is_equal(_house.rooms[room["id"]].outdoor)


func test_one_ghost_marker_in_the_ghosts_room_and_it_follows_the_ghost() -> void:
	for ghost_room: String in ["hall", "attic", "back_yard"]:
		var model: Dictionary = _model(ghost_room)
		var here: Array = (model["rooms"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["here"]))
		assert_int(here.size()).is_equal(1)
		assert_str(String(here[0]["id"])).is_equal(ghost_room)
		assert_bool((here[0]["rect"] as Rect2).has_point(model["ghost"])).is_true()


func test_nothing_about_the_family_is_in_the_map() -> void:
	var model: Dictionary = _model("kitchen")
	assert_array(model.keys()).contains_exactly_in_any_order(["rooms", "ghost"])
	for room: Dictionary in model["rooms"]:
		assert_array(room.keys()).contains_exactly_in_any_order(["id", "rect", "outdoor", "here", "floor"])
