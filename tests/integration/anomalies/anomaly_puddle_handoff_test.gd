## The puddle hands the parents back to [FamilyMotion] where they were drawn (sprint 004, S4-06; user
## feedback 2026-12-05): while the pool runs they are drawn standing terrified beside the bed
## ([method AnomalyPuddle.shown]); when it dries their motion position must be that wake point, so the
## flee walk starts from it — no jump back to the bed (or anywhere else) between two frames.
## The real data, simulation, room layout, family motion and room view; real seconds are injected.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")
const FURNITURE_PATH: String = "res://assets/data/house/furniture.json"
const MOVEMENT_PATH: String = "res://assets/data/house/movement.json"
## Real seconds per test frame (injected).
const FRAME: float = 0.05
const ROOM: String = "parents_bedroom"
## Metres: "the same point" (well under a pixel at the room view's scale).
const SAME_M: float = 0.01
## Metres one frame of a (fleeing) walk may cover at most; the bed-to-wake gap is about a metre.
const STEP_M: float = 0.2

var _sim: HouseSim
var _sys: AnomalySystem
var _stage: RoomStage
var _motion: FamilyMotion


func before_test() -> void:
	_sim = HouseSim.from_data_files()
	_sim.start()
	_sys = AnomalySystem.new(JsonData.read(AnomalySystem.PATH), _sim.house, _sim.routines, _sim.morale, F.energy(), F.loot())
	_sys.dawn_minute = GameClock.parse_time(String(JsonData.read(HouseSim.CLOCK_PATH).get("day_start", "06:00")))
	_sim.clock.minute_advanced.connect(_on_minute)
	_stage = auto_free(RoomStage.new())
	_stage.sim = _sim
	var furniture: Dictionary = JsonData.read(FURNITURE_PATH)
	_stage.layout = RoomLayout.new(furniture.get("rooms", {}), _sim.house, furniture.get("seats", {}), furniture.get("object_seats", {}))
	var movement: Dictionary = JsonData.read(MOVEMENT_PATH)
	_motion = FamilyMotion.new(_sim.routines, _sim.house, _stage.layout, RoomPaths.new(_stage.layout, movement), movement)
	_stage.motion = _motion
	_stage.visible = false
	add_child(_stage)
	_stage.set_process(false)
	_stage.watch_anomalies(_sys)


func _on_minute(total_minutes: int) -> void:
	_sys.on_minute(total_minutes % GameClock.MINUTES_PER_DAY)


func _puddle() -> AnomalyPuddle:
	for view: Variant in _stage.anomaly_views():
		if view is AnomalyPuddle:
			return view
	return null


func _index(npc_id: String) -> int:
	for i: int in _sim.routines.size():
		if _sim.routines[i].schedule.npc_id == npc_id:
			return i
	return -1


func _both_asleep() -> bool:
	for npc: String in ["father", "mother"]:
		var r: NpcRoutine = _sim.routines[_index(npc)]
		if r.room_id != ROOM or not r.is_doing_activity() or r.current.animation != "sleep":
			return false
	return true


func _tick() -> void:
	var minutes: float = _sim.clock.minutes_for(1.0 / 60.0)
	_sim.advance(1.0 / 60.0)
	_motion.update(minutes)


func _until_both_asleep() -> void:
	for i: int in 200000:
		if _sim.clock.minute_of_day() >= 22 * 60 and _both_asleep():
			return
		_tick()


# Metres between two floor points of the bedroom.
func _gap(a: Vector2, b: Vector2) -> float:
	return ((a - b) * _stage.layout.size(ROOM)).length()


func test_flee_starts_from_the_wake_point_with_no_jump() -> void:
	_until_both_asleep()
	assert_bool(_both_asleep()).is_true()
	_sys.load_state({"cast": {"anomaly": "puddle", "hide_id": "hide_parents_bedroom_wardrobe_2", "cost": 0.0, "total": 8.0, "elapsed": 8.0}})
	var people: Array[int] = [_index("father"), _index("mother")]
	var last: Dictionary = {}   # index -> uv shown on the previous frame
	var fired: bool = false
	var released_frame: int = -1
	var checked: int = 0
	var was_up: bool = false
	var handed: bool = false
	for frame: int in int(300.0 / FRAME):
		_stage._time += FRAME
		await get_tree().process_frame
		var minutes: float = _sim.clock.minutes_for(FRAME)
		_sim.advance(FRAME)
		if was_up and not _puddle().is_up():
			# the override just ended: before motion moves anyone, they are exactly where they were drawn
			for i: int in people:
				var here: Vector2 = _motion.person(i, ROOM)["uv"]
				assert_float(_gap(here, last[i])).override_failure_message(
					"%s: motion at %s, drawn at %s" % [_sim.routines[i].schedule.npc_id, here, last[i]]).is_less(SAME_M)
			handed = true
		was_up = _puddle().is_up()
		_motion.update(minutes)
		fired = fired or _sys.has_fired_today("puddle")
		if not fired:
			continue
		var active: bool = _sys.is_active("puddle")
		if not active and released_frame < 0:
			released_frame = frame
			# the first frame after release: motion has them exactly where they were drawn
			for i: int in people:
				assert_str(_motion.room_of(i)).is_equal(ROOM)
				var at: Vector2 = _motion.person(i, ROOM)["uv"]
				assert_float(_gap(at, last[i])).override_failure_message(
					"%s: motion at %s, drawn at %s" % [_sim.routines[i].schedule.npc_id, at, last[i]]).is_less(STEP_M)
		for i: int in people:
			var shown: Dictionary = _stage._shown_person(i, ROOM)
			if shown.is_empty():
				last.erase(i)
				continue
			var uv: Vector2 = shown["uv"]
			if last.has(i):
				assert_float(_gap(uv, last[i])).override_failure_message(
					"%s jumped %s -> %s (frame %d)" % [_sim.routines[i].schedule.npc_id, last[i], uv, frame]).is_less(STEP_M)
				checked += 1
			last[i] = uv
		if released_frame >= 0 and frame - released_frame > int(20.0 / FRAME):
			break
	assert_bool(fired).is_true()
	assert_int(released_frame).is_greater_equal(0)
	assert_int(checked).is_greater(0)
	assert_bool(handed).is_true()
	# they did walk off (the flee), not stand still at the wake point
	for i: int in people:
		assert_bool(_motion.room_of(i) != ROOM or _motion.is_walking(i)).override_failure_message(
			_sim.routines[i].schedule.npc_id).is_true()


func test_place_sets_the_point_and_the_next_walk_starts_from_it() -> void:
	var i: int = _index("father")
	var room: String = _motion.room_of(i)
	var spot: Vector2 = _motion.person(i, room)["uv"]
	var target: Vector2 = spot + Vector2(0.1, 0.05) if spot.x < 0.6 else spot - Vector2(0.1, 0.05)
	_motion.place(i, room, target, Vector2(1, 0), "stand")
	var placed: Dictionary = _motion.person(i, room)
	assert_float(_gap(placed["uv"], target)).is_less(SAME_M)
	assert_str(String(placed["pose"])).is_equal("stand")
	assert_bool(_motion.is_walking(i)).is_false()
	_motion.update(0.01)
	# the goal (their spot) is elsewhere: they walk there from the placed point, no snap
	var after: Vector2 = _motion.person(i, room)["uv"]
	assert_float(_gap(after, target)).is_less(STEP_M)
