## The tower's timing (sprint 004, S4-04): the drop into place, the lifetime in game minutes (to the
## end of the hour), the fade, the sway growing up the stack, grandma's fright window, the floor
## chairs hidden while it stands, and reduced motion. Time is injected: real seconds and game minutes.
extends GdUnitTestSuite

const KITCHEN_CHAIR := {"kind": "chair", "u": 0.45, "v": 0.43}


func _cfg(to_hour_end: bool = true) -> Dictionary:
	return {"rise_seconds": 0.8, "hold_minutes": 45, "to_hour_end": to_hour_end, "fade_seconds": 1.5,
		"fright_seconds": 3.0, "wobble_deg": 2.5, "wobble_hz": 0.5, "hide_kinds": ["chair"],
		"stack": [{"kind": "chair"}, {"kind": "chair"}, {"kind": "chair:side"}],
		"mode": "float", "stack_from": 3,
		"float": {"lift_m": 0.9, "bob_m": 0.06, "bob_hz": 0.5, "drift_u": 0.15, "drift_v": 0.1, "drift_hz": 0.08,
			"rot_deg": 12.0, "rot_hz": 0.2, "edge": 0.08}}


func _fired(cfg: Dictionary, now_s: float = 10.0, minute: int = 600) -> AnomalyTower:
	var tower := AnomalyTower.new(cfg)
	tower.start(now_s, minute, ["grandma"] as Array[String])
	return tower


func test_not_up_before_firing() -> void:
	var tower := AnomalyTower.new(_cfg())
	assert_bool(tower.is_up()).is_false()
	assert_float(tower.alpha(0.0, 600, false)).is_equal(0.0)
	assert_bool(tower.hides(KITCHEN_CHAIR, "kitchen")).is_false()


func test_rises_over_rise_seconds() -> void:
	var tower := _fired(_cfg())
	assert_float(tower.rise(10.0, false)).is_equal(0.0)
	assert_float(tower.rise(10.4, false)).is_between(0.1, 0.9)
	assert_float(tower.rise(10.8, false)).is_equal(1.0)


func test_reduced_motion_no_drop_no_sway_fades_in() -> void:
	var tower := _fired(_cfg())
	assert_float(tower.rise(10.0, true)).is_equal(1.0)
	assert_float(tower.wobble_deg(10.5, 2, true)).is_equal(0.0)
	assert_float(tower.alpha(10.4, 600, true)).is_equal_approx(0.5, 0.001)


func test_end_minute_rounds_to_the_hour() -> void:
	assert_int(_fired(_cfg(true), 10.0, 610).end_minute()).is_equal(660)
	assert_int(_fired(_cfg(false), 10.0, 610).end_minute()).is_equal(655)


func test_end_minute_rounds_up_from_the_hour() -> void:
	assert_int(_fired(_cfg(true), 10.0, 600).end_minute()).is_equal(660)


func test_stands_until_end_then_fades_and_clears() -> void:
	var tower := _fired(_cfg(false), 10.0, 600)
	assert_float(tower.alpha(500.0, 644, false)).is_equal(1.0)
	assert_float(tower.alpha(600.0, 645, false)).is_equal(1.0)   # fade starts when first seen at the end
	assert_float(tower.alpha(600.75, 645, false)).is_equal_approx(0.5, 0.001)
	assert_float(tower.alpha(601.6, 646, false)).is_equal(0.0)
	assert_bool(tower.is_up()).is_false()


func test_seen_long_after_the_end_is_gone() -> void:
	var tower := _fired(_cfg(false), 10.0, 600)
	assert_float(tower.alpha(900.0, 700, false)).is_equal(0.0)
	assert_bool(tower.is_up()).is_false()


func test_clock_going_back_forgets_it() -> void:
	var tower := _fired(_cfg(), 10.0, 600)
	assert_float(tower.alpha(11.0, 599, false)).is_equal(0.0)
	assert_bool(tower.is_up()).is_false()


func test_sway_grows_up_the_stack() -> void:
	var tower := _fired(_cfg())
	var at: float = 10.5   # a quarter period at 0.5 Hz: sin = 1
	assert_float(tower.wobble_deg(at, 0, false)).is_equal_approx(2.5 / 3.0, 0.001)
	assert_float(tower.wobble_deg(at, 2, false)).is_equal_approx(2.5, 0.001)


func test_targets_stay_terrified_until_the_chairs_settle() -> void:
	# User decision 2026-12-05: terrified for the whole anomaly, not only the clip's 3 s
	var tower := _fired(_cfg())
	assert_bool(tower.is_frightened("grandma", 12.9)).is_true()
	assert_bool(tower.is_frightened("grandma", 300.0)).is_true()
	assert_bool(tower.is_frightened("father", 11.0)).is_false()
	tower.alpha(900.0, 700, false)   # seen long after the end: gone
	assert_bool(tower.is_frightened("grandma", 900.0)).is_false()


func test_hides_floor_chairs_only_in_the_kitchen() -> void:
	var tower := _fired(_cfg())
	assert_bool(tower.hides(KITCHEN_CHAIR, "kitchen")).is_true()
	assert_bool(tower.hides(KITCHEN_CHAIR, "dining_room")).is_false()
	assert_bool(tower.hides({"kind": "kitchen_table"}, "kitchen")).is_false()


func test_data_has_a_visual_block() -> void:
	var data: Dictionary = JsonData.read(AnomalySystem.PATH)
	for a: Dictionary in data["anomalies"]:
		if String(a["id"]) == AnomalyTower.ID:
			assert_array(a["visual"]["stack"]).is_not_empty()
			assert_int(int(a["visual"]["hold_minutes"])).is_greater(0)
			return
	fail("no tower in the data")


# --- the floating chairs (user feedback 2026-12-05: only the room's own chairs; too few for a tower,
# so they float around the room and settle back) ---

const HOME := Vector2(0.4556, 0.4375)


func _kitchen_pieces() -> Array:
	return JsonData.read(RoomLayout.FURNITURE_PATH)["rooms"]["kitchen"]


func test_chairs_are_the_rooms_real_chairs() -> void:
	var tower := _fired(_cfg())
	var pieces: Array = _kitchen_pieces()
	var real: int = 0
	for piece: Dictionary in pieces:
		if String(piece["kind"]) == "chair":
			real += 1
	assert_int(real).is_equal(2)
	assert_int(tower.chairs(pieces).size()).is_equal(real)   # never more than the room has
	assert_int(tower.chairs([]).size()).is_equal(0)


func test_two_chairs_float_three_may_stack() -> void:
	var tower := _fired(_cfg())
	assert_str(tower.mode(2)).is_equal("float")
	assert_str(tower.mode(4)).is_equal("float")   # floating is the default
	var cfg: Dictionary = _cfg()
	cfg["mode"] = "stack"
	var stacking := _fired(cfg)
	assert_str(stacking.mode(3)).is_equal("stack")
	assert_str(stacking.mode(2)).is_equal("float")   # not enough for a tower


func test_data_floats_the_kitchen_chairs() -> void:
	var v: Dictionary = {}
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == AnomalyTower.ID:
			v = a["visual"]
	var tower := AnomalyTower.new(v)
	assert_str(tower.mode(tower.chairs(_kitchen_pieces()).size())).is_equal("float")
	assert_float(float(v["float"]["lift_m"])).is_greater(0.3)


func test_floating_chairs_lift_and_drift() -> void:
	var tower := _fired(_cfg())
	var at_start: Dictionary = tower.float_pose(0, HOME, 10.0, 600, false)
	assert_float(float(at_start["lift_m"])).is_equal_approx(0.0, 0.001)
	var up: Dictionary = tower.float_pose(0, HOME, 14.0, 610, false)
	assert_float(float(up["lift_m"])).is_greater(0.7)
	assert_float((up["uv"] as Vector2).distance_to(HOME)).is_greater(0.02)   # drifting off its place
	assert_float(float(up["rot_deg"])).is_not_equal(0.0)
	var other: Dictionary = tower.float_pose(1, Vector2(0.6556, 0.4375), 14.0, 610, false)
	assert_float(absf(float(other["lift_m"]) - float(up["lift_m"]))).is_greater(0.001)   # not in step


func test_floating_chairs_stay_in_the_room() -> void:
	var tower := _fired(_cfg())
	var t: float = 10.0
	while t < 60.0:
		var uv: Vector2 = tower.float_pose(0, Vector2(0.1, 0.1), t, 610, false)["uv"]
		assert_bool(uv.x >= 0.0799 and uv.x <= 0.9201 and uv.y >= 0.0799 and uv.y <= 0.9201).override_failure_message("%s at %s" % [uv, t]).is_true()
		t += 0.5


func test_floating_chairs_settle_back_to_their_places() -> void:
	var tower := _fired(_cfg(false), 10.0, 600)
	assert_float(float(tower.float_pose(0, HOME, 600.0, 645, false)["lift_m"])).is_greater(0.5)   # settling starts
	var low: Dictionary = tower.float_pose(0, HOME, 601.45, 645, false)
	assert_float(float(low["lift_m"])).is_less(0.05)
	assert_float((low["uv"] as Vector2).distance_to(HOME)).is_less(0.01)
	var home: Dictionary = tower.float_pose(0, HOME, 601.6, 646, false)   # settled: the floor chair again
	assert_bool(tower.is_up()).is_false()
	assert_float(float(home["lift_m"])).is_equal(0.0)
	assert_that(home["uv"]).is_equal(HOME)
	assert_float(float(home["rot_deg"])).is_equal(0.0)
	assert_bool(tower.hides(KITCHEN_CHAIR, "kitchen")).is_false()


func test_reduced_motion_floats_without_bobbing_or_drift() -> void:
	var tower := _fired(_cfg())
	var a: Dictionary = tower.float_pose(0, HOME, 14.0, 610, true)
	var b: Dictionary = tower.float_pose(0, HOME, 15.3, 610, true)
	assert_float(float(a["lift_m"])).is_greater(0.3)
	assert_float(float(a["lift_m"])).is_equal(float(b["lift_m"]))
	assert_that(a["uv"]).is_equal(HOME)
	assert_float(float(a["rot_deg"])).is_equal(0.0)
