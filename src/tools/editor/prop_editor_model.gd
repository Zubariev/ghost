## The prop layout editor's document (user request 2026-12-06; docs/tools/prop-editor.md): every
## room's furniture entries from `assets/data/house/furniture.json`, edited in place, with undo,
## and the gameplay that moves with a piece. Pure logic: the editor scene draws and saves it.
##
## What follows a piece (user decision 2026-12-06, "gameplay moves with it"):
## [br]- its walking footprint, sight blocker, hiding spot, interaction point, bed places and the
##   anomalies' anchors: all read the entry's u/v (and "scale") at runtime, so they follow by data;
## [br]- the places the family uses it from (furniture.json object_seats, metres): moved, grown and
##   mirrored with it;
## [br]- a staircase's climb path (movement.json stairs): moved, grown and mirrored with it.
## The footprint never rotates ([PropPose]). Wall pieces (v = 0) slide along the back wall; a
## hung one ([method can_lift]) also moves up and down it ("lift_m", clamped floor to ceiling).
## [br]Delete ([method delete_piece], 2026-12-06) removes an entry unless the game refers to it
## ([PropEditorRefs], the stairs' climb path); it is one undo step like any edit.
##
## [codeblock]
## var model := PropEditorModel.new(furniture, movement, sizes, spider_cfg, doors)
## model.move_to("kitchen", 3, Vector2(0.4, 0.5))
## var why: Array[String] = model.warnings("kitchen", 3)
## [/codeblock]
class_name PropEditorModel
extends RefCounted

const MIN_SCALE: float = 0.25
const MAX_SCALE: float = 4.0
## Decimal places kept in the file: positions, sizes, angles, metres.
const UV_PLACES: int = 4
const SCALE_PLACES: int = 2
const ROT_PLACES: int = 1
## Lifts are kept to the millimetre.
const LIFT_PLACES: int = 3
## A wall piece whose picture starts this high above the floor hangs on the wall (it can be lifted).
const HUNG_MIN_M: float = 0.05

## room id -> Array of furniture entries (live: the editor's RoomLayout shares these dictionaries).
var rooms: Dictionary = {}
## object id -> places in metres per family member (live; furniture.json "object_seats").
var object_seats: Dictionary = {}
## room id -> {path: [[u, v, lift, alpha], ...]} (movement.json "stairs").
var stairs: Dictionary = {}
## room id -> Array of {to, uv, stairs}: the room's doors (stairs: a door between floors).
var doors: Dictionary = {}
## (piece: Dictionary) -> Vector2(bottom, top): metres above the floor of the piece's picture as
## painted (no lift, no scale); the editor measures it from the art. Unset: every wall piece can be
## lifted, within a wall's height either way.
var picture_span: Callable
## What the game refers to (Delete refuses those pieces); null: only the fields and stairs count.
var refs: PropEditorRefs
## room id -> for each piece now, its index in the last save (-1: none); deletions shift pieces.
var _origin: Dictionary = {}

var _saved: Dictionary = {}
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _sizes: Dictionary = {}
var _movement: Dictionary = {}
var _footprints: Dictionary = {}
var _clearance: float = 0.125
var _door_inset: float = 0.6
var _spider_kind: String = "spider"
var _spider_reach_m: float = 0.0
## The state a drag started from: {room, index, piece, seats, stairs}; empty when not dragging.
var _drag: Dictionary = {}
## room id -> [method saved_routes]
var _saved_routes: Dictionary = {}


## [param furniture] and [param movement]: the parsed data files; [param sizes]: room id -> floor
## size in metres; [param spider]: spider.json (its trade zone); [param doors_by_room]: see [member doors].
func _init(furniture: Dictionary, movement: Dictionary, sizes: Dictionary, spider: Dictionary = {}, doors_by_room: Dictionary = {}) -> void:
	rooms = (furniture.get("rooms", {}) as Dictionary).duplicate(true)
	object_seats = (furniture.get("object_seats", {}) as Dictionary).duplicate(true)
	stairs = (movement.get("stairs", {}) as Dictionary).duplicate(true)
	_movement = movement
	_sizes = sizes
	doors = doors_by_room
	_clearance = float(movement.get("clearance", 0.125))
	_door_inset = float(movement.get("door_inset", 0.6))
	var prints: Dictionary = movement.get("footprints", {})
	for kind: String in prints:
		_footprints[kind] = Vector2(float(prints[kind][0]), float(prints[kind][1]))
	_spider_kind = String(spider.get("kind", "spider"))
	_spider_reach_m = float(spider.get("reach_m", 0.0))
	_reset_origin()
	_saved = _snapshot()


# --- Geometry -----------------------------------------------------------------------------

## Floor point under the screen point [param point] of the room drawing (the inverse of
## [method RoomGeometry.to_screen] for the room set on screen).
static func screen_to_uv(point: Vector2) -> Vector2:
	var z: float = RoomGeometry.FOCAL * RoomGeometry.CAMERA_HEIGHT / maxf(point.y - RoomGeometry.HORIZON_Y, 0.001)
	var v: float = 1.0 - (z - RoomGeometry.FRONT_DISTANCE) / RoomGeometry.ROOM_SIZE_M.y
	var u: float = (point.x - RoomGeometry.CENTRE_X) * z / (RoomGeometry.FOCAL * RoomGeometry.ROOM_SIZE_M.x) + 0.5
	return Vector2(u, v)


## Place along the back wall (u) under the screen x [param x].
static func wall_u(x: float) -> float:
	return (x - RoomGeometry.CENTRE_X) * RoomGeometry.distance(0.0) / (RoomGeometry.FOCAL * RoomGeometry.ROOM_SIZE_M.x) + 0.5


## True for a piece on the back wall (v = 0): it slides along the wall; a hung one also moves up and down ([method can_lift]).
static func is_wall_mounted(piece: Dictionary) -> bool:
	return float(piece.get("v", 1.0)) <= 0.0


func size(room_id: String) -> Vector2:
	return _sizes.get(room_id, Vector2.ONE)


func piece(room_id: String, index: int) -> Dictionary:
	return rooms[room_id][index]


func count(room_id: String) -> int:
	return (rooms.get(room_id, []) as Array).size()


## True when the piece's kind has a walking footprint (movement.json footprints).
func has_footprint(entry: Dictionary) -> bool:
	return _footprints.has(String(entry["kind"]))


## True when the piece stops people walking (a footprint, and not decor).
func blocks(entry: Dictionary) -> bool:
	return has_footprint(entry) and not bool(entry.get("decor", false))


## The piece's footprint half size in metres (scaled), or zero when it has none.
func footprint_half_m(entry: Dictionary) -> Vector2:
	return PropPose.footprint_half(_footprints[String(entry["kind"])], entry) if has_footprint(entry) else Vector2.ZERO


## The piece's footprint on the floor (uv), without the clearance; empty when it has none.
func footprint(room_id: String, index: int) -> Rect2:
	var entry: Dictionary = piece(room_id, index)
	if not has_footprint(entry):
		return Rect2()
	var half: Vector2 = footprint_half_m(entry) / size(room_id)
	return Rect2(_uv(entry) - half, half * 2.0)


# --- Edits ----------------------------------------------------------------------------------

## Starts dragging a piece (one undo step for the whole drag).
func begin_drag(room_id: String, index: int) -> void:
	_push()
	_drag = {"room": room_id, "index": index, "base": _piece_state(room_id, index)}


## Moves the dragged piece to [param uv] (wall pieces keep v = 0), measured from where the drag
## began; a hung wall piece also goes to the height [param lift] (metres, "lift_m"; NAN keeps it).
func drag_to(room_id: String, index: int, uv: Vector2, lift: float = NAN) -> void:
	if _drag.is_empty() or String(_drag["room"]) != room_id or int(_drag["index"]) != index:
		begin_drag(room_id, index)
	_place(room_id, index, uv, _drag["base"])
	if not is_nan(lift) and can_lift(piece(room_id, index)):
		_set_lift(piece(room_id, index), lift)


## The height of the dragged piece when the drag began (its "lift_m").
func drag_base_lift() -> float:
	return PropPose.lift_m(_drag["base"]["piece"]) if not _drag.is_empty() else 0.0


## True for a wall piece that hangs (its picture is off the floor): it moves up and down the wall.
func can_lift(entry: Dictionary) -> bool:
	if not is_wall_mounted(entry):
		return false
	# A window always moves up and down, even one painted down to the floor (the dining room's).
	if entry.has("lift_m") or not picture_span.is_valid() or String(entry.get("kind", "")).ends_with("window"):
		return true
	return Vector2(picture_span.call(entry)).x >= HUNG_MIN_M


## The lifts (metres) that keep the piece's picture between the floor and the ceiling
## (RoomGeometry.WALL_HEIGHT_M), grown by its scale about its centre. Today's height (0) is always allowed.
func lift_range(entry: Dictionary) -> Vector2:
	var wall: float = RoomGeometry.WALL_HEIGHT_M
	if not picture_span.is_valid():
		return Vector2(-wall, wall)
	var span: Vector2 = picture_span.call(entry)
	var centre: float = (span.x + span.y) * 0.5
	var half: float = absf(span.y - span.x) * 0.5 * PropPose.scale_of(entry)
	return Vector2(minf(half - centre, 0.0), maxf(wall - centre - half, 0.0))


## Raises a hung wall piece by [param metres] (negative: lowers it), clamped to the wall; false
## when it did not move or cannot be lifted.
func lift_by(room_id: String, index: int, metres: float) -> bool:
	var entry: Dictionary = piece(room_id, index)
	if not can_lift(entry):
		return false
	_push()
	_set_lift(entry, PropPose.lift_m(entry) + metres)
	return not _drop_empty_step()


## Why the piece must not be deleted ("object meal (rooms.json …)", "climb path …"); empty: free.
func references(room_id: String, index: int) -> Array[String]:
	var entry: Dictionary = piece(room_id, index)
	var out: Array[String] = refs.uses(room_id, entry, rooms) if refs != null else PropEditorRefs.new().uses(room_id, entry, rooms)
	if _is_stairs(room_id, entry):
		out.append("the stairs climb path (movement.json stairs.%s)" % room_id)
	return out


## Deletes the piece (one undo step) unless the game refers to it: then nothing changes and the
## reasons are returned ([method references]).
func delete_piece(room_id: String, index: int) -> Array[String]:
	var why: Array[String] = references(room_id, index)
	if not why.is_empty():
		return why
	_push()
	(rooms[room_id] as Array).remove_at(index)
	(_origin[room_id] as Array).remove_at(index)
	return why


## Entries of the last save that are gone: [{room, index (in the save), original}].
func deleted_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for room_id: String in rooms:
		var saved_room: Array = _saved["rooms"].get(room_id, [])
		var kept: Array = _origin.get(room_id, [])
		for i: int in saved_room.size():
			if not kept.has(i):
				out.append({"room": room_id, "index": i, "original": saved_room[i]})
	return out


func end_drag() -> void:
	_drag = {}
	_drop_empty_step()


## Moves a piece to [param uv]; false when it did not move.
func move_to(room_id: String, index: int, uv: Vector2) -> bool:
	_push()
	_place(room_id, index, uv, _piece_state(room_id, index))
	return not _drop_empty_step()


## Moves a piece by [param metres] (x across, y deeper toward the front).
func nudge(room_id: String, index: int, metres: Vector2) -> bool:
	return move_to(room_id, index, _uv(piece(room_id, index)) + metres / size(room_id))


## Grows the piece by [param factor] (within [constant MIN_SCALE]..[constant MAX_SCALE]).
func scale_by(room_id: String, index: int, factor: float) -> bool:
	_push()
	var base: Dictionary = _piece_state(room_id, index)
	var entry: Dictionary = piece(room_id, index)
	_set_field(entry, "scale", clampf(_round(PropPose.scale_of(entry) * factor, SCALE_PLACES), MIN_SCALE, MAX_SCALE), 1.0)
	_follow(room_id, index, base)
	return not _drop_empty_step()


## Turns the picture by [param degrees] (clockwise), kept within -180..180.
func rotate_by(room_id: String, index: int, degrees: float) -> bool:
	_push()
	var entry: Dictionary = piece(room_id, index)
	var turned: float = _round(wrapf(PropPose.rot_deg(entry) + degrees, -180.0, 180.0), ROT_PLACES)
	_set_field(entry, "rot_deg", turned, 0.0)
	return not _drop_empty_step()


## Mirrors the piece left to right (its use places and stair path mirror with it).
func toggle_flip(room_id: String, index: int) -> bool:
	_push()
	var base: Dictionary = _piece_state(room_id, index)
	var entry: Dictionary = piece(room_id, index)
	if PropPose.flipped(entry):
		entry.erase("flip")
	else:
		entry["flip"] = true
	_follow(room_id, index, base)
	return not _drop_empty_step()


## Puts the piece (and what moves with it) back as it was last saved.
func reset_piece(room_id: String, index: int) -> bool:
	_push()
	var entry: Dictionary = piece(room_id, index)
	var saved_entry: Dictionary = _saved_of(room_id, index)
	if saved_entry.is_empty():
		_drop_empty_step()
		return false
	entry.clear()
	entry.merge(saved_entry.duplicate(true))
	var object_id: String = String(entry.get("object", ""))
	if object_seats.has(object_id) and (_saved["seats"] as Dictionary).has(object_id):
		object_seats[object_id] = (_saved["seats"][object_id] as Array).duplicate(true)
	if _is_stairs(room_id, entry) and (_saved["stairs"] as Dictionary).has(room_id):
		stairs[room_id] = (_saved["stairs"][room_id] as Dictionary).duplicate(true)
	return not _drop_empty_step()


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> bool:
	if _undo.is_empty():
		return false
	_redo.append(_snapshot())
	_restore(_undo.pop_back())
	return true


func redo() -> bool:
	if _redo.is_empty():
		return false
	_undo.append(_snapshot())
	_restore(_redo.pop_back())
	return true


# --- Saving support ---------------------------------------------------------------------------

## Entries that differ from the last save: [{room, index (now), saved_index, original, current}].
func changed_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for room_id: String in rooms:
		for i: int in count(room_id):
			var before: Dictionary = _saved_of(room_id, i)
			if not _same(before, rooms[room_id][i]):
				out.append({"room": room_id, "index": i, "saved_index": int(_origin[room_id][i]), "original": before,
					"current": rooms[room_id][i]})
	return out


## object_seats that differ from the last save: object id -> {original, current}.
func changed_seats() -> Dictionary:
	var out: Dictionary = {}
	for object_id: String in object_seats:
		var before: Variant = (_saved["seats"] as Dictionary).get(object_id, null)
		if before == null or not _same(before, object_seats[object_id]):
			out[object_id] = {"original": before, "current": object_seats[object_id]}
	return out


## Stair climb paths that differ from the last save: room id -> {original, current} (the "path" arrays).
func changed_stairs() -> Dictionary:
	var out: Dictionary = {}
	for room_id: String in stairs:
		var before: Dictionary = (_saved["stairs"] as Dictionary).get(room_id, {})
		if not _same(before.get("path", []), stairs[room_id].get("path", [])):
			out[room_id] = {"original": before.get("path", []), "current": stairs[room_id].get("path", [])}
	return out


func is_dirty() -> bool:
	return not changed_entries().is_empty() or not deleted_entries().is_empty() or not changed_seats().is_empty() \
		or not changed_stairs().is_empty()


## The pieces of [param room_id] changed since the last save (indices).
func changed_in(room_id: String) -> Array[int]:
	var out: Array[int] = []
	for change: Dictionary in changed_entries():
		if String(change["room"]) == room_id:
			out.append(int(change["index"]))
	return out


## After a successful save: the current state is the saved one (undo history is kept).
func mark_saved() -> void:
	_reset_origin()
	_saved = _snapshot()
	_saved_routes.clear()


# --- No-go zones and warnings -----------------------------------------------------------------

## Floor in front of each door people walk through (door width × the walk-in depth plus a
## person's half width): [{label, rect}]. Doors between floors are the stairs (see [method stairs_zones]).
func door_zones(room_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s: Vector2 = size(room_id)
	var half_w: float = DoorArt.WIDTH_M * 0.5
	var depth: float = _door_inset + _clearance
	for door: Dictionary in doors.get(room_id, []):
		if bool(door.get("stairs", false)):
			continue
		var at: Vector2 = door["uv"]
		var rect := Rect2()
		if at.x <= 0.0:
			rect = Rect2(0.0, at.y - half_w / s.y, depth / s.x, 2.0 * half_w / s.y)
		elif at.x >= 1.0:
			rect = Rect2(1.0 - depth / s.x, at.y - half_w / s.y, depth / s.x, 2.0 * half_w / s.y)
		elif at.y <= 0.0:
			rect = Rect2(at.x - half_w / s.x, 0.0, 2.0 * half_w / s.x, depth / s.y)
		else:
			rect = Rect2(at.x - half_w / s.x, 1.0 - depth / s.y, 2.0 * half_w / s.x, depth / s.y)
		out.append({"label": "the door to " + String(door["to"]), "rect": rect})
	return out


## The stairs: every staircase's footprint (except [param except_index]) and the family's climb
## path ([{label, rect}] and [{label, path}] with the path in uv).
func stairs_zones(room_id: String, except_index: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in count(room_id):
		if i != except_index and String(piece(room_id, i)["kind"]) == "stairs" and has_footprint(piece(room_id, i)):
			out.append({"label": "the stairs", "rect": footprint(room_id, i)})
	var path: Array = (stairs.get(room_id, {}) as Dictionary).get("path", [])
	if path.size() >= 2:
		var points := PackedVector2Array()
		for p: Array in path:
			points.append(Vector2(float(p[0]), float(p[1])))
		out.append({"label": "the stairs climb path", "path": points})
	return out


## The attic spider's trade zone: {centre (uv), radius_m}, or empty when the room has no spider.
func spider_zone(room_id: String) -> Dictionary:
	if _spider_reach_m <= 0.0:
		return {}
	for entry: Dictionary in rooms.get(room_id, []):
		if String(entry["kind"]) == _spider_kind:
			return {"centre": _uv(entry), "radius_m": _spider_reach_m}
	return {}


## The family's usual walks in the room as it is now: door to door and door to each object they
## use: [{from, to, to_object, points, ok}] (ok: the walk gets through).
func routes(room_id: String) -> Array[Dictionary]:
	return _routes_of(room_id, rooms.get(room_id, []))


## The same walks in the room as last saved (what the family walks today; cached).
func saved_routes(room_id: String) -> Array[Dictionary]:
	if not _saved_routes.has(room_id):
		_saved_routes[room_id] = _routes_of(room_id, _saved["rooms"].get(room_id, []))
	return _saved_routes[room_id]


func _routes_of(room_id: String, pieces: Array) -> Array[Dictionary]:
	var paths: RoomPaths = RoomPaths.new(_SizedLayout.new({room_id: pieces}, size(room_id)), _movement)
	var out: Array[Dictionary] = []
	var ends: Array[Dictionary] = _route_ends(room_id, pieces)
	for a: int in ends.size():
		for b: int in range(a + 1, ends.size()):
			if not bool(ends[a]["door"]) and not bool(ends[b]["door"]):
				continue   # object to object is not a usual walk
			var points: PackedVector2Array = paths.find(room_id, ends[a]["uv"], ends[b]["uv"])
			out.append({"from": ends[a]["label"], "to": ends[b]["label"], "points": points, "ok": _route_ok(paths, room_id, points)})
	return out


## Why the piece may be in a bad place (advisory, never blocking): overlapping another
## footprint (only overlaps the saved layout did not have: chairs pulled up to a table are
## meant), a doorway, the stairs (not for wall pieces), the walks the family takes in the saved
## layout, or the spider's zone. [param with_routes] false skips the walking checks (used while
## dragging; they run when the drag ends).
func warnings(room_id: String, index: int, with_routes: bool = true) -> Array[String]:
	var out: Array[String] = []
	var entry: Dictionary = piece(room_id, index)
	var has_print: bool = has_footprint(entry)
	var area: Rect2 = footprint(room_id, index) if has_print else Rect2(_uv(entry), Vector2.ZERO).grow(0.002)
	var note: String = " (drawn only)" if has_print and not blocks(entry) else ""
	if blocks(entry):
		for i: int in count(room_id):
			if i != index and blocks(piece(room_id, i)) and area.intersects(footprint(room_id, i)) \
					and not _rect_of(room_id, _saved_of(room_id, index)).intersects(_rect_of(room_id, _saved_of(room_id, i))):
				out.append("overlaps the footprint of %s #%d" % [String(piece(room_id, i)["kind"]), i])
	for zone: Dictionary in door_zones(room_id):
		if area.intersects(zone["rect"]):
			out.append("in front of %s%s" % [String(zone["label"]), note])
	if String(entry["kind"]) != "stairs" and not is_wall_mounted(entry):
		var grown: Rect2 = area.grow_individual(_clearance / size(room_id).x, _clearance / size(room_id).y, _clearance / size(room_id).x, _clearance / size(room_id).y)
		for zone: Dictionary in stairs_zones(room_id, index):
			if zone.has("rect") and area.intersects(zone["rect"]):
				out.append("on %s%s" % [String(zone["label"]), note])
			elif zone.has("path") and has_print and _polyline_hits(zone["path"], grown):
				out.append("on %s%s" % [String(zone["label"]), note])
	var spider: Dictionary = spider_zone(room_id)
	if not spider.is_empty() and String(entry["kind"]) != _spider_kind and _rect_near(room_id, area, spider["centre"], float(spider["radius_m"])):
		out.append("inside the spider's zone (%.1f m round it)" % float(spider["radius_m"]))
	if with_routes and has_print:
		var today: Array[Dictionary] = saved_routes(room_id)
		var was: Rect2 = _rect_of(room_id, _saved_of(room_id, index))
		var crossed: Array[String] = []
		for route: Dictionary in today:   # walks to the piece itself (its object, the stairs' door) end inside it
			var points: PackedVector2Array = route["points"]
			var to_itself: bool = area.has_point(points[0]) or area.has_point(points[points.size() - 1]) \
				or was.has_point(points[0]) or was.has_point(points[points.size() - 1])
			if bool(route["ok"]) and not to_itself and _polyline_hits(points, area):
				crossed.append("%s → %s" % [route["from"], route["to"]])
		if not crossed.is_empty():
			out.append("on the family's walking path%s: %s" % [" (they would walk through it)" if not blocks(entry) else "", ", ".join(crossed)])
		if blocks(entry):
			var now: Array[Dictionary] = routes(room_id)
			for i: int in mini(now.size(), today.size()):
				if bool(today[i]["ok"]) and not bool(now[i]["ok"]):
					out.append("blocks the way %s → %s" % [now[i]["from"], now[i]["to"]])
	return out


# --- Internals --------------------------------------------------------------------------------

func _route_ends(room_id: String, pieces: Array) -> Array[Dictionary]:
	var ends: Array[Dictionary] = []
	for door: Dictionary in doors.get(room_id, []):
		ends.append({"label": "door " + String(door["to"]), "uv": door["uv"], "door": true})
	for entry: Dictionary in pieces:
		if entry.has("object"):
			ends.append({"label": String(entry["object"]), "uv": _uv(entry), "door": false})
	return ends


## The footprint of [param entry] (uv), empty when it has none.
func _rect_of(room_id: String, entry: Dictionary) -> Rect2:
	if not entry.has("kind") or not has_footprint(entry):
		return Rect2()
	var half: Vector2 = footprint_half_m(entry) / size(room_id)
	return Rect2(_uv(entry) - half, half * 2.0)


## True when a found walk really gets through: its middle legs (between the first and last step,
## which may enter furniture) are all clear.
static func _route_ok(paths: RoomPaths, room_id: String, points: PackedVector2Array) -> bool:
	for i: int in range(1, points.size() - 2):
		if not paths.is_clear(room_id, points[i], points[i + 1]):
			return false
	return true


static func _polyline_hits(points: PackedVector2Array, rect: Rect2) -> bool:
	for i: int in range(points.size() - 1):
		if rect.has_point(points[i]) or rect.has_point(points[i + 1]) or _segment_hits_rect(points[i], points[i + 1], rect):
			return true
	return false


static func _segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i: int in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false


## True when [param rect] (uv) comes within [param radius_m] metres of [param centre] (uv).
func _rect_near(room_id: String, rect: Rect2, centre: Vector2, radius_m: float) -> bool:
	var nearest := Vector2(clampf(centre.x, rect.position.x, rect.end.x), clampf(centre.y, rect.position.y, rect.end.y))
	return ((nearest - centre) * size(room_id)).length() < radius_m


func _place(room_id: String, index: int, uv: Vector2, base: Dictionary) -> void:
	var entry: Dictionary = piece(room_id, index)
	var target: Vector2 = uv
	if is_wall_mounted(base["piece"]):
		target = Vector2(clampf(target.x, 0.0, 1.0), float(base["piece"]["v"]))
	else:
		target = target.clamp(Vector2.ZERO, Vector2.ONE)
	entry["u"] = _round(target.x, UV_PLACES)
	entry["v"] = _round(target.y, UV_PLACES)
	_follow(room_id, index, base)


## Moves, grows and mirrors what goes with the piece (its use places, a staircase's climb path)
## from [param base] (the piece and those as they were) to the piece as it is now.
func _follow(room_id: String, index: int, base: Dictionary) -> void:
	var entry: Dictionary = piece(room_id, index)
	var before: Dictionary = base["piece"]
	var s: Vector2 = size(room_id)
	var from_c: Vector2 = _uv(before) * s
	var to_c: Vector2 = _uv(entry) * s
	var ratio: float = PropPose.scale_of(entry) / PropPose.scale_of(before)
	var mirror: bool = PropPose.flipped(entry) != PropPose.flipped(before)
	var map := func(p: Vector2) -> Vector2:
		var local: Vector2 = (p - from_c) * ratio
		if mirror:
			local.x = -local.x
		return to_c + local
	if base.has("seats"):
		var seats: Array = (base["seats"] as Array).duplicate(true)
		for seat: Array in seats:
			if seat.size() >= 2:
				var at: Vector2 = map.call(Vector2(float(seat[0]), float(seat[1])))
				seat[0] = _round(at.x, UV_PLACES)
				seat[1] = _round(at.y, UV_PLACES)
				if mirror and seat.size() >= 4:
					seat[2] = -float(seat[2])
		object_seats[String(entry["object"])] = seats
	if base.has("stairs"):
		var room_stairs: Dictionary = (base["stairs"] as Dictionary).duplicate(true)
		for p: Array in room_stairs.get("path", []):
			var at_m: Vector2 = map.call(Vector2(float(p[0]), float(p[1])) * s) / s
			p[0] = _round(at_m.x, UV_PLACES)
			p[1] = _round(at_m.y, UV_PLACES)
		stairs[room_id] = room_stairs


## The piece and what moves with it, as they are now (a copy).
func _piece_state(room_id: String, index: int) -> Dictionary:
	var entry: Dictionary = piece(room_id, index)
	var state: Dictionary = {"piece": entry.duplicate(true)}
	var object_id: String = String(entry.get("object", ""))
	if object_seats.has(object_id):
		state["seats"] = (object_seats[object_id] as Array).duplicate(true)
	if _is_stairs(room_id, entry):
		state["stairs"] = (stairs[room_id] as Dictionary).duplicate(true)
	return state


func _is_stairs(room_id: String, entry: Dictionary) -> bool:
	return String(entry["kind"]) == "stairs" and stairs.has(room_id)


func _snapshot() -> Dictionary:
	return {"rooms": rooms.duplicate(true), "seats": object_seats.duplicate(true), "stairs": stairs.duplicate(true),
		"origin": _origin.duplicate(true)}


## The entry as last saved of the piece now at [param index] ({} for none).
func _saved_of(room_id: String, index: int) -> Dictionary:
	var at: int = int(_origin[room_id][index]) if index < (_origin.get(room_id, []) as Array).size() else -1
	var saved_room: Array = _saved["rooms"].get(room_id, []) if not _saved.is_empty() else []
	return saved_room[at] if at >= 0 and at < saved_room.size() else {}


func _reset_origin() -> void:
	_origin = {}
	for room_id: String in rooms:
		_origin[room_id] = range(count(room_id))


## Restores [param snap] in place: the RoomLayout drawing the room shares these arrays and
## dictionaries (an entry keeps its dictionary across undo; a deleted one comes back as a new one).
func _restore(snap: Dictionary) -> void:
	for room_id: String in rooms:
		var by_origin: Dictionary = {}
		for i: int in count(room_id):
			by_origin[int(_origin[room_id][i])] = rooms[room_id][i]
		var pieces: Array = rooms[room_id]
		pieces.clear()
		var snap_origin: Array = snap["origin"][room_id]
		for i: int in (snap["rooms"][room_id] as Array).size():
			var entry: Dictionary = by_origin.get(int(snap_origin[i]), {})
			entry.clear()
			entry.merge((snap["rooms"][room_id][i] as Dictionary).duplicate(true))
			pieces.append(entry)
		_origin[room_id] = snap_origin.duplicate()
	for object_id: String in snap["seats"]:
		object_seats[object_id] = (snap["seats"][object_id] as Array).duplicate(true)
	for room_id: String in snap["stairs"]:
		stairs[room_id] = (snap["stairs"][room_id] as Dictionary).duplicate(true)


func _push() -> void:
	_undo.append(_snapshot())
	_redo.clear()


## Drops the last undo step when it changed nothing; true when it was dropped.
func _drop_empty_step() -> bool:
	if _undo.is_empty() or not _same(_undo.back(), _snapshot()):
		return false
	_undo.pop_back()
	return true


## Sets the piece's lift, clamped to the wall ([method lift_range]); removed at 0.
func _set_lift(entry: Dictionary, lift: float) -> void:
	var span: Vector2 = lift_range(entry)
	_set_field(entry, "lift_m", _round(clampf(lift, span.x, span.y), LIFT_PLACES), 0.0)


static func _set_field(entry: Dictionary, key: String, value: float, default: float) -> void:
	if is_equal_approx(value, default):
		entry.erase(key)
	else:
		entry[key] = value


## Rounds to [param places] decimals so a value moved there and back is the very same number.
static func _round(value: float, places: int) -> float:
	var k: float = pow(10.0, places)
	return roundf(value * k) / k


## Deep equality that ignores key order (JSON data: dictionaries, arrays, numbers, strings).
static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		var da: Dictionary = a
		var db: Dictionary = b
		if da.size() != db.size():
			return false
		for key: Variant in da:
			if not db.has(key) or not _same(da[key], db[key]):
				return false
		return true
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		var aa: Array = a
		var ab: Array = b
		if aa.size() != ab.size():
			return false
		for i: int in aa.size():
			if not _same(aa[i], ab[i]):
				return false
		return true
	if (typeof(a) == TYPE_FLOAT or typeof(a) == TYPE_INT) and (typeof(b) == TYPE_FLOAT or typeof(b) == TYPE_INT):
		return float(a) == float(b)
	return typeof(a) == typeof(b) and a == b


static func _uv(entry: Dictionary) -> Vector2:
	return Vector2(float(entry["u"]), float(entry["v"]))


## A RoomLayout of one room with a known floor size (a layout without a house measures in floor units).
class _SizedLayout extends RoomLayout:
	var _size_m: Vector2

	func _init(furniture_by_room: Dictionary, size_m: Vector2) -> void:
		super(furniture_by_room, null)
		_size_m = size_m

	func size(_room_id: String) -> Vector2:
		return _size_m
