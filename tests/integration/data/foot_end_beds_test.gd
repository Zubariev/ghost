## Beds painted from their foot end (2026-12-04, tools/art/jobs/props-2026-12-04/INSPECTION.md §C): the
## painting's foot stands at the front edge of the bed's walking footprint, not at its centre (which
## pushed the headboard a metre into the back wall), and the sleeper's pillow and quilt points lie on
## the painting, the pillow behind (above) the quilt. Reads the shipped assets/.
extends GdUnitTestSuite

const FURNITURE_PATH: String = "res://assets/data/house/furniture.json"
const MOVEMENT_PATH: String = "res://assets/data/house/movement.json"
## Screen px of slack: the cut leaves a 4 px (art) margin under the painting, 2 px on screen.
const FOOT_SLACK_PX: float = 4.0


## [room, piece, entry] for every bed whose painting carries sleeper points (a foot-end painting).
func _foot_end_beds(visuals: PropVisuals) -> Array:
	var beds: Array = []
	var rooms: Dictionary = JsonData.read(FURNITURE_PATH)["rooms"]
	for room_id: String in rooms:
		for piece: Dictionary in rooms[room_id]:
			var kind: String = String(piece["kind"])
			if kind != "bed" and kind != "double_bed":
				continue
			var points: Dictionary = visuals.effect_points(kind, String(piece.get("variant", "")), room_id)
			if points.has("pillow") or points.has("pillow_l"):
				beds.append([room_id, piece, points])
	return beds


func after() -> void:
	RoomGeometry.set_room(RoomGeometry.FULL_SIZE_M)


func test_the_childrens_and_parents_beds_are_painted_from_the_foot_end() -> void:
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	var rooms: Array[String] = []
	for bed: Array in _foot_end_beds(visuals):
		rooms.append(String(bed[0]))
	assert_int(rooms.count("children_bedroom")).is_equal(2)
	assert_bool(rooms.has("parents_bedroom")).is_true()


func test_a_foot_end_bed_painting_stands_on_its_footprint() -> void:
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	var footprints: Dictionary = JsonData.read(MOVEMENT_PATH)["footprints"]
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	for bed: Array in _foot_end_beds(visuals):
		var room_id: String = bed[0]
		var piece: Dictionary = bed[1]
		var kind: String = String(piece["kind"])
		var size: Vector2 = house.rooms[room_id].size_m
		RoomGeometry.set_room(size)
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		var half_depth: float = float((footprints[kind] as Array)[1])
		var front_y: float = RoomGeometry.to_screen(uv + Vector2(0, half_depth / size.y)).y
		var rect: Rect2 = visuals.sprite_rect(kind, String(piece.get("variant", "")), &"", RoomGeometry.to_screen(uv),
			RoomGeometry.scale_at(uv.y), room_id)
		assert_float(absf(rect.end.y - front_y)).override_failure_message("%s %s: foot at y %.1f, footprint front at %.1f" % [
			room_id, kind, rect.end.y, front_y]).is_less_equal(FOOT_SLACK_PX)


func test_the_sleeper_points_lie_on_the_painting_pillow_above_quilt() -> void:
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	for bed: Array in _foot_end_beds(visuals):
		var piece: Dictionary = bed[1]
		var kind: String = String(piece["kind"])
		var variant: String = String(piece.get("variant", ""))
		var points: Dictionary = bed[2]
		var rect: Rect2 = visuals.sprite_rect(kind, variant, &"", Vector2.ZERO, 1.0, bed[0])
		for side: String in (["_l", "_r"] if points.has("pillow_l") else [""]):
			var pillow: Vector2 = points["pillow" + side]
			var quilt: Vector2 = points["quilt" + side]
			assert_bool(rect.has_point(pillow) and rect.has_point(quilt)).override_failure_message(
				"%s %s%s: points off the painting" % [bed[0], kind, side]).is_true()
			assert_float(pillow.y).override_failure_message("%s %s%s: pillow not behind the quilt" % [bed[0], kind, side]).is_less(quilt.y)
