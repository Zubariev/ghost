## The prop layout editor's roots mode (user request 2026-12-06; docs/tools/prop-editor.md): the
## game's own roots screen ([RootsScreen], real data and art) with every knot, the coffin and the
## trunk foot movable, scalable, turnable and mirrorable ([RootsEditorModel]); Ctrl+S writes
## progression.json ([RootsEditorSaver]). The soil, the yard and the node panel are not pieces.
## Not part of the shipped game: [code]bash tools/play.sh editor roots[/code], or "roots" in the
## room editor's list / [ ] cycling.
##
## Command-line (after --): [code]--capture=<dir>[/code] saves screenshots and quits.
class_name RootsEditor
extends Node

const PROP_EDITOR_SCENE: String = "res://src/tools/editor/prop_editor.tscn"
const ROOMS_PATH: String = "res://assets/data/house/rooms.json"
## Nudge steps in px (arrows; Shift: big), scale factors (wheel, +/-; Shift: big), turn steps in
## degrees (Q/E; Shift: big): the room editor's steps.
const NUDGE_PX: float = 5.0
const NUDGE_BIG_PX: float = 25.0
const SCALE_STEP: float = 1.05
const SCALE_BIG_STEP: float = 1.25
const TURN_DEG: float = 5.0
const TURN_BIG_DEG: float = 15.0
## Click radius of the trunk foot marker (px).
const FOOT_PICK_PX: float = 14.0
const SELECT_COLOR := Color(1.0, 0.85, 0.2)
const GUIDE_COLOR := Color(1.0, 0.35, 0.3, 0.8)
const STATES: Array[String] = ["new game", "half owned", "all owned"]
const HELP_TEXT: String = """ROOTS EDITOR — keys
Click             select a knot, the coffin or the trunk foot
                  (the soil, the yard and the panel are not pieces)
Tab / Shift+Tab   next / previous piece
Drag              move (the roots joining a knot follow)
Arrows            nudge 5 px (Shift: 25 px)
Wheel  or  + / -  scale 5% (Shift: 25%), 0.25 to 4 (not the trunk foot)
Q / E             turn -5° / +5° (Shift: 15°)
M                 mirror left-right
R                 reset the piece to its last saved state
Delete / Bksp     refused for every piece here, with the reason
Ctrl+Z / Ctrl+Y   undo / redo  (also Ctrl+Shift+Z)
Ctrl+S            save into progression.json (with a backup)
O                 knot states: new game / half owned / all owned
F                 soil and panel guide lines on/off
[  ]  PgUp PgDn   back to the room editor (also the list top left)
F5                reload the data from disk
Esc               deselect      H   this help"""

var _model: RootsEditorModel
var _screen: RootsScreen
var _board: CraftingBoard
var _prog: CraftingProgression
var _loot: GhostLoot
var _overlay: Control
var _panel: Label
var _status: Label
var _help: PanelContainer
var _rooms: OptionButton
var _room_ids: Array[String] = []
var _selected: String = ""
var _state: int = 2
var _guides: bool = true
var _dragging: bool = false
var _drag_offset := Vector2.ZERO
var _armed: String = ""
var _message: String = ""


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280, 720)
	for room: Dictionary in JsonData.read(ROOMS_PATH).get("rooms", []):
		_room_ids.append(String(room["id"]))
	var progression: Dictionary = JsonData.read(CraftingProgression.PROGRESSION_PATH)
	var recipes: Dictionary = JsonData.read(CraftingBoard.RECIPES_PATH)
	_model = RootsEditorModel.new(progression, recipes, JsonData.read(AnomalySystem.PATH))
	_loot = GhostLoot.new(JsonData.read(GhostLoot.LOOT_PATH))
	_board = CraftingBoard.new(recipes, _loot)
	_prog = CraftingProgression.new(progression, _board, _loot)
	_screen = RootsScreen.new()
	add_child(_screen)
	_screen.open(_prog, _loot, true)   # reduced motion: no slide, no pulse
	_model.base_radius = _screen.knot_radius.bind(false)
	_model.coffin_size = RootsScreen.coffin_size()
	_build_ui()
	_set_state(_state)
	_select("")
	var capture: String = PropEditor._arg("--capture=", "")
	if not capture.is_empty():
		_capture.call_deferred(capture)


# --- Input ------------------------------------------------------------------------------------

# Every key is taken here, before the roots screen (Esc, E and the arrows would close it or move
# its selection).
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if key.pressed:
		_on_key(key)


func _on_overlay_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		var big: bool = click.shift_pressed
		if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			_select(_pick(click.position))
			if not _selected.is_empty():
				_dragging = true
				_drag_offset = _model.position(_selected) - click.position
				_model.begin_drag(_selected)
		elif click.button_index == MOUSE_BUTTON_LEFT and _dragging:
			_dragging = false
			_model.end_drag()
			_after_edit(true)
		elif click.pressed and not _selected.is_empty() and click.button_index == MOUSE_BUTTON_WHEEL_UP:
			_edit(_model.scale_by(_selected, SCALE_BIG_STEP if big else SCALE_STEP), "scale")
		elif click.pressed and not _selected.is_empty() and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_edit(_model.scale_by(_selected, 1.0 / (SCALE_BIG_STEP if big else SCALE_STEP)), "scale")
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		_model.drag_to(_selected, motion.position + _drag_offset)
		_after_edit(false)


func _on_key(event: InputEventKey) -> void:
	var key: Key = event.keycode
	var big: bool = event.shift_pressed
	if event.ctrl_pressed:
		match key:
			KEY_S:
				_save()
			KEY_Z:
				_after_history(_model.redo() if big else _model.undo())
			KEY_Y:
				_after_history(_model.redo())
		return
	match key:
		KEY_TAB:
			_cycle(-1 if big else 1)
		KEY_ESCAPE:
			_select("")
		KEY_H:
			_help.visible = not _help.visible
		KEY_F:
			_guides = not _guides
			_refresh_panel()
		KEY_O:
			_set_state((_state + 1) % STATES.size())
		KEY_BRACKETLEFT, KEY_PAGEUP:
			_leave(_room_ids[_room_ids.size() - 1] if not _room_ids.is_empty() else "")
		KEY_BRACKETRIGHT, KEY_PAGEDOWN:
			_leave(_room_ids[0] if not _room_ids.is_empty() else "")
		KEY_F5:
			_reload()
	if _selected.is_empty():
		return
	var step: float = NUDGE_BIG_PX if big else NUDGE_PX
	match key:
		KEY_DELETE, KEY_BACKSPACE:
			_message = "Cannot delete %s: %s" % [_selected, "; ".join(_model.delete(_selected))]
			_refresh_panel()
		KEY_LEFT:
			_edit(_model.move_by(_selected, Vector2(-step, 0)), "move")
		KEY_RIGHT:
			_edit(_model.move_by(_selected, Vector2(step, 0)), "move")
		KEY_UP:
			_edit(_model.move_by(_selected, Vector2(0, -step)), "move")
		KEY_DOWN:
			_edit(_model.move_by(_selected, Vector2(0, step)), "move")
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_edit(_model.scale_by(_selected, SCALE_BIG_STEP if big else SCALE_STEP), "scale")
		KEY_MINUS, KEY_KP_SUBTRACT:
			_edit(_model.scale_by(_selected, 1.0 / (SCALE_BIG_STEP if big else SCALE_STEP)), "scale")
		KEY_Q:
			_edit(_model.rotate_by(_selected, -(TURN_BIG_DEG if big else TURN_DEG)), "turn")
		KEY_E:
			_edit(_model.rotate_by(_selected, TURN_BIG_DEG if big else TURN_DEG), "turn")
		KEY_M:
			_edit(_model.toggle_flip(_selected), "mirror")
		KEY_R:
			_edit(_model.reset(_selected), "")


## The piece under [param point]: a knot (nearest, its drawn circle), the trunk foot, the coffin
## (its turned rectangle); "" for the soil.
func _pick(point: Vector2) -> String:
	var best: String = ""
	var best_share: float = INF
	for id: String in _model.layout().tab_order():
		var share: float = point.distance_to(_model.position(id)) / maxf(_screen.knot_radius(id), RootsLayout.HIT_RADIUS)
		if share <= 1.0 and share < best_share:
			best_share = share
			best = id
	if not best.is_empty():
		return best
	if point.distance_to(_model.position(RootsEditorModel.TRUNK_FOOT)) <= FOOT_PICK_PX:
		return RootsEditorModel.TRUNK_FOOT
	if _model.keys().has(RootsEditorModel.COFFIN):
		var local: Vector2 = _model.layout().coffin_transform().affine_inverse() * point
		if Rect2(-_model.coffin_size * 0.5, _model.coffin_size).has_point(local):
			return RootsEditorModel.COFFIN
	return ""


func _edit(changed: bool, what: String) -> void:
	if changed:
		_message = ""
		_after_edit(true)
	elif not what.is_empty() and _selected == RootsEditorModel.TRUNK_FOOT and what != "move":
		_message = "The trunk foot is a point: it only moves."
		_refresh_panel()


func _after_edit(_full: bool) -> void:
	_armed = ""
	_screen.use_layout(_model.layout())
	_refresh_panel()


func _after_history(changed: bool) -> void:
	_message = "" if changed else "nothing to undo/redo"
	_after_edit(true)


func _select(key: String) -> void:
	_selected = key
	if _model.layout().tab_order().has(key):
		_screen.select(key)   # the game's own panel shows the knot
	_refresh_panel()


func _cycle(step: int) -> void:
	var all: Array[String] = _model.keys()
	var at: int = all.find(_selected)
	_select(all[posmod(at + step, all.size())] if at >= 0 else (all[0] if step > 0 else all[all.size() - 1]))


## Knot states shown: 0 a new game, 1 the first half of each branch owned, 2 everything owned.
func _set_state(state: int) -> void:
	_state = state
	var top: int = int(_board.tier)
	for u: Dictionary in _board.upgrades():
		top = maxi(top, int(u["tier"]))
	var owned: Array = []
	var per_branch: Dictionary = {}
	for n: Dictionary in _prog.nodes():
		if not n.has("tier"):
			per_branch[String(n["branch"])] = per_branch.get(String(n["branch"]), []) + [String(n["id"])]
	for branch: String in per_branch:
		var ids: Array = per_branch[branch]
		owned.append_array(ids if state == 2 else (ids.slice(0, ids.size() / 2) if state == 1 else []))
	_board.tier = 0 if state == 0 else (1 if state == 1 else top)
	_prog.load_state({"owned": owned})
	_refresh_panel()


# --- Leaving, saving, reloading -----------------------------------------------------------------

func _leave(room_id: String) -> void:
	if _model.is_dirty() and _armed != "leave":
		_armed = "leave"
		_message = "Unsaved roots edits: Ctrl+S first, or press again to discard them."
		_refresh_panel()
		return
	PropEditor._reload_room = room_id
	get_tree().change_scene_to_file(PROP_EDITOR_SCENE)


func _save() -> void:
	var result: Dictionary = RootsEditorSaver.save(_model, RootsEditorSaver.PROGRESSION, PropEditorSaver.BACKUPS)
	var stamp: String = Time.get_time_string_from_system()
	if bool(result["ok"]):
		_message = "SAVED %s — %s%s" % [stamp, result["message"], ("; backup in " + String(result["backup"]).trim_prefix("res://")) if not String(result["backup"]).is_empty() else ""]
	else:
		_message = "NOT SAVED: " + String(result["message"])
	_refresh_panel()


func _reload() -> void:
	if _model.is_dirty() and _armed != "reload":
		_armed = "reload"
		_message = "Unsaved edits: press F5 again to discard them and reload from disk."
		_refresh_panel()
		return
	get_tree().reload_current_scene()


# --- Panel and overlay --------------------------------------------------------------------------

func _refresh_panel() -> void:
	if _panel == null:
		return
	var lines: Array[String] = ["ROOTS   %d pieces   states: %s (O)" % [_model.keys().size(), STATES[_state]]]
	if _selected.is_empty():
		lines.append("Click a knot, the coffin or the trunk foot, or press Tab.")
	else:
		var p: Dictionary = _model.pose(_selected)
		var name: String = "coffin" if _selected == RootsEditorModel.COFFIN else ("trunk foot" if _selected == RootsEditorModel.TRUNK_FOOT else "knot " + _selected)
		lines.append("%s   x %d  y %d" % [name, int(p["x"]), int(p["y"])])
		if _model.can_transform(_selected):
			lines.append("scale %.2f   turn %.1f°   mirror %s" % [float(p["scale"]), float(p["rot_deg"]), "yes" if bool(p["flip"]) else "no"])
		else:
			lines.append("a point: moves only")
		lines.append("delete: refused — " + "; ".join(_model.delete_reasons(_selected)))
		if _model.is_changed(_selected):
			lines.append("(changed, not saved)")
		var warnings: Array[String] = _model.warnings(_selected)
		lines.append("No warnings." if warnings.is_empty() else "WARNINGS")
		for w: String in warnings:
			lines.append(" ! " + w)
	lines.append(("%d piece(s) changed, not saved (Ctrl+S)" % _model.changes().size()) if _model.is_dirty() else "All saved.")
	_panel.text = "\n".join(lines)
	_status.text = _message if not _message.is_empty() else "H: help   Ctrl+S: save   O: states   F: guides %s" % ("on" if _guides else "off")
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	var c := _overlay
	if _guides:
		c.draw_dashed_line(Vector2(0, RootsScreen.GROUND_Y), Vector2(RootsScreen.SCREEN.x, RootsScreen.GROUND_Y), GUIDE_COLOR, 1.5, 8.0)
		c.draw_dashed_line(Vector2(0, RootsScreen.PANEL_Y), Vector2(RootsScreen.SCREEN.x, RootsScreen.PANEL_Y), GUIDE_COLOR, 1.5, 8.0)
	var foot: Vector2 = _model.position(RootsEditorModel.TRUNK_FOOT)   # the trunk foot is a point: always marked
	c.draw_arc(foot, 8.0, 0.0, TAU, 20, Color(SELECT_COLOR, 0.7), 2.0)
	c.draw_line(foot + Vector2(-12, 0), foot + Vector2(12, 0), Color(SELECT_COLOR, 0.7), 1.5)
	if _selected.is_empty():
		return
	var at: Vector2 = _model.position(_selected)
	if _selected == RootsEditorModel.COFFIN:
		var xf: Transform2D = _model.layout().coffin_transform()
		var h: Vector2 = _model.coffin_size * 0.5
		var box := PackedVector2Array([xf * Vector2(-h.x, -h.y), xf * Vector2(h.x, -h.y), xf * Vector2(h.x, h.y), xf * Vector2(-h.x, h.y), xf * Vector2(-h.x, -h.y)])
		c.draw_polyline(box, SELECT_COLOR, 2.5)
	elif _selected == RootsEditorModel.TRUNK_FOOT:
		c.draw_arc(at, FOOT_PICK_PX, 0.0, TAU, 24, SELECT_COLOR, 3.0)
	else:
		c.draw_arc(at, _screen.knot_radius(_selected) + 10.0, 0.0, TAU, 40, SELECT_COLOR, 2.5)
	c.draw_circle(at, 3.0, SELECT_COLOR)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_overlay = Control.new()   # takes every click: the roots screen underneath never sees one
	_overlay.size = RootsScreen.SCREEN
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.gui_input.connect(_on_overlay_input)
	_overlay.draw.connect(_draw_overlay)
	layer.add_child(_overlay)
	_rooms = OptionButton.new()
	_rooms.focus_mode = Control.FOCUS_NONE
	_rooms.position = Vector2(8, 8)
	for room_id: String in _room_ids:
		_rooms.add_item(room_id)
	_rooms.add_item("roots")
	_rooms.select(_room_ids.size())
	_rooms.item_selected.connect(_on_list)
	layer.add_child(_rooms)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(905, 8)
	box.custom_minimum_size = Vector2(367, 0)
	box.self_modulate = Color(1, 1, 1, 0.8)
	layer.add_child(box)
	_panel = Label.new()
	_panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.custom_minimum_size = Vector2(355, 0)
	_panel.add_theme_font_size_override("font_size", 13)
	box.add_child(_panel)
	_status = Label.new()
	_status.position = Vector2(8, 694)
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_outline_color", Color.BLACK)
	_status.add_theme_constant_override("outline_size", 4)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_status)
	_help = PanelContainer.new()
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.position = Vector2(330, 150)
	_help.visible = false
	var help_label := Label.new()
	help_label.text = HELP_TEXT
	help_label.add_theme_font_size_override("font_size", 15)
	_help.add_child(help_label)
	layer.add_child(_help)


func _on_list(index: int) -> void:
	if index < _room_ids.size():
		_leave(_room_ids[index])
		if _armed == "leave":
			_rooms.select(_room_ids.size())


## Capture run: a selected knot with its warnings, then the help; screenshots to [param dir].
func _capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for i: int in 3:
		await get_tree().process_frame
	_select("R1")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("editor-roots.png"))
	_help.visible = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("editor-roots-help.png"))
	get_tree().quit()
