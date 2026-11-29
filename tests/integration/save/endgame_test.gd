## The end-of-game summary (sprint 003, task S3-G1): for a win, a loss when the days run out and a
## loss when the ghost is caught after its last recovery, the banner shows the right title, the
## summary lines, and two plaque buttons ("Грати знову", "На головну") reachable by keyboard; they
## lead to a new game and to the main menu; and nothing runs on behind the banner.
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


func _end(game: HouseGame, how: String) -> void:
	match how:
		"won":
			game._sim.morale.outcome = MoraleSystem.OUTCOME_WON
		"days":
			game._sim.morale.outcome = MoraleSystem.OUTCOME_LOST
			game._sim.morale.loss_reason = MoraleSystem.LOSS_DAYS
		"caught":
			game._sim.morale.lose(MoraleSystem.LOSS_CAUGHT)
	game._show_outcome_if_over()


func test_each_ending_has_its_title_and_the_summary() -> void:
	for how: String in ["won", "days", "caught"]:
		var game: HouseGame = _start_game()   # loads the strings: look titles up after it
		_end(game, how)
		var titles: Dictionary = {"won": tr("WIN_TITLE"), "caught": tr("LOSS_CAUGHT_TITLE")}
		var expected: String = titles.get(how, tr("LOSS_TITLE") % game._sim.morale.scenario_days())
		assert_str(game._hud._banner_title.text).is_equal(expected)
		assert_str(game._hud._banner_text.text).contains(tr("SUMMARY_GHOST"))
		assert_bool(game._hud._banner.visible).is_true()


func test_the_two_buttons_are_plaques_and_the_first_has_the_keyboard() -> void:
	var game: HouseGame = _start_game()
	_end(game, "days")
	await get_tree().process_frame
	var buttons: Array[Button] = game._hud.outcome_buttons()
	assert_int(buttons.size()).is_equal(2)
	assert_bool(buttons[0] is PlaqueButton and buttons[1] is PlaqueButton).is_true()
	assert_str(buttons[0].text).is_equal(tr("BTN_RESTART"))
	assert_str(buttons[1].text).is_equal(tr("BTN_TITLE"))
	assert_bool(buttons[0].has_focus()).override_failure_message("no keyboard focus on the banner").is_true()
	assert_object(buttons[0].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(buttons[1])


func test_the_buttons_lead_to_a_new_game_and_to_the_main_menu() -> void:
	var game: HouseGame = _start_game()
	_end(game, "caught")
	assert_bool(game._hud.restart_requested.is_connected(game._restart)).is_true()
	assert_bool(game._hud.title_requested.is_connected(game._go_to_title)).is_true()
	assert_bool(ResourceLoader.exists(HouseGame.TITLE_SCENE)).is_true()
	var pressed: Array[String] = []
	game._hud.restart_requested.disconnect(game._restart)   # here: only record, do not leave the test scene
	game._hud.title_requested.disconnect(game._go_to_title)
	game._hud.restart_requested.connect(func() -> void: pressed.append("restart"))
	game._hud.title_requested.connect(func() -> void: pressed.append("title"))
	var buttons: Array[Button] = game._hud.outcome_buttons()
	buttons[0].pressed.emit()
	buttons[1].pressed.emit()
	assert_array(pressed).is_equal(["restart", "title"])


func test_nothing_runs_on_behind_the_banner() -> void:
	var game: HouseGame = _start_game()
	_end(game, "caught")
	var clock: int = game._sim.clock.total_minutes
	var walks: String = var_to_str(game._motion.save_state()["walkers"])
	var energy: float = game._energy.value
	var ghost: Vector2 = game._navigator.uv
	for frame: int in 30:
		game._process(0.5)
	assert_int(game._sim.clock.total_minutes).is_equal(clock)
	assert_str(var_to_str(game._motion.save_state()["walkers"])).is_equal(walks)
	assert_float(game._energy.value).is_equal(energy)
	assert_vector(game._navigator.uv).is_equal(ghost)
