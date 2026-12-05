## The tea party (sprint 004; design/anomalies.md R10, easter egg in behaviour only): the doll's
## sequence (sits still, the head snaps round, three jerks down off the lid, the tea set, a stiff
## stepped walk from the toy box to stop in front of the girl inside the floor, the cup held out,
## the head tilting in snaps, back on the lid), the reduced-motion set (slower, no snaps), the sort
## key (on the floor by its feet like a person), and with the shipped data: the condition (the
## daughter playing dolls in her bedroom; works now or refused), the girl terrified for the whole
## anomaly, then the aftermath and her flight. Time injected.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const FIRED: float = 10.0
const HOME := Vector2(0.5, 0.0778)   # the children's bedroom toy box (furniture.json)
const GIRL := Vector2(0.62, 0.6)
const SAMPLE: float = 0.01
const TOY_BOX: String = "hide_children_bedroom_toy_box_4"
const CURSE: String = "curse_doll"
const DOLLS_MORNING: int = 8 * 60 + 5


static func _row() -> Dictionary:
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == AnomalyDoll.ID:
			return a
	return {}


func _fired(reduced_cfg: bool = false) -> AnomalyDoll:
	var doll := AnomalyDoll.new(_row().get("visual", {}))
	doll.start(FIRED, ["daughter"] as Array[String], HOME, GIRL)
	return doll


## Seconds from firing to the start of phase [param name].
func _at(doll: AnomalyDoll, name: String, reduced: bool) -> float:
	var t: float = FIRED
	var d: Array[float] = doll.durations(reduced)
	for i: int in AnomalyDoll.PHASES.size():
		if AnomalyDoll.PHASES[i] == name:
			return t
		t += d[i]
	return -1.0


func test_the_doll_sits_still_until_its_head_snaps_round() -> void:
	var doll := _fired()
	var turn: float = _at(doll, "turn", false)
	assert_float(doll.head_turn(turn - SAMPLE, false)).is_equal(0.0)
	assert_bool(bool(doll.pose(turn - SAMPLE, false)["seated"])).is_true()
	var snap: float = float(doll.timing(false)["turn_seconds"])
	assert_float(snap).is_less_equal(0.1)   # a snap, not a turn
	assert_float(doll.head_turn(turn + snap, false)).is_equal(1.0)
	var seen := {}
	var t: float = turn
	while t < turn + snap:   # never half way: it snaps
		seen[doll.head_turn(t, false)] = true
		t += SAMPLE * 0.1
	for v: float in seen.keys():
		assert_bool(v == 0.0 or v == 1.0).override_failure_message(str(v)).is_true()


func test_reduced_motion_turns_the_head_slowly_without_snaps() -> void:
	var doll := _fired()
	var turn: float = _at(doll, "turn", true)
	var secs: float = float(doll.timing(true)["turn_seconds"])
	assert_float(secs).is_greater_equal(1.0)
	var mid: float = doll.head_turn(turn + secs * 0.5, true)
	assert_float(mid).is_between(0.2, 0.8)
	assert_float(doll.sequence_seconds(true)).is_greater(doll.sequence_seconds(false))
	var offer: float = _at(doll, "offer", true)
	assert_float(absf(doll.head_tilt(offer + 0.1, true) - doll.head_tilt(offer + 0.1 + SAMPLE, true))).is_less(0.5)
	assert_float(float(doll.pose(_at(doll, "walk", true) + 0.5, true)["rock_deg"])).is_equal(0.0)


func test_the_walk_goes_from_the_toy_box_to_stop_in_front_of_the_girl_inside_the_floor() -> void:
	var doll := _fired()
	var start: Dictionary = doll.pose(_at(doll, "walk", false) + SAMPLE, false)
	assert_float((start["uv"] as Vector2).distance_to(doll.floor_start())).is_less(0.02)
	assert_float(doll.floor_start().distance_to(HOME)).is_less(0.1)
	var stop: Vector2 = doll.pose(_at(doll, "offer", false) + 0.5, false)["uv"]
	assert_float(stop.distance_to(GIRL)).is_less(0.12)
	assert_float(stop.y).is_greater(GIRL.y)   # in front of her: nearer the camera
	var t: float = _at(doll, "walk", false)
	var last: float = -1.0
	while t < _at(doll, "offer", false):
		var p: Dictionary = doll.pose(t, false)
		var uv: Vector2 = p["uv"]
		assert_bool(uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0).override_failure_message(str(uv)).is_true()
		var progress: float = uv.distance_to(doll.floor_start())
		assert_float(progress).is_greater_equal(last - 0.0001)   # never back
		last = progress
		t += SAMPLE
	var corner: AnomalyDoll = AnomalyDoll.new(_row()["visual"])
	corner.start(FIRED, ["daughter"] as Array[String], HOME, Vector2(0.02, 0.99))
	var edge: Vector2 = corner.stop_uv(Vector2(0.02, 0.99))
	assert_bool(edge.x > 0.0 and edge.y < 1.0).override_failure_message(str(edge)).is_true()


func test_the_walk_is_stiff_steps_with_dead_stops() -> void:
	var doll := _fired()
	var u: Array[float] = [0.0]
	var stalls: int = 0
	var x: float = 0.0
	var prev: float = doll.walk_progress(0.0, false)
	while x < 1.0:
		x += 0.002
		var now: float = doll.walk_progress(x, false)
		if absf(now - prev) < 1e-6:
			stalls += 1
		prev = now
	assert_int(stalls).is_greater(100)   # it stands still between lurches
	assert_float(doll.walk_progress(1.0, false)).is_equal_approx(1.0, 0.001)
	var rocks := {}
	var t: float = _at(doll, "walk", false)
	while t < _at(doll, "offer", false):
		rocks[signf(float(doll.pose(t, false)["rock_deg"]))] = true
		t += SAMPLE
	assert_bool(rocks.has(1.0) and rocks.has(-1.0)).is_true()   # side to side, step by step


func test_it_sets_the_tea_then_offers_a_cup_and_tilts_its_head_in_snaps() -> void:
	var doll := _fired()
	assert_int(int(doll.tea(_at(doll, "stand", false), false)["pieces"])).is_equal(0)
	assert_int(int(doll.tea(_at(doll, "walk", false) + SAMPLE, false)["pieces"])).is_equal(0)   # carried: set down by her
	assert_int(int(doll.tea(_at(doll, "set", false) + SAMPLE, false)["pieces"])).is_equal(1)
	assert_int(int(doll.tea(_at(doll, "offer", false) + SAMPLE, false)["pieces"])).is_equal(2)
	var offer: float = _at(doll, "offer", false)
	assert_bool(bool(doll.pose(offer + 0.1, false)["offer"])).is_true()
	var every: float = float(doll.timing(false)["tilt_every"])
	assert_float(doll.head_tilt(offer + 0.1, false)).is_equal(-doll.head_tilt(offer + every + 0.1, false))
	assert_float(absf(doll.head_tilt(offer + 0.1, false))).is_greater(5.0)


func test_at_the_end_the_doll_is_back_on_the_lid_and_the_tea_set_gone() -> void:
	for reduced: bool in [false, true]:
		var doll := _fired()
		var end: float = doll.end_s(reduced)
		var p: Dictionary = doll.pose(end + SAMPLE, reduced)
		assert_bool(bool(p["seated"])).is_true()
		assert_vector(p["uv"]).is_equal(HOME)
		assert_float(float(p["alpha"])).is_equal(1.0)
		assert_int(int(doll.tea(end + SAMPLE, reduced)["pieces"])).is_equal(0)
		assert_float(doll.head_turn(end + SAMPLE, reduced)).is_equal(0.0)


func test_the_girl_is_terrified_for_the_whole_anomaly_then_released() -> void:
	for reduced: bool in [false, true]:
		var doll := _fired()
		var t: float = FIRED
		while t < doll.end_s(reduced):
			assert_bool(doll.is_frightened("daughter", t, reduced)).override_failure_message("%s %s" % [t, reduced]).is_true()
			t += 0.05
		assert_bool(doll.is_frightened("daughter", doll.end_s(reduced) + SAMPLE, reduced)).is_false()
		assert_bool(doll.is_frightened("son", FIRED + 1.0, reduced)).is_false()
		assert_bool(doll.release_if_ended(doll.end_s(reduced) - SAMPLE, reduced)).is_true()
		assert_bool(doll.release_if_ended(doll.end_s(reduced) + SAMPLE, reduced)).is_false()


func test_on_the_floor_it_sorts_by_its_feet_like_a_person() -> void:
	var doll := _fired()
	var walking: Dictionary = doll.pose(_at(doll, "offer", false) + 0.5, false)
	assert_float(AnomalyDoll.sort_y(walking, HOME)).is_equal(RoomStage.person_sort_y(walking["uv"], false, INF))
	var seated: Dictionary = doll.pose(FIRED, false)
	assert_float(AnomalyDoll.sort_y(seated, HOME)).is_greater(RoomGeometry.to_screen(HOME).y)   # in front of the box
	assert_float(AnomalyDoll.sort_y(seated, HOME)).is_less(RoomGeometry.to_screen(HOME).y + 1.0)


# --- with the shipped data: condition, refusal, fright, aftermath, flight ---------------------

func _girl_house() -> HouseState:
	return HouseState.from_dict({"rooms": [
		{"id": "children_bedroom", "name": "Children", "has_window": true}, {"id": "upper_corridor", "name": "Corridor"},
		{"id": "kitchen", "name": "Kitchen"},
	], "doors": [{"a": "children_bedroom", "b": "upper_corridor", "walk_minutes": 2}],
	"objects": [
		{"id": "lamp_children_bedroom", "kind": "lamp", "condition_state": "lit", "room": "children_bedroom",
			"states": ["lit", "out"], "state": "lit", "repair": {"broken": "out", "fixed": "lit", "role": "repair", "work_minutes": 10}},
		{"id": "window_children_bedroom", "kind": "window", "condition_state": "open", "room": "children_bedroom",
			"states": ["closed", "open"], "state": "closed", "repair": {"broken": "open", "fixed": "closed", "role": "clean", "work_minutes": 5}},
	]})


func _girl_routines(h: HouseState) -> Array[NpcRoutine]:
	var s := Schedule.from_dict({"npc_id": "daughter", "name": "daughter", "start_room": "children_bedroom", "activities": [
		{"id": "daughter_dolls_morning", "start": "08:00", "end": "08:45", "kind": "span", "room": "children_bedroom"},
		{"id": "daughter_drawing", "start": "08:45", "end": "10:00", "kind": "span", "room": "children_bedroom"}]})
	var out: Array[NpcRoutine] = [NpcRoutine.new(s, h, 15)]
	return out


func _system(h: HouseState, rs: Array[NpcRoutine]) -> AnomalySystem:
	var config: Dictionary = F.config()
	config["anomalies"] = [_row()]
	var l := GhostLoot.new({"inventory_slots": 10, "items": {CURSE: {"kind": "curse"}}, "spots": {}})
	l.add(CURSE, 1)
	var sys := AnomalySystem.new(config, h, rs, F.morale(h, rs), F.energy(), l)
	sys.owned_knots.assign(["R10"])
	sys.dawn_minute = F.DAWN
	return sys


func test_works_while_she_plays_dolls_else_it_is_refused() -> void:
	var h := _girl_house()
	var rs := _girl_routines(h)
	var sys := _system(h, rs)
	assert_bool(sys.is_enabled(AnomalyDoll.ID)).is_true()
	F.put(rs[0], "children_bedroom", "daughter_drawing")
	assert_str(sys.can_place(CURSE, "children_bedroom", TOY_BOX)).is_equal(AnomalySystem.REFUSED_ACTIVITY)
	F.put(rs[0], "upper_corridor", "daughter_drawing")
	assert_str(sys.can_place(CURSE, "children_bedroom", TOY_BOX)).is_equal(AnomalySystem.REFUSED_ABSENT)
	F.put(rs[0], "children_bedroom", "daughter_dolls_morning")
	assert_str(sys.can_place(CURSE, "children_bedroom", TOY_BOX)).is_empty()
	assert_str(sys.can_place(CURSE, "kitchen", TOY_BOX)).is_equal(AnomalySystem.REFUSED_ROOM)


func test_fired_she_stays_terrified_until_the_view_ends_it_then_flees_to_a_dark_messy_room_left_behind() -> void:
	var h := _girl_house()
	var rs := _girl_routines(h)
	var sys := _system(h, rs)
	F.put(rs[0], "children_bedroom", "daughter_dolls_morning")
	sys.set_fright_view(AnomalyDoll.ID, true)
	var doll := AnomalyDoll.new(_row()["visual"])
	doll.system = sys
	assert_str(sys.place(CURSE, "children_bedroom", TOY_BOX)).is_empty()
	sys.update(float(_row()["cast_minutes"]))
	sys.on_minute(DOLLS_MORNING + int(_row()["cast_minutes"]))
	assert_bool(sys.has_fired_today(AnomalyDoll.ID)).is_true()
	doll.start(FIRED, ["daughter"] as Array[String], HOME, GIRL)
	assert_bool(rs[0].is_frightened()).is_true()
	assert_str(h.get_object_state("lamp_children_bedroom")).is_equal("lit")
	assert_bool(doll.release_if_ended(doll.end_s(false) - SAMPLE, false)).is_true()
	assert_bool(rs[0].is_frightened()).is_true()   # still frozen until the end
	doll.release_if_ended(doll.end_s(false) + SAMPLE, false)
	assert_bool(rs[0].is_frightened()).is_false()
	rs[0].step(DOLLS_MORNING + 12)   # her next minute: she runs
	assert_bool(rs[0].is_fleeing()).is_true()
	assert_str(rs[0].avoided_room()).is_equal("children_bedroom")
	assert_str(h.get_object_state("lamp_children_bedroom")).is_equal("out")
	assert_str(h.get_object_state("window_children_bedroom")).is_equal("open")


func test_in_the_return_it_is_back_on_the_lid_while_the_tea_set_fades() -> void:
	var doll := _fired()
	var back: float = _at(doll, "return", false)
	var secs: float = doll.durations(false)[6]
	var late: Dictionary = doll.pose(back + secs * 0.75, false)
	assert_bool(bool(late["seated"])).is_true()
	assert_vector(late["uv"]).is_equal(HOME)
	assert_float(float(doll.tea(back + secs * 0.5, false)["alpha"])).is_between(0.3, 0.7)


func test_reduced_motion_tilts_the_head_without_snaps() -> void:
	var doll := _fired()
	var offer: float = _at(doll, "offer", true)
	var secs: float = doll.durations(true)[5]
	var t: float = offer
	var prev: float = doll.head_tilt(t, true)
	var swung: float = 0.0
	while t < offer + secs - SAMPLE:
		t += SAMPLE
		var now: float = doll.head_tilt(t, true)
		assert_float(absf(now - prev)).override_failure_message("at %s" % t).is_less(0.5)
		swung = maxf(swung, absf(now))
		prev = now
	assert_float(swung).is_greater(1.0)   # it still sways, slowly


# --- user feedback 2026-12-05: a readable doll, beside her, the tea set by her -------------------

## Floor uv distance to screen px at the girl's depth (the room's depth scale).
static func _px(a: Vector2, b: Vector2) -> float:
	return RoomGeometry.to_screen(a).distance_to(RoomGeometry.to_screen(b))


func test_the_doll_is_about_forty_to_forty_five_percent_of_the_girls_height() -> void:
	var doll := _fired()
	var girl_m: float = CharacterRig.load_for("daughter").height_m
	var ratio: float = doll.height_m(girl_m) / girl_m
	assert_float(ratio).is_between(0.4, 0.45)
	# drawn in the same depth scale as her: the same share in screen px where she stands
	var ppm: float = RoomGeometry.ART_PX_PER_M * RoomGeometry.scale_at(GIRL.y)
	assert_float(doll.height_m(girl_m) * ppm).is_greater(girl_m * ppm * 0.4 - 0.001)


func test_it_offers_the_cup_right_beside_where_she_is_shown_and_faces_her() -> void:
	const NEAR_PX: float = 60.0
	for girl: Vector2 in [GIRL, Vector2(0.3, 0.75), Vector2(0.05, 0.7), Vector2(0.95, 0.5)]:
		var doll := AnomalyDoll.new(_row()["visual"])
		doll.start(FIRED, ["daughter"] as Array[String], HOME, girl)
		var stop: Vector2 = doll.pose(_at(doll, "offer", false) + 0.5, false)["uv"]
		assert_float(_px(stop, girl)).override_failure_message("%s -> %s" % [girl, stop]).is_less(NEAR_PX)
		assert_float(stop.y).is_greater(girl.y - 0.0001)   # in front of her or level: nearer the camera
		assert_float(float(doll.pose(_at(doll, "offer", false) + 0.5, false)["dir"])).is_equal(signf(girl.x - stop.x) if girl.x != stop.x else 1.0)


func test_the_tea_set_is_laid_by_her_next_to_the_offer_point_not_by_the_toy_box() -> void:
	const NEAR_PX: float = 50.0
	var doll := _fired()
	var stop: Vector2 = doll.pose(_at(doll, "offer", false) + 0.5, false)["uv"]
	assert_float(_px(doll.tea_uv(), stop)).is_less(NEAR_PX)
	assert_float(_px(doll.tea_uv(), GIRL)).is_less(_px(doll.tea_uv(), HOME))
	# laid down where it stands in front of her (the set phase), after the walk
	assert_float((doll.pose(_at(doll, "set", false) + SAMPLE, false)["uv"] as Vector2).distance_to(stop)).is_less(0.001)
	# on its far side from her: the cup is between neither of them and the set
	assert_float(signf(doll.tea_uv().x - stop.x)).is_equal(-doll.facing())
