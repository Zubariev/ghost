## The puddle's look and timing (sprint 004, S4-06; design/anomalies.md R8): the pool spreads over
## real seconds (eased, slower with reduced motion), stays inside the room's floor, keeps its colours
## dark wine-red with a faint ghost-cyan rim, is drawn in the floor pass, frightens the parents for
## the whole anomaly, releases the logic when it has dried, and leaves a stain until the room is
## cleaned. Time is injected: real seconds and game minutes.
extends GdUnitTestSuite

const BED := Vector2(0.52, 0.2444)
const RUG := Vector2(0.52, 0.6667)
const ROOM_M := Vector2(4.5, 4.5)
const PARENTS: Array[String] = ["father", "mother"]


func _cfg() -> Dictionary:
	return {"hold_minutes": 25, "spread_seconds": 8.0, "fade_seconds": 2.5, "origin_offset_uv": [0.07, 0.13],
		"reach": 0.55, "start_m": 0.12, "max_m": 0.85, "stretch": 0.35, "edge": 0.06, "points": 40,
		"wobble": [[3, 0.09, 0.4], [5, 0.06, 1.7], [8, 0.03, 2.9]], "dark_mix": 0.62, "edge_mix": 0.42,
		"body_alpha": 0.88, "gloss_alpha": 0.22, "rim_alpha": 0.35, "stain_alpha": 0.4,
		"reduced": {"spread_seconds": 14.0}}


func _fired(now_s: float = 10.0, minute: int = 1380) -> AnomalyPuddle:
	var puddle := AnomalyPuddle.new(_cfg())
	puddle.start(now_s, minute, PARENTS)
	return puddle


func _bounds(shape: PackedVector2Array) -> Rect2:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p: Vector2 in shape:
		box = box.expand(p)
	return box


func test_nothing_before_firing() -> void:
	var puddle := AnomalyPuddle.new(_cfg())
	assert_bool(puddle.is_up()).is_false()
	assert_float(puddle.spread(5.0, false)).is_equal(0.0)
	assert_bool(puddle.is_frightened("father")).is_false()
	assert_bool(puddle.shows_stain(true)).is_false()


func test_spreads_eased_over_spread_seconds() -> void:
	var puddle := _fired()
	assert_float(puddle.spread(10.0, false)).is_equal(0.0)
	var half: float = puddle.spread(14.0, false)
	assert_float(half).is_between(0.3, 0.7)
	assert_float(puddle.spread(11.0, false)).is_less(0.125)   # eased: slow at the start
	assert_float(puddle.spread(18.0, false)).is_equal(1.0)


func test_reduced_motion_spreads_slower() -> void:
	var puddle := _fired()
	assert_float(puddle.spread(14.0, true)).is_less(puddle.spread(14.0, false))
	assert_float(puddle.spread(24.0, true)).is_equal(1.0)


func test_the_pool_grows_and_creeps_toward_the_rug() -> void:
	var puddle := _fired()
	var small: Rect2 = _bounds(puddle.outline(0.0, puddle.origin(BED), RUG, ROOM_M))
	var big: Rect2 = _bounds(puddle.outline(1.0, puddle.origin(BED), RUG, ROOM_M))
	assert_float(big.get_area()).is_greater(small.get_area() * 20.0)
	assert_float(big.get_center().y).is_greater(small.get_center().y)   # toward the rug (further down the floor)
	assert_bool(small.has_point(puddle.origin(BED))).is_true()   # starts beside the bed


func test_the_pool_stays_inside_the_room_floor() -> void:
	var puddle := _fired()
	for s: float in [0.0, 0.5, 1.0]:
		for from: Vector2 in [puddle.origin(BED), Vector2(0.02, 0.98), Vector2(0.99, 0.01)]:
			for p: Vector2 in puddle.outline(s, from, RUG, Vector2(2.0, 2.0)):
				assert_bool(p.x >= 0.0599 and p.x <= 0.9401 and p.y >= 0.0599 and p.y <= 0.9401).override_failure_message(str(p)).is_true()   # Vector2 is 32-bit


func test_the_edge_is_organic_not_a_circle() -> void:
	var puddle := _fired()
	var shape: PackedVector2Array = puddle.outline(1.0, Vector2(0.5, 0.5), Vector2(0.5, 0.5), ROOM_M)
	var dists: Array[float] = []
	for p: Vector2 in shape:
		dists.append(((p - Vector2(0.5, 0.5)) * ROOM_M).length())
	assert_float(dists.max() / dists.min()).is_greater(1.25)


func test_colours_dark_wine_red_with_a_faint_cyan_rim() -> void:
	var c: Dictionary = AnomalyPuddle.new(_cfg()).colors(1.0)
	for key: String in ["edge", "core"]:
		var col: Color = c[key]
		assert_bool(col.r > col.g and col.r > col.b).override_failure_message(key + " red-dominant").is_true()
		assert_float(col.v).is_less(0.55)   # dark
		assert_float(col.a).is_less_equal(0.9)
	assert_float((c["core"] as Color).v).is_less((c["edge"] as Color).v)   # darker in the middle
	var rim: Color = c["rim"]
	assert_bool(rim.b > rim.r).is_true()   # ghost cyan
	assert_float(rim.a).is_less_equal(0.5)
	assert_float((c["gloss"] as Color).a).is_less_equal(0.3)


func test_a_dry_stain_is_dull_and_fainter() -> void:
	var puddle := AnomalyPuddle.new(_cfg())
	var dry: Dictionary = puddle.colors(0.0)
	assert_float((dry["rim"] as Color).a).is_equal(0.0)
	assert_float((dry["gloss"] as Color).a).is_equal(0.0)
	assert_float((dry["edge"] as Color).a).is_less((puddle.colors(1.0)["edge"] as Color).a)


func test_drawn_in_the_floor_pass() -> void:
	# over the rugs (flat furniture: -10000) and a stairwell, under the sight cones (-9000) and anything standing
	assert_float(AnomalyPuddle.SORT_Y).is_greater(RoomStage.WELL_SORT_Y)
	assert_float(AnomalyPuddle.SORT_Y).is_less(-9000.0)
	assert_array(AnomalyPuddle.new(_cfg()).items("parents_bedroom")).is_empty()   # no stage: nothing


func test_parents_terrified_until_it_dries_then_a_stain() -> void:
	var puddle := _fired(10.0, 1380)
	assert_bool(puddle.is_frightened("father")).is_true()
	assert_bool(puddle.is_frightened("mother")).is_true()
	assert_bool(puddle.is_frightened("son")).is_false()
	assert_float(puddle.wetness(200.0, 1404)).is_equal(1.0)
	assert_float(puddle.wetness(300.0, 1405)).is_equal(1.0)   # starts drying when first seen at the end
	assert_float(puddle.wetness(301.25, 1405)).is_equal_approx(0.5, 0.001)
	assert_float(puddle.wetness(302.6, 1406)).is_equal(0.0)
	assert_bool(puddle.is_up()).is_false()
	assert_bool(puddle.is_frightened("father")).is_false()
	assert_float(puddle.spread(400.0, false)).is_equal(1.0)   # the stain keeps the full size
	assert_bool(puddle.shows_stain(true)).is_true()
	assert_bool(puddle.shows_stain(false)).is_false()   # cleaned: gone
	assert_bool(puddle.shows_stain(true)).is_false()   # and stays gone


func test_seen_long_after_the_end_it_has_dried() -> void:
	var puddle := _fired(10.0, 1380)
	assert_float(puddle.wetness(900.0, 1500)).is_equal(0.0)
	assert_bool(puddle.shows_stain(true)).is_true()


func test_release_tells_the_logic_only_once_dried() -> void:
	var puddle := _fired(10.0, 1380)
	assert_bool(puddle.release_if_ended(100.0, 1400)).is_true()
	assert_bool(puddle.release_if_ended(100.0, 1405)).is_true()
	assert_bool(puddle.release_if_ended(103.0, 1405)).is_false()
	assert_bool(puddle.release_if_ended(104.0, 1406)).is_false()   # once


func test_clock_going_back_forgets_it() -> void:
	var puddle := _fired(10.0, 1380)
	assert_float(puddle.wetness(11.0, 1379)).is_equal(0.0)
	assert_bool(puddle.is_up()).is_false()
	assert_bool(puddle.shows_stain(true)).is_false()


# --- user feedback 2026-12-05: the sleepers wake at once; the pool reads as liquid ---------------

func test_a_frightened_sleeper_is_never_drawn_in_the_sleep_pose_while_it_is_up() -> void:
	var puddle := AnomalyPuddle.new(_visual_cfg())
	var bed := Vector2(0.5, 0.3)
	var room := Vector2(4.0, 4.0)
	var asleep: Dictionary = {"uv": bed, "pose": "sleep", "facing": Vector2(0, 1)}
	assert_str(String(puddle.shown(asleep, "father", bed, room)["pose"])).is_equal("sleep")   # before firing: asleep
	puddle.start(1.0, 22 * 60, ["father", "mother"] as Array[String])
	for npc: String in ["father", "mother"]:
		var shown: Dictionary = puddle.shown(asleep, npc, bed, room)
		assert_str(String(shown["pose"])).override_failure_message(npc).is_equal("stand")
		assert_str(String(shown["marker"])).is_equal("!")
		assert_float((shown["uv"] as Vector2).y).is_greater(bed.y)   # beside the bed, out of it, nearer the camera
	var f: Vector2 = puddle.shown(asleep, "father", bed, room)["uv"]
	var m: Vector2 = puddle.shown(asleep, "mother", bed, room)["uv"]
	assert_bool(f.x < bed.x and m.x > bed.x).is_true()   # each on their own side
	# a later walker pose (the walk to a spot) is overridden too: standing by the bed the whole time
	assert_str(String(puddle.shown({"uv": Vector2(0.7, 0.7), "pose": "walk", "facing": Vector2(1, 0)}, "mother", bed, room)["pose"])).is_equal("stand")
	assert_str(String(puddle.shown(asleep, "grandma", bed, room)["pose"])).is_equal("sleep")   # not a target
	puddle.wetness(100.0, puddle.end_minute() + 5)   # dried: released
	assert_str(String(puddle.shown(asleep, "father", bed, room)["pose"])).is_equal("sleep")


func test_the_pool_has_liquid_depth_gloss_and_specular_dots_while_wet() -> void:
	var puddle := AnomalyPuddle.new(_visual_cfg())
	var lk: Dictionary = puddle.look(1.0, 0.5, 3.0, false)
	var layers: Array = lk["layers"]
	assert_int(layers.size()).is_greater_equal(4)
	var rim: Color = layers[0][1]
	var body: Color = layers[1][1]
	var deepest: Color = layers[layers.size() - 1][1]
	assert_float(rim.get_luminance()).is_less(body.get_luminance())   # darker at the rim
	assert_float(deepest.get_luminance()).is_less(body.get_luminance())   # a darker core
	for i: int in range(1, layers.size()):
		assert_float(float(layers[i][0])).is_less(float(layers[i - 1][0]))   # inward
	assert_float(float(lk["feather"][0])).is_greater(1.0)   # a soft edge beyond the rim
	assert_float((lk["feather"][1] as Color).a).is_less(rim.a)
	assert_float((lk["streak"] as Color).a).is_greater(0.0)
	assert_int((lk["dots"] as Array).size()).is_greater_equal(3)
	assert_float((lk["spec"] as Color).a).is_greater(0.0)
	# the palette: terracotta darkened toward charcoal; the highlights ghost cyan
	assert_float(body.r).is_greater(body.b)
	assert_float((lk["streak"] as Color).b).is_greater((lk["streak"] as Color).r)
	# dry: no gloss, no dots, no ripple
	var dry: Dictionary = puddle.look(0.0, 1.0, 3.0, false)
	assert_int((dry["dots"] as Array).size()).is_equal(0)
	assert_float((dry["streak"] as Color).a).is_equal(0.0)


func test_a_subtle_ripple_only_while_it_spreads_and_never_with_reduced_motion() -> void:
	var puddle := AnomalyPuddle.new(_visual_cfg())
	var spreading: Array = puddle.look(1.0, 0.4, 2.0, false)["ripples"]
	assert_int(spreading.size()).is_greater(0)
	for r: Array in spreading:
		assert_float(float(r[1])).is_between(0.0, 0.3)   # subtle
	assert_int((puddle.look(1.0, 0.4, 2.0, true)["ripples"] as Array).size()).is_equal(0)
	assert_int((puddle.look(1.0, 1.0, 2.0, false)["ripples"] as Array).size()).is_equal(0)


## The shipped visual numbers (anomalies.json → puddle → visual).
static func _visual_cfg() -> Dictionary:
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == AnomalyPuddle.ID:
			return a["visual"]
	return {}
