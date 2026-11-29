## The furnished workshop (sprint 003, S3-A3, AC 3-4): at least 14 pieces, and the gameplay pieces
## (window, tool rack, workbench hiding spot, crate hiding spot, lamp) keep their places and ids; the
## new storage and tools are decor (drawn only, no footprint), so no path gains a blocker.
extends GdUnitTestSuite

const MIN_PIECES: int = 14
## kind -> [u, v, the id it carries] before the overhaul.
const KEPT: Dictionary = {
	"window": [0.3, 0.0, "window_workshop"],
	"tool_rack": [0.72, 0.0375, ""],
	"workbench": [0.44, 0.275, "hide_workshop_workbench"],
	"crate": [0.86, 0.85, "hide_workshop_crate_3"],
	"floor_lamp": [0.1, 0.875, "lamp_workshop"],
}


func _workshop() -> Array:
	return JsonData.read("res://assets/data/house/furniture.json")["rooms"]["workshop"]


func test_the_workshop_is_furnished() -> void:
	assert_int(_workshop().size()).is_greater_equal(MIN_PIECES)


func test_the_gameplay_pieces_keep_their_places_and_ids() -> void:
	for kind: String in KEPT:
		var found: Array = _workshop().filter(func(p: Dictionary) -> bool: return String(p["kind"]) == kind and not bool(p.get("decor", false)))
		assert_int(found.size()).override_failure_message("workshop %s" % kind).is_equal(1)
		var piece: Dictionary = found[0]
		assert_vector(Vector2(float(piece["u"]), float(piece["v"]))).override_failure_message("workshop %s moved" % kind).is_equal(Vector2(KEPT[kind][0], KEPT[kind][1]))
		var id: String = String(piece.get("object", piece.get("hide_id", "")))
		assert_str(id).override_failure_message("workshop %s id" % kind).is_equal(KEPT[kind][2])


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
