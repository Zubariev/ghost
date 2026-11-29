## Where the ghost returns after a catch (sprint 003, task S3-B1): the back yard, at a point that
## is on the floor, clear of every footprint (decor too) and of the hiding spots, while a new game
## still starts in the Hall.
extends GdUnitTestSuite

const GHOST_PATH: String = "res://assets/data/ghost/ghost.json"
const FURNITURE_PATH: String = "res://assets/data/house/furniture.json"
const MOVEMENT_PATH: String = "res://assets/data/house/movement.json"

var _ghost: Dictionary
var _house: HouseState
var _layout: RoomLayout


func before() -> void:
	_ghost = JsonData.read(GHOST_PATH)
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var furniture: Dictionary = JsonData.read(FURNITURE_PATH)
	_layout = RoomLayout.new(furniture.get("rooms", {}), _house)


func _respawn_uv() -> Vector2:
	var uv: Array = _ghost.get("respawn_uv", [])
	return Vector2(float(uv[0]), float(uv[1])) if uv.size() == 2 else Vector2(-1, -1)


func test_the_ghost_returns_to_the_back_yard_and_still_starts_in_the_hall() -> void:
	assert_str(String(_ghost.get("respawn_room", ""))).is_equal("back_yard")
	assert_str(String(_ghost.get("start_room", ""))).is_equal("hall")


func test_the_return_point_is_on_the_floor_and_free_to_walk() -> void:
	var uv: Vector2 = _respawn_uv()
	var paths := RoomPaths.new(_layout, JsonData.read(MOVEMENT_PATH))
	assert_bool(paths.is_free("back_yard", uv)).override_failure_message("respawn %s is off the floor or inside a footprint" % uv).is_true()


func test_the_return_point_is_clear_of_decor_and_hiding_spots() -> void:
	var uv: Vector2 = _respawn_uv()
	var size: Vector2 = _house.rooms["back_yard"].size_m
	var footprints: Dictionary = JsonData.read(MOVEMENT_PATH).get("footprints", {})
	for piece: Dictionary in _layout.pieces("back_yard"):   # decor included: never spawn inside the sandbox
		var half: Array = footprints.get(String(piece["kind"]), [0.3, 0.3])
		var centre := Vector2(float(piece["u"]), float(piece["v"])) * size
		var gap: Vector2 = (uv * size - centre).abs() - Vector2(float(half[0]), float(half[1]))
		assert_bool(gap.x > 0.0 or gap.y > 0.0).override_failure_message(
			"respawn %s is inside %s" % [uv, piece["kind"]]).is_true()
	var hide_range: float = float(JsonData.read("res://assets/data/ghost/stealth.json").get("hide_range", 0.8))
	for spot: Dictionary in _layout.hiding_spots("back_yard"):
		assert_float((Vector2(spot["uv"]) * size).distance_to(uv * size)).override_failure_message(
			"respawn is within hiding reach of %s" % spot["id"]).is_greater(hide_range)
