## Throwing items away in the front-yard bin (sprint 003, task S3-E2): any number of units of any
## held item; asking for more than is held throws away what is held; an emptied kind frees its bar
## slot; nothing else changes, so a thrown-away item never comes back by itself.
extends GdUnitTestSuite

var _loot: GhostLoot


func before_test() -> void:
	var items: Dictionary = {}
	for id: String in ["dust", "bone", "elixir_speed"]:
		items[id] = {"kind": "material" if id != "elixir_speed" else "consumable", "respawn_minutes": 60}
	items["lore_photo"] = {"kind": "lore"}
	_loot = GhostLoot.new({"inventory_slots": 10, "items": items,
		"spots": {"box": {"size": "small", "unique": ["lore_photo"], "renewable": ["dust"]}}})
	_loot.add("dust", 5)
	_loot.add("bone", 2)
	_loot.add("elixir_speed", 1)


func test_one_unit_or_a_whole_stack_goes() -> void:
	assert_int(_loot.discard("dust", 1)).is_equal(1)
	assert_int(_loot.count("dust")).is_equal(4)
	assert_int(_loot.discard("dust", 4)).is_equal(4)
	assert_int(_loot.count("dust")).is_equal(0)


func test_asking_for_more_than_is_held_throws_away_what_is_held() -> void:
	assert_int(_loot.discard("bone", 9)).is_equal(2)
	assert_bool(_loot.inventory.has("bone")).is_false()


func test_nothing_goes_for_zero_an_unknown_or_an_unheld_item() -> void:
	assert_int(_loot.discard("dust", 0)).is_equal(0)
	assert_int(_loot.discard("ghost_teeth", 3)).is_equal(0)
	assert_int(_loot.discard("lore_photo", 1)).is_equal(0)
	assert_int(_loot.count("dust")).is_equal(5)


func test_a_crafted_item_can_go_and_its_slot_is_freed() -> void:
	var slots_before: int = _loot.slot_items().size()
	assert_int(_loot.discard("elixir_speed", 1)).is_equal(1)
	assert_int(_loot.slot_items().size()).is_equal(slots_before - 1)


func test_throwing_away_changes_nothing_about_where_things_are_found() -> void:
	var before: Dictionary = _loot.save_state()
	_loot.discard("dust", 5)
	var after: Dictionary = _loot.save_state()
	for key: String in ["collected", "taken_at", "placed", "rolls", "misses", "lore"]:
		assert_str(var_to_str(after[key])).override_failure_message("%s changed" % key).is_equal(var_to_str(before[key]))
	_loot.start_search("box"); _loot.hold(true); _loot.update(99.0, 0)
	assert_int(_loot.grid().count("dust")).is_equal(1)   # the spot's own dust, nothing more
	assert_int(_loot.count("dust")).is_equal(0)          # and nothing came back by itself


func test_the_bar_redraws_once_per_throw() -> void:
	var changes: Array[int] = [0]
	_loot.inventory_changed.connect(func() -> void: changes[0] += 1)
	_loot.discard("dust", 3)
	assert_int(changes[0]).is_equal(1)
