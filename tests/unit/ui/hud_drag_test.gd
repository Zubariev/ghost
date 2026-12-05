## Dragging from the slot bar (sprint 001, phase C, 2026-11-26): a drag always carries one unit of
## one item, never a stack; an empty slot gives nothing to drag; a drop counts as "on the ghost"
## only near the ghost and only for an inventory unit.
extends GdUnitTestSuite

const RADIUS: float = 72.0

var _entries: Array = [["thread", 5, "Thread", "old_thread"], ["elixir_energy", 1, "Elixir", "elixir_energy"]]


func test_a_drag_from_a_stack_carries_one_unit_of_that_item() -> void:
	var data: Variant = GameHud.unit_drag_data(_entries, 0)
	assert_dict(data).is_equal({"type": GameHud.DRAG_UNIT, "item": "old_thread", "from_slot": 0})
	assert_bool((data as Dictionary).has("count")).is_false()


func test_an_empty_or_missing_slot_gives_nothing_to_drag() -> void:
	assert_object(GameHud.unit_drag_data(_entries, 2)).is_null()
	assert_object(GameHud.unit_drag_data(_entries, -1)).is_null()
	assert_object(GameHud.unit_drag_data([["dust", 0, "Dust", "dust"]], 0)).is_null()


func test_a_unit_let_go_near_the_ghost_is_a_drop_on_it() -> void:
	var data: Variant = GameHud.unit_drag_data(_entries, 1)
	var ghost := Vector2(600, 400)
	assert_bool(GameHud.accepts_ghost_drop(data, ghost + Vector2(30, -40), ghost, RADIUS)).is_true()
	assert_bool(GameHud.accepts_ghost_drop(data, ghost + Vector2(RADIUS + 1.0, 0), ghost, RADIUS)).is_false()


func test_anything_but_an_inventory_unit_is_not_accepted_on_the_ghost() -> void:
	var ghost := Vector2(600, 400)
	assert_bool(GameHud.accepts_ghost_drop({"type": "something_else", "item": "x"}, ghost, ghost, RADIUS)).is_false()
	assert_bool(GameHud.accepts_ghost_drop("old_thread", ghost, ghost, RADIUS)).is_false()
	assert_bool(GameHud.accepts_ghost_drop(null, ghost, ghost, RADIUS)).is_false()


func test_a_shift_drag_carries_the_whole_stack() -> void:
	# sprint 003 (S3-E2): for the bin
	var data: Variant = GameHud.unit_drag_data(_entries, 0, true)
	assert_int(int((data as Dictionary)["count"])).is_equal(5)
	assert_bool((GameHud.unit_drag_data(_entries, 0) as Dictionary).has("count")).is_false()


func test_a_drop_counts_as_on_the_bin_only_near_a_bin_in_reach() -> void:
	var data: Variant = GameHud.unit_drag_data(_entries, 0)
	var bin := Vector2(1000, 450)
	assert_bool(GameHud.accepts_bin_drop(data, bin + Vector2(20, -30), bin, RADIUS)).is_true()
	assert_bool(GameHud.accepts_bin_drop(data, bin + Vector2(RADIUS + 1.0, 0), bin, RADIUS)).is_false()
	assert_bool(GameHud.accepts_bin_drop(data, bin, Vector2(-1, -1), RADIUS)).override_failure_message("no bin in reach").is_false()
	assert_bool(GameHud.accepts_bin_drop("dust", bin, bin, RADIUS)).is_false()


func test_where_both_rings_overlap_the_nearer_target_wins_and_a_tie_goes_to_the_ghost() -> void:
	# code review 2026-11-29: the bin used to win every overlapping drop, throwing away an elixir meant for the ghost
	var data: Dictionary = {"type": GameHud.DRAG_UNIT, "item": "elixir_energy", "count": 1}
	var ghost := Vector2(600, 400)
	var bin := Vector2(660, 400)
	assert_str(GameHud.drop_target(data, Vector2(615, 400), ghost, bin)).is_equal("ghost")   # nearer the ghost
	assert_str(GameHud.drop_target(data, Vector2(650, 400), ghost, bin)).is_equal("bin")     # nearer the bin
	assert_str(GameHud.drop_target(data, Vector2(630, 400), ghost, bin)).is_equal("ghost")   # halfway: the ghost
	assert_str(GameHud.drop_target(data, Vector2(100, 100), ghost, bin)).is_empty()          # neither
	assert_str(GameHud.drop_target(data, Vector2(615, 400), ghost, Vector2(-1, -1))).is_equal("ghost")   # no bin in reach


# --- Curses go on furniture, never on the ghost (sprint 004, S4-03; drag only, 2026-12-05) -----

func test_a_curse_let_go_on_the_ghost_is_routed_to_furniture() -> void:
	var data: Dictionary = {"type": GameHud.DRAG_UNIT, "item": "curse_clatter", "from_slot": 0}
	var ghost := Vector2(600, 400)
	assert_str(GameHud.drop_route(data, true, ghost, ghost, Vector2(-1, -1))).is_equal("furniture")


func test_an_elixir_let_go_on_the_ghost_still_goes_on_the_ghost() -> void:
	var data: Variant = GameHud.unit_drag_data(_entries, 1)
	var ghost := Vector2(600, 400)
	assert_str(GameHud.drop_route(data, false, ghost, ghost, Vector2(-1, -1))).is_equal("ghost")
	assert_str(GameHud.drop_route(data, false, ghost + Vector2(300, 0), ghost, Vector2(-1, -1))).is_empty()


func test_a_curse_let_go_on_a_bin_in_reach_is_thrown_away_like_any_item() -> void:
	var data: Dictionary = {"type": GameHud.DRAG_UNIT, "item": "curse_clatter", "from_slot": 0}
	var bin := Vector2(1000, 450)
	assert_str(GameHud.drop_route(data, true, bin, Vector2(600, 400), bin)).is_equal("bin")


func test_anything_but_an_inventory_unit_has_no_route() -> void:
	assert_str(GameHud.drop_route("curse_clatter", true, Vector2.ZERO, Vector2.ZERO, Vector2(-1, -1))).is_empty()
