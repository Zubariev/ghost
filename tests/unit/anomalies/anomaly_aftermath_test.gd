## The anomaly's after-effect and the lamp flicker (design/anomalies.md rule 8, user decisions
## 2026-12-05): while it runs every lamp in its room is SHOWN flickering at random (bounded: at most
## 3 flashes in any second; gentler with reduced motion) and the real state is untouched; when it
## ends its room, and only its room, gets real state: lamps out, dirty, windows open, so the
## family's normal tasks appear (repair the lamp, close the window, clean the room) and the room
## turns dark and cold. A game saved mid-anomaly ends it on load at the data length.
## House: kitchen —3— dining_room, each with a lamp and a window; the tower fires at 09:20 and
## runs to 11:00 (no view).
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const FIRE: int = 9 * 60 + 20
const END: int = 11 * 60
const MID: int = 10 * 60
const SAMPLE: float = 1.0 / 120.0

var _house: HouseState
var _routines: Array[NpcRoutine]
var _sys: AnomalySystem


static func _lamp(id: String, room: String) -> Dictionary:
	return {"id": id, "kind": "lamp", "condition_state": "lit", "room": room, "states": ["lit", "out"], "state": "lit",
		"repair": {"broken": "out", "fixed": "lit", "role": "repair", "work_minutes": 10}}


static func _window(id: String, room: String) -> Dictionary:
	return {"id": id, "kind": "window", "condition_state": "open", "room": room, "states": ["closed", "open"],
		"state": "closed", "repair": {"broken": "open", "fixed": "closed", "role": "clean", "work_minutes": 5}}


## A thing the anomaly breaks by its [code]aftermath.objects[/code] (the son's computer, user 2026-12-05).
static func _gadget(id: String, room: String) -> Dictionary:
	return {"id": id, "room": room, "states": ["working", "broken"], "state": "working",
		"repair": {"broken": "broken", "fixed": "working", "critical": true}}


static func _new_house() -> HouseState:
	return HouseState.from_dict({"rooms": [
		{"id": "kitchen", "name": "Kitchen", "has_window": true}, {"id": "parents_bedroom", "name": "Bedroom"},
		{"id": "dining_room", "name": "Dining", "has_window": true}, {"id": "hall", "name": "Hall"},
		{"id": "living_room", "name": "Living"}, {"id": "children_bedroom", "name": "Children"},
	], "doors": [
		{"a": "kitchen", "b": "dining_room", "walk_minutes": 3},
		{"a": "dining_room", "b": "hall", "walk_minutes": 3},
		{"a": "hall", "b": "living_room", "walk_minutes": 2},
	], "objects": [_lamp("lamp_kitchen", "kitchen"), _window("window_kitchen", "kitchen"),
		_lamp("lamp_dining", "dining_room"), _window("window_dining", "dining_room"),
		_gadget("radio_kitchen", "kitchen"), _gadget("radio_dining", "dining_room")]})


static func _config() -> Dictionary:
	var config: Dictionary = F.config()
	var tower: Dictionary = config["anomalies"][0]
	tower["reaction"] = {"flee": true, "delay_minutes": "until_visual_end", "max_fright_minutes": "until_visual_end",
		"max_fright_margin": 10, "avoid_minutes": 30}
	tower["aftermath"] = {"lamps_off": true, "dirty": true, "windows_open": true,
		"objects": {"radio_kitchen": "broken", "radio_dining": "broken"}}
	tower["visual"] = {"hold_minutes": 45, "to_hour_end": true}
	config["lamp_flicker"] = {"segment_seconds": 0.22, "lit_chance": 0.45, "max_flashes_per_second": 3,
		"reduced": {"segment_seconds": 1.5, "lit_chance": 0.7}}
	return config


func _build(house: HouseState) -> AnomalySystem:
	_routines = F.routines(house)
	var sys := AnomalySystem.new(_config(), house, _routines, F.morale(house, _routines), F.energy(), F.loot())
	sys.owned_knots.assign(["R2", "R3", "R4", "R8", "R10"])
	sys.dawn_minute = F.DAWN
	return sys


func before_test() -> void:
	_house = _new_house()
	_sys = _build(_house)
	_r("grandma").begin(9 * 60)
	for minute: int in range(9 * 60, FIRE):
		_r("grandma").step(minute)
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	_sys.update(F.CAST_MINUTES)


func _r(npc_id: String) -> NpcRoutine:
	for r: NpcRoutine in _routines:
		if r.schedule.npc_id == npc_id:
			return r
	return null


func _tick(sys: AnomalySystem, from_minute: int, to_minute: int) -> void:
	for minute: int in range(from_minute, to_minute):
		_r("grandma").step(minute)
		sys.on_minute(minute)


func _keys(role: String) -> Array[String]:
	var out: Array[String] = []
	for task: HouseTask in TaskBoard.new(_house, {}).tasks_for_role(role):
		out.append(task.key)
	return out


# --- The aftermath -----------------------------------------------------------------------------

func test_nothing_real_changes_while_it_runs() -> void:
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, MID)
	assert_str(String(_house.get_object_state("lamp_kitchen"))).is_equal("lit")
	assert_str(String(_house.get_object_state("window_kitchen"))).is_equal("closed")
	assert_int(_house.rooms["kitchen"].cleanliness).is_equal(RoomState.Cleanliness.NORMAL)


func test_the_end_leaves_the_room_dark_dirty_and_open() -> void:
	# Act
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, END + 1)
	# Assert: real state in the kitchen; its light and temperature follow
	assert_bool(_sys.is_active("tower")).is_false()
	assert_str(String(_house.get_object_state("lamp_kitchen"))).is_equal("out")
	assert_str(String(_house.get_object_state("window_kitchen"))).is_equal("open")
	var kitchen: RoomState = _house.rooms["kitchen"]
	assert_int(kitchen.cleanliness).is_equal(RoomState.Cleanliness.DIRTY)
	assert_int(kitchen.light).is_not_equal(RoomState.Light.BRIGHT)
	assert_int(kitchen.temperature).is_equal(RoomState.Temperature.COLD)


func test_the_aftermath_touches_only_its_room() -> void:
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, END + 1)
	assert_str(String(_house.get_object_state("lamp_dining"))).is_equal("lit")
	assert_str(String(_house.get_object_state("window_dining"))).is_equal("closed")
	assert_int(_house.rooms["dining_room"].cleanliness).is_equal(RoomState.Cleanliness.NORMAL)


func test_the_family_tasks_appear_for_the_mess() -> void:
	assert_array(_keys("repair")).not_contains(["repair:lamp_kitchen"])
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, END + 1)
	assert_array(_keys("repair")).contains(["repair:lamp_kitchen"])
	assert_array(_keys("clean")).contains(["repair:window_kitchen", "clean:kitchen"])
	assert_array(_keys("repair")).not_contains(["repair:lamp_dining"])


## User 2026-12-05 ("the computer must be BROKEN after the anomaly is done"): aftermath.objects sets
## each named object of its room to the given state when it ends — real state, so the family's normal
## repair task picks it up. Not before the end, and never an object in another room.
func test_the_end_breaks_the_objects_it_names_and_a_repair_task_appears() -> void:
	# Arrange
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, MID)
	assert_str(String(_house.get_object_state("radio_kitchen"))).is_equal("working")
	assert_array(_keys("repair")).not_contains(["repair:radio_kitchen"])
	# Act
	_tick(_sys, MID, END + 1)
	# Assert
	assert_str(String(_house.get_object_state("radio_kitchen"))).is_equal("broken")
	assert_array(_keys("repair")).contains(["repair:radio_kitchen"])
	assert_str(String(_house.get_object_state("radio_dining"))).is_equal("working")   # only its room


func test_the_targets_flee_after_the_aftermath() -> void:
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, END + 1)
	_r("grandma").step(END + 1)
	assert_int(_r("grandma").state).is_equal(NpcRoutine.State.MOVING)
	assert_str(_r("grandma").avoided_room()).is_equal("kitchen")


# --- Save and load mid-anomaly ---------------------------------------------------------------------

func test_a_game_saved_mid_anomaly_ends_it_on_time_after_loading() -> void:
	# Arrange: saved half way (as a save file stores it)
	_sys.set_fright_view("tower", true)
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, MID)
	var sys_data: Dictionary = JSON.parse_string(JSON.stringify(_sys.save_state()))
	var house_data: Dictionary = JSON.parse_string(JSON.stringify(_house.save_state()))
	var grandma_data: Dictionary = JSON.parse_string(JSON.stringify(_r("grandma").save_state()))
	# Act: a fresh game loads it; its view no longer plays the tower
	_house = _new_house()
	_house.load_state(house_data)
	var loaded: AnomalySystem = _build(_house)
	_r("grandma").load_state(grandma_data)
	loaded.load_state(sys_data)
	loaded.set_fright_view("tower", true)
	loaded.end_from_view("tower")   # a stale view: ignored after a load
	# Assert: still running and grandma still terrified in the kitchen
	assert_bool(loaded.is_active("tower")).is_true()
	assert_bool(_r("grandma").is_frightened()).is_true()
	_tick(loaded, MID, END)
	assert_bool(loaded.is_active("tower")).is_true()
	assert_str(_r("grandma").room_id).is_equal("kitchen")
	# Act: to the visual's end
	_tick(loaded, END, END + 2)
	# Assert: ended at the data length, aftermath applied, she flees
	assert_bool(loaded.is_active("tower")).is_false()
	assert_str(String(_house.get_object_state("lamp_kitchen"))).is_equal("out")
	assert_int(_r("grandma").state).is_equal(NpcRoutine.State.MOVING)


# --- The lamp flicker (presentation) ---------------------------------------------------------------

func _changes_in_worst_second(lamps: AnomalyLamps, reduced: bool) -> int:
	var series: Array[bool] = []
	var t: float = 0.0
	while t < 30.0:
		series.append(lamps.flicker_lit("lamp_kitchen", t, reduced))
		t += SAMPLE
	var per_second: int = int(1.0 / SAMPLE)
	var worst: int = 0
	for start: int in range(0, series.size() - per_second):
		var changes: int = 0
		for i: int in range(start + 1, start + per_second):
			if series[i] != series[i - 1]:
				changes += 1
		worst = maxi(worst, changes)
	return worst


func test_lamps_flicker_only_in_the_running_anomalys_room() -> void:
	var lamps := AnomalyLamps.attach(_sys)
	assert_str(String(lamps.shown_state(_house, "lamp_kitchen", 0.0, false))).is_equal("lit")
	_sys.on_minute(FIRE)
	var seen: Dictionary = {}
	var t: float = 0.0
	while t < 10.0:
		seen[lamps.shown_state(_house, "lamp_kitchen", t, false)] = true
		assert_str(String(lamps.shown_state(_house, "lamp_dining", t, false))).is_equal("lit")
		t += 0.05
	assert_bool(seen.has(&"lit") and seen.has(&"out")).is_true()
	assert_str(String(_house.get_object_state("lamp_kitchen"))).is_equal("lit")   # real state untouched


func test_lamps_are_off_once_it_has_ended() -> void:
	var lamps := AnomalyLamps.attach(_sys)
	_sys.on_minute(FIRE)
	_tick(_sys, FIRE + 1, END + 1)
	var t: float = 0.0
	while t < 5.0:
		assert_str(String(lamps.shown_state(_house, "lamp_kitchen", t, false))).is_equal("out")
		t += 0.05


func test_the_flicker_never_exceeds_three_flashes_a_second() -> void:
	var config: Dictionary = _config()["lamp_flicker"]
	config["segment_seconds"] = 0.01   # asked for far too fast: floored
	var lamps := AnomalyLamps.new(config)
	assert_int(_changes_in_worst_second(lamps, false)).is_less_equal(6)
	assert_int(_changes_in_worst_second(AnomalyLamps.new(_config()["lamp_flicker"]), false)).is_less_equal(6)


func test_reduced_motion_flickers_gentler() -> void:
	var lamps := AnomalyLamps.new(_config()["lamp_flicker"])
	assert_float(lamps.segment_seconds(true)).is_greater(lamps.segment_seconds(false))
	assert_int(_changes_in_worst_second(lamps, true)).is_less_equal(1)
