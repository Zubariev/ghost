## The puddle through the real wiring (sprint 004, S4-06; design/anomalies.md R8, rules 7-8): the real
## data, the real simulation, the real room view ([RoomStage.watch_anomalies] attaches AnomalyPuddle).
## Its condition is both parents asleep in their bedroom (refused, naming the condition, otherwise);
## firing wakes them terrified for the whole anomaly, the stage tells the logic when the pool has
## dried, the bedroom is left in the aftermath (dark, dirty, window open) with the stain showing,
## and both flee and keep out of it. Real seconds are injected into the stage's clock.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")
## Real seconds per test frame (injected).
const FRAME: float = 0.05
const ROOM: String = "parents_bedroom"

var _sim: HouseSim
var _sys: AnomalySystem
var _stage: RoomStage


func before_test() -> void:
	_sim = HouseSim.from_data_files()
	_sim.start()
	_sys = AnomalySystem.new(JsonData.read(AnomalySystem.PATH), _sim.house, _sim.routines, _sim.morale, F.energy(), F.loot())
	_sys.dawn_minute = GameClock.parse_time(String(JsonData.read(HouseSim.CLOCK_PATH).get("day_start", "06:00")))
	_sim.clock.minute_advanced.connect(_on_minute)
	_stage = auto_free(RoomStage.new())
	_stage.sim = _sim
	_stage.visible = false
	add_child(_stage)
	_stage.set_process(false)
	_stage.watch_anomalies(_sys)


func _on_minute(total_minutes: int) -> void:
	_sys.on_minute(total_minutes % GameClock.MINUTES_PER_DAY)


func _r(npc_id: String) -> NpcRoutine:
	for r: NpcRoutine in _sim.routines:
		if r.schedule.npc_id == npc_id:
			return r
	return null


func _both_asleep() -> bool:
	for npc: String in ["father", "mother"]:
		var r: NpcRoutine = _r(npc)
		if r.room_id != ROOM or not r.is_doing_activity() or r.current.animation != "sleep":
			return false
	return true


func _until(minute_of_day: int) -> void:
	for i: int in GameClock.MINUTES_PER_DAY:
		if _sim.clock.minute_of_day() == minute_of_day:
			return
		_sim.clock.advance(1.0 / _sim.clock.minutes_for(1.0))


func _until_both_asleep() -> void:
	_until(22 * 60)
	for i: int in 180:
		if _both_asleep():
			return
		_sim.clock.advance(1.0 / _sim.clock.minutes_for(1.0))


func _puddle() -> AnomalyPuddle:
	for view: Variant in _stage.anomaly_views():
		if view is AnomalyPuddle:
			return view
	return null


func _play(seconds: float) -> void:
	for frame: int in int(seconds / FRAME):
		_stage._time += FRAME
		await get_tree().process_frame
		_sim.advance(FRAME)


func test_the_puddle_is_enabled_and_attached() -> void:
	assert_bool(_sys.is_enabled("puddle")).is_true()
	assert_object(_puddle()).is_not_null()
	assert_object(_puddle().system).is_same(_sys)


func test_refused_in_the_evening_before_both_are_asleep() -> void:
	_until(20 * 60)
	assert_bool(_both_asleep()).is_false()
	assert_array(_sys.targets_now("puddle")).is_empty()
	assert_str(_sys.condition_refusal("puddle")).is_not_empty()


func test_both_asleep_meets_the_condition() -> void:
	_until_both_asleep()
	assert_bool(_both_asleep()).is_true()
	assert_str(_sys.condition_refusal("puddle")).is_equal("")
	assert_array(_sys.targets_now("puddle")).contains_exactly_in_any_order(["father", "mother"])


func test_wake_terrified_then_aftermath_then_flee() -> void:
	_until_both_asleep()
	_sys.load_state({"cast": {"anomaly": "puddle", "hide_id": "hide_parents_bedroom_wardrobe_2", "cost": 0.0, "total": 8.0, "elapsed": 8.0}})
	var fired_minute: int = -1
	var released: bool = false
	for frame: int in int(240.0 / FRAME):
		_stage._time += FRAME
		await get_tree().process_frame
		_sim.advance(FRAME)
		if fired_minute < 0 and _sys.has_fired_today("puddle"):
			fired_minute = _sim.clock.total_minutes
			# woken: no longer asleep, standing terrified by the bed (the fright clip's marker)
			assert_bool(_r("father").is_doing_activity()).is_false()
			assert_bool(_puddle().is_frightened("mother")).is_true()
		if fired_minute >= 0 and _sys.is_active("puddle"):
			assert_bool(_r("father").is_frightened()).is_true()
			assert_bool(_r("mother").is_frightened()).is_true()
			assert_str(_r("mother").room_id).is_equal(ROOM)
		if fired_minute >= 0 and not _sys.is_active("puddle"):
			released = true
			break
	assert_int(fired_minute).is_greater_equal(0)
	assert_bool(released).is_true()
	assert_bool(_puddle().is_up()).is_false()
	# released by the view at the pool's end, before the safety cap
	assert_int(_sim.clock.total_minutes - _puddle().end_minute()).is_less(int(_sys.anomaly("puddle")["reaction"]["max_fright_margin"]))
	# the aftermath: dark, dirty, window open; no stain is left (user decision 2026-12-05: the pool
	# fades away completely)
	assert_str(String(_sim.house.get_object_state("lamp_parents_bedroom"))).is_not_equal("lit")
	assert_int(_sim.house.rooms[ROOM].cleanliness).is_equal(RoomState.Cleanliness.DIRTY)
	assert_bool(_puddle().shows_stain(true)).is_false()
	assert_array(_puddle().items(ROOM)).is_empty()
	await _play(20.0)
	for npc: String in ["father", "mother"]:
		assert_str(_r(npc).avoided_room()).override_failure_message(npc).is_equal(ROOM)
		assert_str(_r(npc).room_id).override_failure_message(npc).is_not_equal(ROOM)
