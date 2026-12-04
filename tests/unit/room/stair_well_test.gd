## The two-layer stairwell (user decision 2026-12-04, docs/art/environments/UPPER_CORRIDOR.md §6):
## where a person going down is cut (the opening's front edge, only on the stairs and below the
## floor), how a part is clipped, and the well / rail data in PropVisuals.
extends GdUnitTestSuite

## The upper corridor's staircase (furniture.json) and opening (movement.json footprint × 2), room 6 × 2.5 m.
const ROOM_M := Vector2(6.0, 2.5)
const STAIRS_UV := Vector2(0.3433, 0.2)
const OPENING_M := Vector2(2.1, 0.9)
const WELL_PATH := "res://test/placeholder_well.png"
## The cut line's height above the front edge (visual_style.json stair_wells cut_height_m) and a
## point of the corridor path behind the rail (movement.json stairs.upper_corridor: v 0.10).
const CUT_HEIGHT_M: float = 0.5
const PATH_UV := Vector2(0.38, 0.10)


func before_test() -> void:
	RoomGeometry.set_room(ROOM_M)


func after() -> void:
	RoomView.reset()


func test_the_front_edge_is_the_openings_front_line_on_screen() -> void:
	# Act
	var edge: float = StairWell.front_edge_y(STAIRS_UV, OPENING_M)
	# Assert: v 0.2 + 0.45 m / 2.5 m = 0.38
	assert_float(edge).is_equal_approx(RoomGeometry.to_screen(Vector2(0.5, 0.38)).y, 0.01)
	assert_float(edge).is_greater(RoomGeometry.to_screen(STAIRS_UV).y)


func test_on_the_stairs_below_the_floor_the_figure_is_cut_at_the_edge() -> void:
	var edge: float = StairWell.front_edge_y(STAIRS_UV, OPENING_M)
	assert_float(StairWell.clip_y(true, -0.6, edge)).is_equal(edge)


func test_on_the_stairs_at_floor_level_nothing_is_cut() -> void:
	var edge: float = StairWell.front_edge_y(STAIRS_UV, OPENING_M)
	assert_float(StairWell.clip_y(true, 0.0, edge)).is_equal(INF)


func test_off_the_stairs_nothing_is_cut() -> void:
	var edge: float = StairWell.front_edge_y(STAIRS_UV, OPENING_M)
	assert_float(StairWell.clip_y(false, -0.6, edge)).is_equal(INF)


func test_in_a_room_without_a_well_nothing_is_cut() -> void:
	assert_float(StairWell.clip_y(true, -0.6, INF)).is_equal(INF)


func test_the_cut_line_at_zero_height_is_the_front_edge() -> void:
	assert_float(StairWell.cut_line_y(STAIRS_UV, OPENING_M, 0.0)).is_equal_approx(StairWell.front_edge_y(STAIRS_UV, OPENING_M), 0.001)


func test_the_cut_line_rises_with_its_height_above_the_edge() -> void:
	# Arrange: 0.5 m (the shipped cut_height_m, inside the rail's handrail)
	var edge: float = StairWell.front_edge_y(STAIRS_UV, OPENING_M)
	# Act
	var cut: float = StairWell.cut_line_y(STAIRS_UV, OPENING_M, CUT_HEIGHT_M)
	# Assert: higher on screen by 0.5 m at the front edge's depth (v 0.38)
	assert_float(cut).is_equal_approx(edge - CUT_HEIGHT_M * RoomGeometry.px_per_m(0.38), 0.01)


func test_behind_the_rail_the_cut_line_is_about_the_floor_at_the_paths_depth() -> void:
	# the path walks at v 0.10: there the handrail's line is the floor, within a metre's tenth,
	# so a figure shows only its height plus its (negative) lift above the rail
	var cut: float = StairWell.cut_line_y(STAIRS_UV, OPENING_M, CUT_HEIGHT_M)
	assert_float(cut).is_between(RoomGeometry.project(PATH_UV, 0.1).y, RoomGeometry.project(PATH_UV, -0.1).y)


func test_a_figure_sinking_a_little_already_loses_its_feet() -> void:
	# the first step down (movement.json: lift -0.4): the feet are below the cut, hidden
	var cut: float = StairWell.cut_line_y(STAIRS_UV, OPENING_M, CUT_HEIGHT_M)
	assert_float(RoomGeometry.project(PATH_UV, -0.4).y).is_greater(cut)


func test_deep_in_the_well_only_head_and_shoulders_rise_above_the_cut() -> void:
	# an adult (1.7 m) at lift -1.2: the top half metre shows, the chest and below are cut
	var cut: float = StairWell.cut_line_y(STAIRS_UV, OPENING_M, CUT_HEIGHT_M)
	assert_float(RoomGeometry.project(PATH_UV, -1.2 + 1.7).y).is_less(cut)
	assert_float(RoomGeometry.project(PATH_UV, -1.2 + 1.0).y).is_greater(cut)


func test_the_flat_hole_has_its_tread_lines_near_its_left_end_inside_it() -> void:
	# Arrange
	var q: PackedVector2Array = StairWell.quad(STAIRS_UV, OPENING_M)
	# Act
	var lines: Array[PackedVector2Array] = StairWell.tread_lines(STAIRS_UV, OPENING_M)
	# Assert: left to right, in the left half, from below the back edge to no lower than the front edge
	assert_int(lines.size()).is_equal(StairWell.TREADS)
	var last_x: float = q[3].x
	for line: PackedVector2Array in lines:
		assert_float(line[0].x).is_greater(last_x)
		assert_float(line[0].x).is_less(q[3].x + (q[2].x - q[3].x) / 2.0)
		assert_float(line[0].y).is_greater(q[0].y)
		assert_float(line[1].y).is_less_equal(q[3].y + 0.001)
		assert_float(line[1].y).is_greater(line[0].y)
		last_x = line[0].x


func test_a_part_across_the_edge_keeps_only_what_is_above_it() -> void:
	# Arrange: a 10 × 20 px rectangle from y 0 to 20, cut at y 5
	var points := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 20), Vector2(0, 20)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	# Act
	var kept: Array = StairWell.clip_above(points, uvs, 5.0)
	# Assert
	var p: PackedVector2Array = kept[0]
	var uv: PackedVector2Array = kept[1]
	assert_int(p.size()).is_equal(4)
	for i: int in p.size():
		assert_float(p[i].y).is_less_equal(5.0)
		assert_float(uv[i].y).is_equal_approx(p[i].y / 20.0, 0.0001)


func test_a_turned_part_is_cut_along_the_screen_line() -> void:
	# a diamond (a part turned 45°) cut through its middle: a triangle, its uvs on the cut halfway
	var points := PackedVector2Array([Vector2(0, -10), Vector2(10, 0), Vector2(0, 10), Vector2(-10, 0)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var kept: Array = StairWell.clip_above(points, uvs, 0.0)
	assert_int((kept[0] as PackedVector2Array).size()).is_equal(3)


func test_a_part_wholly_below_the_edge_is_not_drawn() -> void:
	var points := PackedVector2Array([Vector2(0, 10), Vector2(10, 10), Vector2(10, 20), Vector2(0, 20)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var kept: Array = StairWell.clip_above(points, uvs, 5.0)
	assert_int((kept[0] as PackedVector2Array).size()).is_equal(0)


func test_the_well_layer_is_drawn_once_its_image_exists() -> void:
	# Arrange: a placeholder well image, here only (the shipped config has none until the art is cut)
	var placeholder := ImageTexture.create_from_image(Image.create(8, 4, false, Image.FORMAT_RGBA8))
	var config: Dictionary = {"stair_wells": {"upper_corridor": {"kind": "stairs", "size_m": [2.1, 0.9], "sprite": WELL_PATH}},
		"sprites": {"upper_corridor/stairs": {"sprite": "res://test/rail.png"}}}
	var visuals := PropVisuals.new(config, func(path: String) -> Texture2D: return placeholder if path == WELL_PATH else null)
	# Act / Assert: the well under people, the staircase sprite stays the sorted rail
	assert_object(visuals.stair_well_texture("upper_corridor")).is_same(placeholder)
	assert_vector(visuals.stair_well("upper_corridor")["size_m"]).is_equal(OPENING_M)
	assert_str(visuals.sprite_path("stairs", "", &"", "upper_corridor")).is_equal("res://test/rail.png")
	assert_dict(visuals.stair_well("hall")).is_empty()
	assert_object(visuals.stair_well_texture("hall")).is_null()


func test_without_the_image_the_room_still_cuts_and_has_no_well_texture() -> void:
	var visuals := PropVisuals.new({"stair_wells": {"upper_corridor": {"kind": "stairs", "size_m": [2.1, 0.9]}}})
	assert_dict(visuals.stair_well("upper_corridor")).is_not_empty()
	assert_object(visuals.stair_well_texture("upper_corridor")).is_null()


func test_the_flat_hole_colour_comes_from_the_data() -> void:
	# Arrange / Act
	var visuals := PropVisuals.new({"stair_wells": {"upper_corridor": {"kind": "stairs", "size_m": [2.1, 0.9], "color": "1f1611"}}})
	# Assert
	assert_object(visuals.stair_well("upper_corridor")["color"]).is_equal(Color("1f1611"))


func test_the_cut_height_comes_from_the_data_and_defaults_to_the_edge() -> void:
	var shipped := PropVisuals.new({"stair_wells": {"upper_corridor": {"kind": "stairs", "size_m": [2.1, 0.9], "cut_height_m": 0.5}}})
	var bare := PropVisuals.new({"stair_wells": {"upper_corridor": {"kind": "stairs", "size_m": [2.1, 0.9]}}})
	assert_float(float(shipped.stair_well("upper_corridor")["cut_height_m"])).is_equal(0.5)
	assert_float(float(bare.stair_well("upper_corridor")["cut_height_m"])).is_equal(0.0)


func test_the_opening_quad_is_narrower_at_the_back() -> void:
	var q: PackedVector2Array = StairWell.quad(STAIRS_UV, OPENING_M)
	assert_float(q[1].x - q[0].x).is_less(q[2].x - q[3].x)
	assert_float(q[0].y).is_less(q[3].y)
