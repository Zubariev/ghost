## The prop layout editor saving into the game's real data format (2026-12-06): every entry of
## furniture.json writes back byte for byte, and a save into copies of the data files (never the
## real ones) leaves a backup, changes only the edited entries, and the house read back from them
## has the edited places.
extends GdUnitTestSuite

const DIR: String = "user://prop_editor_save_test"


func after_test() -> void:
	_remove(ProjectSettings.globalize_path(DIR))


func _remove(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_remove(path.path_join(sub))
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


func _model(furniture_path: String, movement_path: String) -> PropEditorModel:
	var sizes: Dictionary = {}
	var rooms: Dictionary = JsonData.read("res://assets/data/house/rooms.json")
	for room: Dictionary in rooms["rooms"]:
		var s: Array = room.get("size_m", [1.0, 1.0])
		sizes[String(room["id"])] = Vector2(float(s[0]), float(s[1]))
	return PropEditorModel.new(JsonData.read(furniture_path), JsonData.read(movement_path), sizes)


func test_every_real_entry_writes_back_byte_for_byte() -> void:
	# Arrange
	var text: String = FileAccess.get_file_as_string(PropEditorSaver.FURNITURE)
	var data: Dictionary = JSON.parse_string(text)
	var root: Dictionary = JsonSpans.scan(text)
	var checked: int = 0
	# Act / Assert
	for room_id: String in data["rooms"]:
		var entries: Array = data["rooms"][room_id]
		for i: int in entries.size():
			var node: Dictionary = JsonSpans.at(root, ["rooms", room_id, i])
			var original: String = text.substr(int(node["s"]), int(node["e"]) - int(node["s"]))
			assert_str(PropEditorSaver.to_json(entries[i], 3)).override_failure_message("%s #%d is not written back as it was" % [room_id, i]).is_equal(original)
			checked += 1
	for object_id: String in data["object_seats"]:
		var seats: Dictionary = JsonSpans.at(root, ["object_seats", object_id])
		assert_str(PropEditorSaver.to_json(data["object_seats"][object_id], 2)).is_equal(text.substr(int(seats["s"]), int(seats["e"]) - int(seats["s"])))
	assert_int(checked).is_greater(100)


func test_save_writes_only_the_edits_backs_up_and_the_house_reads_them() -> void:
	# Arrange: copies of the real data files
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var furniture_path: String = DIR.path_join("furniture.json")
	var movement_path: String = DIR.path_join("movement.json")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(PropEditorSaver.FURNITURE), ProjectSettings.globalize_path(furniture_path))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(PropEditorSaver.MOVEMENT), ProjectSettings.globalize_path(movement_path))
	var before: String = FileAccess.get_file_as_string(furniture_path)
	var movement_before: String = FileAccess.get_file_as_string(movement_path)
	var model: PropEditorModel = _model(furniture_path, movement_path)
	var sofa: int = -1
	for i: int in model.count("living_room"):
		if String(model.piece("living_room", i)["kind"]) == "sofa":
			sofa = i
	model.move_to("living_room", sofa, Vector2(0.4, 0.6))
	model.scale_by("living_room", sofa, 1.25)
	model.rotate_by("living_room", sofa, 10.0)
	model.toggle_flip("living_room", sofa)
	# Act
	var result: Dictionary = PropEditorSaver.save(model, furniture_path, movement_path, DIR.path_join("backups"))
	# Assert: saved, backed up, the model clean again
	assert_bool(result["ok"]).override_failure_message(String(result["message"])).is_true()
	assert_str(FileAccess.get_file_as_string(String(result["backup"]).path_join("furniture.json"))).is_equal(before)
	assert_bool(FileAccess.file_exists(DIR.path_join("backups/.gitignore"))).is_true()
	assert_bool(model.is_dirty()).is_false()
	# only the sofa's lines differ: same lines before it, same lines after it
	var old_lines: PackedStringArray = before.split("\n")
	var new_lines: PackedStringArray = FileAccess.get_file_as_string(furniture_path).split("\n")
	var head: int = 0
	while old_lines[head] == new_lines[head]:
		head += 1
	var tail: int = 0
	while old_lines[old_lines.size() - 1 - tail] == new_lines[new_lines.size() - 1 - tail]:
		tail += 1
	assert_int(new_lines.size() - head - tail).is_less_equal(12)
	assert_str(FileAccess.get_file_as_string(movement_path)).is_equal(movement_before)   # no stairs moved
	# the house read back from the saved file has the sofa where it was put, posed
	var saved: Dictionary = JsonData.read(furniture_path)
	var layout := RoomLayout.new(saved["rooms"], null)
	var piece: Dictionary = layout.pieces("living_room")[sofa]
	assert_vector(Vector2(float(piece["u"]), float(piece["v"]))).is_equal(Vector2(0.4, 0.6))
	assert_float(PropPose.scale_of(piece)).is_equal(1.25)
	assert_float(PropPose.rot_deg(piece)).is_equal(10.0)
	assert_bool(PropPose.flipped(piece)).is_true()


func test_saved_lift_and_deletion_are_what_the_game_reads() -> void:
	# Arrange: copies of the real data; raise a living-room window, delete an unreferenced decor piece
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var furniture_path: String = DIR.path_join("furniture.json")
	var movement_path: String = DIR.path_join("movement.json")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(PropEditorSaver.FURNITURE), ProjectSettings.globalize_path(furniture_path))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(PropEditorSaver.MOVEMENT), ProjectSettings.globalize_path(movement_path))
	var before: Dictionary = JsonData.read(furniture_path)
	var model: PropEditorModel = _model(furniture_path, movement_path)
	model.refs = PropEditorRefs.from_data_dir("res://assets/data")
	var window: int = -1
	var decor: int = -1
	for i: int in model.count("living_room"):
		var p: Dictionary = model.piece("living_room", i)
		if String(p["kind"]) == "window":
			window = i
		elif bool(p.get("decor", false)) and decor < 0 and model.references("living_room", i).is_empty():
			decor = i
	assert_int(decor).override_failure_message("no free decor in the living room").is_greater_equal(0)
	var window_object: String = String(model.piece("living_room", window)["object"])
	var lift_before: float = PropPose.lift_m(model.piece("living_room", window))   # the real window may already be raised (user layout 2026-12-06)
	assert_array(model.references("living_room", window)).is_not_empty()
	model.lift_by("living_room", window, 0.25)
	var refused: Array[String] = model.delete_piece("living_room", decor)
	# Act
	var result: Dictionary = PropEditorSaver.save(model, furniture_path, movement_path, DIR.path_join("backups"))
	# Assert: the game's layout has the raised window (same object) and one piece fewer
	assert_array(refused).is_empty()
	assert_bool(result["ok"]).override_failure_message(String(result["message"])).is_true()
	var saved: Dictionary = JsonData.read(furniture_path)
	var layout := RoomLayout.new(saved["rooms"], null)
	assert_int(layout.pieces("living_room").size()).is_equal((before["rooms"]["living_room"] as Array).size() - 1)
	var raised: Vector2 = layout.object_uv("living_room", window_object)
	assert_float(raised.y).is_equal(0.0)
	for p: Dictionary in layout.pieces("living_room"):
		if String(p.get("object", "")) == window_object:
			assert_float(PropPose.lift_m(p)).is_equal_approx(lift_before + 0.25, 0.0001)
	for room_id: String in saved["rooms"]:
		if room_id != "living_room":
			assert_bool(PropEditorModel._same(saved["rooms"][room_id], before["rooms"][room_id])).is_true()
