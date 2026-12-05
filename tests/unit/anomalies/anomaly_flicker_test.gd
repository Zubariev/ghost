## The figure in the flicker's sequence (sprint 004, S4-05): the dark flashes (count, timing, lit
## gaps), where the silhouette stands each flash (window first, closer each flash, last behind the
## father), the father's fright after the last flash, and the gentler reduced-motion set. Time injected.
extends GdUnitTestSuite


## Bursts (user feedback 2026-12-05: "light blinking like lightning: turning on and off"): burst 0
## dark 0.40-0.50, pop 0.50-0.55, dark 0.55-0.75; lit gap to 1.35; burst 1 dark 1.35-1.43, pop
## -1.49, dark -1.59, pop -1.63, dark -1.88; gap to 2.48; burst 2 (pattern 0 again) dark 2.48-2.58,
## pop -2.63, dark -2.83.
func _cfg() -> Dictionary:
	return {"start_delay": 0.4, "flashes": 3, "patterns": [[0.1, 0.05, 0.2], [0.08, 0.06, 0.1, 0.04, 0.25]],
		"gap_seconds": 0.6, "dark_level": 0.92, "fright_seconds": 3.0,
		"reduced": {"flashes": 2, "patterns": [[0.9]], "gap_seconds": 1.5, "dark_level": 0.5}}


func _fired(now_s: float = 10.0) -> AnomalyFlicker:
	var f := AnomalyFlicker.new(_cfg())
	f.start(now_s, ["father"] as Array[String])
	return f


## The dark runs seen sampling every 10 ms: [[burst index, ...], ...] one entry per dark run.
func _dark_runs(f: AnomalyFlicker, reduced: bool, until: float) -> Array:
	var runs: Array = []
	var was_dark := false
	var t: float = 10.0
	while t < until:
		var k: int = f.flash_index(t, reduced)
		if k >= 0 and not was_dark:
			runs.append(k)
		was_dark = k >= 0
		t += 0.01
	return runs


func test_lit_before_firing() -> void:
	var f := AnomalyFlicker.new(_cfg())
	assert_int(f.flash_index(0.0, false)).is_equal(-1)
	assert_float(f.darkness(0.0, false)).is_equal(0.0)


func test_bursts_cut_hard_dark_and_pop_lit_in_turn() -> void:
	var f := _fired()
	assert_int(f.flash_index(10.3, false)).is_equal(-1)   # the start delay
	for at: Array in [[10.45, 0], [10.525, -1], [10.65, 0], [11.0, -1], [11.39, 1], [11.46, -1], [11.54, 1],
			[11.61, -1], [11.75, 1], [12.0, -1], [12.53, 2], [12.6, -1], [12.7, 2], [12.9, -1]]:
		assert_int(f.flash_index(float(at[0]), false)).override_failure_message("at %s" % at).is_equal(int(at[1]))
	assert_array(_dark_runs(f, false, 20.0)).is_equal([0, 0, 1, 1, 1, 2, 2])


func test_pops_are_the_lit_cuts_inside_a_burst() -> void:
	var f := _fired()
	assert_bool(f.is_pop(10.525, false)).is_true()
	assert_bool(f.is_pop(11.61, false)).is_true()
	assert_bool(f.is_pop(10.45, false)).is_false()   # dark
	assert_bool(f.is_pop(11.0, false)).is_false()    # the lit gap between bursts
	assert_bool(f.is_pop(10.2, false)).is_false()


func test_dark_cuts_are_near_black() -> void:
	var f := _fired()
	assert_float(f.darkness(10.45, false)).is_greater_equal(0.85)
	assert_float(f.darkness(10.525, false)).is_equal(0.0)
	assert_float(f.darkness(11.75, false)).is_greater_equal(0.85)


func test_data_bursts_are_hard_and_irregular() -> void:
	var v: Dictionary = _flicker_visual()
	assert_float(float(v["dark_level"])).is_between(0.85, 0.95)
	var patterns: Array = v["patterns"]
	assert_int(patterns.size()).is_greater(1)
	assert_bool(patterns[0] == patterns[1]).override_failure_message("bursts should differ").is_false()
	for p: Array in patterns:
		assert_int(p.size()).is_greater_equal(3)   # at least two dark cuts with a pop between
		assert_int(p.size() % 2).is_equal(1)       # ends dark: the silhouette's longest look
		for d: Variant in p:
			assert_float(float(d)).is_between(0.02, 0.5)


func test_data_reduced_motion_is_gentle() -> void:
	var v: Dictionary = _flicker_visual()
	var r: Dictionary = v["reduced"]
	assert_float(float(r["dark_level"])).is_less_equal(0.6)
	assert_int(int(r["flashes"])).is_less(int(v["flashes"]))
	for p: Array in r["patterns"]:
		assert_int(p.size()).is_equal(1)   # one slow dark per burst: no rapid cuts
		assert_float(float(p[0])).is_greater_equal(0.6)


## Photosensitivity (user decision 2026-12-05): with the shipped data, no more than 3 flashes (a cut to
## dark) start within any one second, in normal and reduced motion alike.
func test_data_flashes_at_most_three_per_second() -> void:
	var f := AnomalyFlicker.new(_flicker_visual())
	f.start(10.0, ["father"] as Array[String])
	for reduced: bool in [false, true]:
		var onsets: Array[float] = []
		var was_dark := false
		var t: float = 10.0
		while t < 10.0 + f.sequence_seconds(reduced) + 1.0:
			var dark: bool = f.flash_index(t, reduced) >= 0
			if dark and not was_dark:
				onsets.append(t)
			was_dark = dark
			t += 0.005
		for i: int in onsets.size():
			var within: int = 0
			for j: int in range(i, onsets.size()):
				if onsets[j] - onsets[i] < 1.0:
					within += 1
			assert_int(within).override_failure_message("reduced=%s: %d flashes within 1 s from %.2f s" % [reduced, within, onsets[i] - 10.0]).is_less_equal(3)


func _flicker_visual() -> Dictionary:
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == AnomalyFlicker.ID:
			return a["visual"]
	return {}


func test_silhouette_window_first_then_closer_last_behind() -> void:
	assert_float(AnomalyFlicker.step_t(0, 4)).is_equal(-1.0)
	var prev: float = 0.0
	for k: int in range(1, 4):
		var t: float = AnomalyFlicker.step_t(k, 4)
		assert_float(t).is_greater(prev)
		prev = t
	assert_float(AnomalyFlicker.step_t(3, 4)).is_equal(1.0)
	assert_float(AnomalyFlicker.step_t(1, 2)).is_equal(1.0)


func test_terrified_from_the_firing_to_the_end_of_the_fright() -> void:
	# User decision 2026-12-05: terrified for the whole sequence, not only after the last flash
	var f := _fired()
	assert_float(f.sequence_seconds(false)).is_equal_approx(2.83, 0.0001)
	assert_bool(f.is_frightened("father", 9.9, false)).is_false()
	assert_bool(f.is_frightened("father", 10.5, false)).is_true()
	assert_bool(f.is_frightened("father", 12.84, false)).is_true()
	assert_bool(f.is_frightened("father", 15.84, false)).is_false()
	assert_bool(f.is_frightened("mother", 13.0, false)).is_false()


func test_reduced_motion_is_gentler() -> void:
	var f := _fired()
	assert_int(int(f.timing(true)["flashes"])).is_equal(2)
	assert_float(f.darkness(10.8, true)).is_equal(0.5)
	assert_array(_dark_runs(f, true, 20.0)).is_equal([0, 1])   # one slow dark each, no cuts
	assert_bool(f.is_pop(10.8, true)).is_false()


func test_placeholder_figure_is_tall_and_closed() -> void:
	var outline: PackedVector2Array = AnomalyFlicker.figure_outline(Vector2(100, 500), 160.0)
	var top: float = INF
	for p: Vector2 in outline:
		top = minf(top, p.y)
	assert_int(outline.size()).is_greater(10)
	assert_float(500.0 - top).is_between(155.0, 165.0)


func test_data_has_a_visual_block() -> void:
	var data: Dictionary = JsonData.read(AnomalySystem.PATH)
	for a: Dictionary in data["anomalies"]:
		if String(a["id"]) == AnomalyFlicker.ID:
			assert_int(int(a["visual"]["flashes"])).is_greater(1)
			assert_array(a["visual"]["patterns"]).is_not_empty()
			assert_dict(a["visual"]["reduced"]).is_not_empty()
			return
	fail("no flicker in the data")


## User feedback 2026-12-05 ("his silhouette covers furniture"): in the room he is sorted by his feet
## exactly like a person, so a prop or person nearer the camera is drawn over him and a farther one
## under him.
func test_figure_sorts_by_its_feet_among_props_and_people() -> void:
	var f := _fired()
	var at := Vector2(0.5, 0.5)
	var key: float = float(f.figure_item(at, 1.0)[0])
	assert_float(key).is_equal(RoomStage.person_sort_y(at, false, INF))
	var farther_prop: float = RoomGeometry.to_screen(Vector2(0.3, 0.4)).y   # room_stage sorts a piece by its floor y
	var nearer_prop: float = RoomGeometry.to_screen(Vector2(0.7, 0.6)).y
	assert_float(key).is_greater(farther_prop)
	assert_float(key).is_less(nearer_prop)
	assert_float(key).is_greater(-5000.0)          # in front of the wall pieces
	assert_float(key).is_less(AnomalyFlicker.BLACKOUT_Y)   # under the dark cut's veil


## Flash by flash he walks the floor: on the floor plane, nearer the camera (and bigger) each flash,
## the last right behind the father, who then sorts in front of him.
func test_positions_per_flash_walk_the_floor_to_behind_the_father() -> void:
	var f := AnomalyFlicker.new({"silhouette": {"inside_v": 0.08, "behind_uv": [0.05, -0.05]}})
	var window := Vector2(0.35, 0.0)
	var father := Vector2(0.45, 0.5)
	assert_vector(f.floor_uv(0, 4, window, father)).is_equal(Vector2(-1, -1))   # outside the window
	var prev_v: float = -1.0
	for k: int in range(1, 4):
		var at: Vector2 = f.floor_uv(k, 4, window, father)
		assert_bool(at.x >= 0.0 and at.x <= 1.0 and at.y >= 0.0 and at.y <= 1.0).override_failure_message("flash %d off the floor: %s" % [k, at]).is_true()
		assert_float(at.y).is_greater(prev_v)
		assert_float(RoomGeometry.scale_at(at.y)).is_greater(RoomGeometry.scale_at(maxf(prev_v, 0.0)) if prev_v >= 0.0 else 0.0)
		prev_v = at.y
	var last: Vector2 = f.floor_uv(3, 4, window, father)
	assert_vector(last).is_equal_approx(Vector2(0.5, 0.45), Vector2(0.0001, 0.0001))
	assert_float(float(f.figure_item(last, 1.0)[0])).is_less(RoomStage.person_sort_y(father, false, INF))


## The dark cut's two layers add up to the data's darkness, and the veil over him is lighter than it.
func test_dark_split_adds_up_to_the_darkness() -> void:
	for pair: Array in [[0.92, 0.6], [0.5, 0.6], [0.0, 0.6]]:
		var d: Vector2 = AnomalyFlicker.dark_split(float(pair[0]), float(pair[1]))
		assert_float((1.0 - d.x) * (1.0 - d.y)).is_equal_approx(1.0 - float(pair[0]), 0.0001)
		assert_float(d.y).is_less_equal(float(pair[1]) + 0.0001)   # Vector2 is single precision
	var v: Dictionary = _flicker_visual()
	assert_float(float(v["silhouette"]["veil"])).is_less(float(v["dark_level"]))


## No big halo: the faint glow hugs the outline, within glow_px of it.
func test_glow_hugs_the_outline_no_halo() -> void:
	var body: PackedVector2Array = AnomalyFlicker.figure_outline(Vector2(100, 500), 160.0)
	var px: float = 2.5
	var glow: PackedVector2Array = AnomalyFlicker.glow_outline(body, px)
	var outer: Rect2 = Rect2(body[0], Vector2.ZERO)
	for p: Vector2 in body:
		outer = outer.expand(p)
	outer = outer.grow(px + 0.5)
	for p: Vector2 in glow:
		assert_bool(outer.has_point(p)).override_failure_message("glow point %s beyond the outline margin" % p).is_true()
	var sil: Dictionary = _flicker_visual()["silhouette"]
	assert_bool(sil.has("backlight_alpha")).is_false()
	assert_float(float(sil["glow_px"])).is_less_equal(4.0)
	assert_float(float(sil["glow_alpha"])).is_less_equal(0.2)


## The placeholder reads as a man, not a capsule: shoulders wider than the hips, arms apart from the
## body (a gap at the hand's height), two legs (a gap at the knees).
func test_placeholder_figure_has_shoulders_arms_and_legs() -> void:
	var foot := Vector2(100, 500)
	var h: float = 160.0
	var body: PackedVector2Array = AnomalyFlicker.figure_outline(foot, h)
	var spans: Callable = func(y_frac: float) -> int:   # how many solid runs a scanline crosses
		var runs: int = 0
		var inside := false
		var x: float = foot.x - h * 0.3
		while x < foot.x + h * 0.3:
			var now: bool = Geometry2D.is_point_in_polygon(Vector2(x, foot.y - h * y_frac), body)
			if now and not inside:
				runs += 1
			inside = now
			x += 0.25
		return runs
	assert_int(spans.call(0.20)).is_equal(2)   # two legs
	assert_int(spans.call(0.50)).is_equal(3)   # arm, body, arm
	assert_int(spans.call(0.93)).is_equal(1)   # the head
