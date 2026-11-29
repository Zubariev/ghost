## The front-yard bin in the running game (sprint 003, task S3-E2): it takes items only while the
## ghost is beside it, one unit or a whole stack; the monocle only when dropped in a second time;
## what went in is counted for the summary and survives a save.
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


## The ghost right beside the bin.
func _at_bin(game: HouseGame) -> void:
	var bin: Vector2 = game._stage.layout.kind_uv("front_yard", "trash_bin")
	game._navigator.place("front_yard", bin + Vector2(-0.06, 0.04))


func test_the_bin_is_a_front_yard_piece_in_reach_only_beside_it() -> void:
	var game: HouseGame = _start_game()
	assert_float(game._stage.layout.kind_uv("front_yard", "trash_bin").x).is_greater_equal(0.0)
	assert_float(game._bin_point().x).override_failure_message("no bin in the hall").is_less(0.0)
	game._navigator.place("front_yard", Vector2(0.1, 0.9))
	assert_float(game._bin_point().x).override_failure_message("too far from the bin").is_less(0.0)
	_at_bin(game)
	assert_float(game._bin_point().x).is_greater_equal(0.0)


func test_one_unit_or_a_whole_stack_goes_into_the_bin() -> void:
	var game: HouseGame = _start_game()
	game._loot.add("dust", 5)
	_at_bin(game)
	game._discard_dropped("dust", 1)
	assert_int(game._loot.count("dust")).is_equal(4)
	game._discard_dropped("dust", 4)
	assert_int(game._loot.count("dust")).is_equal(0)
	assert_int(game._stats.discarded).is_equal(5)


func test_the_bin_shakes_only_when_something_went_in() -> void:
	# sprint 003 (S3-E2 (7)): the shake confirms a discard; a drop that throws nothing away does not shake it
	var game: HouseGame = _start_game()
	game._loot.add("dust", 2)
	game._navigator.place("front_yard", Vector2(0.1, 0.9))
	game._discard_dropped("dust", 1)
	assert_bool(game._stage.bin_shake.is_active()).is_false()
	_at_bin(game)
	game._discard_dropped("dust", 1)
	assert_bool(game._stage.bin_shake.is_active()).is_true()


func test_two_texts_over_the_bin_at_once_do_not_overlap() -> void:
	# found in the bin capture (2026-11-29): "−1 Кістка" covered the top of "−1 Монокль"
	var game: HouseGame = _start_game()
	game._loot.add("dust", 1)
	game._loot.add("bone", 1)
	_at_bin(game)
	game._discard_dropped("dust", 1)
	game._discard_dropped("bone", 1)
	var shown: Array[Dictionary] = game._stage.visible_floats()
	assert_int(shown.size()).is_equal(2)
	var gap: float = absf(Vector2(shown[0]["at"]).y - Vector2(shown[1]["at"]).y)
	assert_float(gap).is_greater_equal(14.0)


func test_crafted_items_and_elixirs_go_into_the_bin_too() -> void:
	# S3-E2 (5): the bin takes anything held, made or found
	var game: HouseGame = _start_game()
	_at_bin(game)
	for item: String in ["elixir_energy", "elixir_speed", "spider_nest"]:
		game._loot.add(item, 2)
		game._discard_dropped(item, 2)
		assert_int(game._loot.count(item)).override_failure_message(item).is_equal(0)
	assert_int(game._stats.discarded).is_equal(6)


func test_nothing_goes_when_the_ghost_is_not_beside_the_bin() -> void:
	var game: HouseGame = _start_game()
	game._loot.add("dust", 3)
	game._navigator.place("front_yard", Vector2(0.1, 0.9))
	game._discard_dropped("dust", 3)
	assert_int(game._loot.count("dust")).is_equal(3)


func test_the_monocle_goes_only_on_a_second_drop_and_then_for_good() -> void:
	var game: HouseGame = _start_game()
	game._monocle.take_from_dresser()
	_at_bin(game)
	game._discard_dropped(Monocle.ITEM, 1)
	assert_int(game._loot.count(Monocle.ITEM)).override_failure_message("the first drop only asks").is_equal(1)
	game._discard_dropped(Monocle.ITEM, 1)
	assert_int(game._loot.count(Monocle.ITEM)).is_equal(0)
	assert_bool(game._monocle.is_gone()).is_true()


func test_what_went_in_survives_a_save() -> void:
	var game: HouseGame = _start_game()
	game._loot.add("bone", 2)
	game._monocle.take_from_dresser()
	_at_bin(game)
	game._discard_dropped("bone", 2)
	game._discard_dropped(Monocle.ITEM, 1)
	game._discard_dropped(Monocle.ITEM, 1)
	var loaded: HouseGame = _start_game()
	loaded.load_state(bytes_to_var(var_to_bytes(game.save_state())))
	assert_int(loaded._stats.discarded).is_equal(3)
	assert_bool(loaded._monocle.is_gone()).is_true()
	assert_int(loaded._loot.count("bone")).is_equal(0)
