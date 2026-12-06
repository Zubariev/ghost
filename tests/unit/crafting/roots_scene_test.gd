## The painted yard above the roots screen's soil (2026-12-06; src/game/crafting/roots_scene.gd):
## defaults, data overrides, the tree's trunk on the foot and cut at the ground, the fence tiles.
extends GdUnitTestSuite

const IMAGE := Vector2(685, 698)
const FOOT := Vector2(640, 150)


func test_defaults_when_the_config_names_nothing() -> void:
	var tree: Dictionary = RootsScene.tree_info({})
	assert_str(String(tree["sprite"])).is_equal(RootsScene.TREE_SPRITE)
	assert_vector(tree["anchor"]).is_equal(RootsScene.TREE_ANCHOR)
	assert_float(float(tree["scale"])).is_equal(RootsScene.TREE_SCALE)
	assert_vector(tree["offset"]).is_equal(Vector2.ZERO)
	assert_bool(bool(tree["flip"])).is_false()
	var backdrop: Dictionary = RootsScene.backdrop_info({})
	assert_str(String(backdrop["sprite"])).is_equal(RootsScene.BACKDROP_SPRITE)
	assert_that(backdrop["band"]).is_equal(RootsScene.BACKDROP_BAND)


func test_data_overrides_every_field() -> void:
	var config: Dictionary = {
		"tree": {"sprite": "res://t.png", "anchor": [0.25, 0.5], "scale": 2.0, "offset": [10, -4], "flip": true},
		"backdrop": {"sprite": "res://b.png", "band": [0, 10, 100, 50]},
	}
	var tree: Dictionary = RootsScene.tree_info(config)
	assert_str(String(tree["sprite"])).is_equal("res://t.png")
	assert_vector(tree["anchor"]).is_equal(Vector2(0.25, 0.5))
	assert_float(float(tree["scale"])).is_equal(2.0)
	assert_vector(tree["offset"]).is_equal(Vector2(10, -4))
	assert_bool(bool(tree["flip"])).is_true()
	var backdrop: Dictionary = RootsScene.backdrop_info(config)
	assert_str(String(backdrop["sprite"])).is_equal("res://b.png")
	assert_that(backdrop["band"]).is_equal(Rect2(0, 10, 100, 50))


func test_the_trunk_anchor_lands_on_the_foot_and_the_picture_is_cut_there() -> void:
	var info: Dictionary = RootsScene.tree_info({})
	var place: Dictionary = RootsScene.tree_placement(info, IMAGE, FOOT)
	var xf: Transform2D = place["xf"]
	var region: Rect2 = place["region"]
	var at: Vector2 = place["at"]
	# the anchor point of the picture (drawn at `at` + anchor px = origin) is the foot
	assert_vector(xf * (at + Vector2(info["anchor"]) * IMAGE)).is_equal_approx(FOOT, Vector2(0.01, 0.01))
	# nothing below the anchor row is drawn: the painted roots stay out of the soil
	assert_float(region.end.y).is_equal_approx(RootsScene.TREE_ANCHOR.y * IMAGE.y, 0.01)
	assert_float((xf * (at + Vector2(0, region.size.y))).y).is_equal_approx(FOOT.y, 0.01)
	# scaled as the data says
	assert_float(xf.get_scale().y).is_equal_approx(RootsScene.TREE_SCALE, 0.0001)


func test_offset_and_flip_move_and_mirror_the_tree() -> void:
	var info: Dictionary = RootsScene.tree_info({"tree": {"offset": [30, 0], "flip": true, "anchor": [0.25, 1.0], "scale": 1.0}})
	var place: Dictionary = RootsScene.tree_placement(info, Vector2(100, 100), FOOT)
	var xf: Transform2D = place["xf"]
	var at: Vector2 = place["at"]
	assert_vector(xf * (at + Vector2(25, 100))).is_equal_approx(FOOT + Vector2(30, 0), Vector2(0.01, 0.01))
	# mirrored: the picture's left edge lands right of the anchor
	assert_float((xf * at).x).is_greater(FOOT.x + 30.0)


func test_backdrop_tiles_cover_the_strip_at_its_height() -> void:
	var tiles: Array[Rect2] = RootsScene.backdrop_tiles(RootsScene.backdrop_info({}), 1280.0, 150.0)
	assert_int(tiles.size()).is_equal(5)   # a 512 x 300 band at 150 px tall is 256 px wide
	assert_float(tiles[0].size.x).is_equal_approx(256.0, 0.01)
	for tile: Rect2 in tiles:
		assert_float(tile.size.y).is_equal(150.0)
		assert_float(tile.position.y).is_equal(0.0)
	assert_float(tiles[-1].end.x).is_greater_equal(1280.0)


func test_an_empty_band_draws_no_tiles() -> void:
	assert_array(RootsScene.backdrop_tiles({"band": Rect2()}, 1280.0, 150.0)).is_empty()
