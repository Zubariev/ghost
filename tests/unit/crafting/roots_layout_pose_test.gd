## The roots screen's editable poses (prop layout editor, roots mode, user request 2026-12-06):
## a knot's layout.scale / rot_deg / flip, the coffin's scale / rot_deg / flip and the trunk foot
## read from data, each defaulting to what the screen drew before (no field = unchanged look).
extends GdUnitTestSuite


func _data() -> Dictionary:
	return {
		"branches": [
			{"id": "trunk", "colour": "amber", "direction": [0, 1]},
			{"id": "left", "colour": "gold", "direction": [-1, 0], "coffin": {"x": 100, "y": 400}},
		],
		"nodes": [
			{"id": "T0", "branch": "trunk", "parents": [], "tier": 0, "layout": {"x": 640, "y": 200}},
			{"id": "L1", "branch": "left", "parents": ["T0"], "layout": {"x": 540, "y": 300}},
			{"id": "L2", "branch": "left", "parents": ["L1"],
				"layout": {"x": 440, "y": 300, "scale": 2.0, "rot_deg": 90.0, "flip": true}},
		],
	}


func test_without_pose_fields_a_knot_draws_as_before() -> void:
	var layout := RootsLayout.new(_data())
	assert_float(layout.scale_of("L1")).is_equal(1.0)
	assert_float(layout.rot_deg("L1")).is_equal(0.0)
	assert_bool(layout.flipped("L1")).is_false()
	assert_that(layout.knot_transform("L1")).is_equal(Transform2D(0.0, Vector2(540, 300)))


func test_a_knot_reads_its_scale_turn_and_mirror() -> void:
	var layout := RootsLayout.new(_data())
	assert_float(layout.scale_of("L2")).is_equal(2.0)
	assert_float(layout.rot_deg("L2")).is_equal(90.0)
	assert_bool(layout.flipped("L2")).is_true()
	var xf: Transform2D = layout.knot_transform("L2")
	assert_vector(xf.origin).is_equal(Vector2(440, 300))
	assert_vector(xf * Vector2(10, 0)).is_equal_approx(Vector2(440, 290), Vector2(0.001, 0.001))   # mirrored, then turned 90°


func test_a_bigger_knot_is_hit_further_out() -> void:
	var layout := RootsLayout.new(_data())
	var far: float = RootsLayout.HIT_RADIUS * 1.5
	assert_str(layout.node_at(Vector2(540 + far, 300))).is_empty()
	assert_str(layout.node_at(Vector2(440 - far, 300))).is_equal("L2")


func test_the_trunk_foot_defaults_to_the_old_constant_and_reads_data() -> void:
	assert_vector(RootsLayout.new(_data()).trunk_foot()).is_equal(RootsScreen.TRUNK_FOOT)
	assert_vector(RootsLayout.DEFAULT_TRUNK_FOOT).is_equal(Vector2(640, 150))
	var data: Dictionary = _data()
	data["branches"][0]["foot"] = {"x": 600, "y": 160}
	assert_vector(RootsLayout.new(data).trunk_foot()).is_equal(Vector2(600, 160))


func test_the_coffin_defaults_draw_as_before() -> void:
	var layout := RootsLayout.new(_data())
	assert_float(layout.coffin_scale()).is_equal(1.0)
	assert_float(layout.coffin_rot_deg()).is_equal(0.0)
	assert_bool(layout.coffin_flipped()).is_false()
	assert_that(layout.coffin_transform()).is_equal(Transform2D(0.0, Vector2(100, 400)))
	assert_vector(layout.coffin_root_end()).is_equal(Vector2(100, 400) + RootsLayout.COFFIN_ROOT_END)
	assert_vector(RootsLayout.COFFIN_ROOT_END).is_equal(Vector2(46, -8))


func test_the_coffin_reads_scale_turn_and_mirror_and_its_root_follows() -> void:
	var data: Dictionary = _data()
	data["branches"][1]["coffin"] = {"x": 100, "y": 400, "scale": 2.0, "rot_deg": 0.0, "flip": true}
	var layout := RootsLayout.new(data)
	assert_float(layout.coffin_scale()).is_equal(2.0)
	assert_bool(layout.coffin_flipped()).is_true()
	assert_vector(layout.coffin_root_end()).is_equal_approx(Vector2(100 - 92, 400 - 16), Vector2(0.001, 0.001))


func test_the_real_data_draws_as_today() -> void:
	var layout := RootsLayout.new(JsonData.read(CraftingProgression.PROGRESSION_PATH))
	assert_vector(layout.trunk_foot()).is_equal(Vector2(640, 150))
	assert_that(layout.coffin_transform()).is_equal(Transform2D(0.0, layout.coffin_position()))
	for id: String in layout.tab_order():
		assert_that(layout.knot_transform(id)).override_failure_message(id).is_equal(Transform2D(0.0, layout.position(id)))
		assert_float(layout.scale_of(id)).is_equal(1.0)
