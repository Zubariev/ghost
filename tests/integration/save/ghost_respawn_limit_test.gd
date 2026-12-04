## Three recoveries, then the game ends (sprint 003, task S3-B2; decision D1), in the running game:
## the HUD counts down, the 4th catch ends the game with the caught-loss banner and the respawn line,
## the ghost stays where it was caught, and a save keeps the count.
extends GdUnitTestSuite

const GAME_SCENE: String = "res://src/game/house_game.tscn"

var _games: Array[HouseGame] = []


func after_test() -> void:
	for game: HouseGame in _games:
		if is_instance_valid(game):
			game.free()
	_games.clear()
	await get_tree().process_frame


func _start_game() -> HouseGame:
	var game := load(GAME_SCENE).instantiate() as HouseGame
	get_tree().root.add_child(game)
	game.set_process(false)
	_games.append(game)
	return game


## A catch in the kitchen at running minute [param minute] (each catch its own minute).
func _catch(game: HouseGame, minute: int) -> void:
	game._navigator.place("kitchen", Vector2(0.4, 0.4))
	# full energy for each catch: these tests count recoveries, not the 0-energy loss (2026-12-04;
	# back-to-back deep contacts at 35 each would empty the pool on the third catch)
	game._energy.value = game._energy.max_value()
	game._stealth.on_minute(minute)
	game._stealth._contact(game._sim.routines[0], "deep")


func test_the_hud_counts_down_and_the_fourth_catch_ends_the_game() -> void:
	var game: HouseGame = _start_game()
	assert_array(game._hud.recoveries_shown()).is_equal([3, 3])
	for i: int in 3:
		_catch(game, 600 + i)
		assert_bool(game._sim.is_over()).is_false()
		assert_str(game._navigator.room_id).is_equal("back_yard")
	assert_array(game._hud.recoveries_shown()).is_equal([0, 3])
	_catch(game, 610)
	game._show_outcome_if_over()
	assert_bool(game._sim.is_over()).is_true()
	assert_str(game._sim.morale.loss_reason).is_equal(MoraleSystem.LOSS_CAUGHT)
	assert_str(game._navigator.room_id).override_failure_message("the 4th catch must not move the ghost").is_equal("kitchen")
	assert_str(game._hud._banner_title.text).is_equal(tr("LOSS_CAUGHT_TITLE"))
	assert_str(game._hud._banner_text.text).contains(tr("SUMMARY_RESPAWNS") % [3, 3])


func test_a_save_after_two_catches_loads_with_one_recovery_left() -> void:
	var game: HouseGame = _start_game()
	_catch(game, 600)
	_catch(game, 601)
	var saved: Dictionary = game.save_state()
	var loaded: HouseGame = _start_game()
	loaded.load_state(bytes_to_var(var_to_bytes(saved)))
	assert_int(loaded._respawns.left()).is_equal(1)
	assert_array(loaded._hud.recoveries_shown()).is_equal([1, 3])


func test_a_save_from_before_the_limit_loads_with_every_recovery() -> void:
	var game: HouseGame = _start_game()
	var saved: Dictionary = game.save_state()
	saved.erase("respawns")
	var loaded: HouseGame = _start_game()
	loaded.load_state(saved)
	assert_int(loaded._respawns.left()).is_equal(3)
