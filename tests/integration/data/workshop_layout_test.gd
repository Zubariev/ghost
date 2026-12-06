## The furnished workshop (sprint 003, S3-A3, AC 3-4): at least 14 pieces, and the gameplay pieces
## (window, tool rack, workbench hiding spot, crate hiding spot, lamp) keep their ids; the new storage
## and tools are decor (drawn only, no footprint), so no path gains a blocker.
## User decision 2026-12-06: the workshop is arranged in the prop editor, so the pieces' places are
## no longer pinned. Rules instead: each gameplay piece is there once with its id, stands on the
## workshop floor, the window stays on the back wall, no two gameplay footprints overlap, and the
## hiding spots and the lamp can be walked to from the door.
extends GdUnitTestSuite

const Rules := preload("res://tests/unit/fixtures/layout_rules.gd")
const MIN_PIECES: int = 14
## kind -> the id it carries ("" = none).
const KEPT: Dictionary = {
	"window": "window_workshop",
	"tool_rack": "",
	"workbench": "hide_workshop_workbench",
	"crate": "hide_workshop_crate_3",
	"floor_lamp": "lamp_workshop",
}


func _workshop() -> Array:
	return JsonData.read("res://assets/data/house/furniture.json")["rooms"]["workshop"]


func test_the_workshop_is_furnished() -> void:
	assert_int(_workshop().size()).is_greater_equal(MIN_PIECES)


func test_the_gameplay_pieces_keep_their_ids_on_the_workshop_floor() -> void:
	for kind: String in KEPT:
		var found: Array = _workshop().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == kind and not bool(p.get("decor", false)))
		assert_int(found.size()).override_failure_message("workshop %s" % kind).is_equal(1)
		if found.size() != 1:
			continue
		var piece: Dictionary = found[0]
		assert_bool(Rules.inside_room(piece)).override_failure_message("workshop %s off the floor" % kind).is_true()
		var id: String = String(piece.get("object", piece.get("hide_id", "")))
		assert_str(id).override_failure_message("workshop %s id" % kind).is_equal(KEPT[kind])


func test_the_window_stays_on_the_back_wall() -> void:
	var window: Array = _workshop().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "window")
	assert_float(float(window[0]["v"])).is_equal(0.0)


func test_no_two_gameplay_footprints_overlap() -> void:
	var size: Vector2 = _room_size("workshop")
	var footprints: Dictionary = JsonData.read(RoomPaths.MOVEMENT_PATH)["footprints"]
	assert_array(Rules.overlapping_gameplay(_workshop(), size, footprints)).is_empty()


func test_the_hiding_spots_and_lamp_can_be_walked_to_from_the_door() -> void:
	var house := HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	var layout := RoomLayout.new(JsonData.read("res://assets/data/house/furniture.json")["rooms"], house)
	var paths := RoomPaths.new(layout, JsonData.read(RoomPaths.MOVEMENT_PATH))
	var size: Vector2 = house.rooms["workshop"].size_m
	var door: Vector2 = layout.door_uv("workshop", "living_room")
	for piece: Dictionary in _workshop():
		if piece.has("hide_id") or String(piece.get("object", "")) == "lamp_workshop":
			var at := Vector2(float(piece["u"]), float(piece["v"]))
			assert_bool(Rules.reaches(paths, "workshop", size, door, at)).override_failure_message("no way to the %s" % piece["kind"]).is_true()


func _room_size(id: String) -> Vector2:
	for r: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		if String(r["id"]) == id:
			return Vector2(float(r["size_m"][0]), float(r["size_m"][1]))
	return Vector2.ZERO


func test_the_new_pieces_are_decor() -> void:
	var gameplay: Array = _workshop().filter(func(p: Dictionary) -> bool: return not bool(p.get("decor", false)))
	assert_int(gameplay.size()).is_equal(KEPT.size())


## User review 2026-11-29: "instruments cover the window in the workshop when it is opened". No
## decor sprite on the back wall may overlap the window's open casements on screen.
func test_wall_decor_leaves_the_open_window_clear() -> void:
	_use_room("workshop")
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	var window: Dictionary = _workshop().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "window")[0]
	var w_uv := Vector2(float(window["u"]), float(window["v"]))
	var open: Rect2 = visuals.sprite_rect("window", "", &"open", RoomGeometry.to_screen(w_uv), RoomGeometry.scale_at(w_uv.y), "workshop")
	assert_bool(open.has_area()).override_failure_message("no open window sprite").is_true()
	for piece: Dictionary in _workshop():
		if not bool(piece.get("decor", false)) or float(piece["v"]) > 0.0:
			continue
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		var rect: Rect2 = visuals.sprite_rect(String(piece["kind"]), "", &"", RoomGeometry.to_screen(uv), RoomGeometry.scale_at(uv.y), "workshop")
		assert_bool(rect.intersects(open)).override_failure_message("%s %s covers the open window %s" % [piece["kind"], rect, open]).is_false()


## Lays the room out at its real size (as RoomView does) for screen-space checks.
func _use_room(id: String) -> void:
	for r: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		if String(r["id"]) == id:
			RoomGeometry.set_room(Vector2(float(r["size_m"][0]), float(r["size_m"][1])))


func after_test() -> void:
	RoomGeometry.set_room(RoomGeometry.FULL_SIZE_M)
