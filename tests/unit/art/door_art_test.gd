## Painted doors (sprint 001, phase H, 2026-11-26): the image sits exactly on the frame the drawn
## doors used, so doors stay where people walk through them; the shipped door image loads.
extends GdUnitTestSuite


func before_test() -> void:
	RoomGeometry.set_room(Vector2(5.0, 4.5))


func after() -> void:
	RoomView.reset()


func test_the_back_door_sits_on_the_back_wall_round_the_door_position() -> void:
	var rect: Rect2 = DoorArt.back_rect()
	var door_x: float = RoomGeometry.back_wall_point(RoomLayout.BACK_DOOR_U, 0.0).x
	assert_float(rect.end.y).is_equal_approx(RoomGeometry.BACK_LEFT.y, 0.01)   # stands on the floor line
	assert_float(rect.get_center().x).is_equal_approx(door_x, 0.5)
	assert_float(rect.size.y).is_equal_approx(RoomGeometry.BACK_WALL_HEIGHT * DoorArt.SIDE_HEIGHT, 0.5)
	assert_float(rect.size.x).is_greater(0.0)


func test_every_door_is_the_same_width_in_metres_whatever_the_room() -> void:
	# sprint 003 (S3-A4): a share of the wall made doors 0.49 m wide in the bathroom, 1.21 m in the hall
	for size: Vector2 in [Vector2(3.5, 3.0), Vector2(6.0, 2.5), Vector2(4.5, 5.5), Vector2(7.0, 5.0)]:
		RoomGeometry.set_room(size)
		assert_float(DoorArt.back_half_u() * 2.0 * size.x).is_equal_approx(DoorArt.WIDTH_M, 0.001)
		var side: Vector2 = DoorArt.side_v()
		assert_float((side.y - side.x) * size.y).is_equal_approx(DoorArt.WIDTH_M, 0.001)
		assert_float((side.x + side.y) * 0.5).is_equal_approx(0.5, 0.0001)   # centred where people walk through


func test_doors_stand_1_86_m_high_and_are_not_stretched() -> void:
	assert_float(DoorArt.SIDE_HEIGHT * RoomGeometry.WALL_HEIGHT_M).is_equal_approx(1.856, 0.001)
	var ratio: float = DoorArt.WIDTH_M / (DoorArt.SIDE_HEIGHT * RoomGeometry.WALL_HEIGHT_M)
	assert_float(ratio).is_between(0.55, 0.70)


func test_the_shipped_door_image_loads_for_every_room() -> void:
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	for room_id: String in ["hall", "kitchen", "living_room", "upper_corridor"]:
		assert_object(visuals.texture_for("door", "", &"", room_id)).is_not_null()
