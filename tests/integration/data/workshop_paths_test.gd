## The workshop's routes (sprint 003, task S3-A3): with all its pieces and new decor, people can still
## walk from the door to the workbench, the crate and the lamp, and the ghost's spots keep their ids.
extends GdUnitTestSuite

const ROOM: String = "workshop"

var _house: HouseState
var _layout: RoomLayout
var _paths: RoomPaths


func before() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	_layout = RoomLayout.new(JsonData.read("res://assets/data/house/furniture.json")["rooms"], _house)
	_paths = RoomPaths.new(_layout, JsonData.read(RoomPaths.MOVEMENT_PATH))


func _reaches(from: Vector2, target_kind: String) -> bool:
	var target: Vector2 = _layout.kind_uv(ROOM, target_kind)
	var path: PackedVector2Array = _paths.find(ROOM, from, target)
	if path.is_empty():
		return false
	var size: Vector2 = _house.rooms[ROOM].size_m
	return (path[path.size() - 1] * size).distance_to(target * size) <= 1.2   # next to it (it is a footprint)


func test_from_the_door_to_every_working_place() -> void:
	var door: Vector2 = _layout.door_uv(ROOM, "living_room")
	for kind: String in ["workbench", "crate", "floor_lamp", "tool_rack"]:
		assert_bool(_reaches(door, kind)).override_failure_message("no way to the " + kind).is_true()


func test_the_hiding_spots_keep_their_ids() -> void:
	var ids: Array = _layout.pieces(ROOM).map(func(p: Dictionary) -> String: return String(p.get("hide_id", "")))
	assert_array(ids).contains(["hide_workshop_workbench", "hide_workshop_crate_3"])
