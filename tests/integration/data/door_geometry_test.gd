## Doors drawn at a real size (sprint 003, task S3-A4; docs/art/environments/DOORS.md): with the real
## house, no drawn door overlaps a piece standing against the same wall, and the points people walk
## through doors to are where they always were.
extends GdUnitTestSuite

## How near its wall a piece must stand to share it with a door (metres).
const AGAINST_WALL_M: float = 0.15

var _house: HouseState
var _layout: RoomLayout
var _footprints: Dictionary


func before() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")
	_layout = RoomLayout.new(furniture["rooms"], _house)
	_footprints = JsonData.read(RoomPaths.MOVEMENT_PATH)["footprints"]


## Every drawn door end: [room, wall ("left", "right", "back"), span along the wall in metres].
func _doors() -> Array:
	var out: Array = []
	for room_id: String in _house.rooms:
		for other: String in _house.rooms:
			if _house.walk_minutes(room_id, other) <= 0:
				continue
			var here: RoomState = _house.rooms[room_id]
			var there: RoomState = _house.rooms[other]
			if here.floor_level != there.floor_level:
				continue
			var step: Vector2i = there.grid - here.grid
			RoomGeometry.set_room(here.size_m)
			if step.x != 0:
				var v: Vector2 = DoorArt.side_v() * here.size_m.y
				out.append([room_id, "left" if step.x < 0 else "right", v])
			elif step.y < 0:
				var half: float = DoorArt.back_half_u() * here.size_m.x
				var centre: float = RoomLayout.BACK_DOOR_U * here.size_m.x
				out.append([room_id, "back", Vector2(centre - half, centre + half)])
	RoomView.reset()
	return out


func test_there_are_doors_to_check() -> void:
	assert_int(_doors().size()).is_equal(15)


func test_no_door_overlaps_a_piece_against_its_wall() -> void:
	for door: Array in _doors():
		var room_id: String = door[0]
		var size: Vector2 = _house.rooms[room_id].size_m
		var span: Vector2 = door[2]
		for piece: Dictionary in _layout.pieces(room_id):
			var half: Array = _footprints.get(String(piece["kind"]), [])
			if half.is_empty():
				continue   # walked-over kinds (rugs) and windows: windows are checked in the audit
			var at := Vector2(float(piece["u"]), float(piece["v"])) * size
			var hx: float = float(half[0])
			var hy: float = float(half[1])
			var along := Vector2.ZERO
			match String(door[1]):
				"back":
					if at.y - hy > AGAINST_WALL_M:
						continue
					along = Vector2(at.x - hx, at.x + hx)
				"left":
					if at.x - hx > AGAINST_WALL_M:
						continue
					along = Vector2(at.y - hy, at.y + hy)
				"right":
					if at.x + hx < size.x - AGAINST_WALL_M:
						continue
					along = Vector2(at.y - hy, at.y + hy)
			assert_bool(along.x < span.y and along.y > span.x).override_failure_message(
				"%s %s door %s overlaps %s %s" % [room_id, door[1], span, piece["kind"], along]).is_false()


func test_people_still_walk_through_doors_at_the_same_points() -> void:
	assert_float(RoomLayout.BACK_DOOR_U).is_equal(0.62)
	assert_vector(_layout.door_uv("hall", "living_room")).is_equal(Vector2(0.0, 0.5))
	assert_vector(_layout.door_uv("hall", "dining_room")).is_equal(Vector2(1.0, 0.5))
	assert_vector(_layout.door_uv("hall", "library")).is_equal(Vector2(0.62, 0.0))
