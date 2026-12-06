## What the game refers to, for the prop layout editor's Delete (user request 2026-12-06;
## docs/tools/prop-editor.md). Found by scanning the game's data files, never a hand-kept list:
## [br]- a piece's [code]object[/code], [code]hide_id[/code] or [code]pickup[/code] makes it part of the
##   simulation (an object, a hiding spot, loot): it is never deleted; the reason names the files
##   that mention the id ("the game" when none does: the field alone makes it gameplay);
## [br]- a piece whose [code]kind[/code] the data names as a value (an anomaly's anchor, the trash bin
##   of the loot, the spider, …) cannot lose the LAST piece of that kind: in the named room when the
##   naming object has a [code]"room"[/code], else in the whole house. Kinds used only as keys
##   (movement.json footprints, sizes per kind) are configuration, not references.
## Keys starting with "_" (comments) and everything under them are skipped.
##
## [codeblock]
## var refs := PropEditorRefs.from_data_dir("res://assets/data")
## var why: Array[String] = refs.uses("hall", piece, model.rooms)   # empty: free to delete
## [/codeblock]
class_name PropEditorRefs
extends RefCounted

## Entry fields that make a piece part of the simulation, with their label in the reason.
const ID_FIELDS: Dictionary = {"object": "object", "hide_id": "hiding spot", "pickup": "pickup"}
## The file the editor edits: its own entries are not references.
const SKIP_FILE: String = "furniture.json"

## string -> Array of {where, room} where it appears as a value ("room": "" = house-wide).
var _values: Dictionary = {}
## string -> Array of where it appears as a key.
var _keys: Dictionary = {}


## [param files]: file name -> parsed JSON.
func _init(files: Dictionary = {}) -> void:
	for name: String in files:
		if name.get_file() != SKIP_FILE:
			_walk(files[name], name.get_file(), "", name.get_file())


## Scans every .json under [param dir] (recursively), except furniture.json.
static func from_data_dir(dir: String) -> PropEditorRefs:
	var files: Dictionary = {}
	_collect(dir, files)
	return PropEditorRefs.new(files)


## Why [param entry] (a piece of [param room_id]) must not be deleted; empty when it is free.
## [param rooms]: room id -> its pieces (the house as it is now, the entry included).
func uses(room_id: String, entry: Dictionary, rooms: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for field: String in ID_FIELDS:
		if entry.has(field):
			var id: String = String(entry[field])
			var where: Array[String] = _places(id, "", true)
			out.append("%s %s (%s)" % [ID_FIELDS[field], id, ", ".join(where) if not where.is_empty() else "the game"])
	var kind: String = String(entry.get("kind", ""))
	var here: Array[String] = []
	var house: Array[String] = []
	for ref: Dictionary in _values.get(kind, []):
		var room: String = String(ref["room"])
		if room == room_id and not here.has(String(ref["where"])):
			here.append(String(ref["where"]))
		elif room.is_empty() and not house.has(String(ref["where"])):
			house.append(String(ref["where"]))
	if not here.is_empty() and _count(rooms.get(room_id, []), kind) <= 1:
		out.append("last %s in the room (%s)" % [kind, ", ".join(here)])
	if not house.is_empty():
		var total: int = 0
		for pieces: Array in rooms.values():
			total += _count(pieces, kind)
		if total <= 1:
			out.append("last %s in the house (%s)" % [kind, ", ".join(house)])
	return out


## Files (with the naming object's id) that mention [param text]; keys too when [param with_keys].
func _places(text: String, room_id: String, with_keys: bool) -> Array[String]:
	var out: Array[String] = []
	for ref: Dictionary in _values.get(text, []):
		if (room_id.is_empty() or String(ref["room"]) == room_id) and not out.has(String(ref["where"])):
			out.append(String(ref["where"]))
	if with_keys:
		for where: String in _keys.get(text, []):
			if not out.has(where):
				out.append(where)
	return out


func _walk(value: Variant, file: String, room: String, where: String) -> void:
	match typeof(value):
		TYPE_DICTIONARY:
			var d: Dictionary = value
			var scope: String = String(d["room"]) if typeof(d.get("room")) == TYPE_STRING else room
			var here: String = "%s (%s)" % [file, d["id"]] if typeof(d.get("id")) == TYPE_STRING else where
			for key: Variant in d:
				if typeof(key) == TYPE_STRING and String(key).begins_with("_"):
					continue
				if not _keys.has(key):
					_keys[key] = []
				if not (_keys[key] as Array).has(here):
					_keys[key].append(here)
				_walk(d[key], file, scope, here)
		TYPE_ARRAY:
			for item: Variant in value:
				_walk(item, file, room, where)
		TYPE_STRING:
			var text: String = value
			if not _values.has(text):
				_values[text] = []
			_values[text].append({"where": where, "room": room})


static func _count(pieces: Array, kind: String) -> int:
	var n: int = 0
	for p: Dictionary in pieces:
		if String(p.get("kind", "")) == kind:
			n += 1
	return n


static func _collect(dir: String, files: Dictionary) -> void:
	var access := DirAccess.open(dir)
	if access == null:
		return
	for sub: String in access.get_directories():
		_collect(dir.path_join(sub), files)
	for file: String in access.get_files():
		if file.ends_with(".json") and file != SKIP_FILE:
			var data: Variant = JsonData.read(dir.path_join(file))
			if data != null:
				files[dir.path_join(file)] = data
