## The shipped anomaly table (sprint 004, S4-01; design/anomalies.md; sprint-004.md curse rules 3, 8, 9):
## nine anomalies, each with its curse item, knot, room, the room's own hiding spots, a target that
## exists in the schedules, a 4–8 minute cast and the approved hits. Only the anomalies with visuals
## this sprint may be enabled.
extends GdUnitTestSuite

## anomaly -> [room, knot, curse] (sprint-004.md curse rules 1 and 9).
const TABLE: Dictionary = {
	"tower": ["kitchen", "R4", "curse_clatter"],
	"flicker": ["workshop", "R6", "curse_flicker"],
	"puddle": ["parents_bedroom", "R8", "curse_claret"],
	"tea_party": ["children_bedroom", "R10", "curse_doll"],
	"screen": ["children_bedroom", "R10", "curse_static"],
	"wake": ["dining_room", "R3", "curse_shroud"],
	"heads_turn": ["dining_room", "R3", "curse_stillness"],
	"tricycle": ["hall", "R2", "curse_bell"],
	"girl": ["hall", "R2", "curse_mourning"],
}
## Anomalies whose visual is built in sprint 004 so far (S4-04 tower, S4-05 flicker).
const ENABLED: Array[String] = ["tower", "flicker", "tea_party", "puddle", "screen"]
const NPCS: Array[String] = ["daughter", "father", "grandma", "grandpa", "mother", "son"]


func _rows() -> Array:
	return JsonData.read(AnomalySystem.PATH)["anomalies"]


func _hide_ids(room_id: String) -> Array[String]:
	var out: Array[String] = []
	for piece: Dictionary in JsonData.read("res://assets/data/house/furniture.json")["rooms"].get(room_id, []):
		if piece.has("hide_id"):
			out.append(String(piece["hide_id"]))
	return out


## activity id -> room, over every schedule.
func _activities() -> Dictionary:
	var out: Dictionary = {}
	for npc: String in NPCS:
		for a: Dictionary in JsonData.read("res://assets/data/schedules/%s.json" % npc)["activities"]:
			out[String(a["id"])] = String(a.get("room", ""))
	return out


func test_the_nine_anomalies_have_their_room_knot_and_curse() -> void:
	var seen: Dictionary = {}
	for row: Dictionary in _rows():
		var id: String = String(row["id"])
		assert_bool(TABLE.has(id)).override_failure_message("unexpected anomaly " + id).is_true()
		assert_array([row["room"], row["knot"], row["curse"]]).is_equal(TABLE[id])
		seen[id] = true
	assert_int(seen.size()).is_equal(TABLE.size())


func test_every_curse_is_a_curse_item_in_the_loot_data() -> void:
	var items: Dictionary = JsonData.read(GhostLoot.LOOT_PATH)["items"]
	for row: Dictionary in _rows():
		assert_str(String(items.get(String(row["curse"]), {}).get("kind", ""))).is_equal("curse")


func test_every_knot_is_a_roots_node() -> void:
	var ids: Array = []
	for n: Dictionary in JsonData.read(CraftingProgression.PROGRESSION_PATH)["nodes"]:
		ids.append(String(n["id"]))
	for row: Dictionary in _rows():
		assert_array(ids).contains([row["knot"]])


func test_curses_go_on_the_rooms_own_hiding_spots() -> void:
	for row: Dictionary in _rows():
		var spots: Array = row["hide_ids"]
		assert_bool(spots.is_empty()).is_false()
		for spot: Variant in spots:
			assert_array(_hide_ids(String(row["room"]))).override_failure_message("%s: %s" % [row["id"], spot]).contains([spot])


func test_conditions_name_real_family_members_and_activities_in_the_room() -> void:
	var activities: Dictionary = _activities()
	for row: Dictionary in _rows():
		var cond: Dictionary = row["condition"]
		for npc: Variant in cond.get("npcs", []):
			assert_array(NPCS).contains([npc])
		for a: Variant in cond.get("activities", []):
			assert_str(String(activities.get(String(a), "?"))).override_failure_message("%s: %s" % [row["id"], a]).is_equal(String(row["room"]))
		assert_array(["any", "all"]).contains([cond.get("require", "any")])


## condition.objects names real house objects of the anomaly's room and one of their states; the
## screen needs the son's computer working (user decision 2026-12-05).
func test_object_conditions_name_real_objects_and_states_in_the_room() -> void:
	var objects: Dictionary = {}
	for o: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["objects"]:
		objects[String(o["id"])] = o
	for row: Dictionary in _rows():
		var need: Dictionary = (row["condition"] as Dictionary).get("objects", {})
		for id: Variant in need:
			var obj: Dictionary = objects.get(String(id), {})
			assert_str(String(obj.get("room", ""))).override_failure_message("%s: %s" % [row["id"], id]).is_equal(String(row["room"]))
			assert_array(obj.get("states", [])).override_failure_message("%s: %s" % [row["id"], id]).contains([need[id]])
		if String(row["id"]) == "screen":
			assert_dict(need).is_equal({"computer": "working"})


func test_casts_take_four_to_eight_minutes_and_hits_follow_the_design() -> void:
	for row: Dictionary in _rows():
		assert_float(float(row["cast_minutes"])).is_between(4.0, 8.0)
		var several: int = 8 if String(row["id"]) == "wake" else 10
		assert_int(int(row["hit_each"])).is_equal(several)
		if String(row["id"]) not in ["wake", "puddle"]:
			assert_int(int(row["hit"])).is_equal(15)


func test_only_the_built_anomalies_are_enabled() -> void:
	for row: Dictionary in _rows():
		assert_bool(bool(row["enabled"])).override_failure_message(String(row["id"])).is_equal(ENABLED.has(String(row["id"])))


func test_placing_costs_twenty_before_room_bonds() -> void:
	assert_float(float(JsonData.read(AnomalySystem.PATH)["place_energy"])).is_equal(20.0)


func test_every_refusal_reason_has_a_string() -> void:
	var text: String = FileAccess.get_file_as_string("res://assets/i18n/strings.csv")
	for key: String in [AnomalySystem.REFUSED_UNKNOWN, AnomalySystem.REFUSED_NOT_HELD, AnomalySystem.REFUSED_DISABLED,
			AnomalySystem.REFUSED_KNOT, AnomalySystem.REFUSED_BUSY, AnomalySystem.REFUSED_ROOM, AnomalySystem.REFUSED_SPOT,
			AnomalySystem.REFUSED_FIRED, AnomalySystem.REFUSED_ABSENT, AnomalySystem.REFUSED_ACTIVITY,
			AnomalySystem.REFUSED_SOMEONE, AnomalySystem.REFUSED_ENERGY, AnomalySystem.REFUSED_OBJECT, "REASON_anomaly",
			"LOG_CURSE_REFUNDED"]:
		assert_bool(text.contains("\n%s," % key)).override_failure_message(key).is_true()


func test_every_anomaly_says_what_its_curse_needs() -> void:
	var text: String = FileAccess.get_file_as_string("res://assets/i18n/strings.csv")
	for row: Dictionary in _rows():
		var key: String = "CURSE_NEEDS_" + String(row["id"])
		assert_bool(text.contains("\n%s," % key)).override_failure_message(key).is_true()


func test_the_built_anomalies_make_their_targets_flee_to_a_real_room() -> void:
	# Rule 7 (user feedback 2026-12-05): the targets stop and leave the room until the anomaly ends.
	var house: HouseState = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	for row: Dictionary in _rows():
		if not ENABLED.has(String(row["id"])):
			continue
		var reaction: Dictionary = row.get("reaction", {})
		var id: String = String(row["id"])
		assert_bool(bool(reaction.get("flee", false))).override_failure_message(id).is_true()
		for key: String in ["delay_minutes", "max_fright_minutes"]:
			var value: Variant = reaction.get(key, -1)
			if typeof(value) == TYPE_STRING:
				assert_str(String(value)).override_failure_message(id).is_equal("until_visual_end")
				assert_int(int((row["visual"] as Dictionary).get("hold_minutes", 0))).override_failure_message(id).is_greater(0)
			else:
				assert_int(int(value)).override_failure_message(id).is_greater_equal(0)
		# the avoid time is counted from the anomaly's end (user decision 2026-12-05): a number
		assert_int(int(reaction.get("avoid_minutes", 0))).override_failure_message(id).is_greater(0)
		var after: Dictionary = row.get("aftermath", {})
		for key: String in ["lamps_off", "dirty", "windows_open"]:
			assert_bool(bool(after.get(key, false))).override_failure_message(id + " " + key).is_true()
		var refuge: String = String(reaction.get("refuge", ""))
		if not refuge.is_empty():
			assert_bool(house.rooms.has(refuge)).override_failure_message(id).is_true()
		else:
			assert_bool(house.find_path(String(row["room"]), "hall").is_empty()).override_failure_message(id).is_false()


func test_the_lamp_flicker_respects_the_photosensitivity_cap() -> void:
	var cfg: Dictionary = JsonData.read(AnomalySystem.PATH).get("lamp_flicker", {})
	assert_int(int(cfg.get("max_flashes_per_second", 99))).is_less_equal(3)
	var lamps := AnomalyLamps.new(cfg)
	assert_float(lamps.segment_seconds(false)).is_greater_equal(1.0 / 6.0)
	assert_float(lamps.segment_seconds(true)).is_greater(lamps.segment_seconds(false))
