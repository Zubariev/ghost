## Where the roots screen puts every node, and how focus moves between them (sprint 002, P5, task
## S2-06; design/ux/roots-progression.md, approved 2026-11-27). Pure geometry from
## [code]progression.json[/code]; no drawing.
##
## [br]- A node's [code]layout: {x, y}[/code] is its place in screen pixels (1280 × 720). A node
##   without one is placed [constant STEP] px past its first parent along its branch's
##   [code]direction[/code], so a new node or room works with data alone.
## [br]- Tab order: branches in data order, nodes in data order within each.
## [br]- Arrows: the nearest node within 60° of the direction; staying put when there is none.
## [br]- A branch may name a [code]coffin: {x, y}[/code]: the landmark at its end (no node, no state).
## [br]- Poses (prop layout editor's roots mode, 2026-12-06; docs/tools/prop-editor.md): a node's
##   layout and the coffin may carry [code]scale[/code] (1), [code]rot_deg[/code] (0, the picture's
##   turn, clockwise) and [code]flip[/code] (false, mirrored left to right); a branch may carry
##   [code]foot: {x, y}[/code], where the trunk meets the soil ([constant DEFAULT_TRUNK_FOOT]).
##   Absent fields draw exactly as before.
class_name RootsLayout
extends RefCounted

## Distance of an automatically placed node from its parent (px).
const STEP: float = 80.0
## Click radius round a node centre (px): larger than the drawn circle (UX spec: 36 px targets).
const HIT_RADIUS: float = 18.0
## How far a root may bend sideways, as a share of its length.
const WOBBLE: float = 0.18
## Points per root curve.
const ROOT_POINTS: int = 14
## Widest angle from an arrow's direction that still counts as "that way".
const ARROW_CONE: float = deg_to_rad(60.0)
## Where the trunk meets the soil when no branch names a [code]foot[/code] (the screen's ground line).
const DEFAULT_TRUNK_FOOT := Vector2(640, 150)
## Where the long root ends on the coffin, from its centre, before its scale, turn and mirror.
const COFFIN_ROOT_END := Vector2(46, -8)

var _nodes: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _branches: Array[Dictionary] = []
var _positions: Dictionary = {}


func _init(config: Dictionary) -> void:
	for b: Dictionary in config.get("branches", []):
		_branches.append(b)
	for n: Dictionary in config.get("nodes", []):
		_nodes.append(n)
		_by_id[String(n["id"])] = n
	for n: Dictionary in _nodes:
		_place(String(n["id"]), 0)


## The node's centre on screen.
func position(id: String) -> Vector2:
	return _positions.get(id, Vector2.ZERO)


## Node ids in Tab order: branch by branch (data order), nodes in data order.
func tab_order() -> Array[String]:
	var order: Array[String] = []
	for b: Dictionary in _branches:
		for n: Dictionary in _nodes:
			if String(n["branch"]) == String(b["id"]):
				order.append(String(n["id"]))
	return order


## The node [param step] places after [param from] in Tab order, wrapping round.
func next_in_order(from: String, step: int) -> String:
	var order: Array[String] = tab_order()
	if order.is_empty():
		return from
	var at: int = order.find(from)
	return order[posmod((at if at >= 0 else 0) + step, order.size())]


## The nearest node from [param from] in [param direction], or [param from] when there is none.
func neighbour(from: String, direction: Vector2) -> String:
	var origin: Vector2 = position(from)
	var best: String = from
	var best_score: float = INF
	for id: String in _positions:
		if id == from:
			continue
		var offset: Vector2 = position(id) - origin
		var angle: float = absf(offset.angle_to(direction))
		if offset.length() < 0.001 or angle > ARROW_CONE:
			continue
		var score: float = offset.length() * (1.0 + angle)   # straight ahead beats off to the side
		if score < best_score:
			best_score = score
			best = id
	return best


## The node under [param point], or "" for empty soil; a knot's hit circle grows with its scale.
func node_at(point: Vector2) -> String:
	var best: String = ""
	var best_share: float = INF
	for id: String in _positions:
		var share: float = point.distance_to(position(id)) / (HIT_RADIUS * scale_of(id))
		if share <= 1.0 and share < best_share:
			best_share = share
			best = id
	return best


## The knot's size factor ([code]layout.scale[/code]; 1 when absent).
func scale_of(id: String) -> float:
	return _pose_scale(_node_layout(id))


## The knot picture's turn in degrees, clockwise ([code]layout.rot_deg[/code]; 0 when absent).
func rot_deg(id: String) -> float:
	return float(_node_layout(id).get("rot_deg", 0.0))


## True when the knot picture is mirrored left to right ([code]layout.flip[/code]).
func flipped(id: String) -> bool:
	return bool(_node_layout(id).get("flip", false))


## The knot picture's drawing transform: at its place, turned and mirrored (its size is the
## drawn radius, already grown by [method scale_of]).
func knot_transform(id: String) -> Transform2D:
	return _pose_xf(position(id), deg_to_rad(rot_deg(id)), Vector2(-1.0 if flipped(id) else 1.0, 1.0))


## Where the trunk meets the soil: the first branch's [code]foot[/code], else [constant DEFAULT_TRUNK_FOOT].
func trunk_foot() -> Vector2:
	for b: Dictionary in _branches:
		if b.has("foot"):
			return Vector2(float(b["foot"]["x"]), float(b["foot"]["y"]))
	return DEFAULT_TRUNK_FOOT


## The coffin's size factor (1 when absent).
func coffin_scale() -> float:
	return _pose_scale(_coffin())


## The coffin's turn in degrees, clockwise (0 when absent).
func coffin_rot_deg() -> float:
	return float(_coffin().get("rot_deg", 0.0))


## True when the coffin is mirrored left to right.
func coffin_flipped() -> bool:
	return bool(_coffin().get("flip", false))


## The coffin's drawing transform: centred on [method coffin_position], scaled, turned, mirrored.
func coffin_transform() -> Transform2D:
	var s: float = coffin_scale()
	return _pose_xf(coffin_position(), deg_to_rad(coffin_rot_deg()), Vector2(-s if coffin_flipped() else s, s))


## Where the long root ends on the coffin ([constant COFFIN_ROOT_END] through [method coffin_transform]).
func coffin_root_end() -> Vector2:
	return coffin_transform() * COFFIN_ROOT_END


## A gently bent root from [param parent] to [param child]; the same curve every time.
func root_points(parent: String, child: String) -> PackedVector2Array:
	return curve(position(parent), position(child), hash(parent + ">" + child))


## A bent curve from [param a] to [param b], its bend picked by [param seed].
static func curve(a: Vector2, b: Vector2, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var normal: Vector2 = (b - a).orthogonal().normalized()
	var length: float = a.distance_to(b)
	var bend_1: Vector2 = a.lerp(b, 0.33) + normal * rng.randf_range(-WOBBLE, WOBBLE) * length
	var bend_2: Vector2 = a.lerp(b, 0.66) + normal * rng.randf_range(-WOBBLE, WOBBLE) * length
	var points := PackedVector2Array()
	for i: int in ROOT_POINTS:
		var t: float = float(i) / float(ROOT_POINTS - 1)
		points.append(a.bezier_interpolate(bend_1, bend_2, b, t))
	return points


## The parents of [param id] that have a place (for drawing its roots).
func parents(id: String) -> Array[String]:
	var out: Array[String] = []
	for p: Variant in _by_id.get(id, {}).get("parents", []):
		if _positions.has(String(p)):
			out.append(String(p))
	return out


## Where the coffin lies (the end of the branch that names it); Vector2.ZERO when none does.
func coffin_position() -> Vector2:
	for b: Dictionary in _branches:
		if b.has("coffin"):
			return Vector2(float(b["coffin"]["x"]), float(b["coffin"]["y"]))
	return Vector2.ZERO


## The branch the coffin ends, or "".
func coffin_branch() -> String:
	for b: Dictionary in _branches:
		if b.has("coffin"):
			return String(b["id"])
	return ""


## The node of [param branch] that the coffin's root grows from: the one farthest from the trunk.
func coffin_root_node() -> String:
	var branch: String = coffin_branch()
	var best: String = ""
	var best_d: float = -1.0
	for n: Dictionary in _nodes:
		if String(n["branch"]) == branch:
			var d: float = position(String(n["id"])).distance_to(coffin_position())
			if best_d < 0.0 or d < best_d:
				best_d = d
				best = String(n["id"])
	return best


func _node_layout(id: String) -> Dictionary:
	return _by_id.get(id, {}).get("layout", {})


func _coffin() -> Dictionary:
	for b: Dictionary in _branches:
		if b.has("coffin"):
			return b["coffin"]
	return {}


static func _pose_scale(pose: Dictionary) -> float:
	var s: float = float(pose.get("scale", 1.0))
	return s if s > 0.0 else 1.0


# Identity basis when unturned and unmirrored, so an unedited screen draws exactly as before.
static func _pose_xf(at: Vector2, radians: float, scale: Vector2) -> Transform2D:
	if radians == 0.0 and scale == Vector2.ONE:
		return Transform2D(0.0, at)
	return Transform2D(radians, scale, 0.0, at)


func _place(id: String, depth: int) -> Vector2:
	if _positions.has(id):
		return _positions[id]
	var n: Dictionary = _by_id.get(id, {})
	var at := Vector2.ZERO
	if n.has("layout"):
		at = Vector2(float(n["layout"]["x"]), float(n["layout"]["y"]))
	elif depth < 64:
		var parent_ids: Array = n.get("parents", [])
		var from: Vector2 = _place(String(parent_ids[0]), depth + 1) if not parent_ids.is_empty() and _by_id.has(String(parent_ids[0])) else Vector2(640, 200)
		at = from + _direction(String(n.get("branch", ""))) * STEP
	_positions[id] = at
	return at


func _direction(branch: String) -> Vector2:
	for b: Dictionary in _branches:
		if String(b["id"]) == branch:
			var d: Array = b.get("direction", [0, 1])
			return Vector2(float(d[0]), float(d[1])).normalized()
	return Vector2.DOWN
