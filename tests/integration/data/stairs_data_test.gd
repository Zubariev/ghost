## The shipped staircase paths (sprint 003, task S3-D1) with the real house and a real day: each
## path starts on free floor, and every time someone goes between the hall and the upper corridor
## they leave by one staircase and arrive by the other, nearly invisible at the crossing, climbing
## on both sides; nobody is left lifted off the floor once off the stairs.
extends GdUnitTestSuite

## 20 frames per game minute: the coarsest the game runs (×3 at 60 fps).
const FRAMES_PER_MINUTE: int = 20
## An adult's height and head (m), for how much of a figure shows above the stairwell's cut line.
const ADULT_M: float = 1.7
const HEAD_M: float = 0.3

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


func test_the_corridor_flight_sinks_inside_its_stairwell_from_the_left() -> void:
	# user 2026-12-04 (two-layer stairwell, UPPER_CORRIDOR.md §6): in at the left end, down to the
	# right; every point below floor level lies inside the opening (it is cut at the opening's front
	# edge on screen, so a point outside it would show the figure cut on bare floor)
	var stairs: Vector2 = _layout.kind_uv("upper_corridor", "stairs")
	var half: Vector2 = _layout.to_uv("upper_corridor", _footprint())
	var opening := Rect2(stairs - half, half * 2.0)
	var path: Array = _movement["stairs"]["upper_corridor"]["path"]
	assert_float(float(path[0][0])).override_failure_message("the flight is entered at the left end").is_less(opening.position.x)
	var last_u: float = -1.0
	for point: Array in path:
		if float(point[2]) < 0.0:
			var uv := Vector2(float(point[0]), float(point[1]))
			assert_bool(opening.has_point(uv)).override_failure_message("%s: below the floor outside the opening %s" % [point, opening]).is_true()
			assert_float(uv.x).override_failure_message("%s: the flight goes down to the right" % [point]).is_greater(last_u)
			last_u = uv.x


func test_the_corridor_stairwell_matches_the_stairs_footprint() -> void:
	# the art config's opening (visual_style.json stair_wells) is the gameplay footprint, never its own size
	var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
	var well: Dictionary = visuals.stair_well("upper_corridor")
	assert_str(String(well.get("kind", ""))).is_equal("stairs")
	assert_vector(well["size_m"]).is_equal_approx(_footprint() * 2.0, Vector2(0.001, 0.001))


func test_going_down_the_corridor_people_visibly_sink_below_the_rail() -> void:
	# st05/st06 (2026-12-04): the parents walked behind the rail at nearly full height. With the
	# shipped cut line (visual_style.json stair_wells cut_height_m), on the first step down an
	# adult's feet are already cut; by the last fully visible point no more than their head shows;
	# and they are wholly below the cut before they fade (nobody fades out standing tall).
	var size_m := Vector2.ONE / _layout.to_uv("upper_corridor", Vector2.ONE)
	RoomGeometry.set_room(size_m)
	var well: Dictionary = PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH)).stair_well("upper_corridor")
	var stairs: Vector2 = _layout.kind_uv("upper_corridor", "stairs")
	var cut: float = StairWell.cut_line_y(stairs, well["size_m"], float(well["cut_height_m"]))
	var below: Array = (_movement["stairs"]["upper_corridor"]["path"] as Array).filter(func(p: Array) -> bool: return float(p[2]) < 0.0)
	var first: Array = below[0]
	assert_float(RoomGeometry.project(Vector2(float(first[0]), float(first[1])), float(first[2])).y).override_failure_message(
		"%s: the first step down still shows the feet above the rail" % [first]).is_greater(cut)
	var visible: Array = below.filter(func(p: Array) -> bool: return float(p[3]) >= 1.0)
	var deepest: Array = visible[visible.size() - 1]
	var deepest_uv := Vector2(float(deepest[0]), float(deepest[1]))
	assert_float(RoomGeometry.project(deepest_uv, float(deepest[2]) + ADULT_M - HEAD_M).y).override_failure_message(
		"%s: more than an adult's head still shows above the rail" % [deepest]).is_greater(cut)
	for point: Array in below:
		if float(point[3]) < 1.0:
			assert_float(RoomGeometry.project(Vector2(float(point[0]), float(point[1])), float(point[2]) + ADULT_M).y).override_failure_message(
				"%s: fading while still above the rail" % [point]).is_greater(cut)


func _footprint() -> Vector2:
	var half: Array = _movement["footprints"]["stairs"]
	return Vector2(float(half[0]), float(half[1]))


func after() -> void:
	RoomView.reset()
