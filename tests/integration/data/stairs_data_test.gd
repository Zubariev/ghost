## The shipped staircase paths (sprint 003, task S3-D1) with the real house and a real day: each
## path starts on free floor, and every time someone goes between the hall and the upper corridor
## they leave by one staircase and arrive by the other, nearly invisible at the crossing, climbing
## on both sides; nobody is left lifted off the floor once off the stairs.
extends GdUnitTestSuite

## 20 frames per game minute: the coarsest the game runs (×3 at 60 fps).
const FRAMES_PER_MINUTE: int = 20

var _sim: HouseSim
var _layout: RoomLayout
var _paths: RoomPaths
var _motion: FamilyMotion
var _movement: Dictionary


func before() -> void:
	_sim = HouseSim.from_data_files(true)
	_sim.start()
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")
	_layout = RoomLayout.new(furniture.get("rooms", {}), _sim.house, furniture.get("seats", {}), furniture.get("object_seats", {}))
	_movement = JsonData.read(RoomPaths.MOVEMENT_PATH)
	_paths = RoomPaths.new(_layout, _movement)
	_motion = FamilyMotion.new(_sim.routines, _sim.house, _layout, _paths, _movement)


func test_each_staircase_starts_on_free_floor() -> void:
	for room: String in ["hall", "upper_corridor"]:
		var first: Array = _movement["stairs"][room]["path"][0]
		assert_bool(_paths.is_free(room, Vector2(float(first[0]), float(first[1])))).override_failure_message(
			"%s: the stairs start inside furniture" % room).is_true()


func test_a_real_day_goes_up_and_down_by_the_stairs_only() -> void:
	var crossings: Array = []   # [index, from, to, frame]
	var frames: Array = []      # per frame: Array of person dictionaries (by index), {} when unseen
	_motion.door_crossed.connect(func(i: int, from_room: String, to_room: String, _a: Vector2, _b: Vector2) -> void:
		crossings.append([i, from_room, to_room, frames.size()]))
	var per_minute: float = 1.0 / float(FRAMES_PER_MINUTE)
	for minute: int in GameClock.MINUTES_PER_DAY:
		_sim.advance(1.0 / maxf(0.0001, _sim.clock.minutes_for(1.0)))
		for f: int in FRAMES_PER_MINUTE:
			_motion.update(per_minute)
			var now: Array = []
			for i: int in _sim.routines.size():
				now.append(_motion.person(i, _motion.room_of(i)))
			frames.append(now)
	var floor_changes: Array = crossings.filter(func(c: Array) -> bool:
		return (c[1] == "hall" and c[2] == "upper_corridor") or (c[1] == "upper_corridor" and c[2] == "hall"))
	assert_int(floor_changes.size()).override_failure_message("nobody used the stairs in a day").is_greater(4)
	for c: Array in floor_changes:
		var before: Dictionary = frames[int(c[3]) - 1][int(c[0])]
		var after: Dictionary = frames[int(c[3])][int(c[0])]
		assert_bool(bool(before.get("climb", false)) and bool(after.get("climb", false))).override_failure_message(
			"%s → %s without climbing" % [c[1], c[2]]).is_true()
		assert_float(float(before.get("alpha", 1.0))).is_less(0.15)
		assert_float(float(after.get("alpha", 1.0))).is_less(0.15)
	for now: Array in frames:
		for placed: Dictionary in now:
			if not bool(placed.get("climb", false)):
				assert_float(float(placed.get("lift", 0.0))).override_failure_message("lifted off the stairs").is_equal(0.0)


func after() -> void:
	RoomView.reset()


func test_behind_the_corridor_railing_the_feet_stay_above_its_base() -> void:
	# a point behind the balustrade (nearer the back wall than the railing) must not put the feet
	# lower on screen than the railing's base, or the legs show in front of it (capture 2026-11-28)
	RoomGeometry.set_room(_sim.house.rooms["upper_corridor"].size_m)
	var railing: Vector2 = _layout.kind_uv("upper_corridor", "stairs")
	var base_y: float = RoomGeometry.to_screen(railing).y
	for point: Array in _movement["stairs"]["upper_corridor"]["path"]:
		var uv := Vector2(float(point[0]), float(point[1]))
		if uv.y >= railing.y:
			continue   # in front of the railing: on the open floor
		var foot_y: float = RoomGeometry.project(uv, float(point[2])).y
		assert_float(foot_y).override_failure_message("%s: feet at y %.0f, below the railing's base %.0f" % [point, foot_y, base_y]).is_less_equal(base_y)
