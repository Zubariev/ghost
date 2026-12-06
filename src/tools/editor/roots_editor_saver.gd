## Writes the roots mode's edits ([RootsEditorModel]) into progression.json (user request
## 2026-12-06; docs/tools/prop-editor.md): a knot's [code]layout[/code], the branch's
## [code]coffin[/code] and the trunk branch's [code]foot[/code].
## [br]- Only what changed is rewritten: the file on disk is read again at save time and each
##   changed object is spliced into it ([JsonSpans]); an absent one ([code]foot[/code], or a
##   layout of an automatically placed node) is added after its object's last field. Every other
##   byte stays. Values are written as the file writes them ([method PropEditorSaver.to_json]).
## [br]- An object is checked against what it was when the editor loaded it; if it changed on disk
##   meanwhile, nothing is written and the error says which.
## [br]- Backup and atomic write: [method PropEditorSaver.commit].
class_name RootsEditorSaver
extends RefCounted

const PROGRESSION: String = CraftingProgression.PROGRESSION_PATH


## Saves [param model]'s changes into [param path]; {ok, message, backup}. On success the model
## is marked saved.
static func save(model: RootsEditorModel, path: String, backup_root: String) -> Dictionary:
	if not model.is_dirty():
		return {"ok": true, "message": "nothing to save", "backup": ""}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {"ok": false, "message": "cannot read %s" % path, "backup": ""}
	var spliced: Dictionary = splice(text, model.changes())
	if not spliced["ok"]:
		return {"ok": false, "message": spliced["error"], "backup": ""}
	var writes: Dictionary = {}
	if spliced["text"] != text:
		writes[path] = spliced["text"]
	var result: Dictionary = PropEditorSaver.commit(writes, backup_root)
	if bool(result["ok"]):
		model.mark_saved()
	return result


## [param text] (progression.json) with each change of [method RootsEditorModel.changes] spliced
## in: {ok, text, error}.
static func splice(text: String, changes: Array[Dictionary]) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "text": text, "error": "progression.json is not valid JSON on disk; nothing written"}
	var root: Dictionary = JsonSpans.scan(text)
	var edits: Array = []
	for change: Dictionary in changes:
		var kind: String = change["kind"]
		var list: String = "nodes" if kind == "node" else "branches"
		var field: String = {"node": "layout", "coffin": "coffin", "foot": "foot"}[kind]
		var index: int = _index((data as Dictionary).get(list, []), String(change["id"]))
		if index < 0:
			return {"ok": false, "text": text, "error": "%s is no longer in progression.json; nothing written (F5 reloads)" % change["id"]}
		var disk: Variant = ((data[list] as Array)[index] as Dictionary).get(field, null)
		if not _same(disk, change["original"]):
			return {"ok": false, "text": text, "error": "%s's %s changed in progression.json since the editor loaded it; nothing written (F5 reloads)"
				% [change["id"], field]}
		var owner: Dictionary = JsonSpans.at(root, [list, index])
		edits.append(_set_field(owner, field, PropEditorSaver.to_json(change["current"], 3), 3))
	return {"ok": true, "text": PropEditorSaver._apply(text, edits), "error": ""}


# The edit that sets [param field] of the object [param owner] (its fields at [param depth] tabs)
# to [param value]: in place when present, else after the last field.
static func _set_field(owner: Dictionary, field: String, value: String, depth: int) -> Array:
	var keys: Dictionary = owner["keys"]
	if keys.has(field):
		return [int(keys[field]["s"]), int(keys[field]["e"]), value]
	var last: Dictionary = keys[keys.keys().back()]
	return [int(last["e"]), int(last["e"]), ",\n" + "\t".repeat(depth) + JSON.stringify(field) + ": " + value]


static func _index(list: Array, id: String) -> int:
	for i: int in list.size():
		if String((list[i] as Dictionary).get("id", "")) == id:
			return i
	return -1


static func _same(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	return PropEditorModel._same(a, b)
