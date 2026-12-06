## Picking in the prop layout editor (2026-12-06): the top-most prop under the mouse, never the
## room's shell (walls, floor); a painted prop only where its picture is opaque.
extends GdUnitTestSuite

const ROOM: String = "room"


func _pieces() -> Array:
	return [{"kind": "box", "u": 0.3, "v": 0.5}, {"kind": "box", "u": 0.3, "v": 0.55}, {"kind": "lamp", "u": 0.8, "v": 0.6}]


## A 10 x 10 picture whose left half is transparent.
func _half_texture(_path: String) -> Texture2D:
	var image := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 1))
	image.fill_rect(Rect2i(0, 0, 5, 10), Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)


func before_test() -> void:
	RoomGeometry.set_room(Vector2(4, 4))


func after_test() -> void:
	RoomView.reset()


func test_walls_and_floor_are_not_selectable() -> void:
	# Arrange
	var visuals := PropVisuals.new({})
	var candidates: Array[int] = [0, 1, 2]
	# Act: the back wall high up, a side wall, the bare front of the floor
	var on_wall: int = PropEditorPick.pick(_pieces(), candidates, visuals, ROOM, RoomGeometry.back_wall_point(0.6, 0.9), false, null)
	var on_side: int = PropEditorPick.pick(_pieces(), candidates, visuals, ROOM, RoomGeometry.side_wall_point(true, 0.5, 0.5), false, null)
	var on_floor: int = PropEditorPick.pick(_pieces(), candidates, visuals, ROOM, RoomGeometry.to_screen(Vector2(0.55, 0.95)), false, null)
	# Assert
	assert_int(on_wall).is_equal(-1)
	assert_int(on_side).is_equal(-1)
	assert_int(on_floor).is_equal(-1)


func test_click_picks_the_nearer_of_two_overlapping_props() -> void:
	# Arrange: box 1 stands in front of box 0
	var candidates: Array[int] = [0, 1, 2]
	var point: Vector2 = RoomGeometry.to_screen(Vector2(0.3, 0.5)) + Vector2(0, -20)
	# Act
	var hit: int = PropEditorPick.pick(_pieces(), candidates, PropVisuals.new({}), ROOM, point, false, null)
	# Assert
	assert_int(hit).is_equal(1)


func test_transparent_part_of_a_painted_prop_is_not_a_hit() -> void:
	# Arrange: the lamp is painted, its left half see-through
	var visuals := PropVisuals.new({"sprites": {"lamp": {"sprite": "res://fake.png", "anchor": [0.5, 1.0], "scale": 4.0}}}, _half_texture)
	var foot: Vector2 = RoomGeometry.to_screen(Vector2(0.8, 0.6))
	var candidates: Array[int] = [2]
	var lamp: Dictionary = _pieces()[2]
	var rect: Rect2 = visuals.sprite_rect("lamp", "", &"", foot, RoomGeometry.scale_at(0.6), ROOM)
	# Act
	var left: bool = PropEditorPick.hits(lamp, visuals, ROOM, rect.position + rect.size * Vector2(0.25, 0.5), null)
	var right: bool = PropEditorPick.hits(lamp, visuals, ROOM, rect.position + rect.size * Vector2(0.75, 0.5), null)
	# Assert
	assert_bool(left).is_false()
	assert_bool(right).is_true()
	assert_int(PropEditorPick.pick(_pieces(), candidates, visuals, ROOM, rect.position + rect.size * Vector2(0.75, 0.5), false, null)).is_equal(2)


func test_mirrored_prop_is_hit_on_its_mirrored_side() -> void:
	# Arrange
	var visuals := PropVisuals.new({"sprites": {"lamp": {"sprite": "res://fake.png", "anchor": [0.5, 1.0], "scale": 4.0}}}, _half_texture)
	var lamp: Dictionary = _pieces()[2]
	lamp["flip"] = true
	var rect: Rect2 = visuals.sprite_rect("lamp", "", &"", RoomGeometry.to_screen(Vector2(0.8, 0.6)), RoomGeometry.scale_at(0.6), ROOM)
	# Act / Assert: the opaque half is now on the left
	assert_bool(PropEditorPick.hits(lamp, visuals, ROOM, rect.position + rect.size * Vector2(0.25, 0.5), null)).is_true()
	assert_bool(PropEditorPick.hits(lamp, visuals, ROOM, rect.position + rect.size * Vector2(0.75, 0.5), null)).is_false()


func test_scaled_prop_is_picked_over_its_grown_picture() -> void:
	# Arrange: a code-drawn box (1.2 m tall box) grown twice: a point 1.8 m above its foot
	var pieces: Array = _pieces()
	var candidates: Array[int] = [2]
	var above: Vector2 = RoomGeometry.to_screen(Vector2(0.8, 0.6)) + Vector2(0, -1.8 * RoomGeometry.px_per_m(0.6))
	# Act
	var before: int = PropEditorPick.pick(pieces, candidates, PropVisuals.new({}), ROOM, above, false, null)
	pieces[2]["scale"] = 2.0
	var after: int = PropEditorPick.pick(pieces, candidates, PropVisuals.new({}), ROOM, above, false, null)
	# Assert
	assert_int(before).is_equal(-1)
	assert_int(after).is_equal(2)
