## Cuts a roots sheet (art/roots/*.png: branches on the left, 6 rows × 3 sizes of round knots on the
## right, all on white) into transparent PNGs plus a manifest (dev tool, roots art 2026-12-04).
##   godot --headless --path . --script tools/art/roots_cut.gd -- <sheet.png> <out_dir> [branch_scale=0.5] [knot_scale=0.75]
## Writes <out_dir>/branch_NN.png, knot_<colour>_<size>.png and manifest.json (per knot also its
## "glow": the colour round its centre, for the halo the screen draws).
## [br]- Background: the white connected to the sheet's border (min channel >= [constant WHITE]);
##   anything white enclosed by a piece (a knot's glowing centre) stays.
## [br]- Edges: pixels on the boundary get colour-to-alpha against white, so no white halo is left.
## [br]- Branches are turned so their main axis (mass-weighted principal axis) runs left to right,
##   with the thicker end (the base) on the left. The manifest gives, per branch, the start (base)
##   and end anchor in texture px and the stem's thickness, so the screen can lay it along a root.
## [br]- Knots: rows top to bottom are [constant KNOT_COLOURS], columns left to right [constant KNOT_SIZES].
extends SceneTree

const WHITE: int = 226
## Colour-to-alpha: an edge pixel this far from white (0..1, darkest channel) is fully opaque.
const EDGE_DARK: float = 0.55
## Components smaller than this are crumbs: added to a piece next to them, or dropped.
const MIN_PIECE: int = 800
const PAD: int = 3
const KNOT_COLOURS: Array[String] = ["brown", "amber", "green", "mint", "violet", "pink"]
const KNOT_SIZES: Array[String] = ["large", "medium", "small"]

var _w: int
var _h: int
var _src: PackedByteArray


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var out_dir: String = a[1]
	var branch_scale: float = float(a[2]) if a.size() > 2 else 0.5
	var knot_scale: float = float(a[3]) if a.size() > 3 else 0.75
	DirAccess.make_dir_recursive_absolute(out_dir)
	_w = img.get_width()
	_h = img.get_height()
	_src = img.get_data()
	var bg: PackedByteArray = _background()
	var label := PackedInt32Array()
	label.resize(_w * _h)
	label.fill(-1)
	var comps: Array[Dictionary] = _components(bg, label)
	var pieces: Array[Dictionary] = []
	var crumbs: Array[Dictionary] = []
	for c: Dictionary in comps:
		(pieces if int(c["count"]) >= MIN_PIECE else crumbs).append(c)
	for c: Dictionary in crumbs:   # a twig tip cut off by a light pixel belongs to the piece round it
		var centre: Vector2 = Rect2(c["rect"]).get_center()
		for p: Dictionary in pieces:
			if Rect2(p["rect"]).grow(8).has_point(centre):
				p["members"].append(int(c["id"]))
				p["rect"] = Rect2(p["rect"]).merge(c["rect"])
				break
	var knots: Array[Dictionary] = []
	var branches: Array[Dictionary] = []
	for p: Dictionary in pieces:
		var r: Rect2 = p["rect"]
		var fill: float = float(p["count"]) / (r.size.x * r.size.y)
		var round_shape: bool = absf(r.size.x - r.size.y) < 0.15 * r.size.x and fill > 0.6
		(knots if round_shape else branches).append(p)
	var manifest: Dictionary = {"source": a[0].get_file(), "branch_scale": branch_scale, "knot_scale": knot_scale,
		"branches": [], "knots": {}}
	# knots: 6 rows of 3
	knots.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return Rect2(p["rect"]).get_center().y < Rect2(q["rect"]).get_center().y)
	if knots.size() != KNOT_COLOURS.size() * KNOT_SIZES.size():
		push_warning("roots_cut: %d knots found, expected %d" % [knots.size(), KNOT_COLOURS.size() * KNOT_SIZES.size()])
	for row: int in mini(KNOT_COLOURS.size(), knots.size() / KNOT_SIZES.size()):
		var line: Array[Dictionary] = knots.slice(row * 3, row * 3 + 3)
		line.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return Rect2(p["rect"]).position.x < Rect2(q["rect"]).position.x)
		for col: int in line.size():
			var cut: Image = _cut(line[col], bg, label)
			cut.resize(maxi(1, roundi(cut.get_width() * knot_scale)), maxi(1, roundi(cut.get_height() * knot_scale)), Image.INTERPOLATE_CUBIC)
			var name: String = "knot_%s_%s.png" % [KNOT_COLOURS[row], KNOT_SIZES[col]]
			cut.save_png(out_dir.path_join(name))
			manifest["knots"]["%s_%s" % [KNOT_COLOURS[row], KNOT_SIZES[col]]] = {"file": name,
				"size": [cut.get_width(), cut.get_height()], "glow": _centre_colour(cut).to_html(false)}
	# branches: reading order
	branches.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		var pc: Vector2 = Rect2(p["rect"]).get_center()
		var qc: Vector2 = Rect2(q["rect"]).get_center()
		var pr: int = int(pc.y / 190.0)
		var qr: int = int(qc.y / 190.0)
		return pr < qr or (pr == qr and pc.x < qc.x))
	for i: int in branches.size():
		var cut: Image = _cut(branches[i], bg, label)
		var turned: Image = _turn(cut)
		turned.resize(maxi(1, roundi(turned.get_width() * branch_scale)), maxi(1, roundi(turned.get_height() * branch_scale)), Image.INTERPOLATE_CUBIC)
		var info: Dictionary = _anchors(turned)
		var name: String = "branch_%02d.png" % (i + 1)
		turned.save_png(out_dir.path_join(name))
		info["file"] = name
		info["size"] = [turned.get_width(), turned.get_height()]
		manifest["branches"].append(info)
		print("%s %dx%d stem %.1f aspect %.2f" % [name, turned.get_width(), turned.get_height(), float(info["stem"]),
			float(turned.get_width()) / float(turned.get_height())])
	var f := FileAccess.open(out_dir.path_join("manifest.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t") + "\n")
	f.close()
	print("roots_cut: %d branches, %d knots -> %s" % [branches.size(), knots.size(), out_dir])
	quit()


func _min_channel(i: int) -> int:
	return mini(_src[i * 4], mini(_src[i * 4 + 1], _src[i * 4 + 2]))


# White connected to the border (4-connected flood).
func _background() -> PackedByteArray:
	var bg := PackedByteArray()
	bg.resize(_w * _h)
	var stack := PackedInt32Array()
	for x: int in _w:
		stack.append(x)
		stack.append((_h - 1) * _w + x)
	for y: int in _h:
		stack.append(y * _w)
		stack.append(y * _w + _w - 1)
	while not stack.is_empty():
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if bg[i] == 1 or _min_channel(i) < WHITE:
			continue
		bg[i] = 1
		var x: int = i % _w
		var y: int = i / _w
		if x > 0: stack.append(i - 1)
		if x < _w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - _w)
		if y < _h - 1: stack.append(i + _w)
	return bg


# 8-connected components of everything that is not background.
func _components(bg: PackedByteArray, label: PackedInt32Array) -> Array[Dictionary]:
	var comps: Array[Dictionary] = []
	for start: int in _w * _h:
		if bg[start] == 1 or label[start] >= 0:
			continue
		var id: int = comps.size()
		var count: int = 0
		var lo := Vector2i(_w, _h)
		var hi := Vector2i(-1, -1)
		var stack := PackedInt32Array([start])
		label[start] = id
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			count += 1
			var x: int = i % _w
			var y: int = i / _w
			lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
			hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var nx: int = x + dx
					var ny: int = y + dy
					if nx < 0 or ny < 0 or nx >= _w or ny >= _h:
						continue
					var j: int = ny * _w + nx
					if bg[j] == 0 and label[j] < 0:
						label[j] = id
						stack.append(j)
		comps.append({"id": id, "count": count, "rect": Rect2(lo, hi - lo + Vector2i.ONE), "members": [id]})
	return comps


# The piece on transparency: its own pixels opaque inside, colour-to-alpha on its boundary and on
# the white ring just outside it (the anti-aliasing), nothing of any other piece.
func _cut(piece: Dictionary, bg: PackedByteArray, label: PackedInt32Array) -> Image:
	var r: Rect2i = Rect2i(Rect2(piece["rect"]).grow(PAD))
	r = r.intersection(Rect2i(0, 0, _w, _h))
	var members: Dictionary = {}
	for m: Variant in piece["members"]:
		members[int(m)] = true
	var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	var sum := Vector3.ZERO
	var n: int = 0
	for y: int in r.size.y:
		for x: int in r.size.x:
			var sx: int = r.position.x + x
			var sy: int = r.position.y + y
			var i: int = sy * _w + sx
			var mine: bool = bg[i] == 0 and members.has(label[i])
			var c := Color8(_src[i * 4], _src[i * 4 + 1], _src[i * 4 + 2])
			if mine and not _touches_bg(sx, sy, bg):
				out.set_pixel(x, y, c)
				if n < 4000:
					sum += Vector3(c.r, c.g, c.b)
					n += 1
			elif mine or (bg[i] == 1 and _touches_piece(sx, sy, bg, label, members)):
				out.set_pixel(x, y, _unwhite(c))
	# fully transparent pixels take the piece's average colour, so filtering never pulls in white
	var avg: Vector3 = sum / float(maxi(n, 1))
	for y: int in r.size.y:
		for x: int in r.size.x:
			if out.get_pixel(x, y).a <= 0.0:
				out.set_pixel(x, y, Color(avg.x, avg.y, avg.z, 0.0))
	return out


func _touches_bg(x: int, y: int, bg: PackedByteArray) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 and ny >= 0 and nx < _w and ny < _h and bg[ny * _w + nx] == 1:
				return true
	return false


func _touches_piece(x: int, y: int, bg: PackedByteArray, label: PackedInt32Array, members: Dictionary) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 and ny >= 0 and nx < _w and ny < _h:
				var j: int = ny * _w + nx
				if bg[j] == 0 and members.has(label[j]):
					return true
	return false


# Colour-to-alpha against white: the least alpha that explains the pixel, scaled so a dark edge
# stays opaque.
func _unwhite(c: Color) -> Color:
	var a: float = clampf(maxf(1.0 - c.r, maxf(1.0 - c.g, 1.0 - c.b)) / EDGE_DARK, 0.0, 1.0)
	if a <= 0.02:
		return Color(c.r, c.g, c.b, 0.0)
	return Color(clampf((c.r - (1.0 - a)) / a, 0, 1), clampf((c.g - (1.0 - a)) / a, 0, 1), clampf((c.b - (1.0 - a)) / a, 0, 1), a)


# Turns [param img] so its principal axis is horizontal and its thicker end is on the left.
func _turn(img: Image) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var m := Vector2.ZERO
	var total: float = 0.0
	for y: int in h:
		for x: int in w:
			var a: float = img.get_pixel(x, y).a
			m += Vector2(x, y) * a
			total += a
	m /= total
	var cxx: float = 0.0
	var cyy: float = 0.0
	var cxy: float = 0.0
	for y: int in h:
		for x: int in w:
			var a: float = img.get_pixel(x, y).a
			var d := Vector2(x, y) - m
			cxx += d.x * d.x * a
			cyy += d.y * d.y * a
			cxy += d.x * d.y * a
	var angle: float = 0.5 * atan2(2.0 * cxy, cxx - cyy)
	# the bounding box of the turned image
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c: Vector2 in corners:
		var p: Vector2 = (c - m).rotated(-angle)
		lo = lo.min(p)
		hi = hi.max(p)
	var size := Vector2i((hi - lo).ceil())
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			var s: Vector2 = (Vector2(x, y) + lo).rotated(angle) + m
			out.set_pixel(x, y, _sample(img, s))
	var used: Rect2i = out.get_used_rect().grow(PAD).intersection(Rect2i(Vector2i.ZERO, out.get_size()))
	out = out.get_region(used)
	if _thickness(out, 0.08, 0.25) < _thickness(out, 0.75, 0.92):
		out.flip_x()
	return out


# Bilinear sample, premultiplied so transparent neighbours do not darken or whiten the edge.
func _sample(img: Image, p: Vector2) -> Color:
	var x0: int = floori(p.x)
	var y0: int = floori(p.y)
	var fx: float = p.x - x0
	var fy: float = p.y - y0
	var acc := Color(0, 0, 0, 0)
	for k: int in 4:
		var x: int = x0 + (k & 1)
		var y: int = y0 + (k >> 1)
		if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
			continue
		var wgt: float = (fx if k & 1 else 1.0 - fx) * (fy if k >> 1 else 1.0 - fy)
		var c: Color = img.get_pixel(x, y)
		acc += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a) * wgt
	if acc.a <= 0.001:
		return Color(0.4, 0.28, 0.2, 0.0)
	return Color(acc.r / acc.a, acc.g / acc.a, acc.b / acc.a, acc.a)


# Median over columns [from, to) (shares of the width) of the longest opaque vertical run.
func _thickness(img: Image, from: float, to: float) -> float:
	var runs: Array[int] = []
	for x: int in range(int(img.get_width() * from), int(img.get_width() * to)):
		var best: int = 0
		var run: int = 0
		for y: int in img.get_height():
			run = run + 1 if img.get_pixel(x, y).a > 0.5 else 0
			best = maxi(best, run)
		runs.append(best)
	if runs.is_empty():
		return 0.0
	runs.sort()
	return float(runs[runs.size() / 2])


# Where a root attaches at each end (alpha-weighted mean height of the end columns) and the stem's
# thickness in the middle.
func _anchors(img: Image) -> Dictionary:
	var w: int = img.get_width()
	return {"start": [0, snappedf(_mean_y(img, 0, maxi(2, int(w * 0.06))), 0.1)],
		"end": [w, snappedf(_mean_y(img, w - maxi(2, int(w * 0.06)), w), 0.1)],
		"stem": _thickness(img, 0.35, 0.65)}


# The knot's own light: the mean colour of the ring between 50% and 62% of its radius (the glow
# inside the frame, past the white-hot centre), used for the halo the screen draws behind it.
func _centre_colour(img: Image) -> Color:
	var c := Vector2(img.get_width(), img.get_height()) * 0.5
	var r: float = minf(c.x, c.y)
	var sum := Vector3.ZERO
	var n: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if d >= 0.5 and d <= 0.62:
				var p: Color = img.get_pixel(x, y)
				sum += Vector3(p.r, p.g, p.b)
				n += 1
	sum /= float(maxi(n, 1))
	return Color(sum.x, sum.y, sum.z)


func _mean_y(img: Image, x_from: int, x_to: int) -> float:
	var sum: float = 0.0
	var total: float = 0.0
	for x: int in range(x_from, x_to):
		for y: int in img.get_height():
			var a: float = img.get_pixel(x, y).a
			sum += y * a
			total += a
	return sum / total if total > 0.0 else img.get_height() * 0.5
