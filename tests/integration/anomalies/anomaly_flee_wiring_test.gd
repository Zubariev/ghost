## The anomaly flight through the real wiring (rule 7; capture feedback 2026-12-05: in the game
## grandma stayed at the stove after the tower fired). The real data, the real simulation, the real
## room view ([RoomStage.watch_anomalies] attaches AnomalyTower, which listens to the scene tree's
## frames): firing makes grandma stand terrified for the whole anomaly (user decision 2026-12-05),
## the stage tells the logic when the chairs have settled, and the running clock walks her out of
## the kitchen after that, before the safety cap. Real seconds are injected into the
## stage's clock; the game clock runs at its data speed (×1 and ×4).
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")
## Real seconds per test frame (injected).
const FRAME: float = 0.05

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
	_stage.visible = false          # nothing to draw with: no layout, no navigator
	add_child(_stage)
	_stage.set_process(false)       # after entering the tree (ready turns it on); its clock is injected below
	_stage.watch_anomalies(_sys)


func _on_minute(total_minutes: int) -> void:
	_sys.on_minute(total_minutes % GameClock.MINUTES_PER_DAY)


func _grandma() -> NpcRoutine:
	for r: NpcRoutine in _sim.routines:
		if r.schedule.npc_id == "grandma":
			return r
	return null


## Runs the game until grandma cooks in the kitchen, with the tower's cast just ended.
func _until_cooking() -> void:
	var grandma: NpcRoutine = _grandma()
	for i: int in GameClock.MINUTES_PER_DAY:
		if grandma.room_id == "kitchen" and grandma.is_doing_activity():
			break
		_sim.clock.advance(1.0 / _sim.clock.minutes_for(1.0))
	assert_bool(grandma.is_doing_activity()).is_true()
	# the tower's cast has just ended (no curse waits in a room any more: user decision 2026-12-05);
	# it resolves on the next game minute: grandma cooks, so it fires
	_sys.load_state({"cast": {"anomaly": "tower", "hide_id": "hide_kitchen_table", "cost": 0.0, "total": 5.0, "elapsed": 5.0}})


## Plays frames (the stage's clock and the game clock together) until grandma sets off out of the
## kitchen; returns the game minutes past the tower's visual end at that moment, or -1000.
func _minutes_past_the_end_when_she_leaves(speed_index: int) -> int:
	_sim.clock.set_speed_index(speed_index)
	var grandma: NpcRoutine = _grandma()
	var fired_at: float = -1.0
	for frame: int in int(240.0 / FRAME):
		_stage._time += FRAME
		await get_tree().process_frame
		_sim.advance(FRAME)
		if fired_at < 0.0 and _sys.has_fired_today("tower"):
			fired_at = _stage.elapsed()
		var walk: Dictionary = grandma.get_walk_progress()
		if fired_at >= 0.0 and (grandma.room_id != "kitchen" or String(walk.get("from", "")) == "kitchen"):
			return _sim.clock.total_minutes - (_stage.anomaly_views()[0] as AnomalyTower).end_minute()
		if fired_at >= 0.0 and _sys.is_active("tower"):
			assert_bool(grandma.is_frightened()).is_true()   # terrified in place the whole anomaly
	return -1000


## Plays [param seconds] of frames.
func _play(seconds: float) -> void:
	for frame: int in int(seconds / FRAME):
		_stage._time += FRAME
		await get_tree().process_frame
		_sim.advance(FRAME)


func test_the_view_attached_to_the_stage_registers_the_fright() -> void:
	assert_object(_stage.anomaly_views()[0]).is_not_null()
	assert_object((_stage.anomaly_views()[0] as AnomalyTower).system).is_same(_sys)


func test_grandma_sets_off_after_the_chairs_settle_at_normal_speed() -> void:
	_until_cooking()
	var past: int = await _minutes_past_the_end_when_she_leaves(0)
	# Assert: after the visual's end, before the safety cap alone would have let her go
	assert_int(past).is_greater_equal(0)
	assert_int(past).is_less(int(_sys.anomaly("tower")["reaction"]["max_fright_margin"]))
	await _play(10.0)
	assert_str(_grandma().room_id).is_equal("dining_room")
	assert_str(_grandma().avoided_room()).is_equal("kitchen")
	assert_str(String(_sim.house.get_object_state("lamp_kitchen"))).is_equal("out")   # the aftermath


func test_at_the_fastest_speed_she_still_waits_for_the_settle() -> void:
	_until_cooking()
	var past: int = await _minutes_past_the_end_when_she_leaves(_sim.clock.get_speeds().size() - 1)
	assert_int(past).is_greater_equal(0)
	assert_int(past).is_less(int(_sys.anomaly("tower")["reaction"]["max_fright_margin"]))
