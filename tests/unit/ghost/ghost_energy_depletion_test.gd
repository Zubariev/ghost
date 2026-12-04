## Zero energy ends the game (user decision 2026-12-04; Demo Specification §8.10): GhostEnergy
## emits [signal GhostEnergy.depleted] once when its energy reaches 0, never above 0, and a save
## loaded at 0 (one from before the rule) reports it too. The loss itself goes through
## MoraleSystem.lose with reason "vaporised", whose end-screen title key is LOSS_VAPORISED_TITLE.
extends GdUnitTestSuite

const Ex := preload("res://tests/unit/fixtures/energy_fixtures.gd")

var _depleted: int = 0


func before_test() -> void:
	_depleted = 0


func _on_depleted() -> void:
	_depleted += 1


func _energy(start: float) -> GhostEnergy:
	var energy := GhostEnergy.new(Ex.config(start))
	energy.depleted.connect(_on_depleted)
	return energy


func test_a_drain_to_exactly_zero_reports_depleted_once() -> void:
	var energy: GhostEnergy = _energy(Ex.CHEAP_COST)
	energy.drain(Ex.CHEAP_COST, "web")
	energy.drain(Ex.CHEAP_COST, "web")   # already empty: nothing more to take
	assert_float(energy.value).is_equal(0.0)
	assert_int(_depleted).is_equal(1)


func test_a_drain_past_zero_reports_depleted() -> void:
	var energy: GhostEnergy = _energy(Ex.PERIPHERAL - 1.0)
	energy.penalize("peripheral")
	assert_int(_depleted).is_equal(1)


func test_energy_left_above_zero_is_not_depleted() -> void:
	var energy: GhostEnergy = _energy(Ex.DEEP + 0.5)
	energy.penalize("deep")
	energy.drain(0.25, "web")
	assert_float(energy.value).is_greater(0.0)
	assert_int(_depleted).is_equal(0)


## User decision 2026-12-04: an action may never spend the last energy.
func test_an_action_costing_all_the_energy_left_is_refused_and_does_not_deplete() -> void:
	var energy: GhostEnergy = _energy(Ex.CHEAP_COST)
	assert_bool(energy.spend_action("lamp")).is_false()
	assert_float(energy.value).is_equal(Ex.CHEAP_COST)
	assert_int(_depleted).is_equal(0)


func test_an_action_with_energy_to_spare_is_paid_and_leaves_some() -> void:
	var energy: GhostEnergy = _energy(Ex.CHEAP_COST + 1.0)
	assert_bool(energy.spend_action("lamp")).is_true()
	assert_float(energy.value).is_greater(0.0)
	assert_int(_depleted).is_equal(0)


func test_a_refused_action_spends_nothing_and_does_not_deplete() -> void:
	var energy: GhostEnergy = _energy(Ex.CHEAP_COST - 1.0)
	assert_bool(energy.spend_action("lamp")).is_false()
	assert_int(_depleted).is_equal(0)


func test_starting_empty_is_not_reported_until_loaded() -> void:
	var energy: GhostEnergy = _energy(0.0)
	assert_int(_depleted).is_equal(0)


func test_a_save_loaded_at_zero_reports_depleted_and_above_zero_does_not() -> void:
	var energy: GhostEnergy = _energy(Ex.MAX)
	energy.load_state({"value": 1.0, "pause_left": 0.0})
	assert_int(_depleted).is_equal(0)
	energy.load_state({"value": 0.0, "pause_left": 0.0})
	assert_int(_depleted).is_equal(1)


func test_the_vaporised_loss_has_its_own_title_key() -> void:
	assert_str(GameHud.outcome_title_key(false, MoraleSystem.LOSS_VAPORISED)).is_equal("LOSS_VAPORISED_TITLE")
	assert_str(GameHud.outcome_title_key(false, MoraleSystem.LOSS_CAUGHT)).is_equal("LOSS_CAUGHT_TITLE")
	assert_str(GameHud.outcome_title_key(false, MoraleSystem.LOSS_DAYS)).is_equal("LOSS_TITLE")
	assert_str(GameHud.outcome_title_key(true, MoraleSystem.LOSS_VAPORISED)).is_equal("WIN_TITLE")
