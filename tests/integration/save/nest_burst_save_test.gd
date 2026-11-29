## The nest burst in the game (sprint 003, task S3-F1): dropping a nest on the ghost in a clean room
## starts the burst on the stage and dirties the room; a refused use starts none and says why; a
## save made during the burst does not play it again after a load.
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


## An indoor room made clean for the test (a new game starts with every room dirty).
func _clean_indoor(game: HouseGame) -> String:
	game._sim.house.set_room_cleanliness("kitchen", RoomState.Cleanliness.NORMAL)
	return "kitchen"


func test_a_nest_in_a_clean_room_starts_the_burst() -> void:
	var game: HouseGame = _start_game()
	var room_id: String = _clean_indoor(game)
	game._navigator.place(room_id, Vector2(0.5, 0.6))
	game._loot.add("spider_nest", 1)
	game._use_item("spider_nest")
	assert_int(game._sim.house.rooms[room_id].cleanliness).is_equal(RoomState.Cleanliness.DIRTY)
	assert_bool(game._stage.nest_burst.is_active()).is_true()


func test_a_refused_nest_starts_no_burst_and_says_why() -> void:
	var game: HouseGame = _start_game()
	var room_id: String = _clean_indoor(game)
	game._sim.house.set_room_cleanliness(room_id, RoomState.Cleanliness.DIRTY)
	game._navigator.place(room_id, Vector2(0.5, 0.6))
	game._loot.add("spider_nest", 1)
	game._use_item("spider_nest")
	assert_bool(game._stage.nest_burst.is_active()).is_false()
	assert_str(game._hud._toast.text).is_equal(tr("LOG_NEST_REFUSED_DIRTY"))


func test_a_save_during_the_burst_does_not_replay_it_after_a_load() -> void:
	var game: HouseGame = _start_game()
	var room_id: String = _clean_indoor(game)
	game._navigator.place(room_id, Vector2(0.5, 0.6))
	game._loot.add("spider_nest", 1)
	game._use_item("spider_nest")
	var saved: Dictionary = bytes_to_var(var_to_bytes(game.save_state()))
	var loaded: HouseGame = _start_game()
	loaded.load_state(saved)
	assert_bool(loaded._stage.nest_burst.is_active()).is_false()
	game.load_state(saved)   # loading into the running game also ends the burst
	assert_bool(game._stage.nest_burst.is_active()).is_false()
