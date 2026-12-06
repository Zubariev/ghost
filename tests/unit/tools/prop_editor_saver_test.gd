## Saving the prop layout editor's edits (2026-12-06): values written as the data files write
## them, only changed entries rewritten, an entry found by its content, and nothing written when
## the file changed underneath. Text in, text out: no files.
extends GdUnitTestSuite

const TEXT: String = """{
	"_source": "test",
	"rooms": {
		"a": [
			{
				"kind": "box",
				"u": 0.2,
				"v": 0.8
			},
			{
				"kind": "lamp",
				"u": 0.5,
				"v": 0.0
			}
		],
		"b": [
			{
				"kind": "sofa",
				"u": 0.25,
				"v": 0.5,
				"blocks_sight": [
					1.0,
					0.5
				]
			}
		]
	},
	"object_seats": {
		"meal": [
			[
				2.0,
				1.75
			],
			[]
		]
	}
}
"""


func _change(room: String, index: int, original: Dictionary, current: Dictionary) -> Dictionary:
	return {"room": room, "index": index, "original": original, "current": current}


func test_numbers_are_written_as_python_writes_them() -> void:
	assert_str(PropEditorSaver.number(0.3)).is_equal("0.3")
	assert_str(PropEditorSaver.number(2.0)).is_equal("2.0")
	assert_str(PropEditorSaver.number(0.2444)).is_equal("0.2444")
	assert_str(PropEditorSaver.number(-1.85)).is_equal("-1.85")
	assert_str(PropEditorSaver.number(0.0)).is_equal("0.0")


func test_entry_is_written_in_the_files_tab_format() -> void:
	# Act
	var text: String = PropEditorSaver.to_json({"kind": "sofa", "u": 0.25, "flip": true, "size_m": [1.0, 0.5]}, 3)
	# Assert
	assert_str(text).is_equal("{\n\t\t\t\t\"kind\": \"sofa\",\n\t\t\t\t\"u\": 0.25,\n\t\t\t\t\"flip\": true,\n\t\t\t\t\"size_m\": [\n\t\t\t\t\t1.0,\n\t\t\t\t\t0.5\n\t\t\t\t]\n\t\t\t}")


func test_unchanged_entry_rewrites_to_the_same_text() -> void:
	# Arrange
	var data: Dictionary = JSON.parse_string(TEXT)
	# Act: write the file's own sofa back
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [_change("b", 0, data["rooms"]["b"][0], data["rooms"]["b"][0])], {})
	# Assert
	assert_str(result["text"]).is_equal(TEXT)


func test_only_the_changed_entry_differs() -> void:
	# Arrange
	var data: Dictionary = JSON.parse_string(TEXT)
	var moved: Dictionary = (data["rooms"]["a"][0] as Dictionary).duplicate()
	moved["u"] = 0.35
	moved["scale"] = 1.5
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [_change("a", 0, data["rooms"]["a"][0], moved)], {})
	# Assert: the box's lines changed, one line added; every other line identical
	assert_bool(result["ok"]).is_true()
	var before: PackedStringArray = TEXT.split("\n")
	var after: PackedStringArray = String(result["text"]).split("\n")
	assert_int(after.size()).is_equal(before.size() + 1)
	assert_str(after[6]).is_equal("\t\t\t\t\"u\": 0.35,")
	assert_str(after[8]).is_equal("\t\t\t\t\"scale\": 1.5")
	for i: int in range(10, after.size()):
		assert_str(after[i]).is_equal(before[i - 1])
	var reread: Dictionary = JSON.parse_string(result["text"])
	assert_float(float(reread["rooms"]["a"][0]["u"])).is_equal(0.35)
	assert_float(float(reread["rooms"]["a"][1]["u"])).is_equal(0.5)


func test_entry_is_found_by_its_content_when_others_were_added_before_it() -> void:
	# Arrange: someone inserted an entry at the start of room "a" since the editor loaded
	var data: Dictionary = JSON.parse_string(TEXT)
	var lamp: Dictionary = data["rooms"]["a"][1]
	var shifted: String = TEXT.replace("\t\t\"a\": [\n", "\t\t\"a\": [\n\t\t\t{\n\t\t\t\t\"kind\": \"crate\",\n\t\t\t\t\"u\": 0.9,\n\t\t\t\t\"v\": 0.9\n\t\t\t},\n")
	var moved: Dictionary = lamp.duplicate()
	moved["u"] = 0.6
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(shifted, [_change("a", 1, lamp, moved)], {})
	# Assert: the lamp (now third) moved; the crate kept
	var reread: Dictionary = JSON.parse_string(result["text"])
	assert_str(String(reread["rooms"]["a"][0]["kind"])).is_equal("crate")
	assert_float(float(reread["rooms"]["a"][2]["u"])).is_equal(0.6)


func test_nothing_is_written_when_the_entry_changed_on_disk() -> void:
	# Arrange: the editor loaded the box at u 0.1, the file now says 0.2
	var original: Dictionary = {"kind": "box", "u": 0.1, "v": 0.8}
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [_change("a", 0, original, {"kind": "box", "u": 0.4, "v": 0.8})], {})
	# Assert
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).contains("a #0 (box) changed in furniture.json")


func test_use_places_are_rewritten_in_place() -> void:
	# Arrange
	var data: Dictionary = JSON.parse_string(TEXT)
	var seats: Dictionary = {"meal": {"original": data["object_seats"]["meal"], "current": [[2.4, 1.75], []]}}
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [], seats)
	# Assert
	assert_str(result["text"]).is_equal(TEXT.replace("\t\t\t\t2.0,\n\t\t\t\t1.75", "\t\t\t\t2.4,\n\t\t\t\t1.75"))


func test_stairs_path_is_written_on_one_line() -> void:
	# Arrange
	var text: String = "{\n\t\"stairs\": {\n\t\t\"hall\": {\"path\": [[0.52, 0.20, 0.0, 1.0], [0.48, 0.10, 0.38, 1.0]]}\n\t},\n\t\"walk_speed\": 1.1\n}\n"
	var stairs: Dictionary = {"hall": {"original": [[0.52, 0.2, 0.0, 1.0], [0.48, 0.1, 0.38, 1.0]], "current": [[0.62, 0.2, 0.0, 1.0], [0.58, 0.1, 0.38, 1.0]]}}
	# Act
	var result: Dictionary = PropEditorSaver.splice_stairs(text, stairs)
	# Assert
	assert_str(result["text"]).is_equal(text.replace("[[0.52, 0.20, 0.0, 1.0], [0.48, 0.10, 0.38, 1.0]]", "[[0.62, 0.2, 0.0, 1.0], [0.58, 0.1, 0.38, 1.0]]"))


func test_deleted_entry_is_cut_with_its_comma_and_other_lines_stay() -> void:
	# Arrange
	var data: Dictionary = JSON.parse_string(TEXT)
	# Act: the box (first of two)
	var first: Dictionary = PropEditorSaver.splice_furniture(TEXT, [], {}, [{"room": "a", "index": 0, "original": data["rooms"]["a"][0]}])
	# Act: the lamp (last of two)
	var last: Dictionary = PropEditorSaver.splice_furniture(TEXT, [], {}, [{"room": "a", "index": 1, "original": data["rooms"]["a"][1]}])
	# Act: the only sofa of room b
	var only: Dictionary = PropEditorSaver.splice_furniture(TEXT, [], {}, [{"room": "b", "index": 0, "original": data["rooms"]["b"][0]}])
	# Assert: exactly the entry's five lines go, everything else byte for byte
	assert_str(first["text"]).is_equal(TEXT.replace("\t\t\t{\n\t\t\t\t\"kind\": \"box\",\n\t\t\t\t\"u\": 0.2,\n\t\t\t\t\"v\": 0.8\n\t\t\t},\n", ""))
	assert_str(last["text"]).is_equal(TEXT.replace("},\n\t\t\t{\n\t\t\t\t\"kind\": \"lamp\",\n\t\t\t\t\"u\": 0.5,\n\t\t\t\t\"v\": 0.0\n\t\t\t}\n", "}\n"))
	assert_bool(JSON.parse_string(only["text"])["rooms"]["b"].is_empty()).is_true()
	assert_str(String(only["text"]).substr(0, TEXT.find("\"b\""))).is_equal(TEXT.substr(0, TEXT.find("\"b\"")))


func test_deleting_both_entries_and_editing_beside_a_deletion() -> void:
	# Arrange
	var data: Dictionary = JSON.parse_string(TEXT)
	var gone: Array[Dictionary] = [{"room": "a", "index": 0, "original": data["rooms"]["a"][0]}, {"room": "a", "index": 1, "original": data["rooms"]["a"][1]}]
	var sofa: Dictionary = (data["rooms"]["b"][0] as Dictionary).duplicate(true)
	sofa["u"] = 0.3
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [_change("b", 0, data["rooms"]["b"][0], sofa)], {}, gone)
	# Assert
	var reread: Dictionary = JSON.parse_string(result["text"])
	assert_array(reread["rooms"]["a"]).is_empty()
	assert_float(float(reread["rooms"]["b"][0]["u"])).is_equal(0.3)


func test_deletion_is_refused_when_the_entry_changed_on_disk() -> void:
	# Act
	var result: Dictionary = PropEditorSaver.splice_furniture(TEXT, [], {}, [{"room": "a", "index": 0, "original": {"kind": "box", "u": 0.9, "v": 0.8}}])
	# Assert
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).contains("a #0 (box) changed in furniture.json")
