## The shipped curses (sprint 004, task S4-02; production/sprints/sprint-004.md "Curse rules" 1-2):
## nine curse items, crafted only, one recipe each, unlocked by its room-bond knot; R3 and R10 cost
## one bone more. The table below is the sprint plan's recipe table (the spec being checked).
extends GdUnitTestSuite

## curse item id -> [knot, ingredients] (sprint-004.md, Curse rules 2).
const CURSES: Dictionary = {
	"curse_bell": ["R2", {"rusty_nail": 2, "old_thread": 2, "cobweb": 2}],
	"curse_mourning": ["R2", {"cobweb": 3, "old_thread": 2, "candle_stub": 1}],
	"curse_shroud": ["R3", {"ectoplasm": 1, "old_thread": 3, "candle_stub": 2}],
	"curse_stillness": ["R3", {"bone": 2, "candle_stub": 2, "dust": 2}],
	"curse_clatter": ["R4", {"rusty_nail": 3, "fly": 3, "dust": 1}],
	"curse_flicker": ["R6", {"candle_stub": 2, "ink": 1, "rusty_nail": 2}],
	"curse_claret": ["R8", {"ectoplasm": 1, "fly": 2, "ink": 1, "dust": 2}],
	"curse_doll": ["R10", {"old_thread": 2, "feather": 2, "dust": 2}],
	"curse_static": ["R10", {"ink": 2, "cobweb": 2, "rusty_nail": 1}],
}
const KNOTS: Array[String] = ["R2", "R3", "R4", "R6", "R8", "R10"]


func _loot_data() -> Dictionary:
	return JsonData.read(GhostLoot.LOOT_PATH)


func _recipes() -> Array:
	return JsonData.read(CraftingBoard.RECIPES_PATH)["recipes"]


## The shipped board and roots on a fresh inventory, the tree at level 1 (every room bond's trunk),
## owning exactly [param owned] branch nodes.
func _setup(owned: Array) -> Array:
	var loot := GhostLoot.new(_loot_data())
	var board := CraftingBoard.new(JsonData.read(CraftingBoard.RECIPES_PATH), loot)
	var prog := CraftingProgression.new(JsonData.read(CraftingProgression.PROGRESSION_PATH), board, loot)
	board.tier = 1
	prog.load_state({"owned": owned})
	return [loot, board, prog]


func _unlocked_curses(board: CraftingBoard, loot: GhostLoot) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in board.recipes():
		if loot.kind_of(String(r["result"])) == "curse" and board.is_unlocked(String(r["id"])):
			out.append(String(r["result"]))
	out.sort()
	return out


func _curses_of(knot: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in CURSES:
		if CURSES[id][0] == knot:
			out.append(id)
	out.sort()
	return out


func test_every_curse_is_a_named_slot_item_that_is_never_found() -> void:
	Localization.load_csv("res://assets/i18n/strings.csv", "uk")
	var data: Dictionary = _loot_data()
	var loot := GhostLoot.new(data)
	for id: String in CURSES:
		assert_bool(data["items"].has(id)).override_failure_message("no item " + id).is_true()
		assert_str(loot.kind_of(id)).override_failure_message(id).is_equal("curse")
		assert_bool(loot.uses_slot(id)).override_failure_message(id + " takes no slot").is_true()
		assert_dict(loot.use_of(id)).override_failure_message(id + ": placed, not used on the ghost").is_empty()
		var name_key: String = loot.name_key(id)
		assert_str(TranslationServer.translate(name_key)).override_failure_message(id + ": no name").is_not_equal(name_key)
		for spot: Dictionary in data["spots"].values():
			assert_bool(id in spot.get("unique", []) + spot.get("renewable", [])).override_failure_message(id + " is found").is_false()
	var curse_items: Array = data["items"].keys().filter(func(k: String) -> bool: return loot.kind_of(k) == "curse")
	assert_int(curse_items.size()).is_equal(CURSES.size())


func test_each_curse_has_one_recipe_with_the_planned_knot_and_ingredients() -> void:
	Localization.load_csv("res://assets/i18n/strings.csv", "uk")
	var made: Dictionary = {}
	for r: Dictionary in _recipes():
		var result: String = String(r["result"])
		if not CURSES.has(result):
			continue
		assert_bool(made.has(result)).override_failure_message("two recipes make " + result).is_false()
		made[result] = true
		assert_str(String(r["id"])).is_equal(result)
		assert_str(String(r.get("node", ""))).override_failure_message(result).is_equal(CURSES[result][0])
		var units: Dictionary = {}   # JSON numbers load as floats
		for item: String in r["ingredients"]:
			units[item] = int(r["ingredients"][item])
		assert_dict(units).override_failure_message(result).is_equal(CURSES[result][1])
		assert_int(int(r.get("amount", 1))).is_equal(1)
		assert_str(TranslationServer.translate(String(r["text"]))).override_failure_message(result + ": no text").is_not_equal(String(r["text"]))
	assert_int(made.size()).is_equal(CURSES.size())


func test_no_curse_is_offered_without_a_knot() -> void:
	var s: Array = _setup([])
	assert_array(_unlocked_curses(s[1], s[0])).is_empty()
	s[1].tier = 2
	assert_array(_unlocked_curses(s[1], s[0])).is_empty()


func test_each_knot_unlocks_exactly_its_curses() -> void:
	for knot: String in KNOTS:
		var s: Array = _setup([knot])
		assert_array(_unlocked_curses(s[1], s[0])).override_failure_message(knot).is_equal(_curses_of(knot))


func test_every_other_knot_leaves_a_knots_curses_locked() -> void:
	var rooms: Array = ["R1", "R2", "R3", "R4", "R5", "R6", "R7", "R8", "R9", "R10", "R11"]
	for knot: String in KNOTS:
		var s: Array = _setup(rooms.filter(func(r: String) -> bool: return r != knot))
		var unlocked: Array[String] = _unlocked_curses(s[1], s[0])
		for curse: String in _curses_of(knot):
			assert_bool(unlocked.has(curse)).override_failure_message(curse + " open without " + knot).is_false()


func test_crafting_a_curse_puts_it_in_the_inventory() -> void:
	var s: Array = _setup(["R1", "R2"])
	var loot: GhostLoot = s[0]
	var board: CraftingBoard = s[1]
	var needs: Dictionary = CURSES["curse_bell"][1]
	var index: int = 0
	for item: String in needs:
		loot.add(item, int(needs[item]))
		for i: int in int(needs[item]):
			assert_bool(board.place_unit(index, item)).is_true()
		index += 1
	assert_bool(board.craft("curse_bell")).is_true()
	assert_bool(board.take_result()).is_true()
	assert_int(loot.count("curse_bell")).is_equal(1)
	for item: String in needs:
		assert_int(loot.count(item)).is_equal(0)


func test_the_three_and_ten_knots_cost_one_bone_more() -> void:
	var prog: CraftingProgression = _setup([])[2]
	assert_int(int(prog.cost("R3").get("bone", 0))).is_equal(1)
	assert_int(int(prog.cost("R10").get("bone", 0))).is_equal(1)
