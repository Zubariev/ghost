## The anomaly flight in the real game scene (capture feedback 2026-12-05, second run: grandma
## seemed to stop in the kitchen doorway). With the game's own frame code (HouseGame and RoomStage
## _process, frame time injected) the tower fires while grandma cooks: she walks out of the kitchen
## on screen after the chairs settle (user decision 2026-12-05: terrified for the whole anomaly), the
## capture's checks judge the picture (which trails the simulation), and the kitchen is left in the
## anomaly's aftermath.
extends GdUnitTestSuite

const FRAME: float = 0.05

var g: HouseGame
var _cap: AnomalyCaptures
var _i: int = -1


func before_test() -> void:
	g = auto_free(load("res://src/game/house_game.tscn").instantiate())
	add_child(g)
	g.set_process(false)
	g._stage.set_process(false)
	_cap = AnomalyCaptures.new(g)
	for i: int in g._sim.routines.size():
		if g._sim.routines[i].schedule.npc_id == "grandma":
			_i = i
	while g._sim.clock.minute_of_day() != 10 * 60:
		g._sim.advance(1.0)
	g._motion.settle()
	g._navigator.place("living_room", Vector2(0.5, 0.5))   # out of her sight: no stealth hold
	# the tower's cast has just ended (no curse waits in a room any more: user decision 2026-12-05);
	# it resolves on the next game minute: grandma cooks, so it fires
	g._anomalies.system.load_state({"cast": {"anomaly": "tower", "hide_id": "hide_kitchen_table", "cost": 0.0, "total": 5.0, "elapsed": 5.0}})


func _grandma() -> NpcRoutine:
	return g._sim.routines[_i]


## One game frame: the game's and the room view's own frame code.
func _frame() -> void:
	await get_tree().process_frame
	g._process(FRAME)
	g._stage._process(FRAME)


## Plays frames until grandma is out of the kitchen in the simulation (at most 200 s: she stays
## terrified until the chairs settle at the hour's end).
func _until_left_in_the_logic() -> void:
	for f: int in int(200.0 / FRAME):
		await _frame()
		if _grandma().room_id != "kitchen":
			return


func test_she_walks_out_of_the_kitchen_on_screen() -> void:
	assert_bool(_grandma().is_doing_activity()).is_true()
	await _until_left_in_the_logic()
	assert_bool(g._anomalies.system.has_fired_today("tower")).is_true()
	assert_str(_grandma().room_id).is_equal("dining_room")
	for f: int in int(10.0 / FRAME):
		await _frame()
		if g._motion.room_of(_i) != "kitchen":
			break
	assert_str(g._motion.room_of(_i)).is_equal("dining_room")


func test_the_capture_judges_her_gone_by_the_picture_not_the_logic() -> void:
	await _until_left_in_the_logic()
	# The moment the simulation has her in the dining room, the picture still shows her walking to
	# the kitchen door: not gone yet for a shot of the empty kitchen
	assert_str(g._motion.room_of(_i)).is_equal("kitchen")
	assert_bool(_cap.reached(_grandma(), AnomalyCaptures.Until.GONE, "kitchen")).is_false()


func test_she_leaves_only_after_the_hour_end_into_the_aftermath() -> void:
	await _until_left_in_the_logic()
	var end: int = (g._stage.anomaly_views()[0] as AnomalyTower).end_minute()
	# Assert: gone after the visual's end; the kitchen is left dark, dirty, its window open
	assert_int(g._sim.clock.total_minutes).is_greater_equal(end)
	assert_str(String(g._sim.house.get_object_state("lamp_kitchen"))).is_equal("out")
	assert_str(String(g._sim.house.get_object_state("window_kitchen"))).is_equal("open")
	assert_int(g._sim.house.rooms["kitchen"].cleanliness).is_equal(RoomState.Cleanliness.DIRTY)
	assert_str(_grandma().avoided_room()).is_equal("kitchen")
