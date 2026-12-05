## The roots knots show the curses they unlock (user decision 2026-12-05, decision A): the details
## of R2/R3/R4/R6/R8/R10 list each curse with its anomaly ("Відкриває: Прокляття гуркоту (Вежа)").
extends GdUnitTestSuite

const KNOT_CURSES: Dictionary = {
	"R2": ["curse_bell", "curse_mourning"], "R3": ["curse_shroud", "curse_stillness"], "R4": ["curse_clatter"],
	"R6": ["curse_flicker"], "R8": ["curse_claret"], "R10": ["curse_doll", "curse_static"],
}

var _loot: GhostLoot
var _prog: CraftingProgression


func before_test() -> void:
	_loot = GhostLoot.new(JsonData.read(GhostLoot.LOOT_PATH))
	var board := CraftingBoard.new(JsonData.read(CraftingBoard.RECIPES_PATH), _loot)
	_prog = CraftingProgression.new(JsonData.read(CraftingProgression.PROGRESSION_PATH), board, _loot)


func test_each_room_knot_unlocks_its_curses() -> void:
	for knot: String in KNOT_CURSES:
		assert_array(_prog.unlocked_items(knot)).override_failure_message(knot) \
			.contains_exactly_in_any_order(KNOT_CURSES[knot])


func test_a_node_without_recipes_unlocks_nothing_and_shows_no_line() -> void:
	assert_array(_prog.unlocked_items("G1")).is_empty()
	assert_str(RootsScreen.opens_line([] as Array[String], {}, _loot)).is_empty()


func test_the_details_line_names_the_curse_and_its_anomaly() -> void:
	# Arrange
	var anomaly_of: Dictionary = RootsScreen.curse_anomalies(JsonData.read(AnomalySystem.PATH))
	# Act
	var line: String = RootsScreen.opens_line(_prog.unlocked_items("R4"), anomaly_of, _loot)
	# Assert
	assert_str(String(anomaly_of["curse_clatter"])).is_equal("tower")
	assert_str(line).contains(TranslationServer.translate("ITEM_curse_clatter"))
	assert_str(line).contains(TranslationServer.translate("ANOMALY_tower"))
	assert_str(line).contains(TranslationServer.translate("ROOTS_OPENS").replace("%s", "").strip_edges())


func test_every_room_knot_shows_a_line_with_each_curse() -> void:
	var anomaly_of: Dictionary = RootsScreen.curse_anomalies(JsonData.read(AnomalySystem.PATH))
	for knot: String in KNOT_CURSES:
		var line: String = RootsScreen.opens_line(_prog.unlocked_items(knot), anomaly_of, _loot)
		for curse: String in KNOT_CURSES[knot]:
			assert_str(line).override_failure_message(knot).contains(TranslationServer.translate(_loot.name_key(curse)))
