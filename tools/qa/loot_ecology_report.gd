## Item ecology distribution report (dev tool, sprint 003 S3-E1): 200 seeds of a ghost searching
## every spot every 2 game hours for 3 days with the shipped data; prints, per item, the share found
## in each room, as Markdown.
##   godot --headless --path . --script tools/qa/loot_ecology_report.gd
extends SceneTree


func _initialize() -> void:
	var loot_cfg: Dictionary = JsonData.read(GhostLoot.LOOT_PATH)
	var eco_cfg: Dictionary = JsonData.read(LootEcology.PATH)
	var places: Dictionary = {}
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")
	for room_id: String in furniture["rooms"]:
		for piece: Dictionary in furniture["rooms"][room_id]:
			if piece.has("hide_id"):
				places[String(piece["hide_id"])] = {"room": room_id, "kind": String(piece["kind"])}
	var by_room: Dictionary = {}   # item -> room -> count
	for seed: int in 200:
		var loot := GhostLoot.new(loot_cfg)
		loot.ecology = LootEcology.new(eco_cfg)
		loot.ecology.seed = seed
		loot.set_places(places)
		for now: int in range(0, 3 * GameClock.MINUTES_PER_DAY, 120):
			for spot: String in loot_cfg["spots"]:
				loot._open(spot, now)
				var grid: Array[String] = loot.grid()
				for slot: int in grid.size():
					if grid[slot].is_empty():
						continue
					var rooms: Dictionary = by_room.get(grid[slot], {})
					var room: String = String(places[spot]["room"])
					rooms[room] = int(rooms.get(room, 0)) + 1
					by_room[grid[slot]] = rooms
					loot.take(slot, now)
					loot.inventory.clear()
				loot.close()
	print("| Item | Finds | Where (share of finds) |")
	print("|---|---|---|")
	for item: String in ["fly", "bone", "dust", "rusty_nail"]:
		var rooms: Dictionary = by_room.get(item, {})
		var total: int = 0
		for c: int in rooms.values():
			total += c
		var parts: Array[String] = []
		var keys: Array = rooms.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return rooms[a] > rooms[b])
		for room: String in keys:
			parts.append("%s %d%%" % [room, roundi(100.0 * rooms[room] / maxf(1.0, total))])
		print("| %s | %d | %s |" % [item, total, ", ".join(parts)])
	quit()
