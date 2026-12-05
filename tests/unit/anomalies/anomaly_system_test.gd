## The anomaly system (sprint 004, S4-01; design/anomalies.md, sprint-004.md curse rules 3–8):
## applying a curse works now or is refused with a reason (user decision 2026-12-05; nothing spent
## on a refusal), the cast (fizzle, energy rule), firing at the end of the cast per condition kind
## or a refund when the target left, once per day, no waiting trap, the puddle replacing the sleep
## penalty, and save/load of a cast in progress.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

var _house: HouseState
var _routines: Array[NpcRoutine]
var _morale: MoraleSystem
var _energy: GhostEnergy
var _loot: GhostLoot
var _sys: AnomalySystem
var _fired: Array = []
var _refunded: Array = []


func before_test() -> void:
	_house = F.house()
	_routines = F.routines(_house)
	_morale = F.morale(_house, _routines)
	_energy = F.energy()
	_loot = F.loot()
	_sys = _make()
	_fired = []
	_refunded = []
	_sys.anomaly_fired.connect(_on_fired)


func _make() -> AnomalySystem:
	var s := AnomalySystem.new(F.config(), _house, _routines, _morale, _energy, _loot)
	s.owned_knots.assign(["R2", "R3", "R4", "R8", "R10"])
	s.dawn_minute = F.DAWN
	return s


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	_fired.append([anomaly_id, targets.duplicate()])


func _r(npc_id: String) -> NpcRoutine:
	for r: NpcRoutine in _routines:
		if r.schedule.npc_id == npc_id:
			return r
	return null


## Applies [param curse] on [param spot] in [param room] (its condition must hold now) and runs
## its cast to the end; the next [method AnomalySystem.on_minute] resolves it.
func _place(curse: String, room: String, spot: String) -> void:
	assert_str(_sys.place(curse, room, spot)).is_empty()
	_sys.update(F.CAST_MINUTES)


func _on_refunded(anomaly_id: String, hide_id: String, reason: String) -> void:
	_refunded.append([anomaly_id, hide_id, reason])


# --- Firing at the end of the cast, per condition kind --------------------------------------

func test_tower_fires_at_the_end_of_the_cast_when_grandma_still_cooks() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.on_minute(10 * 60)
	assert_array(_fired).is_equal([["tower", ["grandma"]]])
	assert_int(_morale.get_morale("grandma")).is_equal(F.MORALE_START - F.HIT)
	assert_bool(_sys.is_casting()).is_false()


func test_a_curse_still_casting_does_not_fire() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	_sys.update(F.CAST_MINUTES - 1.0)
	_sys.on_minute(10 * 60)
	assert_array(_fired).is_empty()
	assert_bool(_sys.is_casting()).is_true()


func test_puddle_needs_both_parents_asleep() -> void:
	F.put(_r("father"), "parents_bedroom", "father_sleep")
	F.put(_r("mother"), "living_room", "mother_meal")
	assert_str(_sys.can_place(F.PUDDLE_CURSE, "parents_bedroom", F.BED)).is_equal(AnomalySystem.REFUSED_ABSENT)
	F.put(_r("mother"), "parents_bedroom", "mother_sleep")
	_place(F.PUDDLE_CURSE, "parents_bedroom", F.BED)
	_sys.on_minute(23 * 60 + 1)
	assert_array(_fired).is_equal([["puddle", ["father", "mother"]]])
	assert_int(_morale.get_morale("father")).is_equal(F.MORALE_START - F.HIT_EACH)
	assert_int(_morale.get_morale("mother")).is_equal(F.MORALE_START - F.HIT_EACH)


func test_wake_hits_every_diner_with_the_per_diner_hit() -> void:
	for npc: String in ["grandma", "father", "mother"]:
		F.put(_r(npc), "dining_room", npc + "_meal")
	_place(F.WAKE_CURSE, "dining_room", F.DINING_TABLE)
	_sys.on_minute(13 * 60 + 10)
	assert_int(_fired.size()).is_equal(1)
	assert_array(_fired[0][1]).contains_exactly_in_any_order(["grandma", "father", "mother"])
	for npc: String in ["grandma", "father", "mother"]:
		assert_int(_morale.get_morale(npc)).is_equal(F.MORALE_START - F.WAKE_HIT)


func test_girl_fires_for_whoever_passes_the_hall() -> void:
	F.put(_r("son"), "hall", "")
	_place(F.GIRL_CURSE, "hall", F.STAIRS)
	_sys.on_minute(15 * 60)
	assert_array(_fired).is_equal([["girl", ["son"]]])
	assert_int(_morale.get_morale("son")).is_equal(F.MORALE_START - F.HIT)


func test_several_targets_take_the_each_hit() -> void:
	F.put(_r("son"), "hall", "")
	F.put(_r("grandma"), "hall", "")
	_place(F.GIRL_CURSE, "hall", F.STAIRS)
	_sys.on_minute(15 * 60)
	assert_int(_morale.get_morale("son")).is_equal(F.MORALE_START - F.HIT_EACH)
	assert_int(_morale.get_morale("grandma")).is_equal(F.MORALE_START - F.HIT_EACH)


# --- Works now or refused (user decision 2026-12-05) -----------------------------------------

func test_refused_when_the_target_is_absent_and_nothing_is_spent() -> void:
	# Arrange: grandma is in the dining room
	F.put(_r("grandma"), "dining_room", "grandma_meal")
	# Act
	var refusal: String = _sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)
	# Assert
	assert_str(refusal).is_equal(AnomalySystem.REFUSED_ABSENT)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)
	assert_bool(_sys.is_casting()).is_false()


func test_refused_when_the_target_does_something_else_and_nothing_is_spent() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_tidy")
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_ACTIVITY)
	F.put(_r("grandma"), "kitchen", "")   # walking through
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_ACTIVITY)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)


func test_refused_in_the_wrong_room_and_nothing_is_spent() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	assert_str(_sys.place(F.TOWER_CURSE, "hall", F.STAIRS)).is_equal(AnomalySystem.REFUSED_ROOM)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)


func test_refused_when_it_already_fired_today_and_nothing_is_spent() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.on_minute(10 * 60)
	var energy_after: float = _energy.value
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_FIRED)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(1)
	assert_float(_energy.value).is_equal(energy_after)


func test_refused_without_energy_above_the_cost_and_nothing_is_spent() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_energy.value = F.PLACE_ENERGY
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_ENERGY)
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_ENERGY)
	assert_float(_energy.value).is_equal(F.PLACE_ENERGY)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	_energy.value = F.PLACE_ENERGY + 0.5
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()


func test_the_target_leaving_during_the_cast_refunds_it_with_the_reason() -> void:
	# Arrange: accepted while grandma cooks
	_sys.cast_refunded.connect(_on_refunded)
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(1)
	# Act: she leaves before the cast ends
	F.put(_r("grandma"), "dining_room", "grandma_meal")
	_sys.on_minute(13 * 60)
	# Assert
	assert_array(_fired).is_empty()
	assert_array(_refunded).is_equal([["tower", F.TABLE, AnomalySystem.REFUSED_ABSENT]])
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)
	assert_bool(_sys.is_casting()).is_false()
	assert_bool(_sys.has_fired_today("tower")).is_false()


func test_no_waiting_trap_remains_after_a_refund() -> void:
	# Refunded at the cast's end, nothing waits: grandma coming back to cook later sets nothing off.
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	F.put(_r("grandma"), "kitchen", "grandma_tidy")
	_sys.on_minute(12 * 60)
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	for minute: int in range(12 * 60 + 1, 12 * 60 + 30):
		_sys.on_minute(minute)
	assert_array(_fired).is_empty()
	assert_bool(_sys.is_casting()).is_false()
	assert_bool(_sys.save_state().has("placed")).is_false()


func test_an_old_save_with_a_waiting_curse_sets_nothing_off() -> void:
	_sys.load_state({"placed": {"tower": F.TABLE}, "fired": [], "cast": {}})
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_sys.on_minute(10 * 60)
	assert_array(_fired).is_empty()


# --- Limits ---------------------------------------------------------------------------------

func test_an_anomaly_fires_once_per_day() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.on_minute(10 * 60)
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_FIRED)
	_sys.on_minute(10 * 60 + 1)
	assert_int(_fired.size()).is_equal(1)
	assert_bool(_sys.has_fired_today("tower")).is_true()


func test_dawn_resets_the_daily_limit() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.on_minute(10 * 60)
	_sys.on_minute(F.DAWN)
	assert_bool(_sys.has_fired_today("tower")).is_false()
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()


# --- Placing: refusals, energy, cast --------------------------------------------------------

func test_the_room_bond_lowers_the_cost_in_its_room() -> void:
	var mods := GhostModifiers.new()
	mods.set_effects([{"key": "energy.action_cost", "op": "mul", "value": F.BOND, "room": "kitchen"}])
	_energy.modifiers = mods
	assert_float(_sys.place_cost("kitchen")).is_equal_approx(F.PLACE_ENERGY * F.BOND, 0.001)
	assert_float(_sys.place_cost("hall")).is_equal_approx(F.PLACE_ENERGY, 0.001)


func test_refusals_name_their_reason() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	assert_str(_sys.can_place("dust", "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_UNKNOWN)
	assert_str(_sys.can_place(F.TOWER_CURSE, "hall", F.STAIRS)).is_equal(AnomalySystem.REFUSED_ROOM)
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.BED)).is_equal(AnomalySystem.REFUSED_SPOT)
	assert_str(_sys.can_place(F.OFF_CURSE, "children_bedroom", "hide_toy_box")).is_equal(AnomalySystem.REFUSED_DISABLED)
	_sys.owned_knots.assign(["R2"])
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_KNOT)
	_sys.owned_knots.assign(["R4"])
	_loot.remove(F.TOWER_CURSE, _loot.count(F.TOWER_CURSE))
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_NOT_HELD)


func test_a_spot_someone_is_using_is_refused() -> void:
	var cook: NpcRoutine = _r("grandma")
	F.put(cook, "kitchen", "grandma_cook")
	cook.current.target_object_id = F.TABLE
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_equal(AnomalySystem.REFUSED_SOMEONE)
	assert_str(_sys.can_place(F.TOWER_CURSE, "kitchen", F.COUNTER)).is_empty()


func test_placing_pays_up_front_and_resolves_when_the_cast_ends() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	var held: int = _loot.count(F.TOWER_CURSE)
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	assert_float(_energy.value).is_equal(F.ENERGY_MAX - F.PLACE_ENERGY)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(held - 1)
	assert_bool(_sys.is_casting()).is_true()
	assert_str(_sys.cast_hide()).is_equal(F.TABLE)
	F.put(_r("son"), "hall", "")
	assert_str(_sys.can_place(F.GIRL_CURSE, "hall", F.STAIRS)).is_equal(AnomalySystem.REFUSED_BUSY)
	_sys.update(F.CAST_MINUTES - 1.0)
	assert_bool(_sys.is_cast_done()).is_false()
	_sys.update(1.0)
	assert_bool(_sys.is_cast_done()).is_true()
	_sys.on_minute(10 * 60)
	assert_bool(_sys.is_casting()).is_false()
	assert_array(_fired).is_equal([["tower", ["grandma"]]])


func test_spotted_during_the_cast_loses_the_curse_and_the_energy() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	var held: int = _loot.count(F.TOWER_CURSE)
	_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.update(1.0)
	_sys.fizzle()
	_sys.update(F.CAST_MINUTES)
	_sys.on_minute(10 * 60)
	assert_bool(_sys.is_casting()).is_false()
	assert_array(_fired).is_empty()
	assert_float(_energy.value).is_equal(F.ENERGY_MAX - F.PLACE_ENERGY)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(held - 1)


func test_leaving_the_spot_during_the_cast_refunds_it() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	var held: int = _loot.count(F.TOWER_CURSE)
	_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.cancel()
	assert_bool(_sys.is_casting()).is_false()
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(held)


func test_a_disabled_anomaly_cannot_be_applied() -> void:
	F.put(_r("son"), "children_bedroom", "son_play")
	assert_str(_sys.place(F.OFF_CURSE, "children_bedroom", "hide_toy_box")).is_equal(AnomalySystem.REFUSED_DISABLED)
	_sys.on_minute(10 * 60)
	assert_array(_fired).is_empty()


# --- The puddle replaces the night's sleep penalty -----------------------------------------

func _late_night(with_puddle: bool) -> int:
	var father: NpcRoutine = _r("father")
	var sleep: Activity = father.schedule.activities[0]
	_morale.begin_minute(23 * 60, 23 * 60)   # an hour late to bed
	father.activity_started.emit(sleep)
	if with_puddle:
		F.put(father, "parents_bedroom", "father_sleep")
		F.put(_r("mother"), "parents_bedroom", "mother_sleep")
		_place(F.PUDDLE_CURSE, "parents_bedroom", F.BED)
		_sys.on_minute(23 * 60 + 30)
	_morale.begin_minute(F.DAWN, 30 * 60)
	father.activity_completed.emit(sleep)
	return _morale.get_morale("father")


func test_a_late_night_without_the_puddle_costs_the_sleep_penalty() -> void:
	assert_int(_late_night(false)).is_equal(F.MORALE_START - F.SLEEP_LATE)


func test_the_puddle_replaces_the_sleep_penalty_instead_of_stacking() -> void:
	assert_int(_late_night(true)).is_equal(F.MORALE_START - F.HIT_EACH)


# --- Save ------------------------------------------------------------------------------------

func test_a_cast_in_progress_survives_save_and_load_and_still_fires() -> void:
	# Arrange: the girl fired today; the tower's cast is one minute in
	F.put(_r("son"), "hall", "")
	_place(F.GIRL_CURSE, "hall", F.STAIRS)
	_sys.on_minute(15 * 60)
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	_sys.update(1.0)
	# Act
	var data: Dictionary = JSON.parse_string(JSON.stringify(_sys.save_state()))   # as a save file stores it
	var loaded: AnomalySystem = _make()
	loaded.load_state(data)
	# Assert
	assert_bool(loaded.has_fired_today("girl")).is_true()
	assert_bool(loaded.is_casting()).is_true()
	assert_float(loaded.cast_progress()).is_equal_approx(1.0 / F.CAST_MINUTES, 0.001)
	loaded.anomaly_fired.connect(_on_fired)
	loaded.update(F.CAST_MINUTES)
	loaded.on_minute(16 * 60)
	assert_array(_fired.back()).is_equal(["tower", ["grandma"]])


func test_loading_an_old_save_without_anomalies_starts_clean() -> void:
	F.put(_r("grandma"), "kitchen", "grandma_cook")
	_place(F.TOWER_CURSE, "kitchen", F.TABLE)
	_sys.load_state({})
	assert_bool(_sys.is_casting()).is_false()
