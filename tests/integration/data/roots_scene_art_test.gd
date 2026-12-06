## The roots screen's painted yard (2026-12-06): the shipped roots_art.json names the back yard's
## tree and fence, both load; a missing picture gives null (the screen then draws its code shapes).
extends GdUnitTestSuite


func test_the_shipped_tree_and_fence_load() -> void:
	var config: Dictionary = RootsScene.load_config()
	assert_str(String(RootsScene.tree_info(config)["sprite"])).is_equal("res://assets/art/props/back_yard/crafting_tree_v2.png")
	assert_str(String(RootsScene.backdrop_info(config)["sprite"])).is_equal("res://assets/art/surfaces/wall_back_yard_fence.png")
	var art: Dictionary = RootsScreen.scene_textures(config)
	assert_object(art["tree"]).is_not_null()
	assert_object(art["backdrop"]).is_not_null()


func test_the_band_and_anchor_lie_inside_their_pictures() -> void:
	var config: Dictionary = RootsScene.load_config()
	var art: Dictionary = RootsScreen.scene_textures(config)
	var band: Rect2 = RootsScene.backdrop_info(config)["band"]
	assert_bool(Rect2(Vector2.ZERO, (art["backdrop"] as Texture2D).get_size()).encloses(band)).is_true()
	var anchor: Vector2 = RootsScene.tree_info(config)["anchor"]
	assert_bool(anchor.x > 0.0 and anchor.x < 1.0 and anchor.y > 0.0 and anchor.y <= 1.0).is_true()


func test_a_missing_picture_falls_back_to_the_code_drawing() -> void:
	var art: Dictionary = RootsScreen.scene_textures({"tree": {"sprite": "res://missing/tree.png"},
		"backdrop": {"sprite": "res://missing/fence.png"}})
	assert_object(art["tree"]).is_null()
	assert_object(art["backdrop"]).is_null()
