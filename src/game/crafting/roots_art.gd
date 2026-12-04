## The painted roots and knots of the roots screen (2026-12-04): which knot picture a node shows,
## which branch piece lies along a root and how it is turned and stretched there. Presentation
## only: positions come from [RootsLayout], states from [CraftingProgression].
## Config: [code]assets/data/crafting/roots_art.json[/code] (which set, state → knot colour, sizes);
## per set a [code]manifest.json[/code] written by [code]tools/art/roots_cut.gd[/code] (branch
## anchors and stem thickness, knot glow colours).
## [br]- Knots: state → colour row ([code]knots[/code]); node importance (trunk, branch head, the
##   rest) → large / medium / small piece.
## [br]- Roots: a piece from [code]spans[/code] that fits the root's length (a hash of the two node
##   ids picks between the two best), scaled about evenly and cut short when too long; its base
##   anchor sits on the parent, its tip on the child; mirrored across its axis when the root runs
##   leftward so the twigs keep their up side.
class_name RootsArt
extends RefCounted

const CONFIG_PATH: String = "res://assets/data/crafting/roots_art.json"

var _config: Dictionary
var _dir: String
var _spans: Array[Dictionary] = []
var _knots: Dictionary = {}


## [param config] as in roots_art.json; [param manifest] the chosen set's manifest.json.
func _init(config: Dictionary, manifest: Dictionary) -> void:
	_config = config
	var set_info: Dictionary = config.get("sets", {}).get(set_name(), {})
	_dir = String(set_info.get("dir", ""))
	var by_file: Dictionary = {}
	for b: Dictionary in manifest.get("branches", []):
		by_file[String(b["file"])] = b
	for file: Variant in set_info.get("spans", []):
		if by_file.has(String(file)):
			_spans.append(by_file[String(file)])
	_knots = manifest.get("knots", {})


## The shipped art, or null when the config, its set or the set's manifest is missing (the screen
## then draws its plain shapes).
static func load_default() -> RootsArt:
	if not FileAccess.file_exists(CONFIG_PATH):
		return null
	var config: Dictionary = JsonData.read(CONFIG_PATH)
	var set_info: Dictionary = config.get("sets", {}).get(String(config.get("set", "set1")), {})
	var manifest_path: String = String(set_info.get("dir", "")).path_join("manifest.json")
	if set_info.is_empty() or not FileAccess.file_exists(manifest_path):
		return null
	var art := RootsArt.new(config, JsonData.read(manifest_path))
	return art if art.is_usable() else null


## The set in use ("set1" by default).
func set_name() -> String:
	return String(_config.get("set", "set1"))


## True when there is at least one branch piece and a knot for every state.
func is_usable() -> bool:
	if _spans.is_empty():
		return false
	for role: String in ["locked", "available", "affordable", "owned"]:
		if not _knots.has(knot_key(role, "small")):
			return false
	return true


## "locked", "available" (cannot afford), "affordable" or "owned".
static func knot_role(state: CraftingProgression.NodeState, affordable: bool) -> String:
	match state:
		CraftingProgression.NodeState.OWNED:
			return "owned"
		CraftingProgression.NodeState.AVAILABLE:
			return "affordable" if affordable else "available"
	return "locked"


## "trunk", "head" (a parent on the trunk) or "leaf".
static func importance(is_trunk: bool, parent_on_trunk: bool) -> String:
	if is_trunk:
		return "trunk"
	return "head" if parent_on_trunk else "leaf"


## The manifest key of the knot for [param role] at piece size [param size] ("large"…).
func knot_key(role: String, size: String) -> String:
	return "%s_%s" % [String(_config.get("knots", {}).get(role, "brown")), size]


## The knot picture's path for [param role] and node [param importance_key].
func knot_path(role: String, importance_key: String) -> String:
	var size: String = String(_config.get("knot_sizes", {}).get(importance_key, "small"))
	var key: String = knot_key(role, size)
	if not _knots.has(key):
		key = knot_key(role, "small")
	return _dir.path_join(String(_knots.get(key, {}).get("file", "")))


## The colour of the knot's own light (its halo), from the art.
func knot_glow(role: String) -> Color:
	return Color(String(_knots.get(knot_key(role, "medium"), {}).get("glow", "ffffff")))


## Drawn diameter of a knot: the style's radius × 2 × knot_scale × the node's importance.
func knot_diameter(radius: float, importance_key: String) -> float:
	return radius * 2.0 * float(_config.get("knot_scale", 1.4)) * float(_config.get("importance", {}).get(importance_key, 1.0))


## Tint of a root whose node is not owned.
func unlit() -> Color:
	var v: float = float(_config.get("unlit", 0.68))
	return Color(v, v, v)


## Tint of a root whose node is owned (above 1 brightens the painted piece).
func lit() -> Color:
	var v: float = float(_config.get("lit", 1.0))
	return Color(v, v, v)


## The dark outline under each root: colour (alpha = strength) and offset in px.
func shadow() -> Color:
	return Color(0, 0, 0, float(_config.get("shadow", 0.0)))


## How far (px) the root's outline reaches past the painted piece.
func shadow_px() -> float:
	return float(_config.get("shadow_px", 0.0))


## How much larger an owned knot is drawn than the other states.
func owned_knot_scale() -> float:
	return float(_config.get("owned_knot_scale", 1.0))


## The branch piece for the root [param from_key] → [param to_key]: {file, start, end, size, stem}.
## Without [param span] a stable hash of the two ids picks it; with the root's length on screen
## [param span] (px) the two pieces whose painted length best fits it at the wanted thickness are
## the candidates (so a piece is scaled about evenly) and the hash picks between them.
func piece(from_key: String, to_key: String, span: float = -1.0, trunk: bool = false) -> Dictionary:
	if _spans.is_empty():
		return {}
	var h: int = (from_key + ">" + to_key).hash()
	if span < 0.0 or _spans.size() < 2:
		return _spans[posmod(h, _spans.size())]
	var best: int = -1
	var second: int = -1
	for i: int in _spans.size():
		var m: float = _misfit(_spans[i], span, trunk)
		if best < 0 or m < _misfit(_spans[best], span, trunk):
			second = best
			best = i
		elif second < 0 or m < _misfit(_spans[second], span, trunk):
			second = i
	return _spans[best if posmod(h, 2) == 0 else second]


## The piece's texture path.
func piece_path(info: Dictionary) -> String:
	return _dir.path_join(String(info.get("file", "")))


## How to draw [param info] from [param a] (base) to [param b] (tip): {xf: Transform2D, region:
## Rect2 of the texture to draw}. The piece is scaled so its stem is [code]stem_px[/code] (or
## [code]trunk_stem_px[/code]) thick; its length scale may differ from that by at most
## [code]max_girth[/code] (×, ~1.25: no tall stretched twigs). When the piece is too long for the
## root at that thickness only its base part is used (cut at the child knot) instead of squashing
## it. Mirrored across its axis when a→b runs left so the twigs keep their up side.
func placement(info: Dictionary, a: Vector2, b: Vector2, trunk: bool) -> Dictionary:
	var s: Vector2 = _vec(info.get("start", [0, 0]))
	var axis: Vector2 = _vec(info.get("end", [1, 0])) - s
	var size: Vector2 = _vec(info.get("size", [maxf(axis.x + s.x, 1.0), 1.0]))
	var span: float = a.distance_to(b)
	var want: float = _want(info, trunk)
	var ratio: float = maxf(float(_config.get("max_girth", 1.25)), 1.0)
	var along: float = span / maxf(axis.length(), 0.001)
	if along < want / ratio:   # too long for this root: keep its base part, scaled to the wanted thickness
		axis *= span / (want * axis.length())
		along = want
	var across: float = clampf(want, along / ratio, along * ratio)
	var edge: Vector2 = b - a
	if edge.x < 0.0:
		across = -across   # leftward: mirror so the twigs that pointed up still point up
	var scale := Transform2D(Vector2(along, 0), Vector2(0, across), Vector2.ZERO)
	var xf: Transform2D = Transform2D(edge.angle(), a) * scale * Transform2D(-axis.angle(), Vector2.ZERO) * Transform2D(0.0, -s)
	var region := Rect2(0, 0, minf(size.x, (s + axis).x), size.y)
	return {"xf": xf, "region": region}


## The transform of [method placement].
func transform(info: Dictionary, a: Vector2, b: Vector2, trunk: bool) -> Transform2D:
	return placement(info, a, b, trunk)["xf"]


# The scale at which [param info]'s stem is as thick as wanted.
func _want(info: Dictionary, trunk: bool) -> float:
	var stem: float = maxf(float(info.get("stem", 1.0)), 0.001)
	return float(_config.get("trunk_stem_px" if trunk else "stem_px", 8.0)) / stem


# How far [param info]'s painted length, at the wanted thickness, is from [param span] (px).
func _misfit(info: Dictionary, span: float, trunk: bool) -> float:
	var axis: Vector2 = _vec(info.get("end", [1, 0])) - _vec(info.get("start", [0, 0]))
	return absf(axis.length() * _want(info, trunk) - span)


static func _vec(v: Variant) -> Vector2:
	var arr: Array = v
	return Vector2(float(arr[0]), float(arr[1]))
