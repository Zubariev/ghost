## Cuts the approved spider painting into cutout-rig part sources (dev tool, 2026-12-04; user
## decision: the spider is animated as a cutout rig like the family's walks, not from AI sheets).
##   godot --headless --path . -s res://tools/art/spider_rig_cut.gd -- <rig_src.json> <design.png>
##         <cutout canvas.png> <out dir> [debug.png]
## <cutout canvas> is the design run through tools/sprite_cutout.gd at scale 1 (its alpha says what
## is paint). Regions come from rig_src.json → "cut": the painted thread above "thread_below_y" is
## dropped; the "abdomen" and "ceph" ellipses ({center, radius}) and the "fangs" rect (split at
## "split_x" into fang_l / fang_r) are body parts; every other connected piece bigger than
## "min_piece" is a leg (the four on each side, numbered top to bottom) or a pedipalp (the two
## smallest). Each leg is split at its knee (the point farthest from the root-to-foot chord) into
## leg_<s><n> (upper) and leg_<s><n>_lo, the lower reaching "knee_overlap"[1] px back under the upper.
## Hidden areas: legs and palps get a stub of the painting inside the cephalothorax ("leg_stub_px",
## "palp_stub_px" round their root), the cephalothorax keeps the painting under the fangs and the
## abdomen reaches "abdomen_under_px" below the waist under it, so moving parts never open a hole
## (the stubs are drawn under the body). Slivers of the abdomen's outline outside its ellipse join
## it; legs touching near their roots are separated outside the ceph ellipse × "separate_scale" and
## grown back in. Every part is written as <out dir>/<part>.png (1024 canvas, the painting where the
## part is, white elsewhere) and the pivots are printed as JSON: legs at their root, lowers at the
## knee, fangs and palps at their top.
extends SceneTree

var _w: int = 0
var _h: int = 0


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var cfg: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(a[0])) as Dictionary)["cut"]
	var paint := Image.load_from_file(a[1])
	paint.convert(Image.FORMAT_RGBA8)
	var alpha := Image.load_from_file(a[2])
	alpha.convert(Image.FORMAT_RGBA8)
	_w = paint.get_width()
	_h = paint.get_height()
	var off: int = (alpha.get_width() - _w) / 2   # sprite_cutout pads its canvas by 4 px
	var solid := PackedByteArray()
	solid.resize(_w * _h)
	for y: int in _h:
		for x: int in _w:
			if y >= int(cfg["thread_below_y"]) and alpha.get_pixel(x + off, y + off).a > 0.05:
				solid[y * _w + x] = 1
	var masks: Dictionary = {}
	var ab_c: Vector2 = _v2(cfg["abdomen"]["center"])
	var ab_r: Vector2 = _v2(cfg["abdomen"]["radius"])
	var ce_c: Vector2 = _v2(cfg["ceph"]["center"])
	var ce_r: Vector2 = _v2(cfg["ceph"]["radius"])
	var fr: Array = cfg["fangs"]["rect"]
	var split_x: float = float(cfg["fangs"]["split_x"])
	var waist_y: int = int(cfg["waist"][1])
	# packed arrays are values: fill locals, store them in the dictionary afterwards
	var abdomen: PackedByteArray = _empty()
	var ceph: PackedByteArray = _empty()
	var fang_l: PackedByteArray = _empty()
	var fang_r: PackedByteArray = _empty()
	var rest := PackedByteArray()
	rest.resize(_w * _h)
	for y: int in _h:
		for x: int in _w:
			var i: int = y * _w + x
			if solid[i] == 0:
				continue
			var p := Vector2(x, y)
			var in_fang: bool = x >= int(fr[0]) and y >= int(fr[1]) and x < int(fr[2]) and y < int(fr[3])
			var in_ceph: bool = _ell(p, ce_c, ce_r) <= 1.0
			if in_fang:
				if x < split_x:
					fang_l[i] = 1
				else:
					fang_r[i] = 1
			if in_ceph:
				ceph[i] = 1
				# hidden stub: the abdomen reaches under the cephalothorax past the waist
				if y < waist_y + int(cfg.get("abdomen_under_px", 24)) and _ell(p, ab_c, ab_r) <= 1.0:
					abdomen[i] = 1
			elif not in_fang and _ell(p, ab_c, ab_r) <= 1.0:
				abdomen[i] = 1
			elif not in_fang:
				rest[i] = 1
	# Legs touch near their roots: find the pieces outside a wider ellipse, then grow them back in.
	var wide: Vector2 = ce_r * float(cfg.get("separate_scale", 1.3))
	var outer: PackedByteArray = rest.duplicate()
	for i: int in rest.size():
		if rest[i] == 1 and _ell(Vector2(i % _w, i / _w), ce_c, wide) <= 1.0:
			outer[i] = 0
	var pieces: Array = _grow(_pieces(outer, int(cfg.get("min_piece", 300))), rest)
	# slivers of the abdomen's outline just outside its ellipse belong to the abdomen
	for piece: Array in pieces.duplicate():
		if _ell(_centre(piece), ab_c, ab_r * float(cfg.get("abdomen_rim_scale", 1.2))) <= 1.0:
			for p: Vector2i in piece:
				abdomen[p.y * _w + p.x] = 1
			pieces.erase(piece)
	masks = {"abdomen": abdomen, "ceph": ceph, "fang_l": fang_l, "fang_r": fang_r}
	if pieces.size() != 10:
		push_error("spider_rig_cut: expected 8 legs and 2 palps, found %d pieces" % pieces.size())
		print("pieces ", pieces.size(), " sizes ", pieces.map(func(p: Array) -> int: return p.size()))
		if a.size() > 4:
			for k: int in pieces.size():
				masks["piece%d" % k] = _mask_of(pieces[k])
			_debug(a[4], paint, masks, {})
		quit(1)
		return
	pieces.sort_custom(func(p: Array, q: Array) -> bool: return p.size() < q.size())
	var palps: Array = pieces.slice(0, 2)
	palps.sort_custom(func(p: Array, q: Array) -> bool: return _centre(p).x < _centre(q).x)
	var legs: Array = pieces.slice(2)
	var pivots: Dictionary = {}
	for k: int in 2:
		var name: String = "palp_l" if k == 0 else "palp_r"
		var root: Vector2 = _root(palps[k], ce_c, ce_r)
		masks[name] = _with_stub(palps[k], solid, ce_c, ce_r, root, float(cfg.get("palp_stub_px", 10)))
		pivots[name] = root
	for side: String in ["l", "r"]:
		var mine: Array = legs.filter(func(p: Array) -> bool: return (_centre(p).x < ce_c.x) == (side == "l"))
		mine.sort_custom(func(p: Array, q: Array) -> bool: return _centre(p).y < _centre(q).y)
		for n: int in mine.size():
			var name: String = "leg_%s%d" % [side, n + 1]
			_split_leg(mine[n], name, solid, ce_c, ce_r, cfg, masks, pivots)
	for n: String in ["fang_l", "fang_r"]:
		pivots[n] = _top(masks[n])
	pivots["abdomen"] = _v2(cfg["waist"])
	pivots["ceph"] = _v2(cfg["waist"])
	DirAccess.make_dir_recursive_absolute(a[3])
	for n: String in masks:
		var out := Image.create(_w, _h, false, Image.FORMAT_RGBA8)
		out.fill(Color.WHITE)
		var m: PackedByteArray = masks[n]
		for i: int in m.size():
			if m[i] == 1:
				out.set_pixel(i % _w, i / _w, paint.get_pixel(i % _w, i / _w))
		out.save_png("%s/%s.png" % [a[3], n])
	var shown: Dictionary = {}
	for n: String in pivots:
		shown[n] = [roundf(pivots[n].x), roundf(pivots[n].y)]
	print("PIVOTS ", JSON.stringify(shown))
	if a.size() > 4:
		_debug(a[4], paint, masks, pivots)
	quit()


func _split_leg(piece: Array, name: String, solid: PackedByteArray, ce_c: Vector2, ce_r: Vector2, cfg: Dictionary,
		masks: Dictionary, pivots: Dictionary) -> void:
	var root: Vector2 = _root(piece, ce_c, ce_r)
	var foot: Vector2 = root
	for p: Vector2i in piece:
		if Vector2(p).distance_squared_to(root) > foot.distance_squared_to(root):
			foot = Vector2(p)
	var u: Vector2 = (foot - root).normalized()
	var knee_t: float = 0.0
	var far: float = -1.0
	for p: Vector2i in piece:
		var d: float = absf((Vector2(p) - root).cross(u))
		if d > far:
			far = d
			knee_t = (Vector2(p) - root).dot(u)
	var ov: Array = cfg.get("knee_overlap", [4, 10])
	var upper: Array = []
	var lower: Array = []
	var at_knee := Vector2.ZERO
	var n_knee: int = 0
	for p: Vector2i in piece:
		var t: float = (Vector2(p) - root).dot(u)
		if t < knee_t + float(ov[0]):
			upper.append(p)
		if t >= knee_t - float(ov[1]):
			lower.append(p)
		if absf(t - knee_t) < 4.0:
			at_knee += Vector2(p)
			n_knee += 1
	masks[name] = _with_stub(upper, solid, ce_c, ce_r, root, float(cfg.get("leg_stub_px", 18)))
	masks[name + "_lo"] = _mask_of(lower)
	pivots[name] = root
	pivots[name + "_lo"] = at_knee / float(maxi(1, n_knee))


## Where a piece meets the cephalothorax: the mean of its pixels just outside the ellipse (or the
## pixel nearest its centre when none touches).
func _root(piece: Array, c: Vector2, r: Vector2) -> Vector2:
	var s := Vector2.ZERO
	var n: int = 0
	var best := Vector2(piece[0])
	for p: Vector2i in piece:
		var e: float = _ell(Vector2(p), c, r)
		if e < 1.12:
			s += Vector2(p)
			n += 1
		if e < _ell(best, c, r):
			best = Vector2(p)
	return s / float(n) if n > 0 else best


func _with_stub(piece: Array, solid: PackedByteArray, c: Vector2, r: Vector2, root: Vector2, radius: float) -> PackedByteArray:
	var m: PackedByteArray = _mask_of(piece)
	for y: int in range(maxi(0, int(root.y - radius)), mini(_h, int(root.y + radius) + 1)):
		for x: int in range(maxi(0, int(root.x - radius)), mini(_w, int(root.x + radius) + 1)):
			var p := Vector2(x, y)
			if solid[y * _w + x] == 1 and p.distance_to(root) <= radius and _ell(p, c, r) <= 1.0:
				m[y * _w + x] = 1
	return m


func _top(m: PackedByteArray) -> Vector2:
	var top: int = _h
	for i: int in m.size():
		if m[i] == 1:
			top = mini(top, i / _w)
	var s := Vector2.ZERO
	var n: int = 0
	for i: int in m.size():
		if m[i] == 1 and i / _w <= top + 6:
			s += Vector2(i % _w, i / _w)
			n += 1
	return s / float(maxi(1, n))


func _mask_of(piece: Array) -> PackedByteArray:
	var m: PackedByteArray = _empty()
	for p: Vector2i in piece:
		m[p.y * _w + p.x] = 1
	return m


func _empty() -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(_w * _h)
	return m


func _pieces(m: PackedByteArray, min_size: int) -> Array:
	var seen := PackedByteArray()
	seen.resize(_w * _h)
	var out: Array = []
	for start: int in m.size():
		if m[start] == 0 or seen[start] == 1:
			continue
		var piece: Array = []
		var q: Array[int] = [start]
		seen[start] = 1
		while not q.is_empty():
			var i: int = q.pop_back()
			piece.append(Vector2i(i % _w, i / _w))
			var x: int = i % _w
			for j: int in [i - 1 if x > 0 else -1, i + 1 if x < _w - 1 else -1, i - _w, i + _w]:
				if j >= 0 and j < m.size() and m[j] == 1 and seen[j] == 0:
					seen[j] = 1
					q.append(j)
		if piece.size() >= min_size:
			out.append(piece)
	return out


## [param pieces] grown into the rest of [param m] breadth-first, each pixel joining the piece that
## reaches it first (a split along the seam where two legs touch).
func _grow(pieces: Array, m: PackedByteArray) -> Array:
	var label := PackedInt32Array()
	label.resize(_w * _h)
	label.fill(-1)
	var q: Array[int] = []
	for k: int in pieces.size():
		for p: Vector2i in pieces[k]:
			label[p.y * _w + p.x] = k
			q.append(p.y * _w + p.x)
	var head: int = 0
	while head < q.size():
		var i: int = q[head]
		head += 1
		var x: int = i % _w
		for j: int in [i - 1 if x > 0 else -1, i + 1 if x < _w - 1 else -1, i - _w, i + _w]:
			if j >= 0 and j < m.size() and m[j] == 1 and label[j] == -1:
				label[j] = label[i]
				(pieces[label[i]] as Array).append(Vector2i(j % _w, j / _w))
				q.append(j)
	return pieces


func _centre(piece: Array) -> Vector2:
	var s := Vector2.ZERO
	for p: Vector2i in piece:
		s += Vector2(p)
	return s / float(maxi(1, piece.size()))


func _ell(p: Vector2, c: Vector2, r: Vector2) -> float:
	var d: Vector2 = (p - c) / r
	return d.length_squared()


func _v2(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


func _debug(path: String, paint: Image, masks: Dictionary, pivots: Dictionary) -> void:
	var out: Image = paint.duplicate()
	var names: Array = masks.keys()
	for k: int in names.size():
		var tint := Color.from_hsv(float(k) / float(names.size()), 0.9, 1.0)
		var m: PackedByteArray = masks[names[k]]
		for i: int in m.size():
			if m[i] == 1:
				out.set_pixel(i % _w, i / _w, paint.get_pixel(i % _w, i / _w).lerp(tint, 0.45))
	for n: String in pivots:
		var p: Vector2 = pivots[n]
		for dy: int in range(-4, 5):
			for dx: int in range(-4, 5):
				var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
				if q.x >= 0 and q.y >= 0 and q.x < _w and q.y < _h:
					out.set_pixelv(q, Color.BLACK if absi(dx) < 4 and absi(dy) < 4 else Color.WHITE)
	out.save_png(path)
