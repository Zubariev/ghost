## An open side wall (sprint 003, S3-A1): a yard's iron fence is drawn with the sky showing above it,
## so the wall's frame (outline, top edge, rail) is left out; ordinary walls keep their frame, and the
## front yard's fence walls are open.
extends GdUnitTestSuite


func test_an_ordinary_side_wall_keeps_its_frame() -> void:
	assert_bool(RoomSurfaces.side_wall_framed({})).is_true()
	assert_bool(RoomSurfaces.side_wall_framed({"side_wall_open": false})).is_true()


func test_an_open_side_wall_has_no_frame() -> void:
	assert_bool(RoomSurfaces.side_wall_framed({"side_wall_open": true})).is_false()


func test_the_front_yard_fence_walls_are_open() -> void:
	var rooms: Dictionary = JsonData.read("res://assets/art/visual_style.json")["surfaces"]["rooms"]
	assert_bool(RoomSurfaces.side_wall_framed(rooms["front_yard"])).is_false()


## The ground shadow along an open fence (S3-A1, "looks too flat"): one strip on the floor along each
## side wall, as deep as side_wall_shadow_m; a framed wall casts none.
func test_an_open_fence_casts_a_floor_shadow_along_each_side() -> void:
	RoomGeometry.set_room(Vector2(10.0, 6.0))
	assert_array(RoomSurfaces.fence_shadows({})).is_empty()
	var strips: Array = RoomSurfaces.fence_shadows({"side_wall_open": true, "side_wall_shadow_m": 0.5})
	assert_int(strips.size()).is_equal(2)
	var left: PackedVector2Array = strips[0]
	assert_vector(left[0]).is_equal_approx(RoomGeometry.to_screen(Vector2(0.0, 0.0)), Vector2(0.5, 0.5))
	assert_vector(left[1]).is_equal_approx(RoomGeometry.to_screen(Vector2(0.05, 0.0)), Vector2(0.5, 0.5))
	RoomView.reset()
