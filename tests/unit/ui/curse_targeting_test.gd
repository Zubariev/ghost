## Placing curses by dragging them from the slot bar (sprint 004, S4-03; sprint-004.md curse rules
## 3 and 7; drag and drop only, user decision 2026-12-05): the decisions of [CurseTargeting] — valid
## and invalid drops, cancelling spends nothing, curses never go on the ghost, the spot under the
## pointer, the one-time drag hint, and the refusal warnings (user decision 2026-12-05).
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")
const ELIXIR: String = "elixir_energy"

var _energy: GhostEnergy
var _loot: GhostLoot
var _sys: AnomalySystem
var _routines: Array[NpcRoutine]


func before_test() -> void:
	var house: HouseState = F.house()
	_routines = F.routines(house)
	_energy = F.energy()
	_loot = F.loot()
	_sys = AnomalySystem.new(F.config(), house, _routines, F.morale(house, _routines), _energy, _loot)
	_sys.owned_knots.assign(["R2", "R3", "R4", "R8", "R10"])


# --- Drops -----------------------------------------------------------------------------------

func test_a_drop_on_a_valid_spot_in_reach_places() -> void:
	F.put(_routines[0], "kitchen", "grandma_cook")
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", F.TABLE, true)).is_empty()


func test_a_drop_with_the_target_absent_is_refused_with_its_reason() -> void:
	# The tooltip during the drag and the drop use the same check (user decision 2026-12-05).
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", F.TABLE, true)) \
		.is_equal(AnomalySystem.REFUSED_ABSENT)


func test_the_absent_warning_says_what_the_curse_needs() -> void:
	var text: String = CurseTargeting.refusal_text(_sys, F.TOWER_CURSE, AnomalySystem.REFUSED_ABSENT)
	assert_str(text).contains(TranslationServer.translate("CURSE_NEEDS_tower"))
	assert_str(text).is_not_equal(AnomalySystem.REFUSED_ABSENT)
	assert_str(CurseTargeting.refusal_text(_sys, F.TOWER_CURSE, AnomalySystem.REFUSED_ENERGY)) \
		.is_equal(TranslationServer.translate(AnomalySystem.REFUSED_ENERGY))


func test_a_drop_on_another_rooms_spot_is_refused_with_the_room_reason() -> void:
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "parents_bedroom", F.BED, true)) \
		.is_equal(AnomalySystem.REFUSED_ROOM)


func test_a_drop_out_of_reach_is_refused() -> void:
	F.put(_routines[0], "kitchen", "grandma_cook")
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", F.TABLE, false)) \
		.is_equal(CurseTargeting.OUT_OF_RANGE)


func test_a_drop_after_it_fired_today_is_refused() -> void:
	F.put(_routines[0], "kitchen", "grandma_cook")
	assert_str(_sys.place(F.TOWER_CURSE, "kitchen", F.TABLE)).is_empty()
	_sys.update(F.CAST_MINUTES)
	_sys.on_minute(10 * 60)
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", F.TABLE, true)) \
		.is_equal(AnomalySystem.REFUSED_FIRED)


func test_a_drop_with_someone_at_the_spot_is_refused() -> void:
	F.put(_routines[0], "kitchen", "grandma_cook")
	_routines[0].current.target_object_id = F.TABLE
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", F.TABLE, true)) \
		.is_equal(AnomalySystem.REFUSED_SOMEONE)


func test_a_drop_on_no_spot_cancels_and_spends_nothing() -> void:
	var energy_before: float = _energy.value
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "kitchen", "", true)).is_equal(CurseTargeting.CANCEL)
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(energy_before)
	assert_bool(_sys.is_casting()).is_false()


func test_a_refused_drop_spends_nothing() -> void:
	assert_str(CurseTargeting.drop_decision(_sys, F.TOWER_CURSE, "hall", F.STAIRS, true)).is_not_empty()
	assert_int(_loot.count(F.TOWER_CURSE)).is_equal(2)
	assert_float(_energy.value).is_equal(F.ENERGY_MAX)


func test_a_curse_is_not_usable_on_the_ghost() -> void:
	assert_bool(CurseTargeting.goes_on_ghost(_sys, F.TOWER_CURSE)).is_false()
	assert_bool(CurseTargeting.goes_on_ghost(_sys, ELIXIR)).is_true()


# --- Pointer ---------------------------------------------------------------------------------

func test_the_spot_under_the_pointer_is_the_nearest_within_its_radius() -> void:
	var spots: Array[Dictionary] = [{"id": "a", "at": Vector2(100, 100)}, {"id": "b", "at": Vector2(140, 100)}]
	assert_str(CurseTargeting.spot_under(spots, Vector2(130, 100), 50.0)).is_equal("b")
	assert_str(CurseTargeting.spot_under(spots, Vector2(400, 400), 50.0)).is_empty()


# --- The one-time hint -----------------------------------------------------------------------

func test_the_hint_is_due_when_the_first_curse_enters_the_bar() -> void:
	var seen: Array[String] = []
	assert_bool(CurseTargeting.hint_due(_sys, seen, [ELIXIR] as Array[String])).is_false()
	assert_bool(CurseTargeting.hint_due(_sys, seen, [ELIXIR, F.TOWER_CURSE] as Array[String])).is_true()


func test_the_hint_shows_only_once() -> void:
	var seen: Array[String] = [CurseTargeting.HINT_ID]
	assert_bool(CurseTargeting.hint_due(_sys, seen, [F.TOWER_CURSE] as Array[String])).is_false()
