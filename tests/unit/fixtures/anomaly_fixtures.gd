## Factory functions for the anomaly tests (sprint 004, S4-01): a small house, a family whose
## routines the tests put in place by hand, and an anomaly table with one anomaly per condition
## kind. Fixture values (round numbers), not tuning; built from dictionaries (no file I/O).
extends RefCounted

const PLACE_ENERGY: float = 20.0
const BOND: float = 0.7
const HIT: int = 15
const HIT_EACH: int = 10
const WAKE_HIT: int = 8
const CAST_MINUTES: float = 5.0
const MORALE_START: int = 80
const SLEEP_LATE: int = 5
const DAWN: int = 6 * 60
const ENERGY_MAX: float = 100.0

const TOWER_CURSE: String = "curse_clatter"
const PUDDLE_CURSE: String = "curse_claret"
const WAKE_CURSE: String = "curse_shroud"
const GIRL_CURSE: String = "curse_mourning"
const OFF_CURSE: String = "curse_static"
const TABLE: String = "hide_kitchen_table"
const COUNTER: String = "hide_kitchen_counter"
const BED: String = "hide_bed"
const WARDROBE: String = "hide_wardrobe"
const DINING_TABLE: String = "hide_dining_table"
const SIDEBOARD: String = "hide_sideboard"
const STAIRS: String = "hide_stairs"
const CHEST: String = "hide_chest"


static func house() -> HouseState:
	return HouseState.from_dict({"rooms": [
		{"id": "kitchen", "name": "Kitchen"}, {"id": "parents_bedroom", "name": "Bedroom"},
		{"id": "dining_room", "name": "Dining"}, {"id": "hall", "name": "Hall"},
		{"id": "living_room", "name": "Living"}, {"id": "children_bedroom", "name": "Children"},
	]})


static func _schedule(npc_id: String, activities: Array) -> Dictionary:
	return {"npc_id": npc_id, "name": npc_id, "start_room": "living_room", "activities": activities}


static func routines(h: HouseState) -> Array[NpcRoutine]:
	var data: Array[Dictionary] = [
		_schedule("grandma", [
			{"id": "grandma_cook", "start": "09:00", "end": "12:00", "kind": "work", "work_minutes": 60, "room": "kitchen"},
			{"id": "grandma_tidy", "start": "12:00", "end": "13:00", "kind": "span", "room": "kitchen"},
			{"id": "grandma_meal", "start": "13:00", "end": "14:00", "kind": "span", "room": "dining_room", "category": "meal"},
		]),
		_schedule("father", [
			{"id": "father_sleep", "start": "22:00", "end": "06:00", "kind": "span", "room": "parents_bedroom", "category": "sleep"},
			{"id": "father_meal", "start": "13:00", "end": "14:00", "kind": "span", "room": "dining_room", "category": "meal"},
		]),
		_schedule("mother", [
			{"id": "mother_sleep", "start": "22:00", "end": "06:00", "kind": "span", "room": "parents_bedroom", "category": "sleep"},
			{"id": "mother_meal", "start": "13:00", "end": "14:00", "kind": "span", "room": "dining_room", "category": "meal"},
		]),
		_schedule("son", [
			{"id": "son_play", "start": "09:00", "end": "12:00", "kind": "span", "room": "children_bedroom"},
		]),
	]
	var out: Array[NpcRoutine] = []
	for d: Dictionary in data:
		out.append(NpcRoutine.new(Schedule.from_dict(d), h, 15))
	return out


## Puts [param routine] in [param room_id] doing [param activity_id] ("" = walking through).
static func put(routine: NpcRoutine, room_id: String, activity_id: String) -> void:
	routine.room_id = room_id
	if activity_id.is_empty():
		routine.state = NpcRoutine.State.MOVING
		routine.current = null
		return
	for a: Activity in routine.schedule.activities:
		if a.id == activity_id:
			routine.current = a
	routine.state = NpcRoutine.State.PERFORMING


static func morale(h: HouseState, rs: Array[NpcRoutine]) -> MoraleSystem:
	return MoraleSystem.new({"start": MORALE_START, "broken_at": 0, "family_leaves_at_average": 0, "scenario_days": 30,
		"penalties": {"sleep_late": SLEEP_LATE, "sleep_late_after_minutes": 30, "sleep_skipped": 12},
		"bonuses": {}}, h, rs)


static func energy(start: float = ENERGY_MAX) -> GhostEnergy:
	return GhostEnergy.new({"max": ENERGY_MAX, "start": start, "regen_per_minute": 0, "detection_penalty": {}})


static func loot() -> GhostLoot:
	var items: Dictionary = {}
	for id: String in [TOWER_CURSE, PUDDLE_CURSE, WAKE_CURSE, GIRL_CURSE, OFF_CURSE]:
		items[id] = {"kind": "curse"}
	var l := GhostLoot.new({"inventory_slots": 10, "items": items, "spots": {}})
	for id: String in items:
		l.add(id, 2)
	return l


static func _anomaly(id: String, room: String, knot: String, curse: String, spots: Array, condition: Dictionary,
		hit: int = HIT, hit_each: int = HIT_EACH) -> Dictionary:
	return {"id": id, "room": room, "knot": knot, "curse": curse, "anchor": "x", "hide_ids": spots,
		"cast_minutes": CAST_MINUTES, "condition": condition, "hit": hit, "hit_each": hit_each, "enabled": true}


static func config() -> Dictionary:
	var puddle: Dictionary = _anomaly("puddle", "parents_bedroom", "R8", PUDDLE_CURSE, [BED, WARDROBE],
		{"npcs": ["father", "mother"], "activities": ["father_sleep", "mother_sleep"], "require": "all"}, HIT_EACH, HIT_EACH)
	puddle["replaces_sleep_penalty"] = true
	var off: Dictionary = _anomaly("screen", "children_bedroom", "R10", OFF_CURSE, ["hide_toy_box"],
		{"npcs": ["son"], "activities": ["son_play"], "require": "any"})
	off["enabled"] = false
	return {"place_energy": PLACE_ENERGY, "action_key": "curse", "morale_reason": "anomaly", "anomalies": [
		_anomaly("tower", "kitchen", "R4", TOWER_CURSE, [TABLE, COUNTER],
			{"npcs": ["grandma"], "activities": ["grandma_cook"], "require": "any"}),
		puddle,
		_anomaly("wake", "dining_room", "R3", WAKE_CURSE, [DINING_TABLE, SIDEBOARD],
			{"npcs": [], "category": "meal", "require": "any"}, WAKE_HIT, WAKE_HIT),
		_anomaly("girl", "hall", "R2", GIRL_CURSE, [STAIRS, CHEST], {"npcs": [], "require": "any"}),
		off,
	]}
