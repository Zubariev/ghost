## The prop layout editor's roots mode (user request 2026-12-06; docs/tools/prop-editor.md):
## moving, scaling, turning and mirroring knots, the coffin and the trunk foot, undo / redo,
## deletion refused with the reason, and the advisory warnings. Data in, data out: no files.
extends GdUnitTestSuite


func _progression() -> Dictionary:
	return {
		"branches": [
			{"id": "trunk", "colour": "amber", "direction": [0, 1]},
			{"id": "rooms", "colour": "gold", "direction": [-1, 0], "coffin": {"x": 100, "y": 480}},
		],
		"nodes": [
			{"id": "T0", "branch": "trunk", "parents": [], "tier": 0, "layout": {"x": 640, "y": 200}},
			{"id": "R1", "branch": "rooms", "parents": ["T0"], "layout": {"x": 540, "y": 300}},
			{"id": "R2", "branch": "rooms", "parents": ["R1"], "layout": {"x": 440, "y": 300}},
			{"id": "R3", "branch": "rooms", "parents": ["R1"], "layout": {"x": 440, "y": 400}},
		],
	}


func _recipes() -> Dictionary:
	return {"recipes": [{"id": "curse_bell", "result": "curse_bell", "node": "R2"}]}


func _anomalies() -> Dictionary:
	return {"anomalies": [{"id": "screen", "knot": "R2", "curse": "curse_static"}]}


func _model() -> RootsEditorModel:
	return RootsEditorModel.new(_progression(), _recipes(), _anomalies())


func test_every_knot_the_coffin_and_the_trunk_foot_are_pieces() -> void:
	assert_array(_model().keys()).is_equal(["T0", "R1", "R2", "R3", RootsEditorModel.COFFIN, RootsEditorModel.TRUNK_FOOT])


func test_moving_a_knot_moves_its_place_and_the_roots_joining_it() -> void:
	var model := _model()
	assert_bool(model.move_by("R1", Vector2(5, -25))).is_true()
	var layout: RootsLayout = model.layout()
	assert_vector(layout.position("R1")).is_equal(Vector2(545, 275))
	var into: PackedVector2Array = layout.root_points("T0", "R1")
	var out_of: PackedVector2Array = layout.root_points("R1", "R2")
	assert_vector(into[into.size() - 1]).is_equal(Vector2(545, 275))
	assert_vector(out_of[0]).is_equal(Vector2(545, 275))
	var change: Dictionary = _change(model, "R1")
	assert_that(change["current"]).is_equal({"x": 545, "y": 275})
	assert_str(change["kind"]).is_equal("node")


func test_scale_turn_and_mirror_are_saved_and_read_by_the_game() -> void:
	var model := _model()
	model.scale_by("R3", 2.0)
	model.rotate_by("R3", 15.0)
	model.toggle_flip("R3")
	var layout: RootsLayout = model.layout()
	assert_float(layout.scale_of("R3")).is_equal(2.0)
	assert_float(layout.rot_deg("R3")).is_equal(15.0)
	assert_bool(layout.flipped("R3")).is_true()
	assert_that(_change(model, "R3")["current"]).is_equal({"x": 440, "y": 400, "scale": 2.0, "rot_deg": 15.0, "flip": true})


func test_back_to_the_defaults_writes_no_pose_fields_and_is_not_a_change() -> void:
	var model := _model()
	model.toggle_flip("R3")
	model.toggle_flip("R3")
	model.rotate_by("R3", 10.0)
	model.rotate_by("R3", -10.0)
	assert_bool(model.is_dirty()).is_false()
	assert_array(model.changes()).is_empty()


func test_scale_is_kept_between_a_quarter_and_four() -> void:
	var model := _model()
	for i: int in 40:
		model.scale_by("R2", 1.25)
	assert_float(model.pose("R2")["scale"]).is_equal(RootsEditorModel.MAX_SCALE)


func test_undo_and_redo_and_a_whole_drag_is_one_step() -> void:
	var model := _model()
	model.begin_drag("R2")
	model.drag_to("R2", Vector2(450, 310))
	model.drag_to("R2", Vector2(470, 330))
	model.end_drag()
	assert_vector(model.layout().position("R2")).is_equal(Vector2(470, 330))
	assert_bool(model.undo()).is_true()
	assert_vector(model.layout().position("R2")).is_equal(Vector2(440, 300))
	assert_bool(model.undo()).is_false()
	assert_bool(model.redo()).is_true()
	assert_vector(model.layout().position("R2")).is_equal(Vector2(470, 330))


func test_reset_goes_back_to_the_saved_state() -> void:
	var model := _model()
	model.move_by("R2", Vector2(30, 0))
	model.scale_by("R2", 1.5)
	assert_bool(model.reset("R2")).is_true()
	assert_bool(model.is_dirty()).is_false()


func test_deleting_a_knot_is_refused_with_the_reason() -> void:
	var model := _model()
	var r2: Array[String] = model.delete_reasons("R2")
	assert_bool(_has(r2, "unlocks: curse_bell")).override_failure_message(str(r2)).is_true()
	assert_bool(_has(r2, "anomaly screen")).override_failure_message(str(r2)).is_true()
	var r1: Array[String] = model.delete_reasons("R1")
	assert_bool(_has(r1, "parent of: R2, R3")).override_failure_message(str(r1)).is_true()
	assert_bool(_has(model.delete_reasons("T0"), "tree level")).is_true()
	assert_array(model.delete_reasons("R3")).is_not_empty()   # still a node of the tree: refused
	assert_array(model.delete("R3")).is_not_empty()
	assert_array(model.keys()).contains(["R3"])


func test_the_coffin_and_the_trunk_foot_cannot_be_deleted() -> void:
	var model := _model()
	assert_bool(_has(model.delete_reasons(RootsEditorModel.COFFIN), "part of the screen")).is_true()
	assert_bool(_has(model.delete_reasons(RootsEditorModel.TRUNK_FOOT), "part of the screen")).is_true()


func test_the_coffin_moves_scales_turns_and_mirrors() -> void:
	var model := _model()
	model.move_by(RootsEditorModel.COFFIN, Vector2(20, -5))
	model.scale_by(RootsEditorModel.COFFIN, 1.25)
	model.rotate_by(RootsEditorModel.COFFIN, -5.0)
	model.toggle_flip(RootsEditorModel.COFFIN)
	var layout: RootsLayout = model.layout()
	assert_vector(layout.coffin_position()).is_equal(Vector2(120, 475))
	assert_float(layout.coffin_scale()).is_equal(1.25)
	assert_float(layout.coffin_rot_deg()).is_equal(-5.0)
	assert_bool(layout.coffin_flipped()).is_true()
	var change: Dictionary = _change(model, RootsEditorModel.COFFIN)
	assert_str(change["kind"]).is_equal("coffin")
	assert_str(change["id"]).is_equal("rooms")
	assert_that(change["current"]).is_equal({"x": 120, "y": 475, "scale": 1.25, "rot_deg": -5.0, "flip": true})


func test_the_trunk_foot_only_moves() -> void:
	var model := _model()
	assert_bool(model.scale_by(RootsEditorModel.TRUNK_FOOT, 2.0)).is_false()
	assert_bool(model.rotate_by(RootsEditorModel.TRUNK_FOOT, 5.0)).is_false()
	assert_bool(model.toggle_flip(RootsEditorModel.TRUNK_FOOT)).is_false()
	model.move_by(RootsEditorModel.TRUNK_FOOT, Vector2(-10, 0))
	assert_vector(model.layout().trunk_foot()).is_equal(Vector2(630, 150))
	var change: Dictionary = _change(model, RootsEditorModel.TRUNK_FOOT)
	assert_str(change["kind"]).is_equal("foot")
	assert_str(change["id"]).is_equal("trunk")
	assert_that(change["original"]).is_null()
	assert_that(change["current"]).is_equal({"x": 630, "y": 150})


func test_warnings_off_screen_under_the_panel_above_the_soil_and_overlapping() -> void:
	var model := _model()
	assert_array(model.warnings("R2")).is_empty()
	model.move_by("R2", Vector2(0, 300))   # y 600: under the node panel
	assert_bool(_has(model.warnings("R2"), "panel")).is_true()
	model.move_by("R2", Vector2(0, -500))   # y 100: above the soil line
	assert_bool(_has(model.warnings("R2"), "soil")).is_true()
	model.move_by("R2", Vector2(-1000, 200))   # x < 0
	assert_bool(_has(model.warnings("R2"), "off the screen")).is_true()
	model.reset("R2")
	model.move_by("R2", Vector2(5, 95))   # onto R3
	assert_bool(_has(model.warnings("R2"), "overlaps R3")).override_failure_message(str(model.warnings("R2"))).is_true()


func _change(model: RootsEditorModel, key: String) -> Dictionary:
	for c: Dictionary in model.changes():
		if String(c["key"]) == key:
			return c
	return {}


func _has(lines: Array[String], part: String) -> bool:
	for line: String in lines:
		if line.contains(part):
			return true
	return false
