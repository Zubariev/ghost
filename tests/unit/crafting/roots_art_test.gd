## The painted roots and knots (2026-12-04; src/game/crafting/roots_art.gd): node state → knot,
## importance → knot size, a stable branch piece per root laid exactly from parent to child.
extends GdUnitTestSuite


func _config(set_name: String = "set1") -> Dictionary:
	return {
		"set": set_name,
		"sets": {"set1": {"dir": "res://art1", "spans": ["b1.png", "b2.png", "b3.png"]},
			"set2": {"dir": "res://art2", "spans": ["b1.png"]}},
		"knots": {"locked": "brown", "available": "violet", "affordable": "amber", "owned": "mint"},
		"knot_sizes": {"trunk": "large", "head": "medium", "leaf": "small"},
		"importance": {"trunk": 1.2, "head": 1.05, "leaf": 1.0},
		"knot_scale": 1.4, "stem_px": 8.0, "trunk_stem_px": 12.0, "max_girth": 1.25, "unlit": 0.8, "lit": 1.05,
	}


func _manifest() -> Dictionary:
	var knots: Dictionary = {}
	for colour: String in ["brown", "violet", "amber", "mint"]:
		for size: String in ["large", "medium", "small"]:
			knots["%s_%s" % [colour, size]] = {"file": "knot_%s_%s.png" % [colour, size], "glow": "ffcc88"}
	var branches: Array = []
	for i: int in 3:
		branches.append({"file": "b%d.png" % (i + 1), "start": [0, 40 + i], "end": [200, 50 - i], "size": [200, 90], "stem": 10.0})
	return {"knots": knots, "branches": branches}


func test_each_state_has_its_own_knot() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var roles: Array = [RootsArt.knot_role(CraftingProgression.NodeState.LOCKED, false),
		RootsArt.knot_role(CraftingProgression.NodeState.AVAILABLE, false),
		RootsArt.knot_role(CraftingProgression.NodeState.AVAILABLE, true),
		RootsArt.knot_role(CraftingProgression.NodeState.OWNED, false)]
	assert_array(roles).is_equal(["locked", "available", "affordable", "owned"])
	assert_str(art.knot_path("locked", "leaf")).is_equal("res://art1/knot_brown_small.png")
	assert_str(art.knot_path("available", "leaf")).is_equal("res://art1/knot_violet_small.png")
	assert_str(art.knot_path("affordable", "leaf")).is_equal("res://art1/knot_amber_small.png")
	assert_str(art.knot_path("owned", "leaf")).is_equal("res://art1/knot_mint_small.png")


func test_a_locked_node_stays_locked_even_when_affordable() -> void:
	assert_str(RootsArt.knot_role(CraftingProgression.NodeState.LOCKED, true)).is_equal("locked")
	assert_str(RootsArt.knot_role(CraftingProgression.NodeState.OWNED, true)).is_equal("owned")


func test_trunk_nodes_use_the_large_knot_and_branch_heads_the_medium() -> void:
	var art := RootsArt.new(_config(), _manifest())
	assert_str(RootsArt.importance(true, false)).is_equal("trunk")
	assert_str(RootsArt.importance(false, true)).is_equal("head")
	assert_str(RootsArt.importance(false, false)).is_equal("leaf")
	assert_str(art.knot_path("owned", "trunk")).ends_with("knot_mint_large.png")
	assert_str(art.knot_path("owned", "head")).ends_with("knot_mint_medium.png")
	assert_float(art.knot_diameter(13.0, "trunk")).is_greater(art.knot_diameter(13.0, "leaf"))


func test_the_set_is_chosen_by_the_config() -> void:
	var art := RootsArt.new(_config("set2"), _manifest())
	assert_str(art.set_name()).is_equal("set2")
	assert_str(art.knot_path("owned", "leaf")).starts_with("res://art2/")
	assert_str(art.piece_path(art.piece("T1", "R1"))).is_equal("res://art2/b1.png")


func test_a_root_always_gets_the_same_piece() -> void:
	var art := RootsArt.new(_config(), _manifest())
	assert_dict(art.piece("R1", "R2")).is_equal(art.piece("R1", "R2"))
	var used: Dictionary = {}
	for i: int in 12:
		used[art.piece("P%d" % i, "C%d" % i)["file"]] = true
	assert_int(used.size()).is_greater(1)   # roots do not all look the same


func test_a_piece_runs_from_its_parent_to_its_child_in_every_direction() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var a := Vector2(640, 300)
	for b: Vector2 in [Vector2(740, 320), Vector2(540, 280), Vector2(650, 400), Vector2(600, 210)]:
		var info: Dictionary = art.piece("A", str(b))
		var place: Dictionary = art.placement(info, a, b, false)
		var t: Transform2D = place["xf"]
		var start := Vector2(float(info["start"][0]), float(info["start"][1]))
		var end := Vector2(float(info["end"][0]), float(info["end"][1]))
		# the stem ends where the drawn part is cut (the whole piece, or its base part on a short root)
		var cut: Vector2 = start.lerp(end, (Rect2(place["region"]).end.x - start.x) / (end.x - start.x))
		assert_vector(t * start).is_equal_approx(a, Vector2(0.01, 0.01))
		assert_vector(t * cut).is_equal_approx(b, Vector2(0.01, 0.01))


func test_a_leftward_root_is_mirrored_so_its_twigs_keep_pointing_up() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var info: Dictionary = art.piece("A", "B")
	var right: Transform2D = art.transform(info, Vector2(500, 300), Vector2(600, 300), false)
	var left: Transform2D = art.transform(info, Vector2(600, 300), Vector2(500, 300), false)
	# the texture's "up" (−y) stays up on screen either way
	assert_float((right.basis_xform(Vector2.UP)).y).is_less(0.0)
	assert_float((left.basis_xform(Vector2.UP)).y).is_less(0.0)


func test_trunk_roots_are_drawn_thicker_within_the_girth_limit() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var info: Dictionary = art.piece("A", "B")
	var a := Vector2(0, 0)
	var b := Vector2(100, 0)
	var thin: float = art.transform(info, a, b, false).basis_xform(Vector2.DOWN).length()
	var trunk: Transform2D = art.transform(info, a, b, true)
	var thick: float = trunk.basis_xform(Vector2.DOWN).length()
	assert_float(thick).is_greater(thin)
	assert_float(thick).is_less_equal(trunk.basis_xform(Vector2.RIGHT).length() * 1.25 + 0.001)


func test_a_piece_is_scaled_about_evenly_on_short_and_long_roots() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var info: Dictionary = art.piece("A", "B")
	for length: float in [40.0, 100.0, 160.0, 400.0]:
		var xf: Transform2D = art.transform(info, Vector2.ZERO, Vector2(length, 0), false)
		var ratio: float = xf.basis_xform(Vector2.DOWN).length() / xf.basis_xform(Vector2.RIGHT).length()
		assert_float(ratio).is_between(1.0 / 1.25 - 0.001, 1.25 + 0.001)


func test_a_piece_too_long_for_its_root_is_cut_at_the_child_and_still_reaches_it() -> void:
	var art := RootsArt.new(_config(), _manifest())
	var info: Dictionary = art.piece("A", "B")
	var place: Dictionary = art.placement(info, Vector2.ZERO, Vector2(60, 0), false)
	var region: Rect2 = place["region"]
	assert_float(region.size.x).is_less(200.0)   # only the base part of the 200 px piece
	var xf: Transform2D = place["xf"]
	var tip: Vector2 = Vector2(region.size.x, float(info["start"][1]) + (float(info["end"][1]) - float(info["start"][1])) * region.size.x / 200.0)
	assert_vector(xf * tip).is_equal_approx(Vector2(60, 0), Vector2(0.5, 0.5))


func test_a_root_gets_a_piece_whose_length_fits_it() -> void:
	var manifest: Dictionary = _manifest()
	manifest["branches"][0]["end"] = [100, 40]   # b1: 100 px; b2, b3: ~200 px
	manifest["branches"][1]["end"] = [300, 41]
	var art := RootsArt.new(_config(), manifest)
	var span: float = 300.0 * 0.8   # b2 drawn at the wanted thickness (8/10) is 240 px long
	var picks: Dictionary = {}
	for i: int in 20:
		picks[String(art.piece("n%d" % i, "m", span, false)["file"])] = true
	assert_bool(picks.has("b1.png")).is_false()   # the short piece never fits a long root
	assert_bool(picks.has("b2.png")).is_true()


func test_owned_roots_are_brighter_than_unowned() -> void:
	var art := RootsArt.new(_config(), _manifest())
	assert_float(art.lit().v).is_greater(art.unlit().v)


func test_missing_spans_or_knots_make_the_art_unusable() -> void:
	assert_bool(RootsArt.new(_config(), _manifest()).is_usable()).is_true()
	assert_bool(RootsArt.new(_config(), {"knots": _manifest()["knots"], "branches": []}).is_usable()).is_false()
	assert_bool(RootsArt.new(_config(), {"knots": {}, "branches": _manifest()["branches"]}).is_usable()).is_false()
