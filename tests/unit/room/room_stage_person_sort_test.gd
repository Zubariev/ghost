## People on a staircase path sort behind the room's staircase piece (user, 2026-12-04: on the
## stairs they were drawn over the balustrade and steps); everyone else sorts by their floor point.
extends GdUnitTestSuite

## The hall's staircase piece and its path's points (assets/data/house: furniture.json, movement.json).
const HALL_STAIRS_UV := Vector2(0.2444, 0.0818)
const HALL_PATH_UV := Vector2(0.26, 0.10)
## The upper corridor: path start in front of the balustrade (v 0.32 > the piece's 0.2).
const CORRIDOR_STAIRS_UV := Vector2(0.3433, 0.2)
const CORRIDOR_PATH_START_UV := Vector2(0.56, 0.32)
const FLOOR_UV := Vector2(0.5, 0.6)


func _y(uv: Vector2) -> float:
	return RoomGeometry.to_screen(uv).y


func test_someone_on_the_hall_stairs_sorts_behind_the_staircase() -> void:
	# Arrange
	var stairs_y: float = _y(HALL_STAIRS_UV)
	# Act
	var y: float = RoomStage.person_sort_y(HALL_PATH_UV, true, stairs_y)
	# Assert
	assert_float(y).is_less(stairs_y)


func test_someone_at_the_corridor_stair_start_sorts_behind_the_balustrade() -> void:
	# Arrange: the floor point is in front of the piece
	var stairs_y: float = _y(CORRIDOR_STAIRS_UV)
	assert_float(_y(CORRIDOR_PATH_START_UV)).is_greater(stairs_y)
	# Act
	var y: float = RoomStage.person_sort_y(CORRIDOR_PATH_START_UV, true, stairs_y)
	# Assert
	assert_float(y).is_less(stairs_y)


func test_someone_already_behind_the_staircase_keeps_their_floor_point() -> void:
	# Arrange: far behind the piece (deeper sink, top of the corridor path)
	var stairs_y: float = _y(CORRIDOR_STAIRS_UV)
	var behind := Vector2(0.24, 0.0)
	# Act / Assert
	assert_float(RoomStage.person_sort_y(behind, true, stairs_y)).is_equal(_y(behind))


func test_someone_off_the_stairs_sorts_by_their_floor_point() -> void:
	# Arrange
	var stairs_y: float = _y(HALL_STAIRS_UV)
	# Act / Assert: unchanged, in front of and behind the staircase alike
	assert_float(RoomStage.person_sort_y(HALL_PATH_UV, false, stairs_y)).is_equal(_y(HALL_PATH_UV))
	assert_float(RoomStage.person_sort_y(FLOOR_UV, false, stairs_y)).is_equal(_y(FLOOR_UV))


func test_on_the_stairs_in_a_room_without_a_staircase_sorts_by_the_floor_point() -> void:
	# Act / Assert
	assert_float(RoomStage.person_sort_y(HALL_PATH_UV, true, INF)).is_equal(_y(HALL_PATH_UV))
