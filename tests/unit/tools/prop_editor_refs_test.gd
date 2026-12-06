## What the game refers to, found by scanning its data (prop layout editor delete, 2026-12-06):
## a piece whose object, hiding spot or pickup is named anywhere is never deleted; a kind named
## by the data cannot lose its last piece (in the named room, or in the house).
extends GdUnitTestSuite


func _refs() -> PropEditorRefs:
	return PropEditorRefs.new({
		"loot.json": {"spots": {"hide_hall_chest": {"items": []}}, "bin": {"kind": "trash_bin"}},
		"anomalies.json": {"anomalies": [{"id": "girl", "room": "hall", "anchor": "stairs", "_note": "chair"}]},
		"rooms.json": {"objects": [{"id": "window_hall", "kind": "window"}]}})


func test_hiding_spot_and_object_are_always_refused() -> void:
	# Arrange
	var refs: PropEditorRefs = _refs()
	var chest: Dictionary = {"kind": "chest", "u": 0.5, "v": 0.5, "hide_id": "hide_hall_chest"}
	var window: Dictionary = {"kind": "window", "u": 0.5, "v": 0.0, "object": "window_hall"}
	# Act
	var a: Array[String] = refs.uses("hall", chest, {"hall": [chest]})
	var b: Array[String] = refs.uses("hall", window, {"hall": [window]})
	# Assert
	assert_str(", ".join(a)).contains("hiding spot hide_hall_chest").contains("loot.json")
	assert_str(", ".join(b)).contains("object window_hall").contains("rooms.json")


func test_last_piece_of_a_named_kind_is_refused_only_in_its_room() -> void:
	# Arrange: the hall's anomaly anchors on the stairs
	var refs: PropEditorRefs = _refs()
	var stairs: Dictionary = {"kind": "stairs", "u": 0.5, "v": 0.2}
	# Act / Assert: the only stairs in the hall: refused; stairs elsewhere: free
	assert_str(", ".join(refs.uses("hall", stairs, {"hall": [stairs]}))).contains("anomalies.json (girl)")
	assert_array(refs.uses("kitchen", stairs, {"kitchen": [stairs]})).is_empty()


func test_one_of_several_pieces_of_a_named_kind_is_free() -> void:
	# Arrange: the bin kind is named house-wide
	var refs: PropEditorRefs = _refs()
	var bin_a: Dictionary = {"kind": "trash_bin", "u": 0.1, "v": 0.5}
	var bin_b: Dictionary = {"kind": "trash_bin", "u": 0.9, "v": 0.5}
	# Act / Assert
	assert_array(refs.uses("hall", bin_a, {"hall": [bin_a], "kitchen": [bin_b]})).is_empty()
	assert_str(", ".join(refs.uses("hall", bin_a, {"hall": [bin_a]}))).contains("last trash_bin in the house")


func test_comments_and_unnamed_decor_are_not_references() -> void:
	# Arrange: "chair" appears only in a "_note"
	var refs: PropEditorRefs = _refs()
	var chair: Dictionary = {"kind": "chair", "u": 0.5, "v": 0.5, "decor": true}
	# Act / Assert
	assert_array(refs.uses("hall", chair, {"hall": [chair]})).is_empty()
