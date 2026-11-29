## Windows (sprint 003, task S3-A5; docs/art/environments/WINDOWS.md): every painted window's glass
## sill sits 0.8–1.2 m above the floor and its top (frame or curtain rod) 1.8–2.25 m, measured
## from the shipped images (the glass mask's lowest pane pixel, the sprite's anchor and size); a
## French window (glass to the floor) only where the rule allows it.
extends GdUnitTestSuite

const ROOMS: Array[String] = ["living_room", "kitchen", "dining_room", "workshop", "parents_bedroom",
	"grandparents_bedroom", "children_bedroom"]
## Accepted exceptions: French windows in ground-floor living spaces (WINDOWS.md).
const FRENCH: Array[String] = ["dining_room"]
const SILL := Vector2(0.8, 1.2)
const HEAD := Vector2(1.8, 2.25)

var _sprites: Dictionary


func before() -> void:
	_sprites = JsonData.read(PropVisuals.STYLE_PATH)["sprites"]


## [sill, head] in metres for a room's closed window.
func _measure(room: String) -> Vector2:
	var entry: Dictionary = _sprites[room + "/window"]
	var art := Image.load_from_file(ProjectSettings.globalize_path(String(entry["states"]["closed"])))
	var glass := Image.load_from_file(ProjectSettings.globalize_path(String(entry["glass"]["closed"])))
	var h: float = float(art.get_height())
	var px_per_m: float = RoomGeometry.ART_PX_PER_M * 2.0   # art is 2×, drawn at scale 0.5
	var lift: float = (float(entry["anchor"][1]) * h - h + 4.0) / px_per_m
	var lowest: int = -1
	for y: int in range(glass.get_height() - 1, -1, -1):
		for x: int in glass.get_width():
			if glass.get_pixel(x, y).a > 0.5:
				lowest = y
				break
		if lowest >= 0:
			break
	return Vector2(lift + (h - 1.0 - float(lowest)) / px_per_m, lift + h / px_per_m)


func test_every_window_has_a_measurable_glass_area() -> void:
	for room: String in ROOMS:
		assert_bool(_sprites.has(room + "/window")).override_failure_message(room).is_true()


func test_ordinary_windows_keep_the_sill_and_head_rule() -> void:
	for room: String in ROOMS:
		if FRENCH.has(room):
			continue
		var at: Vector2 = _measure(room)
		assert_float(at.x).override_failure_message("%s sill %.2f m" % [room, at.x]).is_between(SILL.x, SILL.y)
		assert_float(at.y).override_failure_message("%s head %.2f m" % [room, at.y]).is_between(HEAD.x, HEAD.y)


func test_french_windows_reach_the_floor_and_keep_the_head_rule() -> void:
	for room: String in FRENCH:
		var at: Vector2 = _measure(room)
		assert_float(at.x).override_failure_message("%s sill %.2f m" % [room, at.x]).is_less(0.3)
		assert_float(at.y).is_between(HEAD.x, HEAD.y)
