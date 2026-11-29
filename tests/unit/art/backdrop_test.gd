## A room's backdrop (sprint 003, task S3-A1; decision D2): an image across the whole back wall from
## the floor line up past the wall into the sky strip; rooms without one draw nothing; in the front
## yard a 3.9 m house front stays on screen.
extends GdUnitTestSuite


func after() -> void:
	RoomView.reset()


func test_it_spans_the_back_wall_and_stands_on_its_floor_line() -> void:
	RoomGeometry.set_room(Vector2(10.0, 6.0))
	var rect: Rect2 = RoomSurfaces.backdrop_rect(3.9)
	assert_float(rect.position.x).is_equal_approx(RoomGeometry.BACK_LEFT.x, 0.5)
	assert_float(rect.end.x).is_equal_approx(RoomGeometry.BACK_RIGHT.x, 0.5)
	assert_float(rect.end.y).is_equal_approx(RoomGeometry.BACK_LEFT.y, 0.5)
	assert_float(rect.size.y).is_equal_approx(RoomGeometry.BACK_WALL_HEIGHT * 3.9 / RoomGeometry.WALL_HEIGHT_M, 0.5)


func test_a_front_yard_house_front_stays_on_screen() -> void:
	var sizes: Dictionary = {}
	for room: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		sizes[String(room["id"])] = Vector2(float(room["size_m"][0]), float(room["size_m"][1]))
	var view := RoomView.new(JsonData.read(RoomView.CONFIG_PATH), sizes)
	var stage: Node2D = auto_free(Node2D.new())
	view.apply("front_yard", stage)
	var top: Vector2 = RoomGeometry.to_display(RoomSurfaces.backdrop_rect(3.9).position)
	assert_float(top.y).is_greater_equal(0.0)


func test_a_room_without_a_backdrop_draws_nothing() -> void:
	var surfaces := RoomSurfaces.new({"rooms": {}})
	assert_bool(surfaces.draw_backdrop(null, {}, 1.0)).is_false()
	assert_bool(surfaces.draw_backdrop(null, {"backdrop": {"image": "res://no/such.png"}}, 1.0)).is_false()


## The front yard's house front (S3-A1, accepted by the user 2026-11-29): the painting loads, stands on
## screen, and its height on the wall is within 10 % of the painting's own proportions (not squashed).
func test_the_front_yard_house_front_loads_and_keeps_its_proportions() -> void:
	var style: Dictionary = JsonData.read("res://assets/art/visual_style.json")
	var cfg: Dictionary = style["surfaces"]["rooms"]["front_yard"]["backdrop"]
	var tex: Texture2D = load(String(cfg["image"]))
	assert_object(tex).is_not_null()
	var sizes: Dictionary = {}
	for room: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		sizes[String(room["id"])] = Vector2(float(room["size_m"][0]), float(room["size_m"][1]))
	var natural_m: float = sizes["front_yard"].x * tex.get_height() / tex.get_width()
	var height_m: float = float(cfg["height_m"])
	assert_float(absf(height_m - natural_m) / natural_m).is_less_equal(0.1)
	var view := RoomView.new(JsonData.read(RoomView.CONFIG_PATH), sizes)
	var stage: Node2D = auto_free(Node2D.new())
	view.apply("front_yard", stage)
	assert_float(RoomGeometry.to_display(RoomSurfaces.backdrop_rect(height_m).position).y).is_greater_equal(0.0)
