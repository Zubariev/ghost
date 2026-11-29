## Where searchable items are likely to be (sprint 003, task S3-E1; user decision D4, 2026-11-28).
## Data: [code]assets/data/ghost/loot_ecology.json[/code]. A spot can only hold what its own list
## in [code]loot.json[/code] names; the ecology says how likely each listed item is there:
##
## [br]- [code]tags[/code]: named place groups, each a list of [code]rooms[/code] and/or furniture
##   [code]kinds[/code] (e.g. "outdoors": the two yards; "furniture": sofas, chests...).
## [br]- [code]items[/code]: per item, [code]chance[/code] by a tag name or a room id, and
##   [code]"*"[/code] for anywhere else (missing: 0, never elsewhere); [code]guarantee_after[/code]:
##   after this many misses in a row the next roll where the chance is above 0 succeeds (0: none).
## [br]- The chance at a spot is the best of the entries its room or kind matches, else "*".
##   An item the ecology does not list has chance 1: always there, as before sprint 003.
## [br]- [member run_seed] makes a run's rolls repeatable; the game picks it per new game and saves it.
class_name LootEcology
extends RefCounted

const PATH: String = "res://assets/data/ghost/loot_ecology.json"
const ANYWHERE: String = "*"

## The run's seed (the game sets it per new game; tests set it).
var run_seed: int = 0

var _tags: Dictionary
var _items: Dictionary


func _init(config: Dictionary) -> void:
	_tags = config.get("tags", {})
	_items = config.get("items", {})
	run_seed = int(config.get("seed", 0))


## True when the ecology says where [param item] is likely; unlisted items are always there.
func is_listed(item: String) -> bool:
	return _items.has(item)


## The chance (0..1) that [param item] is in a spot in [param room_id] of furniture [param kind].
func chance(item: String, room_id: String, kind: String) -> float:
	if not _items.has(item):
		return 1.0
	var table: Dictionary = _items[item].get("chance", {})
	var best: float = -1.0
	for key: String in table:
		if key != ANYWHERE and _matches(key, room_id, kind):
			best = maxf(best, float(table[key]))
	return best if best >= 0.0 else float(table.get(ANYWHERE, 0.0))


## Misses in a row after which [param item]'s next possible roll succeeds; 0 for none.
func guarantee_after(item: String) -> int:
	return int(_items.get(item, {}).get("guarantee_after", 0))


func _matches(key: String, room_id: String, kind: String) -> bool:
	if _tags.has(key):
		var tag: Dictionary = _tags[key]
		return (tag.get("rooms", []) as Array).has(room_id) or (tag.get("kinds", []) as Array).has(kind)
	return key == room_id


## What is wrong with ecology [param config] against the real [param room_ids] and furniture
## [param kinds]: unknown rooms or kinds in tags, chance keys that are neither a tag nor a room,
## chances outside 0..1. Empty when it is fine.
static func check(config: Dictionary, room_ids: Array, kinds: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	var tags: Dictionary = config.get("tags", {})
	for tag: String in tags:
		for room: Variant in tags[tag].get("rooms", []):
			if not room_ids.has(String(room)):
				problems.append("tag %s: unknown room %s" % [tag, room])
		for kind: Variant in tags[tag].get("kinds", []):
			if not kinds.has(String(kind)):
				problems.append("tag %s: unknown kind %s" % [tag, kind])
	var items: Dictionary = config.get("items", {})
	for item: String in items:
		var table: Dictionary = items[item].get("chance", {})
		for key: String in table:
			if key != ANYWHERE and not tags.has(key) and not room_ids.has(key):
				problems.append("%s: %s is neither a tag nor a room" % [item, key])
			var value: float = float(table[key])
			if value < 0.0 or value > 1.0:
				problems.append("%s: chance %s for %s is outside 0..1" % [item, str(value), key])
	return problems
