## The attic overhaul keeps the spider's descent zone clear (sprint 003, S3-A2, AC 1-2): the gameplay
## pieces are all there (the spider at its place, which the zone is measured from), and no piece's floor point or painted sprite lies in the column the
## spider drops through (upper right, approx. u 0.63-1.0, v 0.04-0.50 on the floor, and everything
## above it on screen), so the drop reads and the ghost can come up to trade.
## User decision 2026-12-06: the attic is arranged in the prop editor, so the chest, wardrobe and
## crate are no longer pinned to their places: they must be there with their hiding spots, on the
## attic floor, apart, and the hiding spots reachable from the stairs; the zone rules are unchanged.
extends GdUnitTestSuite

const Rules := preload("res://tests/unit/fixtures/layout_rules.gd")

## The descent zone on the attic floor (uv), from spider.json drop_px 110 and reach_m 1.6 around the
## spider at (0.86, 0.12).
const ZONE := Rect2(0.63, 0.04, 0.37, 0.46)
## The pieces of sprint plan S3-A2 AC 1: kind -> the hiding spot it carries ("" = none).
const KEPT: Dictionary = {"chest": "hide_attic_chest", "wardrobe": "hide_attic_wardrobe", "crate": "", "spider": ""}
## The spider's place: ZONE is measured from it, so it stays pinned.
const SPIDER := Vector2(0.86, 0.12)


func _attic() -> Array:
	return JsonData.read("res://assets/data/house/furniture.json")["rooms"]["attic"]


func _zone_on_screen() -> Rect2:
	var a: Vector2 = RoomGeometry.to_screen(ZONE.position)
	var b: Vector2 = RoomGeometry.to_screen(ZONE.end)
	var c: Vector2 = RoomGeometry.to_screen(Vector2(ZONE.end.x, ZONE.position.y))
	var d: Vector2 = RoomGeometry.to_screen(Vector2(ZONE.position.x, ZONE.end.y))
	var left: float = minf(a.x, d.x)
	var right: float = maxf(b.x, c.x)
	var bottom: float = maxf(b.y, d.y)
	return Rect2(left, -1000.0, right - left, bottom + 1000.0)


func test_the_gameplay_pieces_are_there_on_the_attic_floor() -> void:
	for kind: String in KEPT:
		var found: Array = _attic().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == kind)
		assert_int(found.size()).override_failure_message("attic %s" % kind).is_equal(1)
		if found.size() != 1:
			continue
		assert_bool(Rules.inside_room(found[0])).override_failure_message("attic %s off the floor" % kind).is_true()
		assert_str(String(found[0].get("hide_id", ""))).override_failure_message("attic %s hiding spot" % kind).is_equal(KEPT[kind])


func test_the_spider_hangs_where_the_descent_zone_is_measured_from() -> void:
	var spider: Dictionary = _attic().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "spider")[0]
	assert_vector(Vector2(float(spider["u"]), float(spider["v"]))).is_equal(SPIDER)


func test_no_two_gameplay_footprints_overlap() -> void:
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var footprints: Dictionary = JsonData.read(RoomPaths.MOVEMENT_PATH)["footprints"]
	assert_array(Rules.overlapping_gameplay(_attic(), house.rooms["attic"].size_m, footprints)).is_empty()


## The attic has no family door (the ghost comes up by changing floor), so the walk starts on free
## floor at the room's middle: no hiding spot may be walled off by furniture.
func test_the_hiding_spots_can_be_walked_to_from_the_middle() -> void:
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var layout := RoomLayout.new(JsonData.read("res://assets/data/house/furniture.json")["rooms"], house)
	var paths := RoomPaths.new(layout, JsonData.read(RoomPaths.MOVEMENT_PATH))
	var size: Vector2 = house.rooms["attic"].size_m
	var start: Vector2 = paths.nearest_free("attic", Vector2(0.5, 0.5))
	var spots: int = 0
	for piece: Dictionary in _attic():
		if piece.has("hide_id"):
			spots += 1
			var at := Vector2(float(piece["u"]), float(piece["v"]))
			assert_bool(Rules.reaches(paths, "attic", size, start, at)).override_failure_message("no way to the %s" % piece["kind"]).is_true()
	assert_int(spots).is_greater_equal(2)


func test_no_piece_stands_in_the_spiders_descent_zone() -> void:
	for piece: Dictionary in _attic():
		if String(piece["kind"]) == "spider":
			continue
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		assert_bool(ZONE.has_point(uv)).override_failure_message("%s at %s is in the descent zone" % [piece["kind"], uv]).is_false()


func test_no_painted_sprite_covers_the_descent_zone() -> void:
	_use_room("attic")
	var visuals := PropVisuals.new(JsonData.read("res://assets/art/visual_style.json"))
	var zone: Rect2 = _zone_on_screen()
	var drawn: int = 0
	for piece: Dictionary in _attic():
		var kind: String = String(piece["kind"])
		if kind == "spider":
			continue
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		var rect: Rect2 = visuals.sprite_rect(kind, String(piece.get("variant", "")), &"", RoomGeometry.to_screen(uv), RoomGeometry.scale_at(uv.y), "attic")
		if rect.has_area():
			drawn += 1
		assert_bool(rect.intersects(zone)).override_failure_message("%s sprite %s covers the descent zone %s" % [kind, rect, zone]).is_false()
	assert_int(drawn).override_failure_message("the attic's painted pieces were not found").is_greater(6)


## Lays the room out at its real size (as RoomView does) for screen-space checks.
func _use_room(id: String) -> void:
	for r: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		if String(r["id"]) == id:
			RoomGeometry.set_room(Vector2(float(r["size_m"][0]), float(r["size_m"][1])))


func after_test() -> void:
	RoomGeometry.set_room(RoomGeometry.FULL_SIZE_M)
