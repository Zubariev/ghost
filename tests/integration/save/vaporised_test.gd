## Zero energy ends the game (user decision 2026-12-04): in a running game, energy drained to 0
## loses at once with reason "vaporised" and the end banner shows LOSS_VAPORISED_TITLE with the
## usual summary; the loss happens once and survives a save; a save loaded at 0 energy is lost.
extends GdUnitTestSuite

const GAME_SCENE: String = "res://src/game/house_game.tscn"

var _games: Array[HouseGame] = []
var _lost: int = 0


func after_test() -> void:
	for game: HouseGame in _games:
		if is_instance_valid(game):
			game.free()
	_games.clear()
	_lost = 0
	await get_tree().process_frame


func _start_game() -> HouseGame:
	var game := load(GAME_SCENE).instantiate() as HouseGame
	get_tree().root.add_child(game)
	game.set_process(false)
	_games.append(game)
	return game


func _on_lost(_total: int) -> void:
	_lost += 1


func test_zero_energy_loses_once_with_the_vaporised_title() -> void:
	var game: HouseGame = _start_game()
	game._sim.morale.scenario_lost.connect(_on_lost)
	game._energy.drain(game._energy.value - 1.0, "web")
	assert_bool(game._sim.is_over()).is_false()
	game._energy.drain(5.0, "web")
	game._energy.drain(5.0, "deep")
	game._sim.morale.lose(MoraleSystem.LOSS_CAUGHT)   # a later catch changes nothing
	game._show_outcome_if_over()
	assert_int(_lost).is_equal(1)
	assert_str(game._sim.morale.loss_reason).is_equal(MoraleSystem.LOSS_VAPORISED)
	assert_str(game._hud._banner_title.text).is_equal(tr("LOSS_VAPORISED_TITLE"))
	assert_str(game._hud._banner_text.text).contains(tr("SUMMARY_GHOST"))
	assert_bool(game._hud._banner.visible).is_true()


func test_a_vaporised_game_survives_a_save() -> void:
	var game: HouseGame = _start_game()
	game._energy.drain(game._energy.value, "deep")
	var saved: Dictionary = game.save_state()
	var other: HouseGame = _start_game()
	other.load_state(saved)
	assert_str(other._sim.morale.loss_reason).is_equal(MoraleSystem.LOSS_VAPORISED)


func test_a_running_save_at_zero_energy_is_lost_on_load() -> void:
	var game: HouseGame = _start_game()
	var saved: Dictionary = game.save_state()
	saved["energy"]["value"] = 0.0   # a save from before the rule
	var other: HouseGame = _start_game()
	other.load_state(saved)
	assert_str(other._sim.morale.outcome).is_equal(MoraleSystem.OUTCOME_LOST)
	assert_str(other._sim.morale.loss_reason).is_equal(MoraleSystem.LOSS_VAPORISED)


func test_the_ghost_fades_with_energy() -> void:
	var game: HouseGame = _start_game()
	var fade := GhostEnergyFade.new(JsonData.read(GhostEnergyFade.GHOST_PATH))
	assert_float(fade.min_alpha).is_between(0.1, 0.9)
	game._energy.value = game._energy.max_value() * 0.5
	var half: float = fade.alpha(GhostEnergyFade.fraction_of(game._casting.get_energy()))
	assert_float(half).is_between(fade.min_alpha, 1.0)
	assert_float(half).is_less(1.0)
