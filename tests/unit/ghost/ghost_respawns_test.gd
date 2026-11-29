## The ghost's recoveries (sprint 003, task S3-B2; decision D1): three recoveries, then the next
## catch ends the game. One catch event is counted once, even when two people catch the ghost in
## the same game minute. The count survives a save; older saves start with every recovery left.
extends GdUnitTestSuite

const R := GhostRespawns.Result


func _respawns(max_count: int = 3) -> GhostRespawns:
	return GhostRespawns.new({"max_respawns": max_count})


func test_a_new_ghost_has_every_recovery_left() -> void:
	var respawns := _respawns()
	assert_int(respawns.left()).is_equal(3)
	assert_bool(respawns.is_exhausted()).is_false()


func test_three_catches_respawn_and_the_fourth_ends_the_game() -> void:
	var respawns := _respawns()
	assert_int(respawns.register_catch(10)).is_equal(R.RESPAWN)
	assert_int(respawns.left()).is_equal(2)
	assert_int(respawns.register_catch(20)).is_equal(R.RESPAWN)
	assert_int(respawns.register_catch(30)).is_equal(R.RESPAWN)
	assert_int(respawns.left()).is_equal(0)
	assert_bool(respawns.is_exhausted()).is_false()   # the last recovery was used, not exceeded
	assert_int(respawns.register_catch(40)).is_equal(R.GAME_OVER)
	assert_bool(respawns.is_exhausted()).is_true()
	assert_int(respawns.used).is_equal(3)


func test_two_catches_in_the_same_minute_count_once() -> void:
	var respawns := _respawns()
	assert_int(respawns.register_catch(10)).is_equal(R.RESPAWN)
	assert_int(respawns.register_catch(10)).is_equal(R.SAME_CATCH)
	assert_int(respawns.left()).is_equal(2)


func test_a_second_catch_in_the_game_over_minute_stays_game_over() -> void:
	var respawns := _respawns(0)
	assert_int(respawns.register_catch(5)).is_equal(R.GAME_OVER)
	assert_int(respawns.register_catch(5)).is_equal(R.GAME_OVER)
	assert_int(respawns.register_catch(6)).is_equal(R.GAME_OVER)


func test_the_count_survives_a_save_and_an_older_save_starts_fresh() -> void:
	var respawns := _respawns()
	respawns.register_catch(10)
	respawns.register_catch(20)
	var loaded := _respawns()
	loaded.load_state(bytes_to_var(var_to_bytes(respawns.save_state())))
	assert_int(loaded.left()).is_equal(1)
	assert_int(loaded.register_catch(20)).is_equal(R.SAME_CATCH)   # the stamp came along too
	var old := _respawns()
	old.load_state({})
	assert_int(old.left()).is_equal(3)


func test_the_limit_comes_from_the_data() -> void:
	assert_int(GhostRespawns.new({}).left()).is_equal(GhostRespawns.DEFAULT_MAX)
	assert_int(_respawns(5).left()).is_equal(5)
