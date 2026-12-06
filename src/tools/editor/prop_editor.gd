## The prop layout editor, "sandbox / god mode" (user request 2026-12-06; docs/tools/prop-editor.md):
## the real house view ([RoomStage] with the game's data and art), the simulation frozen, the
## ghost and (by default) the family hidden. Select any prop — never the room's walls or floor —
## then move (wall pieces also up and down the wall), scale, turn, mirror or delete it; its gameplay moves with it ([PropEditorModel]); Ctrl+S
## writes the game's own data ([PropEditorSaver]). Not part of the shipped game: launched only by
## [code]bash tools/play.sh editor [room][/code].
##
## Command-line (after --): [code]--room=<id>[/code] opens that room; [code]--capture=<dir>[/code]
## saves screenshots of the editor (a selected piece with overlays, the help) and quits.
class_name PropEditor
extends Node2D

const FURNITURE_PATH: String = "res://assets/data/house/furniture.json"
## The roots mode: one more entry after the rooms in the list and in [ ] cycling.
const ROOTS_SCENE: String = "res://src/tools/editor/roots_editor.tscn"
const SPIDER_PATH: String = "res://assets/data/ghost/spider.json"
## Nudge steps in metres (arrow keys; Shift: the big step), scale factors (wheel, +/-; Shift: big),
## turn steps in degrees (Q/E; Shift: big).
const NUDGE_M: float = 0.05
const NUDGE_BIG_M: float = 0.25
const SCALE_STEP: float = 1.05
const SCALE_BIG_STEP: float = 1.25
const TURN_DEG: float = 5.0
const TURN_BIG_DEG: float = 15.0
const SELECT_COLOR := Color(1.0, 0.85, 0.2)
const FOOTPRINT_COLOR := Color(0.3, 0.85, 1.0)
const DOOR_COLOR := Color(1.0, 0.35, 0.3)
const STAIRS_COLOR := Color(1.0, 0.6, 0.15)
const ROUTE_COLOR := Color(0.55, 1.0, 0.5)
const SPIDER_COLOR := Color(0.8, 0.4, 1.0)
const HELP_TEXT: String = """PROP LAYOUT EDITOR — keys
Click             select the top-most prop (walls and floor are not props)
Tab / Shift+Tab   next / previous prop
Drag              move on the floor; a wall piece slides along the wall
                  and a hung one (window, picture, shelf) also up/down
Arrows            nudge 5 cm (Shift: 25 cm); on a hung wall piece
                  Up/Down raise/lower it, Left/Right slide it
Delete / Bksp     delete the piece (refused, with the reason, when
                  the game uses it); Ctrl+Z brings it back
Wheel  or  + / -  scale 5% (Shift: 25%)
Q / E             turn the picture -5° / +5° (Shift: 15°)
M                 mirror left-right
R                 reset the piece to its last saved state
Ctrl+Z / Ctrl+Y   undo / redo  (also Ctrl+Shift+Z)
Ctrl+S            save into the game's data (with a backup)
F                 footprints and no-go zones on/off
P                 show / hide the family
[  ]  PgUp PgDn   previous / next room (also the list top left);
                  after the last room: the roots screen
F5                reload the data from disk
Esc               deselect      H   this help"""

## Room to reopen after F5 (the scene reloads).
static var _reload_room: String = ""

var _sim: HouseSim
var _navigator: GhostNavigator
var _stage: RoomStage
var _layout: RoomLayout
var _model: PropEditorModel
var _motion: FamilyMotion
var _room_view: RoomView
var _overlay: Node2D
var _panel: Label
var _status: Label
var _help: PanelContainer
var _rooms: OptionButton
var _room_ids: Array[String] = []
var _room: String = ""
var _selected: int = -1
var _show_overlays: bool = true
var _warnings: Array[String] = []
var _routes: Array[Dictionary] = []
var _dragging: bool = false
var _drag_mouse := Vector2.ZERO
var _drag_foot := Vector2.ZERO
var _drag_lift: float = 0.0
var _reload_armed: bool = false
var _leave_armed: bool = false
var _message: String = ""


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280, 720)
	_sim = HouseSim.from_data_files()
	_sim.start()
	var furniture: Dictionary = JsonData.read(FURNITURE_PATH)
	var movement: Dictionary = JsonData.read(RoomPaths.MOVEMENT_PATH)
	var sizes: Dictionary = {}
	for room_id: String in _sim.house.rooms:
		_room_ids.append(room_id)
		if _sim.house.rooms[room_id].size_m != Vector2.ZERO:
			sizes[room_id] = _sim.house.rooms[room_id].size_m
	_model = PropEditorModel.new(furniture, movement, sizes, JsonData.read(SPIDER_PATH))
	_model.picture_span = _picture_span
	_model.refs = PropEditorRefs.from_data_dir("res://assets/data")
	_layout = RoomLayout.new(_model.rooms, _sim.house, furniture.get("seats", {}), _model.object_seats,
		furniture.get("activity_seats", {}))
	for room_id: String in _room_ids:
		_model.doors[room_id] = _doors(room_id)
	_navigator = GhostNavigator.new(_sim.house)
	_stage = RoomStage.new()
	_stage.sim = _sim
	_stage.navigator = _navigator
	_stage.prop_push = null   # props stay where they are laid out while editing (tricycle push, 2026-12-06)
	_stage.layout = _layout
	_stage.show_ghost = false
	_stage.show_people = false
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH)
	_stage.visuals = PropVisuals.new(style)
	_stage.surfaces = RoomSurfaces.new(style.get("surfaces", {}))
	_stage.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	for routine: NpcRoutine in _sim.routines:
		var rig: CharacterRig = CharacterRig.load_for(routine.schedule.npc_id)
		if rig != null:
			_stage.rigs[routine.schedule.npc_id] = rig
	_motion = FamilyMotion.new(_sim.routines, _sim.house, _layout, RoomPaths.new(_layout, movement), movement)
	_motion.settle()
	_stage.motion = _motion
	add_child(_stage)
	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	_stage.add_child(_overlay)
	_room_view = RoomView.new(JsonData.read(RoomView.CONFIG_PATH), sizes)
	_build_ui()
	var wanted: String = _reload_room if not _reload_room.is_empty() else _arg("--room=", "living_room")
	_show_room(wanted if _room_ids.has(wanted) else _room_ids[0])
	var capture: String = _arg("--capture=", "")
	if not capture.is_empty():
		_capture.call_deferred(capture)


func _exit_tree() -> void:
	RoomView.reset()


func _process(_delta: float) -> void:
	_overlay.queue_redraw()


# --- Input ------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		_drag_to_mouse()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_on_key(event as InputEventKey)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	var big: bool = event.shift_pressed
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var hit: int = _pick(_stage.get_local_mouse_position())
		_select(hit)
		if hit >= 0:
			_dragging = true
			_drag_mouse = _stage.get_local_mouse_position()
			var piece: Dictionary = _model.piece(_room, hit)
			_drag_foot = RoomGeometry.to_screen(Vector2(float(piece["u"]), float(piece["v"])))
			_model.begin_drag(_room, hit)
			_drag_lift = _model.drag_base_lift()
	elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging:
		_dragging = false
		_model.end_drag()
		_after_edit(true)
	elif event.pressed and _selected >= 0 and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_edit(_model.scale_by(_room, _selected, SCALE_BIG_STEP if big else SCALE_STEP))
	elif event.pressed and _selected >= 0 and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_edit(_model.scale_by(_room, _selected, 1.0 / (SCALE_BIG_STEP if big else SCALE_STEP)))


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
			_select(-1)
		KEY_H:
			_help.visible = not _help.visible
		KEY_F:
			_show_overlays = not _show_overlays
		KEY_P:
			_stage.show_people = not _stage.show_people
			_motion.settle()
		KEY_BRACKETLEFT, KEY_PAGEUP:
			_step_room(-1)
		KEY_BRACKETRIGHT, KEY_PAGEDOWN:
			_step_room(1)
		KEY_F5:
			_reload()
	if _selected < 0:
		return
	var step: float = NUDGE_BIG_M if big else NUDGE_M
	if key == KEY_DELETE or key == KEY_BACKSPACE:
		_delete()
		return
	if (key == KEY_UP or key == KEY_DOWN) and _model.can_lift(_model.piece(_room, _selected)):
		_edit(_model.lift_by(_room, _selected, step if key == KEY_UP else -step), false)   # up and down the wall
		return
	match key:
		KEY_LEFT:
			_edit(_model.nudge(_room, _selected, Vector2(-step, 0)), false)
		KEY_RIGHT:
			_edit(_model.nudge(_room, _selected, Vector2(step, 0)), false)
		KEY_UP:
			_edit(_model.nudge(_room, _selected, Vector2(0, -step)), false)
		KEY_DOWN:
			_edit(_model.nudge(_room, _selected, Vector2(0, step)), false)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_edit(_model.scale_by(_room, _selected, SCALE_BIG_STEP if big else SCALE_STEP))
		KEY_MINUS, KEY_KP_SUBTRACT:
			_edit(_model.scale_by(_room, _selected, 1.0 / (SCALE_BIG_STEP if big else SCALE_STEP)))
		KEY_Q:
			_edit(_model.rotate_by(_room, _selected, -(TURN_BIG_DEG if big else TURN_DEG)))
		KEY_E:
			_edit(_model.rotate_by(_room, _selected, TURN_BIG_DEG if big else TURN_DEG))
		KEY_M:
			_edit(_model.toggle_flip(_room, _selected))
		KEY_R:
			_edit(_model.reset_piece(_room, _selected))


func _drag_to_mouse() -> void:
	var foot: Vector2 = _drag_foot + _stage.get_local_mouse_position() - _drag_mouse
	var piece: Dictionary = _model.piece(_room, _selected)
	var uv: Vector2 = Vector2(PropEditorModel.wall_u(foot.x), 0.0) if PropEditorModel.is_wall_mounted(piece) else PropEditorModel.screen_to_uv(foot)
	var lift: float = NAN
	if _model.can_lift(piece):   # up the screen = up the wall, at the back wall's px per metre
		lift = _drag_lift - (_stage.get_local_mouse_position().y - _drag_mouse.y) / RoomGeometry.px_per_m(0.0)
	_model.drag_to(_room, _selected, uv, lift)
	_after_edit(false)


## Deletes the selected piece, or says why the game needs it.
func _delete() -> void:
	var kind: String = String(_model.piece(_room, _selected)["kind"])
	var why: Array[String] = _model.delete_piece(_room, _selected)
	if why.is_empty():
		_message = "Deleted %s #%d (Ctrl+Z brings it back; Ctrl+S writes it)." % [kind, _selected]
		_dragging = false
		_selected = -1
		_after_edit(true)
	else:
		_message = "Cannot delete %s: used by: %s" % [kind, "; ".join(why)]
		_refresh_panel()


## The selected room's picture of [param piece] as painted: metres above the floor of its bottom
## and top (no lift, no scale); zero for a piece drawn in code.
func _picture_span(piece: Dictionary) -> Vector2:
	if _stage.visuals == null:
		return Vector2.ZERO
	var kind: String = String(piece["kind"])
	var v: float = float(piece["v"])
	var foot: Vector2 = RoomGeometry.to_screen(Vector2(float(piece["u"]), v))
	var depth: float = RoomGeometry.scale_at(0.0) if StorybookArt.is_wall(kind) else RoomGeometry.scale_at(v)
	var rect: Rect2 = _stage.visuals.sprite_rect(kind, String(piece.get("variant", "")), &"", foot, depth, _room)
	if not rect.has_area():
		return Vector2.ZERO
	var px: float = RoomGeometry.px_per_m(v)
	return Vector2((foot.y - rect.end.y) / px, (foot.y - rect.position.y) / px)


## After a change: [param full] reruns the walking checks (slow), else only the quick ones
## (they run again on the next full check).
func _edit(changed: bool, full: bool = true) -> void:
	if changed:
		_message = ""
		_after_edit(full)


func _after_edit(full: bool) -> void:
	_reload_armed = false
	_leave_armed = false
	if _stage.show_people:
		_motion.settle()
	_refresh_checks(full)


func _after_history(changed: bool) -> void:
	_message = ("" if changed else "nothing to undo/redo")
	_after_edit(true)


# --- Rooms and selection ----------------------------------------------------------------------

func _show_room(room_id: String) -> void:
	_room = room_id
	_navigator.place(room_id, Vector2(0.5, 0.6))
	_room_view.apply(room_id, _stage)
	_stage.settle_mood()
	_rooms.select(_room_ids.find(room_id))
	_select(-1)


func _step_room(step: int) -> void:
	var at: int = posmod(_room_ids.find(_room) + step, _room_ids.size() + 1)   # the last place is the roots
	if at == _room_ids.size():
		_open_roots()
	else:
		_show_room(_room_ids[at])


## Switches to the roots mode ([RootsEditor]); with unsaved edits only on a second ask.
func _open_roots() -> void:
	if _model.is_dirty() and not _leave_armed:
		_leave_armed = true
		_message = "Unsaved edits: Ctrl+S first, or ask for the roots again to discard them."
		_rooms.select(_room_ids.find(_room))
		_refresh_panel()
		return
	get_tree().change_scene_to_file(ROOTS_SCENE)


func _select(index: int) -> void:
	_selected = index
	_refresh_checks(true)


func _cycle(step: int) -> void:
	var all: Array[int] = _candidates()
	if all.is_empty():
		return
	var at: int = all.find(_selected)
	_select(all[posmod(at + step, all.size())] if at >= 0 else (all[0] if step > 0 else all[all.size() - 1]))


## The pieces of the room that are drawn (decor only where it shows: [method RoomStage.decor_has_art]).
func _candidates() -> Array[int]:
	var out: Array[int] = []
	for i: int in _model.count(_room):
		var piece: Dictionary = _model.piece(_room, i)
		if bool(piece.get("decor", false)) and not _stage.is_storybook() and not RoomStage.decor_has_art(piece, _stage.visuals, _stage.surfaces, _room):
			continue
		out.append(i)
	return out


func _pick(point: Vector2) -> int:
	return PropEditorPick.pick(_layout.pieces(_room), _candidates(), _stage.visuals, _room, point, _stage.is_storybook(), _model)


func _doors(room_id: String) -> Array:
	var out: Array = []
	for other: String in _sim.house.rooms:
		if other != room_id and _sim.house.walk_minutes(room_id, other) > 0:
			out.append({"to": other, "uv": _layout.door_uv(room_id, other),
				"stairs": _sim.house.rooms[room_id].floor_level != _sim.house.rooms[other].floor_level})
	return out


# --- Saving -----------------------------------------------------------------------------------

func _save() -> void:
	var result: Dictionary = PropEditorSaver.save(_model, PropEditorSaver.FURNITURE, PropEditorSaver.MOVEMENT, PropEditorSaver.BACKUPS)
	var stamp: String = Time.get_time_string_from_system()
	if bool(result["ok"]):
		_message = "SAVED %s — %s%s" % [stamp, result["message"], ("; backup in " + String(result["backup"]).trim_prefix("res://")) if not String(result["backup"]).is_empty() else ""]
	else:
		_message = "NOT SAVED: " + String(result["message"])
	_refresh_panel()


func _reload() -> void:
	if _model.is_dirty() and not _reload_armed:
		_reload_armed = true
		_message = "Unsaved edits: press F5 again to discard them and reload from disk."
		_refresh_panel()
		return
	_reload_room = _room
	get_tree().reload_current_scene()


# --- Checks, panel and overlays ---------------------------------------------------------------

func _refresh_checks(full: bool) -> void:
	if _selected >= 0:
		if full:
			_routes = _model.routes(_room)
		_warnings = _model.warnings(_room, _selected, full)
		if not full:
			_warnings.append("(walking paths are checked when you let go)")
	else:
		_routes = _model.routes(_room) if full else _routes
		_warnings = []
	_refresh_panel()


func _refresh_panel() -> void:
	var lines: Array[String] = []
	var s: Vector2 = _model.size(_room)
	lines.append("ROOM  %s  (%.1f × %.1f m)   %d props" % [_room, s.x, s.y, _candidates().size()])
	if _selected < 0:
		lines.append("")
		lines.append("Click a prop or press Tab.")
	else:
		var p: Dictionary = _model.piece(_room, _selected)
		var uv := Vector2(float(p["u"]), float(p["v"]))
		lines.append("")
		lines.append("#%d  %s%s%s" % [_selected, String(p["kind"]), (":" + String(p["variant"])) if p.has("variant") else "", "  (decor)" if bool(p.get("decor", false)) else ""])
		if p.has("object"):
			lines.append("object   %s" % p["object"])
		if p.has("hide_id"):
			lines.append("hide     %s" % p["hide_id"])
		if p.has("pickup"):
			lines.append("pickup   %s" % p["pickup"])
		lines.append("u %.4f  v %.4f   (%.2f m across, %.2f m deep)%s" % [uv.x, uv.y, uv.x * s.x, uv.y * s.y, "  on the wall" if PropEditorModel.is_wall_mounted(p) else ""])
		lines.append("scale %.2f   turn %.1f°   mirror %s" % [PropPose.scale_of(p), PropPose.rot_deg(p), "yes" if PropPose.flipped(p) else "no"])
		if _model.can_lift(p):
			var span: Vector2 = _model.lift_range(p)
			lines.append("height %+.2f m on the wall  (%+.2f .. %+.2f; Up/Down)" % [PropPose.lift_m(p), span.x, span.y])
		var uses: Array[String] = _model.references(_room, _selected)
		lines.append("delete: free" if uses.is_empty() else "delete: refused, used by: " + "; ".join(uses))
		if _model.has_footprint(p):
			var half: Vector2 = _model.footprint_half_m(p)
			lines.append("footprint %.2f × %.2f m  %s" % [half.x * 2.0, half.y * 2.0, "(blocks walking)" if _model.blocks(p) else "(drawn only: never blocks)"])
		else:
			lines.append("footprint none (walked over)")
		if p.has("blocks_sight"):
			var sight: Vector2 = PropPose.footprint_half(Vector2(float(p["blocks_sight"][0]), float(p["blocks_sight"][1])), p)
			lines.append("sight blocker %.2f × %.2f m" % [sight.x * 2.0, sight.y * 2.0])
		lines.append("moves with it: " + ", ".join(_moves_with(p)))
		if _model.changed_in(_room).has(_selected):
			lines.append("(changed, not saved)")
		lines.append("")
		if _warnings.is_empty():
			lines.append("No warnings.")
		else:
			lines.append("WARNINGS")
			for w: String in _warnings:
				lines.append(" ! " + w)
	lines.append("")
	var changed: int = _model.changed_entries().size() + _model.deleted_entries().size()
	lines.append(("%d piece(s) changed, not saved (Ctrl+S)" % changed) if _model.is_dirty() else "All saved.")
	_panel.text = "\n".join(lines)
	_status.text = _message if not _message.is_empty() else "H: help   Ctrl+S: save   F: overlays %s   P: family %s" % [
		"on" if _show_overlays else "off", "shown" if _stage.show_people else "hidden"]


func _moves_with(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if _model.has_footprint(p) and _model.blocks(p):
		out.append("footprint")
	if p.has("blocks_sight"):
		out.append("sight blocker")
	if p.has("hide_id"):
		out.append("hiding spot")
	if p.has("object") or p.has("pickup") or p.has("reach_m"):
		out.append("interaction point")
	if p.has("object") and _model.object_seats.has(String(p["object"])):
		out.append("use places")
	if String(p["kind"]) in ["bed", "double_bed"]:
		out.append("sleeping places")
	if String(p["kind"]) == "stairs" and _model.stairs.has(_room):
		out.append("climb path")
	if out.is_empty():
		out.append("nothing (drawn only)")
	return out


func _draw_overlay() -> void:
	if _show_overlays:
		for zone: Dictionary in _model.door_zones(_room):
			_floor_rect(zone["rect"], DOOR_COLOR, true)
		for zone: Dictionary in _model.stairs_zones(_room, -1):
			if zone.has("path"):
				_floor_line(zone["path"], STAIRS_COLOR, 3.0)
			else:
				_floor_rect(zone["rect"], STAIRS_COLOR, true)
		var spider: Dictionary = _model.spider_zone(_room)
		if not spider.is_empty():
			var points := PackedVector2Array()
			for k: int in 33:
				var a: float = TAU * float(k) / 32.0
				points.append(RoomGeometry.to_screen(Vector2(spider["centre"]) + Vector2(cos(a), sin(a)) * float(spider["radius_m"]) / _model.size(_room)))
			_overlay.draw_polyline(points, SPIDER_COLOR, 2.0)
		for route: Dictionary in _routes:
			if bool(route["ok"]):
				_floor_line(route["points"], Color(ROUTE_COLOR, 0.7), 2.0)
		for i: int in _model.count(_room):
			var print_rect: Rect2 = _model.footprint(_room, i)
			if print_rect.has_area():
				var blocks: bool = _model.blocks(_model.piece(_room, i))
				_floor_rect(print_rect, Color(FOOTPRINT_COLOR, 1.0 if blocks else 0.45), false)
	if _selected >= 0:
		var outline: PackedVector2Array = PropEditorPick.outline(_model.piece(_room, _selected), _stage.visuals, _room, _model)
		outline.append(outline[0])
		_overlay.draw_polyline(outline, SELECT_COLOR, 2.5)
		var foot: Vector2 = RoomGeometry.to_screen(Vector2(float(_model.piece(_room, _selected)["u"]), float(_model.piece(_room, _selected)["v"])))
		_overlay.draw_circle(foot, 5.0, SELECT_COLOR)
		var print_rect: Rect2 = _model.footprint(_room, _selected)
		if print_rect.has_area():
			_floor_rect(print_rect, Color(SELECT_COLOR, 0.35), true)


func _floor_rect(rect: Rect2, color: Color, filled: bool) -> void:
	var quad := PackedVector2Array([RoomGeometry.to_screen(rect.position), RoomGeometry.to_screen(Vector2(rect.end.x, rect.position.y)),
		RoomGeometry.to_screen(rect.end), RoomGeometry.to_screen(Vector2(rect.position.x, rect.end.y))])
	if filled:
		_overlay.draw_colored_polygon(quad, Color(color, minf(color.a, 0.3)))
	quad.append(quad[0])
	_overlay.draw_polyline(quad, color, 2.0)


func _floor_line(points: PackedVector2Array, color: Color, width: float) -> void:
	var screen := PackedVector2Array()
	for p: Vector2 in points:
		screen.append(RoomGeometry.to_screen(p))
	if screen.size() >= 2:
		_overlay.draw_polyline(screen, color, width)


# --- UI ----------------------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_rooms = OptionButton.new()
	_rooms.focus_mode = Control.FOCUS_NONE
	_rooms.position = Vector2(8, 8)
	for room_id: String in _room_ids:
		_rooms.add_item(room_id)
	_rooms.add_item("roots")
	_rooms.item_selected.connect(func(i: int) -> void: _open_roots() if i >= _room_ids.size() else _show_room(_room_ids[i]))
	layer.add_child(_rooms)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(905, 8)
	box.custom_minimum_size = Vector2(367, 0)
	box.self_modulate = Color(1, 1, 1, 0.85)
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


static func _arg(prefix: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback


## Capture run: a selected piece with the overlays, then the help; screenshots to [param dir].
func _capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for i: int in 3:
		await get_tree().process_frame
	_cycle(1)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("editor-%s.png" % _room))
	_help.visible = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("editor-help.png"))
	get_tree().quit()
