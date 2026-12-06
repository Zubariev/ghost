## Writes the prop layout editor's edits back into the game's own data (user request 2026-12-06;
## docs/tools/prop-editor.md): changed furniture entries and use places into
## `assets/data/house/furniture.json`, moved stair climb paths into `assets/data/house/movement.json`.
## [br]- Only what changed is rewritten: the file on disk is read again at save time and each
##   changed value is spliced into it ([JsonSpans]), so every other line stays byte for byte
##   (entries added meanwhile by someone else are kept). The rewritten values use the files'
##   own format (Python json.dumps, tab indent).
## [br]- An entry is found on disk by what it was when the editor loaded it; if it changed
##   there meanwhile, nothing is written and the error says which.
## [br]- A deleted entry is cut out with its separating comma (the entry's own lines go, every other
##   line stays); a room left empty becomes [code][][/code].
## [br]- Before writing, each file is copied to a timestamped backup folder; the write goes to a
##   temporary file first and replaces the original only when complete.
##
## [codeblock]
## var result: Dictionary = PropEditorSaver.save(model, PropEditorSaver.FURNITURE, PropEditorSaver.MOVEMENT, PropEditorSaver.BACKUPS)
## if not result["ok"]: print(result["message"])
## [/codeblock]
class_name PropEditorSaver
extends RefCounted

const FURNITURE: String = "res://assets/data/house/furniture.json"
const MOVEMENT: String = "res://assets/data/house/movement.json"
## Backups, one folder per save (ignored by git: the folder carries its own .gitignore).
const BACKUPS: String = "res://production/backups/prop-editor"


## Saves [param model]'s changes; {ok, message, backup (folder, "" when nothing was written)}.
## On success the model is marked saved.
static func save(model: PropEditorModel, furniture_path: String, movement_path: String, backup_root: String) -> Dictionary:
	if not model.is_dirty():
		return {"ok": true, "message": "nothing to save", "backup": ""}
	var writes: Dictionary = {}   # path -> new text
	var furniture_text: String = FileAccess.get_file_as_string(furniture_path)
	if furniture_text.is_empty():
		return {"ok": false, "message": "cannot read %s" % furniture_path, "backup": ""}
	var furniture: Dictionary = splice_furniture(furniture_text, model.changed_entries(), model.changed_seats(), model.deleted_entries())
	if not furniture["ok"]:
		return {"ok": false, "message": furniture["error"], "backup": ""}
	if furniture["text"] != furniture_text:
		writes[furniture_path] = furniture["text"]
	var stairs: Dictionary = model.changed_stairs()
	if not stairs.is_empty():
		var movement_text: String = FileAccess.get_file_as_string(movement_path)
		var movement: Dictionary = splice_stairs(movement_text, stairs)
		if not movement["ok"]:
			return {"ok": false, "message": movement["error"], "backup": ""}
		writes[movement_path] = movement["text"]
	var result: Dictionary = commit(writes, backup_root)
	if bool(result["ok"]):
		model.mark_saved()
	return result


## Backs up each file of [param writes] (path -> new text) into a timestamped folder under
## [param backup_root], then writes each atomically: {ok, message, backup}. Shared with the
## roots mode ([RootsEditorSaver]).
static func commit(writes: Dictionary, backup_root: String) -> Dictionary:
	if writes.is_empty():
		return {"ok": true, "message": "nothing to save", "backup": ""}
	var folder: String = backup_root.path_join(Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_"))
	var made: Error = DirAccess.make_dir_recursive_absolute(_abs(folder))
	if made != OK:
		return {"ok": false, "message": "cannot make the backup folder %s (%s)" % [folder, error_string(made)], "backup": ""}
	if not FileAccess.file_exists(backup_root.path_join(".gitignore")):
		_write(backup_root.path_join(".gitignore"), "# prop layout editor backups: local only\n*\n")
	for path: String in writes:
		var copied: Error = DirAccess.copy_absolute(_abs(path), _abs(folder.path_join(path.get_file())))
		if copied != OK:
			return {"ok": false, "message": "cannot back up %s (%s); nothing written" % [path, error_string(copied)], "backup": ""}
	for path: String in writes:
		var error: String = _write_atomic(path, writes[path])
		if not error.is_empty():
			return {"ok": false, "message": error, "backup": folder}
	var names: Array[String] = []
	for path: String in writes:
		names.append(path.get_file())
	return {"ok": true, "message": "saved %s" % ", ".join(names), "backup": folder}


## [param text] (furniture.json) with each changed entry and use-place list replaced:
## {ok, text, error}. [param changes]: [method PropEditorModel.changed_entries];
## [param seats]: [method PropEditorModel.changed_seats]; [param deleted]:
## [method PropEditorModel.deleted_entries] ({room, index, original}).
static func splice_furniture(text: String, changes: Array[Dictionary], seats: Dictionary, deleted: Array[Dictionary] = []) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "furniture.json is not valid JSON on disk; nothing written"}
	var root: Dictionary = JsonSpans.scan(text)
	var edits: Array = []   # [start, end, replacement]
	var used: Dictionary = {}
	for change: Dictionary in changes:
		var room_id: String = change["room"]
		var on_disk: Array = (data.get("rooms", {}) as Dictionary).get(room_id, [])
		var found: int = _find_entry(on_disk, change["original"], int(change.get("saved_index", change["index"])), used.get(room_id, []))
		if found < 0:
			return {"ok": false, "error": "%s #%d (%s) changed in furniture.json since the editor loaded it; nothing written (F5 reloads)"
				% [room_id, int(change["index"]), String(change["original"].get("kind", "?"))]}
		used[room_id] = used.get(room_id, []) + [found]
		var node: Dictionary = JsonSpans.at(root, ["rooms", room_id, found])
		edits.append([int(node["s"]), int(node["e"]), to_json(change["current"], 3)])
	var cut: Dictionary = {}   # room id -> indices on disk to delete
	for gone: Dictionary in deleted:
		var room_id: String = gone["room"]
		var on_disk: Array = (data.get("rooms", {}) as Dictionary).get(room_id, [])
		var found: int = _find_entry(on_disk, gone["original"], int(gone["index"]), used.get(room_id, []))
		if found < 0:
			return {"ok": false, "error": "%s #%d (%s) changed in furniture.json since the editor loaded it; nothing written (F5 reloads)"
				% [room_id, int(gone["index"]), String(gone["original"].get("kind", "?"))]}
		used[room_id] = used.get(room_id, []) + [found]
		cut[room_id] = cut.get(room_id, []) + [found]
	for room_id: String in cut:
		edits.append_array(_cuts(JsonSpans.at(root, ["rooms", room_id]), cut[room_id]))
	for object_id: String in seats:
		var node: Dictionary = JsonSpans.at(root, ["object_seats", object_id])
		var disk: Variant = (data.get("object_seats", {}) as Dictionary).get(object_id, null)
		if node.is_empty() or disk == null or not PropEditorModel._same(disk, seats[object_id]["original"]):
			return {"ok": false, "error": "object_seats of %s changed in furniture.json since the editor loaded it; nothing written" % object_id}
		edits.append([int(node["s"]), int(node["e"]), to_json(seats[object_id]["current"], 2)])
	return {"ok": true, "text": _apply(text, edits), "error": ""}


## [param text] (movement.json) with each changed stair climb path replaced: {ok, text, error}.
## [param stairs]: [method PropEditorModel.changed_stairs].
static func splice_stairs(text: String, stairs: Dictionary) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "movement.json is not valid JSON on disk; nothing written"}
	var root: Dictionary = JsonSpans.scan(text)
	var edits: Array = []
	for room_id: String in stairs:
		var node: Dictionary = JsonSpans.at(root, ["stairs", room_id, "path"])
		var disk: Variant = ((data.get("stairs", {}) as Dictionary).get(room_id, {}) as Dictionary).get("path", null)
		if node.is_empty() or disk == null or not PropEditorModel._same(disk, stairs[room_id]["original"]):
			return {"ok": false, "error": "the %s stairs path changed in movement.json since the editor loaded it; nothing written" % room_id}
		edits.append([int(node["s"]), int(node["e"]), to_json_inline(stairs[room_id]["current"])])   # the file keeps paths on one line
	return {"ok": true, "text": _apply(text, edits), "error": ""}


## [param value] written as the data files are (Python json.dumps with a tab indent): nested at
## [param depth] tabs (the first line is not indented; it replaces a value in place).
static func to_json(value: Variant, depth: int = 0) -> String:
	var pad: String = "\t".repeat(depth + 1)
	var close: String = "\t".repeat(depth)
	match typeof(value):
		TYPE_DICTIONARY:
			var d: Dictionary = value
			if d.is_empty():
				return "{}"
			var parts: Array[String] = []
			for key: Variant in d:
				parts.append(pad + JSON.stringify(String(key)) + ": " + to_json(d[key], depth + 1))
			return "{\n" + ",\n".join(parts) + "\n" + close + "}"
		TYPE_ARRAY:
			var a: Array = value
			if a.is_empty():
				return "[]"
			var items: Array[String] = []
			for item: Variant in a:
				items.append(pad + to_json(item, depth + 1))
			return "[\n" + ",\n".join(items) + "\n" + close + "]"
		TYPE_FLOAT:
			return number(value)
		TYPE_INT:
			return str(value)
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_NIL:
			return "null"
	return JSON.stringify(String(value))


## [param value] on one line, as movement.json writes its stair paths: [[0.52, 0.2, 0.0, 1.0], ...].
static func to_json_inline(value: Variant) -> String:
	if typeof(value) == TYPE_ARRAY:
		var items: Array[String] = []
		for item: Variant in value:
			items.append(to_json_inline(item))
		return "[" + ", ".join(items) + "]"
	return to_json(value, 0)


## A float as Python writes it: the shortest decimal that reads back as the same number, with
## ".0" on whole numbers.
static func number(x: float) -> String:
	var text: String = String.num(x, 0)
	for places: int in range(0, 17):
		text = String.num(x, places)
		if float(text) == x:
			break
	if not text.contains(".") and not text.contains("e"):
		text += ".0"
	return text


## The index of the entry on disk that was [param original] when loaded: its own index if it
## still matches, else the first other match not taken yet; -1 when none matches.
static func _find_entry(on_disk: Array, original: Dictionary, index: int, taken: Array) -> int:
	if index < on_disk.size() and not taken.has(index) and PropEditorModel._same(on_disk[index], original):
		return index
	for i: int in on_disk.size():
		if not taken.has(i) and PropEditorModel._same(on_disk[i], original):
			return i
	return -1


## The edits that remove items [param indices] from the array [param node]: each run of deleted
## items goes with the comma after it (or, at the end of the array, the comma before it); an array
## left empty becomes "[]". The ranges never overlap each other or the kept items' spans.
static func _cuts(node: Dictionary, indices: Array) -> Array:
	var items: Array = node["items"]
	var gone: Array = indices.duplicate()
	gone.sort()
	if gone.size() >= items.size():
		return [[int(node["s"]), int(node["e"]), "[]"]]
	var out: Array = []
	var k: int = 0
	while k < gone.size():
		var a: int = int(gone[k])
		var b: int = a
		while k + 1 < gone.size() and int(gone[k + 1]) == b + 1:
			k += 1
			b += 1
		if b + 1 < items.size():
			out.append([int(items[a]["s"]), int(items[b + 1]["s"]), ""])
		else:
			out.append([int(items[a - 1]["e"]), int(items[b]["e"]), ""])
		k += 1
	return out


static func _apply(text: String, edits: Array) -> String:
	edits.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var out: String = text
	for edit: Array in edits:
		out = out.substr(0, int(edit[0])) + String(edit[2]) + out.substr(int(edit[1]))
	return out


## Writes next to the file first, then moves it over the original: a failed write leaves the
## original whole. "" on success, else the error.
static func _write_atomic(path: String, text: String) -> String:
	var temp: String = path + ".saving"
	if not _write(temp, text):
		return "cannot write %s; the original is untouched" % temp
	var moved: Error = DirAccess.rename_absolute(_abs(temp), _abs(path))
	if moved != OK:
		return "cannot replace %s (%s); the new text is in %s" % [path, error_string(moved), temp]
	return ""


static func _write(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path) if path.begins_with("res://") or path.begins_with("user://") else path
