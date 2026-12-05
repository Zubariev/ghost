## The curse icon (user decision 2026-12-05): every curse item is drawn in code as a scrap of old
## paper with torn edges (no painted image, no wax seal), the same in the bar, the crafting screen
## and the drag preview (all draw through ItemArt).
extends GdUnitTestSuite

const SIZE: float = 40.0


func test_every_curse_item_uses_the_code_drawn_paper_icon() -> void:
	var items: Dictionary = JsonData.read(GhostLoot.LOOT_PATH)["items"]
	var curses: int = 0
	for id: String in items:
		if String(items[id].get("kind", "")) == "curse":
			curses += 1
			assert_str(String(items[id].get("icon", ""))).override_failure_message(id).is_equal("curse")
	assert_int(curses).is_greater(0)
	assert_object(ItemArt.painted("curse")).is_null()
	assert_bool(ItemArt.has_code_drawing("curse")).is_true()


func test_the_paper_outline_is_a_torn_sheet_inside_its_square() -> void:
	# Arrange
	var c := Vector2(100, 100)
	# Act
	var outline: PackedVector2Array = ItemArt.curse_paper_outline(c, SIZE / 40.0)
	# Assert: many points (torn edges, not a plain 4-corner card), all inside the icon's square
	assert_int(outline.size()).is_greater(12)
	var box := Rect2(c - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE))
	for p: Vector2 in outline:
		assert_bool(box.has_point(p)).override_failure_message(str(p)).is_true()
	var area: float = 0.0
	for i: int in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	assert_float(absf(area) * 0.5).is_greater(SIZE * SIZE * 0.25)   # a sheet, not a sliver
	assert_bool(Geometry2D.triangulate_polygon(outline).is_empty()).is_false()   # drawable


func test_the_outline_never_changes_between_draws() -> void:
	assert_array(Array(ItemArt.curse_paper_outline(Vector2.ZERO, 1.0))) \
		.is_equal(Array(ItemArt.curse_paper_outline(Vector2.ZERO, 1.0)))
