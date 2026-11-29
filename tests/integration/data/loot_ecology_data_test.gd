## The shipped item ecology (sprint 003, task S3-E1; decision D4), with the real loot, furniture
## and crafting data. Over 200 seeds of a ghost searching every spot every 2 game hours for 3 days:
## flies mostly come from the kitchen, bones from the yards, dust from furniture and the neglected
## basement and attic, nails from the workshop, basement and attic; each also turns up elsewhere.
## Every material the recipes, the tree and the roots need can be found somewhere.
extends GdUnitTestSuite

const ECOLOGY_PATH: String = "res://assets/data/ghost/loot_ecology.json"
const SEEDS: int = 200
const STEP: int = 120
const DAYS: int = 3

var _loot_cfg: Dictionary
var _eco_cfg: Dictionary
var _places: Dictionary = {}   # spot id -> {room, kind}
var _counts: Dictionary = {}   # item -> {spot id -> times found}


func before() -> void:
	_loot_cfg = JsonData.read(GhostLoot.LOOT_PATH)
	_eco_cfg = JsonData.read(ECOLOGY_PATH)
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")
	for room_id: String in furniture["rooms"]:
		for piece: Dictionary in furniture["rooms"][room_id]:
			if piece.has("hide_id"):
				_places[String(piece["hide_id"])] = {"room": room_id, "kind": String(piece["kind"])}
	_counts = _simulate()


func _simulate() -> Dictionary:
	var counts: Dictionary = {}
	for seed: int in SEEDS:
		var loot := GhostLoot.new(_loot_cfg)
		loot.ecology = LootEcology.new(_eco_cfg)
		loot.ecology.run_seed = seed
		loot.set_places(_places)
		for now: int in range(0, DAYS * GameClock.MINUTES_PER_DAY, STEP):
			for spot: String in _loot_cfg["spots"]:
				loot._open(spot, now)
				var grid: Array[String] = loot.grid()
				for slot: int in grid.size():
					var item: String = grid[slot]
					if item.is_empty():
						continue
					var per: Dictionary = counts.get(item, {})
					per[spot] = int(per.get(spot, 0)) + 1
					counts[item] = per
					loot.take(slot, now)
					loot.inventory.clear()   # room for every kind: this ghost keeps searching
				loot.close()
	return counts


## Share (0..1) of [param item]'s finds made in one of [param rooms] or in furniture of one of
## [param kinds]; each find counted once.
func _share(item: String, rooms: Array, kinds: Array = []) -> float:
	var per: Dictionary = _counts.get(item, {})
	var total: int = 0
	var hits: int = 0
	for spot: String in per:
		total += int(per[spot])
		var place: Dictionary = _places[spot]
		if rooms.has(place["room"]) or kinds.has(place["kind"]):
			hits += int(per[spot])
	return 0.0 if total == 0 else float(hits) / float(total)


func test_the_ecology_data_names_only_real_rooms_and_kinds() -> void:
	var kinds: Array = []
	for place: Dictionary in _places.values():
		if not kinds.has(place["kind"]):
			kinds.append(String(place["kind"]))
	var rooms: Array = JsonData.read(HouseSim.HOUSE_PATH)["rooms"].map(func(r: Dictionary) -> String: return String(r["id"]))
	assert_array(LootEcology.check(_eco_cfg, rooms, kinds)).is_empty()


func test_flies_come_mostly_from_the_kitchen_and_sometimes_elsewhere() -> void:
	var share: float = _share("fly", ["kitchen"])
	assert_float(share).override_failure_message("kitchen share of flies %.2f" % share).is_greater_equal(0.7)
	assert_float(share).is_less(1.0)


func test_bones_come_mostly_from_the_yards_and_sometimes_the_basement() -> void:
	var share: float = _share("bone", ["front_yard", "back_yard"])
	assert_float(share).override_failure_message("yard share of bones %.2f" % share).is_greater_equal(0.7)
	assert_float(share).is_less(1.0)


func test_dust_comes_mostly_from_furniture_the_basement_and_the_attic() -> void:
	var furniture: Array = _eco_cfg["tags"]["furniture"]["kinds"]
	var share: float = _share("dust", ["basement", "attic"], furniture)
	assert_float(share).override_failure_message("furniture/basement/attic share of dust %.2f" % share).is_greater_equal(0.6)
	assert_float(share).is_less(1.0)


func test_nails_come_mostly_from_the_workshop_basement_and_attic() -> void:
	var share: float = _share("rusty_nail", ["workshop", "basement", "attic"])
	assert_float(share).override_failure_message("workshop/basement/attic share of nails %.2f" % share).is_greater_equal(0.7)
	assert_float(share).is_less(1.0)


func test_every_material_the_crafting_needs_can_be_found() -> void:
	var needed: Dictionary = {}
	var recipes: Dictionary = JsonData.read(CraftingBoard.RECIPES_PATH)
	for recipe: Dictionary in recipes.get("recipes", []):
		needed.merge(recipe.get("ingredients", {}))
	for upgrade: Dictionary in recipes.get("upgrades", []):
		needed.merge(upgrade.get("cost", {}))
	for node: Dictionary in JsonData.read(CraftingProgression.PROGRESSION_PATH).get("nodes", []):
		needed.merge(node.get("cost", {}))
	for item: String in needed:
		var found: int = 0
		for count: int in _counts.get(item, {}).values():
			found += count
		assert_int(found).override_failure_message("%s was never found in %d seeds" % [item, SEEDS]).is_greater(0)
