## Searching with the item ecology (sprint 003, task S3-E1; decision D4): a listed item is rolled
## once per restock cycle (the same grid on every search of that cycle and after a load), comes
## back for a new roll after its respawn time when absent, is forced by the guarantee after enough
## misses, and is never forced where its chance is 0. Unlisted items behave exactly as before.
extends GdUnitTestSuite

const SPOTS := {
	"pantry": {"size": "small", "renewable": ["fly", "feather"]},
	"hall_chest": {"size": "small", "renewable": ["fly"]},
	"yard_box": {"size": "small", "renewable": ["bone"]},
}
const PLACES := {
	"pantry": {"room": "kitchen", "kind": "counter"},
	"hall_chest": {"room": "hall", "kind": "chest"},
	"yard_box": {"room": "kitchen", "kind": "crate"},
}


func _loot(chances: Dictionary, guarantee: int = 0, seed: int = 7) -> GhostLoot:
	var items: Dictionary = {}
	for id: String in ["fly", "feather", "bone"]:
		items[id] = {"kind": "material", "respawn_minutes": 60}
	var loot := GhostLoot.new({"inventory_slots": 10, "spots": SPOTS, "items": items, "grid": {"small": 4}})
	var eco_items: Dictionary = {}
	for id: String in chances:
		eco_items[id] = {"chance": chances[id], "guarantee_after": guarantee}
	loot.ecology = LootEcology.new({"items": eco_items})
	loot.ecology.run_seed = seed
	loot.set_places(PLACES)
	return loot


func _has(loot: GhostLoot, spot: String, item: String, now: int) -> bool:
	loot._open(spot, now)
	var found: bool = loot.grid().has(item)
	loot.close()
	return found


func test_an_unlisted_item_is_there_until_taken_and_back_after_its_respawn() -> void:
	var loot := _loot({"fly": {"*": 0.0}})
	assert_bool(_has(loot, "pantry", "feather", 0)).is_true()
	loot._open("pantry", 0)
	loot.take(loot.grid().find("feather"), 0)
	loot.close()
	assert_bool(_has(loot, "pantry", "feather", 59)).is_false()
	assert_bool(_has(loot, "pantry", "feather", 60)).is_true()


func test_a_cycle_shows_the_same_grid_on_every_search_and_after_a_load() -> void:
	for seed: int in 30:
		var loot := _loot({"fly": {"*": 0.5}}, 0, seed)
		var first: bool = _has(loot, "pantry", "fly", 10)
		assert_bool(_has(loot, "pantry", "fly", 20)).is_equal(first)
		var other := _loot({"fly": {"*": 0.5}}, 0, seed)
		other.load_state(bytes_to_var(var_to_bytes(loot.save_state())))
		assert_bool(_has(other, "pantry", "fly", 30)).is_equal(first)


func test_chance_zero_never_shows_the_item_even_with_a_guarantee() -> void:
	var loot := _loot({"bone": {"*": 0.0}}, 1)
	for hour: int in 20:
		assert_bool(_has(loot, "yard_box", "bone", hour * 60)).is_false()


func test_an_absent_item_is_rolled_again_after_its_respawn_time() -> void:
	# chance 0.5 over many seeds: some absent at first, and most of those turn up later
	var later: int = 0
	var absent: int = 0
	for seed: int in 60:
		var loot := _loot({"fly": {"*": 0.5}}, 0, seed)
		if not _has(loot, "pantry", "fly", 0):
			absent += 1
			assert_bool(_has(loot, "pantry", "fly", 59)).is_false()   # not before its time
			for hour: int in range(1, 8):
				if _has(loot, "pantry", "fly", hour * 60):
					later += 1
					break
	assert_int(absent).is_greater(10)
	assert_int(later).is_greater(absent * 3 / 4)


func test_the_guarantee_forces_the_item_after_enough_misses() -> void:
	# a near-zero chance: without the guarantee it would essentially never appear
	for seed: int in 20:
		var loot := _loot({"fly": {"*": 0.0001}}, 3, seed)
		var found_at: int = -1
		for hour: int in 10:
			if _has(loot, "hall_chest", "fly", hour * 60):
				found_at = hour
				break
		assert_int(found_at).override_failure_message("seed %d: no fly in 10 hours" % seed).is_between(0, 3)


func test_without_an_ecology_every_renewable_is_there_as_before() -> void:
	var loot := _loot({})
	loot.ecology = null
	assert_bool(_has(loot, "pantry", "fly", 0)).is_true()
	assert_bool(_has(loot, "yard_box", "bone", 0)).is_true()
