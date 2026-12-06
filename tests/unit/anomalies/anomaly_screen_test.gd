## The woman in the screen (sprint 004, S4-08; design/anomalies.md R10, easter egg with homage
## limits): the sequence (static, a pale figure far inside the monitor coming closer until her head
## and shoulders fill it, pushing out through the glass to near life size and holding, withdrawing,
## the screen black), the figure clipped to the glass while inside, the emerged part within the
## data's reach and height, attached at the waist, never near the floor, scaled by depth like the
## family, a soft edge past the glass, sorted in front of the monitor and behind a nearer son, the
## hair swaying (still with reduced motion), no face ever drawn (the hair covers it), the static's photosensitivity
## cap and reduced motion (a steady grey, a slower approach), and with the shipped data: the desk is a
## hiding spot, the condition (the son at the computer; works now or refused), the son terrified for
## the whole anomaly, then the aftermath and his flight. Time injected.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const FIRED: float = 10.0
const SAMPLE: float = 0.01
## A screen rect at depth 1 for the clipping tests (the shipped glass, placed at a floor point).
const FOOT := Vector2(640.0, 500.0)
const DEPTH: float = 1.0
const EPS: float = 0.01
const DESK: String = "hide_children_bedroom_computer_desk"
const CURSE: String = "curse_static"
const PLAY_MORNING: int = 8 * 60 + 5
const COMPUTER: String = "computer"
## The family's seats in furniture.json: father, mother, grandma, grandpa, son, daughter.
const SON_SEAT: int = 4
## Where a person's head is, as a share of their height (as [AnomalyScreen] finds the son's head).
const HEAD_SHARE: float = 0.88

## The reasons of the refunds the system reported ([method _on_refunded]).
var _refunds: Array[String] = []


func after_test() -> void:
	RoomGeometry.set_room(RoomGeometry.FULL_SIZE_M)   # the bedroom tests set the real room
	_refunds.clear()


static func _row() -> Dictionary:
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == AnomalyScreen.ID:
			return a
	return {}


func _fired() -> AnomalyScreen:
	var screen := AnomalyScreen.new(_row().get("visual", {}))
	screen.start(FIRED, ["son"] as Array[String])
	return screen


## Regression (screen-test 2026-12-05: "Invalid polygon data, triangulation failed" from _draw_in and
## _draw_out): every shape the sequence hands to the canvas, inside the glass and leaning out, can be
## triangulated, at several room depths and in both motion settings.
func test_every_shape_drawn_can_be_triangulated() -> void:
	var screen := _fired()
	for reduced: bool in [false, true]:
		for depth: float in [0.55, 0.7, 0.85, 1.0, 1.2]:
			var rect: Rect2 = screen.screen_rect(FOOT, depth)
			var t: float = FIRED
			while t < FIRED + screen.sequence_seconds(reduced) + 0.5:
				var parts: Dictionary = screen.shapes(t, reduced, rect, depth)
				for side: String in ["in", "out"]:
					for s: Dictionary in parts[side]:
						var poly: PackedVector2Array = s["poly"]
						assert_bool(poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty()) \
							.override_failure_message("%s %s at %.2f s depth %.2f reduced=%s: %s" % [side, s["tag"], t - FIRED, depth, reduced, poly]).is_true()
				t += 0.05


func _at(screen: AnomalyScreen, name: String, reduced: bool) -> float:
	return FIRED + screen.phase_start(name, reduced)


func _rect(screen: AnomalyScreen) -> Rect2:
	return screen.screen_rect(FOOT, DEPTH)


func test_the_phases_run_in_order_static_approach_lean_withdraw_black() -> void:
	var screen := _fired()
	assert_str(String(screen.phase(FIRED - SAMPLE, false)["name"])).is_equal("rest")
	var last: float = -1.0
	for name: String in AnomalyScreen.PHASES:
		var start: float = _at(screen, name, false)
		assert_float(start).is_greater_equal(last)
		last = start
		assert_str(String(screen.phase(start + SAMPLE, false)["name"])).is_equal(name)
	assert_float(screen.end_s(false)).is_equal_approx(FIRED + screen.sequence_seconds(false), 0.0001)
	assert_str(String(screen.phase(screen.end_s(false) + SAMPLE, false)["name"])).is_equal("rest")
	assert_bool(screen.is_running(screen.end_s(false) - SAMPLE, false)).is_true()
	assert_bool(screen.is_running(screen.end_s(false) + SAMPLE, false)).is_false()


func test_the_screen_shows_static_then_her_then_goes_black() -> void:
	var screen := _fired()
	assert_str(screen.screen_fill(_at(screen, "wait", false) + SAMPLE, false)).is_equal("none")
	assert_str(screen.screen_fill(_at(screen, "static", false) + SAMPLE, false)).is_equal("static")
	assert_bool(bool(screen.figure(_at(screen, "static", false) + SAMPLE, false)["visible"])).is_false()
	assert_bool(bool(screen.figure(_at(screen, "approach", false) + SAMPLE, false)["visible"])).is_true()
	assert_str(screen.screen_fill(_at(screen, "black", false) + SAMPLE, false)).is_equal("black")
	assert_bool(bool(screen.figure(_at(screen, "black", false) + SAMPLE, false)["visible"])).is_false()
	assert_str(screen.screen_fill(screen.end_s(false) + SAMPLE, false)).is_equal("none")


func test_she_comes_closer_until_her_head_and_shoulders_fill_the_screen() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	var start: float = _at(screen, "approach", false)
	var secs: float = screen.durations(false)[AnomalyScreen.PHASES.find("approach")]
	var prev: float = 0.0
	var t: float = start + SAMPLE
	while t < start + secs:
		var size: float = float(screen.figure(t, false)["height_rects"])
		assert_float(size).is_greater_equal(prev - 0.0001)   # never backs away while approaching
		prev = size
		t += 0.1
	var far: Dictionary = screen.figure(start + SAMPLE, false)
	var near: Dictionary = screen.figure(start + secs - SAMPLE, false)
	assert_float(float(far["height_rects"])).is_less(1.0)   # small: standing far inside
	# near: her head is a large part of the glass (head and shoulders fill it)
	assert_float(float(screen.head_radius(near, rect)) * 2.0).is_greater(rect.size.y * 0.35)
	assert_float(float(near["out"])).is_equal(0.0)


func test_inside_the_glass_she_is_clipped_to_the_screen_rect() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	for name: String in ["approach", "lean", "withdraw"]:
		for k: float in [0.2, 0.5, 0.9]:
			var t: float = _at(screen, name, false) + screen.durations(false)[AnomalyScreen.PHASES.find(name)] * k
			var parts: Dictionary = screen.shapes(t, false, rect, DEPTH)
			assert_bool((parts["in"] as Array).is_empty()).override_failure_message("%s %s" % [name, k]).is_false()
			for shape: Dictionary in parts["in"]:
				for p: Vector2 in shape["poly"]:
					assert_bool(rect.grow(EPS).has_point(p)).override_failure_message("%s %s %s" % [name, k, p]).is_true()


func test_while_approaching_nothing_leaves_the_glass() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	var start: float = _at(screen, "approach", false)
	var secs: float = screen.durations(false)[AnomalyScreen.PHASES.find("approach")]
	for k: float in [0.1, 0.5, 0.99]:
		assert_bool((screen.shapes(start + secs * k, false, rect, DEPTH)["out"] as Array).is_empty()).is_true()


## The hold: she is fully out, arms reaching (the lean phase after the push).
func _hold(screen: AnomalyScreen, reduced: bool) -> float:
	return _at(screen, "lean", reduced) + screen.durations(reduced)[AnomalyScreen.PHASES.find("lean")] * 0.8


## User decision 2026-12-05 ("she comes out further"): at her full lean she is well out into the room
## — head, hair, upper body, both arms — yet within the data's reach and height from her waist at the
## glass, attached there (the skirt below her waist never leaves the glass), and nowhere near the floor
## (no crawling). She leans forward and down toward the son (user feedback 2026-12-05).
func test_at_her_full_lean_she_is_well_out_within_reach_and_height_and_never_near_the_floor() -> void:
	var screen := _fired()
	var em: Dictionary = screen.emerge()
	assert_float(float(em["reach_m"])).is_between(0.7, 1.0)
	assert_float(float(em["height_m"])).is_between(0.7, 0.9)
	for depth: float in [0.7, 0.85, 1.0]:
		var rect: Rect2 = screen.screen_rect(FOOT, depth)
		for toward: Vector2 in [Vector2.INF, rect.get_center() + Vector2(10.0, 40.0) * depth]:
			var t: float = _hold(screen, false)
			var fig: Dictionary = screen.figure(t, false)
			assert_float(float(fig["out"])).is_equal(1.0)
			var b: Dictionary = screen.body(fig, rect, depth, toward)
			var ppm: float = b["px_per_m"]
			assert_float(ppm).is_equal_approx(RoomGeometry.ART_PX_PER_M * depth, 0.001)   # life size, like the family
			var w: Vector2 = b["waist"]
			assert_bool(rect.has_point(w)).override_failure_message("waist %s off the glass %s" % [w, rect]).is_true()
			var reach: float = float(em["reach_m"]) * ppm
			for h: Vector2 in b["hands"]:
				assert_float(w.distance_to(h)).is_less_equal(reach + 0.07 * ppm)   # a hand's width either side
			assert_float(w.distance_to(b["target"])).is_greater(0.3 * ppm)   # really reaching out
			var parts: Dictionary = screen.shapes(t, false, rect, depth, toward)
			var tags: Dictionary = {}
			var farthest: float = 0.0
			for s: Dictionary in parts["out"]:
				tags[String(s["tag"])] = true
				for p: Vector2 in s["poly"]:
					farthest = maxf(farthest, w.distance_to(p))
					assert_float(w.y - p.y).is_less_equal(float(em["height_m"]) * ppm + EPS)
					assert_float(absf(p.x - w.x)).is_less_equal(reach + 0.1 * ppm)
					assert_float(p.y).override_failure_message("%s at %s: too near the floor" % [s["tag"], p]) \
						.is_less(float(b["floor_y"]) - float(em["floor_clear_m"]) * ppm * 0.9)
			assert_array(tags.keys()).contains(["gown", "arm", "hand", "hair"])
			assert_array(tags.keys()).not_contains(["skirt"])   # in the screen from the waist down
			assert_float(farthest).is_greater(0.45 * ppm)   # well out, not a few px


func test_her_hands_stop_near_the_son_not_on_him() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	var son: Vector2 = rect.get_center() + Vector2(6.0, 30.0)
	var b: Dictionary = screen.body(screen.figure(_hold(screen, false), false), rect, DEPTH, son)
	var gap: float = Vector2(b["target"]).distance_to(son)
	assert_float(gap).is_greater(0.05 * float(b["px_per_m"]))
	assert_float(gap).is_less(0.2 * float(b["px_per_m"]))


func test_the_emerged_figure_scales_with_depth_like_the_family() -> void:
	var screen := _fired()
	var fig: Dictionary = screen.figure(_hold(screen, false), false)
	var near: Dictionary = screen.body(fig, screen.screen_rect(FOOT, 1.0), 1.0)
	var far: Dictionary = screen.body(fig, screen.screen_rect(FOOT, 0.6), 0.6)
	var head_m: float = float(screen.emerge()["head_m"])
	assert_float(float(near["r"])).is_equal_approx(head_m * 0.5 * RoomGeometry.ART_PX_PER_M, 0.001)
	assert_float(float(far["r"]) / float(near["r"])).is_equal_approx(0.6, 0.001)
	var reach_near: float = Vector2(near["waist"]).distance_to(near["target"])
	var reach_far: float = Vector2(far["waist"]).distance_to(far["target"])
	assert_float(reach_far / reach_near).is_equal_approx(0.6, 0.001)


## The soft edge where she passes the glass: faint next to it, full strength beyond it.
func test_past_the_glass_she_fades_in_over_a_soft_edge() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	var parts: Dictionary = screen.shapes(_hold(screen, false), false, rect, DEPTH)
	var by_band: Dictionary = {}
	for s: Dictionary in parts["out"]:
		var band: int = int(s["band"])
		by_band[band] = maxf(float(by_band.get(band, 0.0)), (s["color"] as Color).a)
	assert_bool(by_band.has(0)).is_true()
	assert_bool(by_band.has(screen.bands())).is_true()
	assert_float(float(by_band[0])).is_less(float(by_band[screen.bands()]) * 0.6)
	assert_float(float(by_band[screen.bands()])).is_equal_approx(1.0, 0.001)


func test_she_pushes_out_holds_then_withdraws_into_the_screen() -> void:
	for reduced: bool in [false, true]:
		var screen := _fired()
		var rect := _rect(screen)
		var lean: float = screen.durations(reduced)[AnomalyScreen.PHASES.find("lean")]
		var push: float = float(screen.emerge()["push_share"])
		var start: float = _at(screen, "lean", reduced)
		var early: float = float(screen.figure(start + lean * push * 0.3, reduced)["out"])
		assert_float(early).is_greater(0.0)
		assert_float(early).is_less(1.0)
		var t: float = start + lean * push
		while t < start + lean - SAMPLE:   # holds at her full lean
			assert_float(float(screen.figure(t, reduced)["out"])).is_equal(1.0)
			t += 0.1
		var back: float = _at(screen, "withdraw", reduced) + screen.durations(reduced)[AnomalyScreen.PHASES.find("withdraw")] * 0.6
		assert_float(float(screen.figure(back, reduced)["out"])).is_equal(0.0)
		assert_bool((screen.shapes(back, reduced, rect, DEPTH)["out"] as Array).is_empty()).is_true()
		assert_bool((screen.shapes(back, reduced, rect, DEPTH)["in"] as Array).is_empty()).is_false()   # fading away inside
		assert_bool(bool(screen.figure(_at(screen, "black", reduced) + SAMPLE, reduced)["visible"])).is_false()


func test_her_hair_sways_as_she_holds_but_not_with_reduced_motion() -> void:
	var screen := _fired()
	var rect := _rect(screen)
	var lean: float = screen.durations(false)[AnomalyScreen.PHASES.find("lean")]
	var swing: float = 0.0
	for k: float in [0.6, 0.7, 0.8, 0.9]:
		swing = maxf(swing, absf(float(screen.figure(_at(screen, "lean", false) + lean * k, false)["sway"])))
	assert_float(swing).is_greater(0.001)
	assert_float(swing).is_less_equal(float(screen.emerge()["sway_m"]) + 0.0001)
	var rlean: float = screen.durations(true)[AnomalyScreen.PHASES.find("lean")]
	var hair_a: Array = _hair(screen.raw_shapes(screen.figure(_at(screen, "lean", true) + rlean * 0.6, true), rect))
	var hair_b: Array = _hair(screen.raw_shapes(screen.figure(_at(screen, "lean", true) + rlean * 0.9, true), rect))
	assert_array(hair_a).is_equal(hair_b)   # still: no sway jitter


static func _hair(raw: Array) -> Array:
	var out: Array = []
	for s: Dictionary in raw:
		if String(s["tag"]) == "hair":
			out.append(s["poly"])
	return out


func test_no_face_is_ever_drawn_her_hair_covers_it() -> void:
	var screen := _fired()
	for depth: float in [0.7, 1.0]:
		var rect: Rect2 = screen.screen_rect(FOOT, depth)
		var times: Array[float] = []
		for name: String in ["approach", "lean", "withdraw"]:
			for k: float in [0.1, 0.3, 0.6, 0.9]:
				times.append(_at(screen, name, false) + screen.durations(false)[AnomalyScreen.PHASES.find(name)] * k)
		for t: float in times:
			var fig: Dictionary = screen.figure(t, false)
			var raw: Array = screen.raw_shapes(fig, rect, depth)
			for shape: Dictionary in raw:
				assert_array(["face", "eye", "eyes", "mouth", "nose"]).not_contains([String(shape["tag"])])
			var hair: Array = _hair(raw)
			assert_bool(hair.is_empty()).is_false()
			var c: Vector2
			var r: float
			if String(fig["mode"]) == "emerged":
				var b: Dictionary = screen.body(fig, rect, depth)
				c = b["head"]
				r = b["r"]
			else:
				c = screen.head_centre(fig, rect)
				r = screen.head_radius(fig, rect)
			for i: int in 24:   # the whole head: rings round its centre, out to its edge
				for ring: float in [0.0, 0.45, 0.9, 1.0]:
					var p: Vector2 = c + Vector2.from_angle(TAU * i / 24.0) * r * ring
					var covered: bool = false
					for poly: PackedVector2Array in hair:
						covered = covered or Geometry2D.is_point_in_polygon(p, poly)
					assert_bool(covered).override_failure_message("%.2f s %s: face visible at %s" % [t - FIRED, fig["mode"], p]).is_true()


func test_the_static_changes_no_faster_than_the_flash_cap() -> void:
	var cap: float = float(_row()["visual"].get("max_flashes_per_second", 3))
	for cfg: Dictionary in [_row()["visual"], _fast_static()]:
		var screen := AnomalyScreen.new(cfg)
		screen.start(FIRED, ["son"] as Array[String])
		assert_float(screen.static_frame_seconds()).is_greater_equal(1.0 / (2.0 * cap) - 0.0001)
		var start: float = _at(screen, "static", false)
		var end: float = _at(screen, "approach", false) + screen.durations(false)[2]
		var changes: Array[float] = []
		var prev: int = screen.static_frame(start, false)
		var t: float = start
		while t < end:
			t += 0.002
			var now: int = screen.static_frame(t, false)
			if now != prev:
				changes.append(t)
			prev = now
		assert_int(changes.size()).is_greater(2)   # it does move
		for i: int in changes.size():
			var in_second: int = 0
			for c: float in changes:
				if c >= changes[i] and c < changes[i] + 1.0:
					in_second += 1
			assert_int(in_second).override_failure_message("%d changes in a second" % in_second).is_less_equal(int(2.0 * cap))


func _fast_static() -> Dictionary:
	var cfg: Dictionary = _row()["visual"].duplicate(true)
	cfg["static_frame_seconds"] = 0.02   # asks for a strobe: the cap must hold
	return cfg


func test_the_static_keeps_a_steady_brightness_no_flashing() -> void:
	var screen := _fired()
	var start: float = _at(screen, "static", false) + SAMPLE
	var lo: float = 1.0
	var hi: float = 0.0
	var t: float = start
	while t < start + screen.durations(false)[1]:
		var mean: float = screen.static_mean(t, false)
		lo = minf(lo, mean)
		hi = maxf(hi, mean)
		t += 0.05
	assert_float(hi - lo).is_less(0.12)


func test_reduced_motion_a_steady_grey_and_a_slower_approach() -> void:
	var screen := _fired()
	var start: float = _at(screen, "static", true)
	var first: int = screen.static_frame(start + SAMPLE, true)
	var t: float = start + SAMPLE
	while t < _at(screen, "black", true) - SAMPLE:
		assert_int(screen.static_frame(t, true)).is_equal(first)
		t += 0.05
	var approach: int = AnomalyScreen.PHASES.find("approach")
	assert_float(screen.durations(true)[approach]).is_greater(screen.durations(false)[approach])
	assert_float(screen.sequence_seconds(true)).is_greater(screen.sequence_seconds(false))


func test_the_son_is_terrified_for_the_whole_anomaly_then_released() -> void:
	for reduced: bool in [false, true]:
		var screen := _fired()
		var t: float = FIRED
		while t < screen.end_s(reduced):
			assert_bool(screen.is_frightened("son", t, reduced)).override_failure_message("%s %s" % [t, reduced]).is_true()
			t += 0.05
		assert_bool(screen.is_frightened("son", screen.end_s(reduced) + SAMPLE, reduced)).is_false()
		assert_bool(screen.is_frightened("daughter", FIRED + 1.0, reduced)).is_false()
		assert_bool(screen.release_if_ended(screen.end_s(reduced) - SAMPLE, reduced)).is_true()
		assert_bool(screen.release_if_ended(screen.end_s(reduced) + SAMPLE, reduced)).is_false()


func test_she_sorts_in_front_of_the_monitor_and_behind_a_nearer_son() -> void:
	var desk := Vector2(0.88, 0.5778)
	var keys: Array[float] = AnomalyScreen.sort_keys(desk)
	var desk_y: float = RoomGeometry.to_screen(desk).y
	assert_float(keys[0]).is_greater(desk_y)   # the glass over the desk
	assert_float(keys[1]).is_greater(keys[0])   # the emerged part in front of the monitor
	assert_float(keys[1]).is_less(RoomGeometry.to_screen(desk + Vector2(0.0, 0.02)).y)   # a son nearer the camera stays in front of her


# --- with the shipped data: the desk, condition, refusal, fright, aftermath, flight -------------

func test_the_computer_desk_is_a_hiding_spot_and_the_screens_only_spot() -> void:
	# User decision 2026-12-06: the desk may stand anywhere the prop editor puts it (no u/v pin);
	# there is exactly one, on the bedroom floor, still the son's computer and the screen's spot.
	var desks: Array = (JsonData.read("res://assets/data/house/furniture.json")["rooms"]["children_bedroom"] as Array) \
		.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "computer_desk")
	assert_int(desks.size()).is_equal(1)
	var piece: Dictionary = desks[0]
	assert_str(String(piece.get("hide_id", ""))).is_equal(DESK)
	assert_str(String(piece.get("object", ""))).is_equal("computer")   # still the son's computer
	assert_bool(bool(piece.get("decor", false))).is_false()
	var u: float = float(piece["u"])
	var v: float = float(piece["v"])
	assert_bool(u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0).override_failure_message("desk off the floor %s, %s" % [u, v]).is_true()
	assert_array(_row()["hide_ids"]).is_equal([DESK])
	assert_str(String(_row()["anchor"])).is_equal("computer_desk")
	assert_bool(bool(_row()["enabled"])).is_true()
	assert_str(String(_row()["visual"]["woman"]["sprite"])).is_equal("res://assets/art/props/anomaly/screen_woman.png")


func _son_house() -> HouseState:
	return HouseState.from_dict({"rooms": [
		{"id": "children_bedroom", "name": "Children", "has_window": true}, {"id": "upper_corridor", "name": "Corridor"},
		{"id": "kitchen", "name": "Kitchen"},
	], "doors": [{"a": "children_bedroom", "b": "upper_corridor", "walk_minutes": 2}],
	"objects": [
		{"id": "lamp_children_bedroom", "kind": "lamp", "condition_state": "lit", "room": "children_bedroom",
			"states": ["lit", "out"], "state": "lit", "repair": {"broken": "out", "fixed": "lit", "role": "repair", "work_minutes": 10}},
		{"id": "window_children_bedroom", "kind": "window", "condition_state": "open", "room": "children_bedroom",
			"states": ["closed", "open"], "state": "closed", "repair": {"broken": "open", "fixed": "closed", "role": "clean", "work_minutes": 5}},
		{"id": COMPUTER, "room": "children_bedroom", "states": ["working", "broken"], "state": "working",
			"repair": {"broken": "broken", "fixed": "working", "critical": true}},
	]})


func _son_routines(h: HouseState) -> Array[NpcRoutine]:
	var s := Schedule.from_dict({"npc_id": "son", "name": "son", "start_room": "children_bedroom", "activities": [
		{"id": "son_play_morning", "start": "08:00", "end": "08:30", "kind": "span", "room": "children_bedroom"},
		{"id": "son_reading", "start": "08:30", "end": "10:00", "kind": "span", "room": "children_bedroom"}]})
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


func test_works_while_the_son_is_at_the_computer_else_it_is_refused() -> void:
	var h := _son_house()
	var rs := _son_routines(h)
	var sys := _system(h, rs)
	assert_bool(sys.is_enabled(AnomalyScreen.ID)).is_true()
	F.put(rs[0], "children_bedroom", "son_reading")
	assert_str(sys.can_place(CURSE, "children_bedroom", DESK)).is_equal(AnomalySystem.REFUSED_ACTIVITY)
	F.put(rs[0], "upper_corridor", "son_reading")
	assert_str(sys.can_place(CURSE, "children_bedroom", DESK)).is_equal(AnomalySystem.REFUSED_ABSENT)
	F.put(rs[0], "children_bedroom", "son_play_morning")
	assert_str(sys.can_place(CURSE, "children_bedroom", DESK)).is_empty()   # on the desk he sits at
	assert_str(sys.can_place(CURSE, "children_bedroom", "hide_children_bedroom_toy_box_4")).is_equal(AnomalySystem.REFUSED_SPOT)
	assert_str(sys.can_place(CURSE, "kitchen", DESK)).is_equal(AnomalySystem.REFUSED_ROOM)


func test_fired_he_stays_terrified_until_the_view_ends_it_then_flees_from_a_dark_messy_room() -> void:
	var h := _son_house()
	var rs := _son_routines(h)
	var sys := _system(h, rs)
	F.put(rs[0], "children_bedroom", "son_play_morning")
	sys.set_fright_view(AnomalyScreen.ID, true)
	var screen := AnomalyScreen.new(_row()["visual"])
	screen.system = sys
	assert_str(sys.place(CURSE, "children_bedroom", DESK)).is_empty()
	sys.update(float(_row()["cast_minutes"]))
	sys.on_minute(PLAY_MORNING + int(_row()["cast_minutes"]))
	assert_bool(sys.has_fired_today(AnomalyScreen.ID)).is_true()
	screen.start(FIRED, ["son"] as Array[String])
	assert_bool(rs[0].is_frightened()).is_true()
	assert_str(h.get_object_state("lamp_children_bedroom")).is_equal("lit")
	assert_bool(screen.release_if_ended(screen.end_s(false) - SAMPLE, false)).is_true()
	assert_bool(rs[0].is_frightened()).is_true()   # still frozen until the end
	screen.release_if_ended(screen.end_s(false) + SAMPLE, false)
	assert_bool(rs[0].is_frightened()).is_false()
	rs[0].step(PLAY_MORNING + 12)   # his next minute: he runs
	assert_bool(rs[0].is_fleeing()).is_true()
	assert_str(rs[0].avoided_room()).is_equal("children_bedroom")
	assert_str(h.get_object_state("lamp_children_bedroom")).is_equal("out")
	assert_str(h.get_object_state("window_children_bedroom")).is_equal("open")
	# user 2026-12-05: the computer is BROKEN after it (real state: the father's repair task)
	assert_str(h.get_object_state(COMPUTER)).is_equal("broken")
	assert_array(TaskBoard.new(h, {}).tasks_for_role("repair").map(func(task: HouseTask) -> String: return task.key)) \
		.contains(["repair:" + COMPUTER])


# --- the son held in his fright until he runs (user feedback 2026-12-05, s04) ----------------------

## Where the room view has the son at his desk, sitting at the computer (his activity pose).
static func _seated() -> Dictionary:
	return {"uv": Vector2(0.88, 0.69), "pose": "sit", "facing": Vector2(0, -1)}


## s04: the moment the sequence ended he was drawn sitting reading comics (the walker's activity
## pose) until his flight began. He stays in the fright pose from the firing until he actually runs.
func test_the_son_stays_terrified_after_the_end_until_he_starts_running() -> void:
	for reduced: bool in [false, true]:
		var screen := _fired()
		var during: Dictionary = screen.shown(_seated(), "son", FIRED + 1.0, reduced, true)
		assert_str(String(during.get("marker", ""))).is_equal("!")
		var after: float = screen.end_s(reduced) + 1.0
		var held: Dictionary = screen.shown(_seated(), "son", after, reduced, true)
		assert_str(String(held.get("marker", ""))).override_failure_message("reduced=%s" % reduced).is_equal("!")
		assert_str(String(held["pose"])).is_equal("stand")   # never the activity pose
		assert_that(held["uv"]).is_equal(_seated()["uv"])   # where he was: no jump when he sets off
		var running: Dictionary = {"uv": Vector2(0.8, 0.7), "pose": "walk", "facing": Vector2(-1, 0)}
		assert_that(screen.shown(running, "son", after, reduced, true)).is_equal(running)   # his run shows as it is


func test_the_hold_ends_once_he_no_longer_keeps_out_and_never_touches_anyone_else() -> void:
	var screen := _fired()
	var after: float = screen.end_s(false) + 1.0
	assert_that(screen.shown(_seated(), "son", after, false, false)).is_equal(_seated())   # not fleeing it: as he is
	assert_that(screen.shown(_seated(), "daughter", FIRED + 1.0, false, true)).is_equal(_seated())
	assert_that(AnomalyScreen.new(_row()["visual"]).shown(_seated(), "son", after, false, true)).is_equal(_seated())   # never fired
	assert_that(screen.shown({}, "son", FIRED + 1.0, false, true)).is_equal({})


func _on_refunded(_anomaly_id: String, _hide_id: String, reason: String) -> void:
	_refunds.append(reason)


## User decision 2026-12-05: "one of the conditions is a repaired, WORKING computer" — the son at it
## is not enough; the refusal says what the curse needs.
func test_refused_while_the_computer_is_broken_even_with_the_son_at_it() -> void:
	var h := _son_house()
	var rs := _son_routines(h)
	var sys := _system(h, rs)
	F.put(rs[0], "children_bedroom", "son_play_morning")
	h.set_object_state(COMPUTER, &"broken")
	assert_str(sys.can_place(CURSE, "children_bedroom", DESK)).is_equal(AnomalySystem.REFUSED_OBJECT)
	assert_str(sys.condition_refusal(AnomalyScreen.ID)).is_equal(AnomalySystem.REFUSED_OBJECT)
	assert_array(sys.targets_now(AnomalyScreen.ID)).is_empty()
	assert_array(sys.valid_spots(CURSE, "children_bedroom")).is_empty()
	var text: String = CurseTargeting.refusal_text(sys, CURSE, AnomalySystem.REFUSED_OBJECT)
	assert_str(text).contains(TranslationServer.translate("CURSE_NEEDS_screen"))
	assert_str(text).not_contains("%s")
	h.set_object_state(COMPUTER, &"working")   # repaired: accepted
	assert_str(sys.can_place(CURSE, "children_bedroom", DESK)).is_empty()


## The computer breaks during the cast: at the cast's end the condition no longer holds, so like a
## son who walked away it does not fire and the curse and the energy come back, with the reason
## (a refund, not a fizzle: a fizzle is the ghost being spotted).
func test_the_cast_is_refunded_when_the_computer_breaks_mid_cast() -> void:
	var h := _son_house()
	var rs := _son_routines(h)
	var sys := _system(h, rs)
	F.put(rs[0], "children_bedroom", "son_play_morning")
	sys.cast_refunded.connect(_on_refunded)
	var energy_before: float = F.ENERGY_MAX
	assert_str(sys.place(CURSE, "children_bedroom", DESK)).is_empty()
	h.set_object_state(COMPUTER, &"broken")
	sys.update(float(_row()["cast_minutes"]))
	sys.on_minute(PLAY_MORNING + int(_row()["cast_minutes"]))
	assert_bool(sys.has_fired_today(AnomalyScreen.ID)).is_false()
	assert_bool(sys.is_active(AnomalyScreen.ID)).is_false()
	assert_array(_refunds).is_equal([AnomalySystem.REFUSED_OBJECT])
	assert_bool(sys.is_casting()).is_false()
	assert_bool(rs[0].is_frightened()).is_false()
	assert_float(sys._energy.value).is_equal_approx(energy_before, 0.001)
	assert_int(sys._loot.count(CURSE)).is_equal(1)


# --- in the real children's bedroom: her lean toward the son, inside the room --------------------

## The children's bedroom on screen (its real size), the desk and the son's seat at it from the data:
## {depth, rect (the glass), son (his head on screen), room (the room's inside on screen)}.
func _bedroom(screen: AnomalyScreen) -> Dictionary:
	var size: Array = []
	for room: Dictionary in JsonData.read("res://assets/data/house/rooms.json")["rooms"]:
		if String(room["id"]) == AnomalyScreen.ROOM:
			size = room["size_m"]
	RoomGeometry.set_room(Vector2(float(size[0]), float(size[1])))
	var furniture: Dictionary = JsonData.read("res://assets/data/house/furniture.json")
	var desk := Vector2.ZERO
	for piece: Dictionary in furniture["rooms"][AnomalyScreen.ROOM]:
		if String(piece["kind"]) == "computer_desk":
			desk = Vector2(float(piece["u"]), float(piece["v"]))
	var seat: Array = furniture["seats"][AnomalyScreen.ROOM][SON_SEAT]
	var son_uv := Vector2(float(seat[0]) / float(size[0]), float(seat[1]) / float(size[1]))
	var depth: float = RoomGeometry.scale_at(desk.y)
	var tall: float = float(_row()["visual"]["target_height_m"])
	return {"depth": depth, "rect": screen.screen_rect(RoomGeometry.to_screen(desk), depth),
		"son": RoomGeometry.project(son_uv, tall * HEAD_SHARE), "room": _room_inside(),
		"foot": RoomGeometry.to_screen(son_uv), "son_depth": RoomGeometry.scale_at(son_uv.y)}


## The room's inside on screen, from its corners: the walls' tops and the floor's front edge.
static func _room_inside() -> PackedVector2Array:
	return PackedVector2Array([RoomGeometry.FRONT_LEFT + Vector2(0, -RoomGeometry.SIDE_WALL_FRONT_HEIGHT),
		RoomGeometry.BACK_LEFT + Vector2(0, -RoomGeometry.BACK_WALL_HEIGHT),
		RoomGeometry.BACK_RIGHT + Vector2(0, -RoomGeometry.BACK_WALL_HEIGHT),
		RoomGeometry.FRONT_RIGHT + Vector2(0, -RoomGeometry.SIDE_WALL_FRONT_HEIGHT), RoomGeometry.FRONT_RIGHT, RoomGeometry.FRONT_LEFT])


## User feedback 2026-12-05 (s03: she rose up and to the right, over the wall): she leans OUT toward
## the son — forward and down, to the point beside his head (emerge.aside_m, the later s03 feedback) —
## not up the wall.
func test_she_leans_down_and_forward_toward_the_sons_head() -> void:
	var screen := _fired()
	var room: Dictionary = _bedroom(screen)
	var b: Dictionary = screen.body(screen.figure(_hold(screen, false), false), room["rect"], room["depth"], room["son"])
	var w: Vector2 = b["waist"]
	var lean: Vector2 = (Vector2(b["head"]) - w).normalized()
	var beside: Vector2 = Vector2(room["son"]) + Vector2(screen.emerge()["aside"]) * float(b["life_px_per_m"])
	var to_son: Vector2 = (beside - w).normalized()
	assert_float(lean.dot(to_son)).override_failure_message("lean %s, son at %s" % [lean, to_son]).is_greater(0.7)
	assert_float(lean.y).is_greater(0.0)   # down: toward the camera, not up the wall
	var shoulders: Array[Vector2] = b["shoulders"]
	var hands: Array[Vector2] = b["hands"]
	for i: int in 2:   # both arms reach out to him: each hand nearer his head than its shoulder, not on him
		assert_float(hands[i].distance_to(room["son"])).is_less(shoulders[i].distance_to(room["son"]))
		assert_float(hands[i].distance_to(room["son"])).is_greater(0.05 * float(b["px_per_m"]))
	assert_float(shoulders[0].distance_to(shoulders[1])).is_greater(0.2 * float(b["px_per_m"]))   # readable shoulders
	var free: Dictionary = screen.body(screen.figure(_hold(screen, false), false), room["rect"], room["depth"])
	assert_float((Vector2(free["head"]) - Vector2(free["waist"])).y).is_greater(0.0)   # without him too


## The son's body on screen, arms aside (his torso and head), at his seat in [param room]: the box
## a nearer son hides her with.
const SON_HALF_W_M: float = 0.22


func _son_box(room: Dictionary) -> Rect2:
	var foot: Vector2 = room["foot"]
	var ppm: float = RoomGeometry.ART_PX_PER_M * float(room["son_depth"])
	var tall: float = float(_row()["visual"]["target_height_m"]) * ppm
	return Rect2(foot.x - SON_HALF_W_M * ppm, foot.y - tall, 2.0 * SON_HALF_W_M * ppm, tall)


## The area of [param polys] left visible outside every polygon of [param covers].
static func _visible_area(polys: Array, covers: Array) -> float:
	var total: float = 0.0
	for shape: PackedVector2Array in polys:
		var poly: PackedVector2Array = shape.duplicate()
		if Geometry2D.is_polygon_clockwise(poly):   # outlines anticlockwise: the clipping's holes come back clockwise
			poly.reverse()
		var left: Array = [poly]
		for cover: PackedVector2Array in covers:
			var next: Array = []
			for piece: PackedVector2Array in left:
				next.append_array(Geometry2D.clip_polygons(piece, cover))
			left = next
		for piece: PackedVector2Array in left:
			total += _area(piece) * (-1.0 if Geometry2D.is_polygon_clockwise(piece) else 1.0)
	return total


static func _area(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	for i: int in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5


static func _tagged(raw: Array, tags: Array[String]) -> Array:
	var out: Array = []
	for s: Dictionary in raw:
		if tags.has(String(s["tag"])):
			out.append(s["poly"])
	return out


## User feedback 2026-12-05 (s03: a tall black slab of hair right behind the son, who hid her): she
## leans out to his SIDE (emerge.aside_m, toward the open room), her head beside his, clear of his body;
## her shorter, narrower hair leaves her pale gown and both arms readable, and he hides little of them.
func test_she_leans_out_beside_the_son_and_her_gown_and_arms_show() -> void:
	var screen := _fired()
	var room: Dictionary = _bedroom(screen)
	var fig: Dictionary = screen.figure(_hold(screen, false), false)
	var b: Dictionary = screen.body(fig, room["rect"], room["depth"], room["son"])
	var son: Vector2 = room["son"]
	var box: Rect2 = _son_box(room)
	var head: Vector2 = b["head"]
	var aside: Vector2 = screen.emerge()["aside"]
	assert_float(aside.x).is_less(0.0)   # the desk stands at the right wall: the open room is to the left
	# her head beside his, to the open side, clear of his body
	assert_float(signf(head.x - son.x)).is_equal(signf(aside.x))
	assert_float(absf(head.x - son.x)).override_failure_message("head %s, son %s" % [head, son]) \
		.is_greater(box.size.x * 0.5 + float(b["r"]))
	assert_float(absf(head.y - son.y)).is_less(0.35 * float(b["px_per_m"]))   # at about his head's height
	assert_float(Vector2(b["lean"]).y).is_greater(0.0)   # still down and forward, never up the wall
	# both hands reach toward his head from her side, stopping short of him
	for h: Vector2 in b["hands"]:
		assert_float(h.distance_to(son)).is_less(head.distance_to(son))
	var raw: Array = screen.raw_shapes(fig, room["rect"], room["depth"], room["son"])
	var gown: Array = _tagged(raw, ["gown"] as Array[String])
	var arms: Array = _tagged(raw, ["arm", "hand"] as Array[String])
	var hair: Array = _tagged(raw, ["hair"] as Array[String])
	var son_poly := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	var gown_total: float = _visible_area(gown, [])
	var arms_total: float = _visible_area(arms, [])
	assert_float(gown_total).is_greater(0.0)
	assert_float(arms_total).is_greater(0.0)
	# the son in front hides at most a part of her
	assert_float(_visible_area(gown, [son_poly]) / gown_total).is_greater(0.8)
	assert_float(_visible_area(arms, [son_poly]) / arms_total).is_greater(0.5)
	# and her hair (over her face) leaves her shoulders and arms showing
	assert_float(_visible_area(gown, [son_poly] + hair) / gown_total).is_greater(0.5)
	assert_float(_visible_area(arms, [son_poly] + hair) / arms_total).is_greater(0.4)
	# the hair: shorter and narrower than her shoulders' span, still a full curtain over the face
	assert_float(float(b["hair_len"])).is_less(0.4 * float(b["px_per_m"]))
	assert_float(float(screen.emerge()["hair_w"]) * 2.0 * float(b["r"])).is_less(float(screen.emerge()["shoulder_m"]) * float(b["px_per_m"]))


## A desk pushed into the back right corner of the bedroom (the son in front of it, as at his seat):
## the hardest place for her to stay inside the room.
const CORNER_DESK := Vector2(0.97, 0.08)
const CORNER_SON := Vector2(0.97, 0.2)


## User feedback 2026-12-05: she is never drawn beyond the room's walls or ceiling — at the shipped
## desk and at a desk pushed into the corner.
func test_every_part_of_her_stays_inside_the_room() -> void:
	var screen := _fired()
	var shipped: Dictionary = _bedroom(screen)
	var depth: float = RoomGeometry.scale_at(CORNER_DESK.y)
	var tall: float = float(_row()["visual"]["target_height_m"])
	var corner: Dictionary = {"depth": depth, "rect": screen.screen_rect(RoomGeometry.to_screen(CORNER_DESK), depth),
		"son": RoomGeometry.project(CORNER_SON, tall * HEAD_SHARE), "room": shipped["room"]}
	# a room barely bigger than the desk's glass: her lean would leave it, the clip must hold her in
	var rect: Rect2 = shipped["rect"]
	var tight: Dictionary = shipped.duplicate()
	var box: Rect2 = rect.grow(rect.size.y)
	tight["room"] = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for room: Dictionary in [shipped, corner, tight]:
		_assert_inside_the_room(screen, room)
	var held: Dictionary = screen.shapes(_hold(screen, false), false, rect, tight["depth"], tight["son"], tight["room"])
	assert_bool((held["out"] as Array).is_empty()).is_false()   # still out of the glass, only clipped


func _assert_inside_the_room(screen: AnomalyScreen, room: Dictionary) -> void:
	var inside: PackedVector2Array = Geometry2D.offset_polygon(room["room"], EPS)[0]
	for name: String in ["approach", "lean", "withdraw"]:
		for k: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
			var t: float = _at(screen, name, false) + screen.durations(false)[AnomalyScreen.PHASES.find(name)] * k
			var parts: Dictionary = screen.shapes(t, false, room["rect"], room["depth"], room["son"], room["room"])
			for side: String in ["in", "out"]:
				for s: Dictionary in parts[side]:
					for p: Vector2 in s["poly"]:
						assert_bool(Geometry2D.is_point_in_polygon(p, inside)) \
							.override_failure_message("%s %s %s at %.1f: %s outside the room" % [name, k, s["tag"], t - FIRED, p]).is_true()


## Shapes that are her body (not the rim glow around her).
const BODY_TAGS: Array[String] = ["gown", "skirt", "fold", "arm", "hand", "hair", "strand", "ink"]


## User decision 2026-12-05: she is OPAQUE — hair, head, gown, arms at full alpha inside the glass and
## out of it, at every moment she is shown; only the narrow band where she passes the glass is soft.
func test_her_body_is_opaque_inside_and_outside_the_glass() -> void:
	var screen := _fired()
	var room: Dictionary = _bedroom(screen)
	var seen: int = 0
	for reduced: bool in [false, true]:
		var t: float = _at(screen, "approach", reduced)
		while t < _at(screen, "black", reduced):
			var parts: Dictionary = screen.shapes(t, reduced, room["rect"], room["depth"], room["son"])
			for side: String in ["in", "out"]:
				for s: Dictionary in parts[side]:
					if not BODY_TAGS.has(String(s["tag"])) or (side == "out" and int(s["band"]) < screen.bands()):
						continue
					seen += 1
					assert_float((s["color"] as Color).a).override_failure_message("%s %s at %.2f s: alpha %s" % [side, s["tag"], t - FIRED, (s["color"] as Color).a]) \
						.is_equal_approx(1.0, 0.0001)
			t += 0.1
	assert_int(seen).is_greater(100)
	# the soft edge is only a few px wide
	assert_float(float(screen.emerge()["fade_m"]) * RoomGeometry.ART_PX_PER_M).is_less_equal(4.0)


## User decision 2026-12-05, the painted storybook look: an ink outline, a lighter hair strand
## texture, a fold in the gown, and a faint ghost-cyan glow around her only.
func test_she_is_inked_with_hair_strands_gown_folds_and_a_faint_cyan_rim() -> void:
	var screen := _fired()
	var room: Dictionary = _bedroom(screen)
	var raw: Array = screen.raw_shapes(screen.figure(_hold(screen, false), false), room["rect"], room["depth"], room["son"])
	var tags: Dictionary = {}
	for s: Dictionary in raw:
		tags[String(s["tag"])] = s["color"]
	for tag: String in ["ink", "strand", "fold", "glow", "gown", "arm", "hair"]:
		assert_bool(tags.has(tag)).override_failure_message(tag).is_true()
	assert_float((tags["glow"] as Color).a).is_less(0.5)
	assert_float((tags["glow"] as Color).b).is_greater((tags["glow"] as Color).r)   # cold cyan
	assert_float((tags["strand"] as Color).get_luminance()).is_greater((tags["hair"] as Color).get_luminance())
