## The prop layout editor's roots mode (user request 2026-12-06; docs/tools/prop-editor.md): the
## edits to the roots screen's pieces — every knot, the coffin and the trunk foot — with undo /
## redo, the reasons a piece cannot be deleted, the advisory warnings, and the changes to save
## ([RootsEditorSaver]). Pure data: positions are screen px (1280 × 720) as in progression.json.
## [br]- A knot's pose is its node's [code]layout[/code]: x, y and the optional scale, rot_deg, flip
##   ([RootsLayout]). The coffin's is the branch's [code]coffin[/code] object, the trunk foot's the
##   trunk branch's [code]foot[/code] (move only: it is a point).
## [br]- Nothing on this screen deletes: knots are gameplay (recipes, anomalies, parents, saves),
##   the coffin and the trunk foot are part of the screen. [method delete_reasons] says why.
##
## [codeblock]
## var model := RootsEditorModel.new(JsonData.read(CraftingProgression.PROGRESSION_PATH), recipes, anomalies)
## model.move_by("R1", Vector2(5, 0))
## screen.use_layout(model.layout())
## [/codeblock]
class_name RootsEditorModel
extends RefCounted

## The coffin's key among [method keys].
const COFFIN: String = "coffin"
## The trunk foot's key among [method keys].
const TRUNK_FOOT: String = "trunk_foot"
const MIN_SCALE: float = 0.25
const MAX_SCALE: float = 4.0
## How far the trunk foot may sit from the ground line before a warning (px): the painted trunk
## always ends at the ground line.
const FOOT_TOLERANCE: float = 10.0

## Drawn radius of knot [code]id[/code] before its own scale (px): (id: String) -> float. Unset:
## the click radius ([constant RootsLayout.HIT_RADIUS]); the editor gives the screen's own.
var base_radius: Callable
## The coffin's drawn size before its scale (px).
var coffin_size := Vector2(120, 38)

var _config: Dictionary
var _recipes: Dictionary
var _anomalies: Dictionary
## key -> pose {x, y, scale, rot_deg, flip}
var _poses: Dictionary = {}
var _saved: Dictionary = {}
## key -> the raw object on disk when loaded (null when absent)
var _raw: Dictionary = {}
var _keys: Array[String] = []
var _coffin_branch: String = ""
var _trunk_branch: String = ""
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _drag: Dictionary = {}


## [param progression] as in progression.json; [param recipes] (recipes.json) and
## [param anomalies] (anomalies.json) say what the knots unlock, for [method delete_reasons].
func _init(progression: Dictionary, recipes: Dictionary, anomalies: Dictionary) -> void:
	_config = progression.duplicate(true)
	_recipes = recipes
	_anomalies = anomalies
	var base := RootsLayout.new(_config)
	for id: String in base.tab_order():
		_keys.append(id)
		var raw: Variant = _node(id).get("layout", null)
		_raw[id] = raw
		_poses[id] = _pose_of(raw if raw != null else {}, base.position(id))
	_coffin_branch = base.coffin_branch()
	if not _coffin_branch.is_empty():
		_keys.append(COFFIN)
		var raw_coffin: Dictionary = _branch(_coffin_branch)["coffin"]
		_raw[COFFIN] = raw_coffin
		_poses[COFFIN] = _pose_of(raw_coffin, base.coffin_position())
	if not base.tab_order().is_empty():
		_trunk_branch = String(_node(base.tab_order()[0]).get("branch", ""))
		_keys.append(TRUNK_FOOT)
		_raw[TRUNK_FOOT] = _branch(_trunk_branch).get("foot", null)
		_poses[TRUNK_FOOT] = _pose_of({}, base.trunk_foot())
	_saved = _poses.duplicate(true)


## The pieces: the knots in Tab order, then the coffin and the trunk foot.
func keys() -> Array[String]:
	return _keys.duplicate()


## The current pose of [param key]: {x, y, scale, rot_deg, flip}.
func pose(key: String) -> Dictionary:
	return (_poses.get(key, {}) as Dictionary).duplicate()


## The pose's place.
func position(key: String) -> Vector2:
	var p: Dictionary = _poses.get(key, {})
	return Vector2(float(p.get("x", 0)), float(p.get("y", 0)))


## True for a piece that scales, turns and mirrors (everything but the trunk foot).
func can_transform(key: String) -> bool:
	return _poses.has(key) and key != TRUNK_FOOT


## progression.json's data with the current poses in it.
func config() -> Dictionary:
	var out: Dictionary = _config.duplicate(true)
	for key: String in _keys:
		var value: Dictionary = _value(key)
		if key == COFFIN:
			_find(out["branches"], _coffin_branch)["coffin"] = value
		elif key == TRUNK_FOOT:
			if _changed(key) or _raw[key] != null:
				_find(out["branches"], _trunk_branch)["foot"] = value
		else:
			_find(out["nodes"], key)["layout"] = value
	return out


## The roots screen's layout with the current poses (what the game would draw).
func layout() -> RootsLayout:
	return RootsLayout.new(config())


# --- Edits --------------------------------------------------------------------------------------

## Moves [param key] by [param delta] px (whole pixels); false when it did not move.
func move_by(key: String, delta: Vector2) -> bool:
	return _apply_fields(key, {"x": int(round(float(_poses[key]["x"]) + delta.x)), "y": int(round(float(_poses[key]["y"]) + delta.y))}) if _poses.has(key) else false


## Starts a drag of [param key]: everything until [method end_drag] is one undo step.
func begin_drag(key: String) -> void:
	if _poses.has(key):
		_drag = {"key": key, "before": (_poses[key] as Dictionary).duplicate()}


## Puts the dragged piece at [param at] (px).
func drag_to(key: String, at: Vector2) -> void:
	if _drag.is_empty() or String(_drag["key"]) != key:
		return
	_poses[key]["x"] = int(round(at.x))
	_poses[key]["y"] = int(round(at.y))


## Ends the drag; one undo step when the piece moved.
func end_drag() -> void:
	if _drag.is_empty():
		return
	var key: String = _drag["key"]
	if not _same(_drag["before"], _poses[key]):
		_push(key, _drag["before"], _poses[key])
	_drag = {}


## Scales [param key] by [param factor], kept within [constant MIN_SCALE]..[constant MAX_SCALE].
func scale_by(key: String, factor: float) -> bool:
	if not can_transform(key):
		return false
	return _apply_fields(key, {"scale": snappedf(clampf(float(_poses[key]["scale"]) * factor, MIN_SCALE, MAX_SCALE), 0.001)})


## Turns [param key]'s picture by [param degrees] (clockwise), kept within -180..180.
func rotate_by(key: String, degrees: float) -> bool:
	if not can_transform(key):
		return false
	var turned: float = wrapf(float(_poses[key]["rot_deg"]) + degrees, -180.0, 180.0)
	return _apply_fields(key, {"rot_deg": snappedf(turned, 0.001)})


## Mirrors [param key] left to right.
func toggle_flip(key: String) -> bool:
	if not can_transform(key):
		return false
	return _apply_fields(key, {"flip": not bool(_poses[key]["flip"])})


## Puts [param key] back as last saved; false when it already was.
func reset(key: String) -> bool:
	return _apply_fields(key, (_saved[key] as Dictionary).duplicate()) if _saved.has(key) else false


## Undoes the last edit; false when there is none.
func undo() -> bool:
	if _undo.is_empty():
		return false
	var step: Dictionary = _undo.pop_back()
	_poses[step["key"]] = (step["before"] as Dictionary).duplicate()
	_redo.append(step)
	return true


## Redoes the last undone edit; false when there is none.
func redo() -> bool:
	if _redo.is_empty():
		return false
	var step: Dictionary = _redo.pop_back()
	_poses[step["key"]] = (step["after"] as Dictionary).duplicate()
	_undo.append(step)
	return true


## True when a pose differs from the saved one.
func is_dirty() -> bool:
	for key: String in _keys:
		if _changed(key):
			return true
	return false


## True when [param key] differs from its saved pose.
func is_changed(key: String) -> bool:
	return _changed(key)


## After a save: the current poses are the saved ones, and what is on disk now.
func mark_saved() -> void:
	for c: Dictionary in changes():
		_raw[String(c["key"])] = c["current"]
	_saved = _poses.duplicate(true)


## The changed pieces for the saver: {key, kind ("node", "coffin" or "foot"), id (node or branch
## id), original (the object on disk when loaded; null when absent), current (the object to write)}.
func changes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in _keys:
		if not _changed(key):
			continue
		var kind: String = "coffin" if key == COFFIN else ("foot" if key == TRUNK_FOOT else "node")
		var id: String = _coffin_branch if key == COFFIN else (_trunk_branch if key == TRUNK_FOOT else key)
		out.append({"key": key, "kind": kind, "id": id, "original": _raw[key], "current": _value(key)})
	return out


# --- Delete -------------------------------------------------------------------------------------

## Why [param key] cannot be deleted (empty: it may go). Knots are gameplay, the coffin and the
## trunk foot are part of the screen.
func delete_reasons(key: String) -> Array[String]:
	var out: Array[String] = []
	if key == COFFIN or key == TRUNK_FOOT:
		out.append("part of the screen (the %s is drawn by the roots screen itself)" % ("coffin" if key == COFFIN else "trunk"))
		return out
	if not _poses.has(key):
		return out
	var node: Dictionary = _node(key)
	if node.has("tier"):
		out.append("a tree level (tier %d, recipes.json upgrades)" % int(node["tier"]))
	var items: Array[String] = []
	for r: Dictionary in _recipes.get("recipes", []):
		if String(r.get("node", "")) == key:
			items.append(String(r.get("result", r.get("id", ""))))
	if not items.is_empty():
		out.append("unlocks: %s (recipes.json)" % ", ".join(items))
	for a: Dictionary in _anomalies.get("anomalies", []):
		if String(a.get("knot", "")) == key:
			out.append("opens anomaly %s (anomalies.json)" % String(a.get("id", "?")))
	var children: Array[String] = []
	for n: Dictionary in _config.get("nodes", []):
		if (n.get("parents", []) as Array).has(key):
			children.append(String(n["id"]))
	if not children.is_empty():
		out.append("parent of: %s" % ", ".join(children))
	if not node.has("tier"):
		out.append("a node of the tree: its cost and effects (progression.json); saved games keep it by id")
	return out


## Deletes [param key] when nothing needs it; returns [method delete_reasons] (non-empty: refused,
## nothing changed). Every piece of the roots screen is refused today.
func delete(key: String) -> Array[String]:
	return delete_reasons(key)


# --- Warnings -----------------------------------------------------------------------------------

## Advisory problems with [param key] where it is now: off the screen, under the node panel,
## above the soil line, overlapping a knot (only overlaps the saved layout did not have), the
## trunk foot off the ground line.
func warnings(key: String) -> Array[String]:
	var out: Array[String] = []
	if not _poses.has(key):
		return out
	var at: Vector2 = position(key)
	if key == TRUNK_FOOT:
		if at.x < 0.0 or at.x > RootsScreen.SCREEN.x or at.y < 0.0 or at.y > RootsScreen.SCREEN.y:
			out.append("off the screen")
		if absf(at.y - RootsScreen.GROUND_Y) > FOOT_TOLERANCE:
			out.append("off the ground line (y %d): the painted trunk always ends at y %d" % [int(at.y), int(RootsScreen.GROUND_Y)])
		return out
	var half: Vector2 = _half(key)
	if at.x - half.x < 0.0 or at.x + half.x > RootsScreen.SCREEN.x or at.y - half.y < 0.0 or at.y + half.y > RootsScreen.SCREEN.y:
		out.append("off the screen")
	if at.y + half.y > RootsScreen.PANEL_Y:
		out.append("under the node panel (it starts at y %d)" % int(RootsScreen.PANEL_Y))
	if at.y - half.y < RootsScreen.GROUND_Y:
		out.append("above the soil line (y %d)%s" % [int(RootsScreen.GROUND_Y),
			": cut off there" if key == COFFIN else ": drawn over the yard"])
	if key != COFFIN:
		for other: String in _keys:
			if other == key or other == COFFIN or other == TRUNK_FOOT:
				continue
			if _overlap(_poses, key, other) and not _overlap(_saved, key, other):
				out.append("overlaps %s" % other)
	return out


# --- Internals ----------------------------------------------------------------------------------

func _half(key: String) -> Vector2:
	if key == COFFIN:
		var s: float = float(_poses[key]["scale"])
		var size: Vector2 = coffin_size * s
		var turn: float = deg_to_rad(float(_poses[key]["rot_deg"]))
		return Vector2(absf(cos(turn)) * size.x + absf(sin(turn)) * size.y, absf(sin(turn)) * size.x + absf(cos(turn)) * size.y) * 0.5
	var r: float = _radius(_poses, key)
	return Vector2(r, r)


func _overlap(poses: Dictionary, a: String, b: String) -> bool:
	var pa := Vector2(float(poses[a]["x"]), float(poses[a]["y"]))
	var pb := Vector2(float(poses[b]["x"]), float(poses[b]["y"]))
	return pa.distance_to(pb) < _radius(poses, a) + _radius(poses, b)


# Knot [param key]'s drawn radius in [param poses] (px).
func _radius(poses: Dictionary, key: String) -> float:
	var base: float = float(base_radius.call(key)) if base_radius.is_valid() else RootsLayout.HIT_RADIUS
	return base * float(poses[key]["scale"])


func _apply_fields(key: String, fields: Dictionary) -> bool:
	var before: Dictionary = (_poses[key] as Dictionary).duplicate()
	var after: Dictionary = before.duplicate()
	after.merge(fields, true)
	if _same(before, after):
		return false
	_poses[key] = after
	_push(key, before, after)
	return true


func _push(key: String, before: Dictionary, after: Dictionary) -> void:
	_undo.append({"key": key, "before": before.duplicate(), "after": after.duplicate()})
	_redo.clear()


func _changed(key: String) -> bool:
	return not _same(_poses[key], _saved[key])


# The object to write for [param key]: the loaded one's other fields kept, x / y in whole px, the
# pose fields only when not at their defaults.
func _value(key: String) -> Dictionary:
	var p: Dictionary = _poses[key]
	var out: Dictionary = (_raw[key] as Dictionary).duplicate() if _raw[key] != null else {}
	out["x"] = int(p["x"])
	out["y"] = int(p["y"])
	if key == TRUNK_FOOT:
		return out
	for field: String in ["scale", "rot_deg", "flip"]:
		out.erase(field)
	if float(p["scale"]) != 1.0:
		out["scale"] = float(p["scale"])
	if float(p["rot_deg"]) != 0.0:
		out["rot_deg"] = float(p["rot_deg"])
	if bool(p["flip"]):
		out["flip"] = true
	return out


static func _pose_of(raw: Dictionary, at: Vector2) -> Dictionary:
	var s: float = float(raw.get("scale", 1.0))
	return {"x": int(round(at.x)), "y": int(round(at.y)), "scale": s if s > 0.0 else 1.0,
		"rot_deg": float(raw.get("rot_deg", 0.0)), "flip": bool(raw.get("flip", false))}


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for k: String in ["x", "y", "scale", "rot_deg", "flip"]:
		if a.get(k) != b.get(k) and not (typeof(a.get(k)) in [TYPE_INT, TYPE_FLOAT] and is_equal_approx(float(a.get(k)), float(b.get(k)))):
			return false
	return true


func _node(id: String) -> Dictionary:
	return _find(_config.get("nodes", []), id)


func _branch(id: String) -> Dictionary:
	return _find(_config.get("branches", []), id)


static func _find(list: Array, id: String) -> Dictionary:
	for d: Dictionary in list:
		if String(d.get("id", "")) == id:
			return d
	return {}
