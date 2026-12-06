## Saving the roots mode's edits into progression.json (2026-12-06): only the edited layout,
## coffin and trunk-foot values are rewritten, a new field goes in after the object's last one,
## every other byte stays, and nothing is written when the file changed underneath. Text in,
## text out: no files.
extends GdUnitTestSuite

const TEXT: String = """{
	"_source": "test",
	"branches": [
		{
			"id": "trunk",
			"direction": [
				0,
				1
			]
		},
		{
			"id": "rooms",
			"coffin": {
				"x": 100,
				"y": 480
			}
		}
	],
	"nodes": [
		{
			"id": "T0",
			"branch": "trunk",
			"parents": [],
			"tier": 0,
			"layout": {
				"x": 640,
				"y": 200
			}
		},
		{
			"id": "R1",
			"branch": "rooms",
			"parents": [
				"T0"
			],
			"layout": {
				"x": 540,
				"y": 300
			}
		}
	]
}
"""


func _model() -> RootsEditorModel:
	return RootsEditorModel.new(JSON.parse_string(TEXT), {}, {})


func test_nothing_changed_writes_the_same_text() -> void:
	var result: Dictionary = RootsEditorSaver.splice(TEXT, _model().changes())
	assert_bool(result["ok"]).is_true()
	assert_str(result["text"]).is_equal(TEXT)


func test_a_moved_knot_changes_only_its_layout_lines() -> void:
	var model := _model()
	model.move_by("R1", Vector2(5, 25))
	var result: Dictionary = RootsEditorSaver.splice(TEXT, model.changes())
	assert_bool(result["ok"]).is_true()
	var expected: String = TEXT.replace("\"x\": 540,\n\t\t\t\t\"y\": 300", "\"x\": 545,\n\t\t\t\t\"y\": 325")
	assert_str(result["text"]).is_equal(expected)
	assert_int(_diff_lines(TEXT, result["text"])).is_equal(2)


func test_scale_turn_and_mirror_are_written_inside_the_layout() -> void:
	var model := _model()
	model.scale_by("T0", 1.5)
	model.rotate_by("T0", 15.0)
	model.toggle_flip("T0")
	var result: Dictionary = RootsEditorSaver.splice(TEXT, model.changes())
	var expected: String = TEXT.replace("\"x\": 640,\n\t\t\t\t\"y\": 200\n",
		"\"x\": 640,\n\t\t\t\t\"y\": 200,\n\t\t\t\t\"scale\": 1.5,\n\t\t\t\t\"rot_deg\": 15.0,\n\t\t\t\t\"flip\": true\n")
	assert_str(result["text"]).is_equal(expected)
	var back: Dictionary = JSON.parse_string(result["text"])
	assert_float(RootsLayout.new(back).scale_of("T0")).is_equal(1.5)


func test_the_coffin_is_rewritten_in_place() -> void:
	var model := _model()
	model.move_by(RootsEditorModel.COFFIN, Vector2(10, 0))
	var result: Dictionary = RootsEditorSaver.splice(TEXT, model.changes())
	assert_str(result["text"]).is_equal(TEXT.replace("\"x\": 100,", "\"x\": 110,"))


func test_a_moved_trunk_foot_is_added_to_the_trunk_branch() -> void:
	var model := _model()
	model.move_by(RootsEditorModel.TRUNK_FOOT, Vector2(-10, 5))
	var result: Dictionary = RootsEditorSaver.splice(TEXT, model.changes())
	var expected: String = TEXT.replace("\t\t\t\t1\n\t\t\t]\n\t\t},",
		"\t\t\t\t1\n\t\t\t],\n\t\t\t\"foot\": {\n\t\t\t\t\"x\": 630,\n\t\t\t\t\"y\": 155\n\t\t\t}\n\t\t},")
	assert_str(result["text"]).is_equal(expected)
	assert_vector(RootsLayout.new(JSON.parse_string(result["text"])).trunk_foot()).is_equal(Vector2(630, 155))


func test_a_node_changed_on_disk_meanwhile_writes_nothing() -> void:
	var model := _model()
	model.move_by("R1", Vector2(5, 0))
	var other: String = TEXT.replace("\"x\": 540", "\"x\": 500")
	var result: Dictionary = RootsEditorSaver.splice(other, model.changes())
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).contains("R1")


func test_the_real_file_writes_back_byte_for_byte() -> void:
	var text: String = FileAccess.get_file_as_string(CraftingProgression.PROGRESSION_PATH)
	var model := RootsEditorModel.new(JSON.parse_string(text), {}, {})
	assert_str(RootsEditorSaver.splice(text, model.changes())["text"]).is_equal(text)
	model.move_by("R5", Vector2(5, 0))
	assert_int(_diff_lines(text, RootsEditorSaver.splice(text, model.changes())["text"])).is_equal(1)


func _diff_lines(a: String, b: String) -> int:
	var la: PackedStringArray = a.split("\n")
	var lb: PackedStringArray = b.split("\n")
	var n: int = absi(la.size() - lb.size())
	for i: int in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			n += 1
	return n
