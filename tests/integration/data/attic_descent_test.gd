## The attic spider's space (sprint 003, task S3-A2): whatever decor the attic gets, nothing stands in
## or reaches into the spider's descent zone (the floor below it, out to its trading reach), and the
## ghost keeps a free floor point within reach of the spider to trade with it.
extends GdUnitTestSuite

const ROOM: String = "attic"

var _house: HouseState
var _layout: RoomLayout
var _paths: RoomPaths
var _footprints: Dictionary
var _spider: Dictionary


func before() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	_layout = RoomLayout.new(JsonData.read("res://assets/data/house/furniture.json")["rooms"], _house)
	var movement: Dictionary = JsonData.read(RoomPaths.MOVEMENT_PATH)
	_footprints = movement["footprints"]
	_paths = RoomPaths.new(_layout, movement)
	_spider = JsonData.read("res://assets/data/ghost/spider.json")


## The descent zone in metres: from the back wall to the spider's reach in front of it, and its
## reach to each side (clipped to the floor).
func _zone() -> Rect2:
	var size: Vector2 = _house.rooms[ROOM].size_m
	var at: Vector2 = _layout.kind_uv(ROOM, "spider") * size
	var reach: float = float(_spider["reach_m"])
	var zone := Rect2(Vector2(at.x - reach, 0.0), Vector2(2.0 * reach, at.y + reach))
	return zone.intersection(Rect2(Vector2.ZERO, size))


func test_the_spider_is_in_the_attic() -> void:
	assert_float(_layout.kind_uv(ROOM, "spider").x).is_greater_equal(0.0)


func test_nothing_stands_in_the_descent_zone() -> void:
	var size: Vector2 = _house.rooms[ROOM].size_m
	var zone: Rect2 = _zone()
	for piece: Dictionary in _layout.pieces(ROOM):
		var kind: String = String(piece["kind"])
		if kind == "spider":
			continue
		var at := Vector2(float(piece["u"]), float(piece["v"])) * size
		var half := Vector2.ZERO
		if _footprints.has(kind):
			half = Vector2(float(_footprints[kind][0]), float(_footprints[kind][1]))
		var box := Rect2(at - half, half * 2.0).grow(0.01)
		assert_bool(zone.intersects(box)).override_failure_message("%s at %s reaches into the spider's zone %s" % [kind, at, zone]).is_false()


func test_the_ghost_can_still_stand_within_reach_of_the_spider() -> void:
	var size: Vector2 = _house.rooms[ROOM].size_m
	var spider: Vector2 = _layout.kind_uv(ROOM, "spider")
	var reach: float = float(_spider["reach_m"])
	var free: bool = false
	for step: int in 9:
		var spot: Vector2 = spider + Vector2(0.0, reach * 0.1 * float(step + 1)) / size
		if spot.y <= 1.0 and _paths.is_free(ROOM, spot):
			free = true
	assert_bool(free).is_true()
