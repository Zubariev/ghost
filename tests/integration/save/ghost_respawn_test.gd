## A catch returns the ghost to the back yard in the running game (sprint 003, task S3-B1): from a
## room in the house and from the yard itself, unhidden, with its harm action stopped; the game
## still starts in the Hall.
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


func _respawn_uv() -> Vector2:
	var uv: Array = JsonData.read(HouseGame.GHOST_PATH).get("respawn_uv", [])
	return Vector2(float(uv[0]), float(uv[1]))


func test_a_new_game_starts_in_the_hall() -> void:
	var game: HouseGame = _start_game()
	assert_str(game._navigator.room_id).is_equal("hall")


func test_a_catch_in_the_house_returns_the_ghost_to_the_back_yard() -> void:
	# Arrange: the ghost hidden in the kitchen
	var game: HouseGame = _start_game()
	game._navigator.place("kitchen", Vector2(0.5, 0.5))
	game._stealth.hidden_in = "some_spot"
	# Act
	game._stealth._contact(game._sim.routines[0], "found")
	# Assert
	assert_str(game._navigator.room_id).is_equal("back_yard")
	assert_vector(game._navigator.uv).is_equal_approx(_respawn_uv(), Vector2(0.0001, 0.0001))
	assert_str(game._stealth.hidden_in).is_empty()
	assert_bool(game._casting.is_casting()).is_false()


func test_a_catch_in_the_back_yard_returns_the_ghost_to_the_same_point() -> void:
	var game: HouseGame = _start_game()
	game._navigator.place("back_yard", Vector2(0.2, 0.3))
	game._stealth._contact(game._sim.routines[1], "seen")
	assert_str(game._navigator.room_id).is_equal("back_yard")
	assert_vector(game._navigator.uv).is_equal_approx(_respawn_uv(), Vector2(0.0001, 0.0001))
