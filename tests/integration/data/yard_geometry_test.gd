## The yards' gameplay geometry stays as it was before the yard art pass (sprint 002, P7, task
## S2-08; plan: "improve the art without redesigning the gameplay space"). Room size, grid and
## flags, every piece's kind, place, hiding spot and object, and the footprints of the yard kinds
## must equal the snapshot taken on 2026-11-27. Changing them needs a decision, not an art task.
## User decision 2026-12-06: the yards are arranged in the prop editor, so the pieces' places
## (u, v, flip, scale) are no longer compared with the snapshot; everything else about each gameplay
## piece still is, and the pieces must stand in the yard, keep their footprints apart and their
## hiding spots reachable from a door.
extends GdUnitTestSuite

const Rules := preload("res://tests/unit/fixtures/layout_rules.gd")

const SNAPSHOT: String = "res://tests/unit/fixtures/yard_geometry_snapshot.json"


func _snap() -> Dictionary:
	return JsonData.read(SNAPSHOT)


func test_the_yards_rooms_are_unchanged() -> void:
	var now: Dictionary = {}
	for r: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		now[String(r["id"])] = r
	var snap: Dictionary = _snap()["rooms"]
	for id: String in snap:
		assert_dict(now.get(id, {})).override_failure_message("room %s changed" % id).is_equal(snap[id])


## Decor added by the yard art (sprint 002: clothesline, sandbox, mailbox, …) is not gameplay: it is
## skipped here, and the next test checks it carries nothing that could act in the game.
func test_the_yards_pieces_and_hiding_spots_are_kept_wherever_they_stand() -> void:
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")["rooms"]
	var snap: Dictionary = _snap()["pieces"]
	for id: String in snap:
		var gameplay: Array = (furniture.get(id, []) as Array).filter(func(p: Dictionary) -> bool: return not bool(p.get("decor", false)))
		for piece: Dictionary in gameplay:
			assert_bool(Rules.inside_room(piece)).override_failure_message("%s %s off the yard" % [id, piece["kind"]]).is_true()
		assert_array(_unplaced(gameplay)).override_failure_message("pieces of %s changed" % id).is_equal(_unplaced(snap[id]))


func test_the_yards_gameplay_footprints_stay_apart() -> void:
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")["rooms"]
	var footprints: Dictionary = JsonData.read(RoomPaths.MOVEMENT_PATH)["footprints"]
	for id: String in _snap()["pieces"]:
		assert_array(Rules.overlapping_gameplay(furniture.get(id, []), house.rooms[id].size_m, footprints)).override_failure_message(id).is_empty()


## The yards have no family door (the ghost walks out through the house's open walls), so the walk
## starts on free floor at the yard's middle: no hiding spot may be walled off by the pieces.
func test_the_yards_hiding_spots_can_be_walked_to_from_the_middle() -> void:
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")["rooms"]
	var layout := RoomLayout.new(furniture, house)
	var paths := RoomPaths.new(layout, JsonData.read(RoomPaths.MOVEMENT_PATH))
	for id: String in _snap()["pieces"]:
		var start: Vector2 = paths.nearest_free(id, Vector2(0.5, 0.5))
		for piece: Dictionary in furniture.get(id, []):
			if piece.has("hide_id"):
				var at := Vector2(float(piece["u"]), float(piece["v"]))
				assert_bool(Rules.reaches(paths, id, house.rooms[id].size_m, start, at)).override_failure_message("%s: no way to the %s" % [id, piece["kind"]]).is_true()


## The pieces without their places, in a fixed order (the editor may reorder them).
func _unplaced(pieces: Array) -> Array:
	var out: Array = pieces.map(func(p: Dictionary) -> String: return JSON.stringify(Rules.without_place(p), "", true))
	out.sort()
	return out


## size_m and variant: a flat decor rug (sprint 003: the front yard's grass beds), drawn only; scale, rot_deg and
## lift_m: the prop editor's drawing pose (PropPose), which changes only the picture (2026-12-06); push: the
## ghost rolls the back yard's tricycle away (PropPush, picture only, 2026-12-06).
const DECOR_FIELDS: Array[String] = ["kind", "u", "v", "decor", "flip", "size_m", "variant", "scale", "rot_deg", "lift_m", "push"]


func test_yard_decor_is_only_drawn_never_an_obstacle_spot_or_object() -> void:
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")["rooms"]
	for id: String in _snap()["pieces"]:
		for piece: Dictionary in furniture.get(id, []):
			if not bool(piece.get("decor", false)):
				continue
			for field: String in piece:
				assert_bool(DECOR_FIELDS.has(field)).override_failure_message("%s decor %s has '%s'" % [id, piece["kind"], field]).is_true()


func test_the_yard_kinds_footprints_are_unchanged() -> void:
	var footprints: Dictionary = JsonData.read("res://assets/data/house/movement.json")["footprints"]
	var snap: Dictionary = _snap()["footprints"]
	for kind: String in snap:
		assert_that(footprints.get(kind)).override_failure_message("footprint of %s changed" % kind).is_equal(snap[kind])
