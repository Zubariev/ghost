## The targets' reaction to an anomaly (design/anomalies.md rule 7, user decisions 2026-12-05):
## with reaction.flee each target stops at once and stays terrified IN PLACE for the whole anomaly
## (the tower: until the chairs settle at the visual's end), then flees to the nearest room (or
## the data's refuge), keeps out for avoid_minutes counted from the END, then resumes. The room
## view tells the logic when the visual ends, at any game speed, capped at max_fright_minutes +
## max_fright_margin; with no view the anomaly runs delay_minutes ("until_visual_end" here).
## Non-targets are untouched; no reaction = no flight; a curse fires once.
## House: kitchen —3— dining_room —3— hall —2— living_room; grandma cooks 09:00–12:00 (60 min).
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const AVOID: int = 30
const MARGIN: int = 10
const FADE_SECONDS: float = 1.5
## Frames per real second in the speed tests (time injected).
const FPS: int = 20
const HOLD: int = 45
const FIRE: int = 9 * 60 + 20        # 09:20
const HOUR_END: int = 11 * 60        # 09:20 + 45 = 10:05, kept to the end of that hour
const LENGTH: int = HOUR_END - FIRE  # the anomaly's length in game minutes

var _house: HouseState
var _routines: Array[NpcRoutine]
var _sys: AnomalySystem
var _fired_count: int = 0


func before_test() -> void:
	_house = HouseState.from_dict({"rooms": [
		{"id": "kitchen", "name": "Kitchen"}, {"id": "parents_bedroom", "name": "Bedroom"},
		{"id": "dining_room", "name": "Dining"}, {"id": "hall", "name": "Hall"},
		{"id": "living_room", "name": "Living"}, {"id": "children_bedroom", "name": "Children"},
	], "doors": [
		{"a": "kitchen", "b": "dining_room", "walk_minutes": 3},
		{"a": "dining_room", "b": "hall", "walk_minutes": 3},
		{"a": "hall", "b": "living_room", "walk_minutes": 2},
		{"a": "hall", "b": "parents_bedroom", "walk_minutes": 4},
		{"a": "hall", "b": "children_bedroom", "walk_minutes": 4},
	]})
	_routines = F.routines(_house)
	var config: Dictionary = F.config()
	var tower: Dictionary = config["anomalies"][0]
	tower["reaction"] = {"flee": true, "delay_minutes": "until_visual_end", "max_fright_minutes": "until_visual_end",
		"max_fright_margin": MARGIN, "avoid_minutes": AVOID}
	tower["visual"] = {"hold_minutes": HOLD, "to_hour_end": true, "fade_seconds": FADE_SECONDS}
	_sys = AnomalySystem.new(config, _house, _routines, F.morale(_house, _routines), F.energy(), F.loot())
	_sys.owned_knots.assign(["R2", "R3", "R4", "R8", "R10"])
	_sys.dawn_minute = F.DAWN
	_fired_count = 0
	_sys.anomaly_fired.connect(_on_fired)
	# grandma walks from the living room and cooks
	_r("grandma").begin(9 * 60)
	_run(9 * 60, FIRE)
	assert_bool(_r("grandma").is_doing_activity()).is_true()
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	_sys.update(F.CAST_MINUTES)


func _on_fired(_id: String, _targets: Array[String]) -> void:
	_fired_count += 1


func _r(npc_id: String) -> NpcRoutine:
	for r: NpcRoutine in _routines:
		if r.schedule.npc_id == npc_id:
			return r
	return null


func _run(from_minute: int, to_minute: int) -> void:
	for minute: int in range(from_minute, to_minute):
		_r("grandma").step(minute)


## Game minutes as in play: the family moves, then the anomalies' minute.
func _tick(from_minute: int, to_minute: int) -> void:
	for minute: int in range(from_minute, to_minute):
		_r("grandma").step(minute)
		_sys.on_minute(minute)


func test_the_anomaly_lasts_to_the_visual_end_and_avoid_is_a_number() -> void:
	assert_int(_sys.fright_minutes("tower", FIRE)).is_equal(LENGTH)
	assert_int(_sys.fright_cap_minutes("tower", FIRE)).is_equal(LENGTH + MARGIN)
	assert_int(_sys.avoid_minutes("tower")).is_equal(AVOID)
	assert_int(_sys.avoid_minutes("puddle")).is_equal(0)


func test_the_default_refuge_is_the_nearest_room() -> void:
	assert_str(_sys.nearest_room("kitchen")).is_equal("dining_room")


func test_she_stays_terrified_in_place_for_the_whole_anomaly() -> void:
	# Arrange
	var grandma: NpcRoutine = _r("grandma")
	var done: int = grandma.work_done_minutes
	# Act: it fires, and the game runs to just before the visual's end
	_sys.on_minute(FIRE)
	_tick(FIRE + 1, HOUR_END)
	# Assert: still in the kitchen, terrified, not cooking, no work done, the anomaly running
	assert_bool(_sys.is_active("tower")).is_true()
	assert_str(grandma.room_id).is_equal("kitchen")
	assert_bool(grandma.is_frightened()).is_true()
	assert_bool(grandma.is_doing_activity()).is_false()
	assert_int(grandma.state).is_not_equal(NpcRoutine.State.MOVING)
	assert_int(grandma.work_done_minutes).is_equal(done)


func test_at_the_end_she_flees_and_keeps_out_for_the_avoid_time_from_then() -> void:
	var grandma: NpcRoutine = _r("grandma")
	var done: int = grandma.work_done_minutes
	_sys.on_minute(FIRE)
	_tick(FIRE + 1, HOUR_END + 1)
	# Assert: the anomaly is over; the whole avoid time is still ahead of her
	assert_bool(_sys.is_active("tower")).is_false()
	assert_str(grandma.avoided_room()).is_equal("kitchen")
	assert_int(grandma.avoid_minutes_left()).is_equal(AVOID)
	grandma.step(HOUR_END + 1)
	assert_int(grandma.state).is_equal(NpcRoutine.State.MOVING)
	# Act: on until she is back
	var first_back: int = -1
	for minute: int in range(HOUR_END + 2, HOUR_END + AVOID + 8):
		var before: String = grandma.room_id
		grandma.step(minute)
		_sys.on_minute(minute)
		if grandma.room_id == "kitchen" and before != "kitchen":
			first_back = minute
			break
	# Assert: back only after the avoid time counted from the end, her progress kept
	assert_int(first_back).is_greater_equal(HOUR_END + AVOID)
	assert_int(grandma.work_done_minutes).is_equal(done)
	grandma.step(first_back + 1)
	grandma.step(first_back + 2)
	assert_bool(grandma.is_doing_activity()).is_true()


func test_a_non_target_in_the_room_is_untouched() -> void:
	var son: NpcRoutine = _r("son")
	F.put(son, "kitchen", "son_play")
	_sys.on_minute(FIRE)
	assert_str(son.avoided_room()).is_empty()
	assert_int(son.state).is_equal(NpcRoutine.State.PERFORMING)


func test_an_anomaly_without_a_reaction_makes_no_one_flee() -> void:
	var father: NpcRoutine = _r("father")
	_sys.on_minute(FIRE)   # the tower fires (its cast ended in before_test)
	F.put(father, "hall", "")
	assert_str(_sys.place(F.GIRL_CURSE, "hall", F.STAIRS)).is_empty()
	_sys.update(F.CAST_MINUTES)
	_sys.on_minute(FIRE + 1)   # the girl fires at the end of her cast
	assert_str(father.avoided_room()).is_empty()
	assert_str(_r("grandma").avoided_room()).is_equal("kitchen")
	assert_bool(_sys.is_active("girl")).is_false()   # no reaction: over at once


func test_a_curse_fires_once() -> void:
	_sys.on_minute(FIRE)
	_tick(FIRE + 1, FIRE + 5)
	assert_int(_fired_count).is_equal(1)


# --- With the room view: the visual's end, at any game speed --------------------------------

## Fires the tower with a room view (the tower helper, time injected) at game speed [param speed]
## and runs frames until grandma sets off. Returns [real seconds, game minutes] at that moment.
func _leave_with_view(speed: int, view_releases: bool = true) -> Array:
	var view := AnomalyTower.new({"hold_minutes": HOLD, "to_hour_end": true, "fade_seconds": FADE_SECONDS})
	view.system = _sys
	_sys.set_fright_view("tower", true)
	_sys.on_minute(FIRE)
	view.start(0.0, FIRE, ["grandma"] as Array[String])
	var grandma: NpcRoutine = _r("grandma")
	var minute: int = FIRE + 1
	for frame: int in range(1, FPS * 600):
		if frame % (FPS / speed) == 0:   # a game minute passes every FPS / speed frames
			grandma.step(minute)
			_sys.on_minute(minute)
			minute += 1
			if grandma.state == NpcRoutine.State.MOVING:
				return [float(frame) / FPS, minute - 1 - FIRE]
			assert_str(grandma.room_id).is_equal("kitchen")
		if view_releases:
			view.release_if_ended(float(frame) / FPS, minute, false)
	return [-1.0, -1]


func test_at_normal_speed_she_leaves_after_the_chairs_settle() -> void:
	var left: Array = _leave_with_view(1)
	assert_int(int(left[1])).is_greater_equal(LENGTH)
	assert_int(int(left[1])).is_less_equal(LENGTH + 3)
	assert_float(float(left[0])).is_greater_equal(float(LENGTH))


func test_at_four_times_speed_she_still_waits_for_the_settle() -> void:
	var left: Array = _leave_with_view(4)
	# Assert: after the visual's end (and its real-time fade), before the cap
	assert_int(int(left[1])).is_greater_equal(LENGTH + 4)
	assert_int(int(left[1])).is_less_equal(LENGTH + MARGIN)
	assert_float(float(left[0])).is_greater_equal(LENGTH / 4.0 + FADE_SECONDS)


func test_a_view_that_never_ends_it_is_capped() -> void:
	var left: Array = _leave_with_view(1, false)
	assert_int(int(left[1])).is_equal(LENGTH + MARGIN + 1)


func test_without_a_view_she_leaves_at_the_visual_end() -> void:
	var grandma: NpcRoutine = _r("grandma")
	_sys.on_minute(FIRE)
	_tick(FIRE + 1, HOUR_END)
	assert_int(grandma.state).is_not_equal(NpcRoutine.State.MOVING)
	_tick(HOUR_END, HOUR_END + 2)
	assert_int(grandma.state).is_equal(NpcRoutine.State.MOVING)


func test_the_flicker_ends_the_anomaly_after_its_last_burst_and_fright() -> void:
	var view := AnomalyFlicker.new({"start_delay": 0.4, "flashes": 2, "patterns": [[0.5]], "gap_seconds": 1.0,
		"fright_seconds": 3.0})
	view.start(10.0, ["father"] as Array[String])
	var end_s: float = 10.0 + view.sequence_seconds(false) + 3.0
	assert_float(view.fright_end_s(false)).is_equal_approx(end_s, 0.0001)
	assert_int(view.release_ended_frights(end_s - 0.01, false)).is_equal(1)
	assert_int(view.release_ended_frights(end_s, false)).is_equal(0)
