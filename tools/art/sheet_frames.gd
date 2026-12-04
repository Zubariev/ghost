## Cuts a painted sprite sheet into registered animation frames on 1024 source canvases (dev tool,
## family frame animations 2026-12-01; docs/art/characters/CHARACTER_PIPELINE.md §4 step 8):
##   godot --headless --path . -s res://tools/art/sheet_frames.gd -- <job.json>
## The job (JSON) names the sheet, its grid and how to clean it:
##   "sheet", "cols", "rows"; "mode": "alpha" (the sheet already has a transparent background) or
##   "white" (flood fill from each cell's border over pixels at least "bg_min" light and nearly
##   grey — a painted checkerboard — with the edge pixels un-blended from white);
##   "ref" (frame index) and "band" [x, y, w, h] (ref-cell px): every frame is shifted (best fit,
##   sub-pixel) so this static region (the shoes, the wheels) lines up with the ref frame —
##   "registered" px below are ref-cell px;
##   "pockets": polygons (registered px): enclosed light pockets the flood cannot reach (between an
##   arm and the chest) are background when their centre lies inside one and they have at least
##   "pocket_min" px (smaller ones are white stripes, highlights);
##   "erase": [{"poly": [[x, y], …], "keep": [[h0, h1, s0, s1, v0, v1], …], "frames": [n, …]}] — a
##   chair, say: every pixel inside the polygon goes, except colours matching a "keep" range (hue
##   in degrees, saturation, value) and dark ink within "ink_px" of a kept body pixel (the
##   figure's own outline stays); "frames" limits a zone to some frames;
##   "fill": [{"poly": …, "frames": …}] — pixels inside become transparent unconditionally;
##   "flat": [{"poly": …, "color": [r, g, b]}] — enclosed pockets centred inside become this flat
##   colour (the painted checkerboard inside a wheel);
##   "anchor" [x, y] (registered px) is placed at "target" [x, y] on the canvas, scaled by "scale";
##   "out_dir", "name": writes <out_dir>/<name>_NN.png (the person on flat white, for
##   rig_build.py), and with "debug_dir" also the transparent registered frames.
## Prints per frame its shift and its registered bounds and foot band (for scale and drift).
extends SceneTree

const INK := Color(0.24, 0.19, 0.15, 0.0)
var job: Dictionary


func _initialize() -> void:
	job = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var sheet := Image.load_from_file(job["sheet"])
	sheet.convert(Image.FORMAT_RGBA8)
	var cols: int = int(job["cols"])
	var rows: int = int(job["rows"])
	var W: int = sheet.get_width()
	var H: int = sheet.get_height()
	var cells: Array[Image] = []
	for j: int in rows:
		for i: int in cols:
			var x0: int = roundi(i * W / float(cols))
			var y0: int = roundi(j * H / float(rows))
			var cell: Image = sheet.get_region(Rect2i(x0, y0, roundi((i + 1) * W / float(cols)) - x0, roundi((j + 1) * H / float(rows)) - y0))
			var pockets: Array = []
			if job["mode"] == "white":
				pockets = _white(cell, float(job.get("bg_min", 0.8)))
			cells.append(cell)
			cells[-1].set_meta("pockets", pockets)
	var ref: int = int(job.get("ref", 0))
	var b: Array = job["band"]
	var band := Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
	var k: float = float(job.get("scale", 1.0))
	var anchor := Vector2(job.get("anchor", [0, 0])[0], job.get("anchor", [0, 0])[1])
	var target := Vector2(job.get("target", [512, 980])[0], job.get("target", [512, 980])[1])
	for n: int in cells.size():
		var cell: Image = cells[n]
		var off: Vector2 = Vector2.ZERO if n == ref else _register(cells[ref], cell, band, int(job.get("search", 8)))
		for pk: Array in cell.get_meta("pockets"):
			var c: Vector2 = pk[0]
			for fz: Dictionary in job.get("flat", []):
				if Geometry2D.is_point_in_polygon(c + off, _poly(fz["poly"])):
					var fc: Array = fz["color"]
					for p: Vector2i in pk[1]:
						cell.set_pixelv(p, Color(fc[0], fc[1], fc[2]))
			for poly: Array in job.get("pockets", []):
				if (pk[1] as Array).size() >= int(job.get("pocket_min", 0)) and Geometry2D.is_point_in_polygon(c + off, _poly(poly)):
					for p: Vector2i in pk[1]:
						cell.set_pixelv(p, INK)
					break
		_erase(cell, off, n)
		_drop_specks(cell, int(job.get("min_piece", 60)))
		var r: Rect2i = cell.get_used_rect()
		var foot: Vector2 = _foot_band(cell)
		print("frame %02d shift %.2f %.2f  bounds x %.1f..%.1f y %.1f..%.1f  feet centre %.2f bottom %.2f" % [
			n, off.x, off.y, r.position.x + off.x, r.end.x + off.x, r.position.y + off.y, r.end.y + off.y, foot.x + off.x, foot.y + off.y])
		if job.has("debug_dir"):
			var dbg := Image.create(cell.get_width() + 40, cell.get_height() + 40, false, Image.FORMAT_RGBA8)
			dbg.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(20, 20) + Vector2i(roundi(off.x), roundi(off.y)))
			dbg.save_png("%s/%s_%02d_reg.png" % [job["debug_dir"], job["name"], n])
		if job.has("out_dir"):
			_place(cell, off, anchor, target, k).save_png("%s/%s_%02d.png" % [job["out_dir"], job["name"], n])
	quit()


func _poly(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for xy: Array in a:
		p.append(Vector2(xy[0], xy[1]))
	return p


func _is_bg(c: Color, m: float) -> bool:
	var mn: float = minf(c.r, minf(c.g, c.b))
	return mn >= m and maxf(c.r, maxf(c.g, c.b)) - mn <= 0.06


## Flood fill from the border; returns the enclosed light pockets as [centre, pixels].
func _white(img: Image, m: float) -> Array:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var bg := PackedByteArray()
	bg.resize(w * h)
	var q: Array[Vector2i] = []
	for x: int in w:
		q.append(Vector2i(x, 0))
		q.append(Vector2i(x, h - 1))
	for y: int in h:
		q.append(Vector2i(0, y))
		q.append(Vector2i(w - 1, y))
	var hd: int = 0
	while hd < q.size():
		var p: Vector2i = q[hd]
		hd += 1
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or bg[p.y * w + p.x] == 1 or not _is_bg(img.get_pixelv(p), m):
			continue
		bg[p.y * w + p.x] = 1
		q.append_array([p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN])
	var pockets: Array = []
	var seen := PackedByteArray()
	seen.resize(w * h)
	for y: int in h:
		for x: int in w:
			if bg[y * w + x] == 1 or seen[y * w + x] == 1 or not _is_bg(img.get_pixel(x, y), m):
				continue
			var comp: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			var i: int = 0
			var sum := Vector2.ZERO
			while i < comp.size():
				var p: Vector2i = comp[i]
				i += 1
				sum += Vector2(p)
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var r: Vector2i = p + d
					if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and seen[r.y * w + r.x] == 0 and bg[r.y * w + r.x] == 0 and _is_bg(img.get_pixelv(r), m):
						seen[r.y * w + r.x] = 1
						comp.append(r)
			if comp.size() >= 8:
				pockets.append([sum / comp.size(), comp])
	for y: int in h:
		for x: int in w:
			if bg[y * w + x] == 1:
				img.set_pixel(x, y, INK)
			elif _touches(bg, w, h, x, y):
				img.set_pixel(x, y, _unblend(img.get_pixel(x, y)))
	# the pockets get the same un-blending once cleared: mark their rims
	return pockets


func _touches(mask: PackedByteArray, w: int, h: int, x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var r := Vector2i(x, y) + d
		if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and mask[r.y * w + r.x] == 1:
			return true
	return false


func _unblend(c: Color) -> Color:
	var light: float = minf(c.r, minf(c.g, c.b))
	var a: float = clampf((1.0 - light) / 0.45, 0.0, 1.0)
	if a >= 1.0:
		return c
	if a <= 0.02:
		return INK
	return Color((c.r - (1.0 - a)) / a, (c.g - (1.0 - a)) / a, (c.b - (1.0 - a)) / a, a).clamp()


## Best shift (registered = local + shift) so the band matches the reference: integer search on
## premultiplied colour, then a parabola through the neighbours for the sub-pixel part.
func _register(ref: Image, img: Image, band: Rect2i, search: int) -> Vector2:
	var best := Vector2i.ZERO
	var best_cost: float = INF
	var costs: Dictionary = {}
	for dy: int in range(-search, search + 1):
		for dx: int in range(-search, search + 1):
			var c: float = _ssd(ref, img, band, Vector2i(dx, dy))
			costs[Vector2i(dx, dy)] = c
			if c < best_cost:
				best_cost = c
				best = Vector2i(dx, dy)
	var f := Vector2(best)
	for axis: int in 2:
		var e := Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
		if costs.has(best - e) and costs.has(best + e):
			var cm: float = costs[best - e]
			var cp: float = costs[best + e]
			var den: float = cm - 2.0 * best_cost + cp
			if den > 0.0:
				f[axis] += clampf(0.5 * (cm - cp) / den, -0.5, 0.5)
	return f


func _ssd(ref: Image, img: Image, band: Rect2i, d: Vector2i) -> float:
	var s: float = 0.0
	for y: int in range(band.position.y, band.end.y, 2):
		for x: int in range(band.position.x, band.end.x, 2):
			var p := Vector2i(x, y) - d
			var a: Color = ref.get_pixel(x, y)
			var b: Color = img.get_pixelv(p) if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() else Color(0, 0, 0, 0)
			var dr: float = a.r * a.a - b.r * b.a
			var dg: float = a.g * a.a - b.g * b.a
			var db: float = a.b * a.a - b.b * b.a
			var da: float = a.a - b.a
			s += dr * dr + dg * dg + db * db + da * da
	return s


func _erase(img: Image, off: Vector2, n: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var zones: Array = []
	for z: Dictionary in job.get("erase", []):
		if not z.has("frames") or z["frames"].has(float(n)):
			zones.append([_poly(z["poly"]), z.get("keep", [])])
	var fills: Array = []
	for z: Dictionary in job.get("fill", []):
		if not z.has("frames") or z["frames"].has(float(n)):
			fills.append(_poly(z["poly"]))
	if zones.is_empty() and fills.is_empty():
		return
	var ink_v: float = float(job.get("ink_v", 0.22))
	var ink_px: int = int(job.get("ink_px", 2))
	# per pixel: 0 transparent, 1 body outside zones, 2 zone + keep colour, 3 zone other
	var cls := PackedByteArray()
	cls.resize(w * h)
	for y: int in h:
		for x: int in w:
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.1:
				continue
			var rp := Vector2(x, y) + off
			var filled: bool = false
			for f: PackedVector2Array in fills:
				if Geometry2D.is_point_in_polygon(rp, f):
					filled = true
					break
			if filled:
				img.set_pixel(x, y, INK)
				continue
			cls[y * w + x] = 1
			for z: Array in zones:
				if not Geometry2D.is_point_in_polygon(rp, z[0]):
					continue
				cls[y * w + x] = 3
				if c.v >= ink_v:
					for r: Array in z[1]:
						var hue: float = c.h * 360.0
						if hue >= float(r[0]) and hue <= float(r[1]) and c.s >= float(r[2]) and c.s <= float(r[3]) and c.v >= float(r[4]) and c.v <= float(r[5]):
							cls[y * w + x] = 2
							break
				break
	# keep-coloured zone pixels count only when connected (through non-ink pixels) to the body
	var keep := PackedByteArray()
	keep.resize(w * h)
	var q: Array[Vector2i] = []
	for y: int in h:
		for x: int in w:
			if cls[y * w + x] == 1:
				keep[y * w + x] = 1
				if img.get_pixel(x, y).v >= ink_v:
					q.append(Vector2i(x, y))
	var hd: int = 0
	while hd < q.size():
		var p: Vector2i = q[hd]
		hd += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var r: Vector2i = p + d
			if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and keep[r.y * w + r.x] == 0 and cls[r.y * w + r.x] == 2:
				keep[r.y * w + r.x] = 1
				q.append(r)
	# removed regions that never reach the background are holes in the body (a pale fold): restore
	var gone := PackedByteArray()
	gone.resize(w * h)
	for i: int in w * h:
		if cls[i] >= 2 and keep[i] == 0:
			gone[i] = 1
	var seen := PackedByteArray()
	seen.resize(w * h)
	for y: int in h:
		for x: int in w:
			if gone[y * w + x] == 0 or seen[y * w + x] == 1:
				continue
			var comp: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			var open: bool = false
			var i: int = 0
			while i < comp.size():
				var p: Vector2i = comp[i]
				i += 1
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var r: Vector2i = p + d
					if r.x < 0 or r.y < 0 or r.x >= w or r.y >= h or cls[r.y * w + r.x] == 0:
						open = true
						continue
					if gone[r.y * w + r.x] == 1 and seen[r.y * w + r.x] == 0:
						seen[r.y * w + r.x] = 1
						comp.append(r)
			if not open:
				for p: Vector2i in comp:
					gone[p.y * w + p.x] = 0
	# the figure's own outline: removed ink close to kept body colour stays
	var restore: Array[Vector2i] = []
	for y: int in h:
		for x: int in w:
			if gone[y * w + x] == 0 or img.get_pixel(x, y).v >= ink_v:
				continue
			var near: bool = false
			for dy: int in range(-ink_px, ink_px + 1):
				for dx: int in range(-ink_px, ink_px + 1):
					var px: int = x + dx
					var py: int = y + dy
					if px >= 0 and py >= 0 and px < w and py < h and gone[py * w + px] == 0 and cls[py * w + px] != 0 and img.get_pixel(px, py).v >= ink_v:
						near = true
						break
				if near:
					break
			if near:
				restore.append(Vector2i(x, y))
	for p: Vector2i in restore:
		gone[p.y * w + p.x] = 0
	for i: int in w * h:
		if gone[i] == 1:
			img.set_pixel(i % w, i / w, INK)


func _drop_specks(img: Image, min_size: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var pieces: Array = []
	for y: int in h:
		for x: int in w:
			if seen[y * w + x] == 1 or img.get_pixel(x, y).a <= 0.1:
				continue
			var comp: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			var i: int = 0
			while i < comp.size():
				var p: Vector2i = comp[i]
				i += 1
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var r: Vector2i = p + d
					if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and seen[r.y * w + r.x] == 0 and img.get_pixelv(r).a > 0.1:
						seen[r.y * w + r.x] = 1
						comp.append(r)
			if comp.size() < min_size:
				for p: Vector2i in comp:
					img.set_pixelv(p, INK)
			else:
				var bx := Rect2i(comp[0], Vector2i.ONE)
				for p: Vector2i in comp:
					bx = bx.expand(p)
				pieces.append([comp, bx])
	# only the main figure: the largest piece and pieces overlapping its bounds (a neighbour's
	# elbow reaching into the cell goes)
	pieces.sort_custom(func(p: Array, q: Array) -> bool: return p[0].size() > q[0].size())
	for i: int in range(1, pieces.size()):
		var bx: Rect2i = pieces[i][1]
		if not bx.intersects((pieces[0][1] as Rect2i).grow(-2)):
			for p: Vector2i in pieces[i][0]:
				img.set_pixelv(p, INK)
	# faint leftovers (alpha <= 0.1) next to nothing: clear
	for y: int in h:
		for x: int in w:
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0 and c.a <= 0.1 and seen[y * w + x] == 0:
				var any: bool = false
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var r := Vector2i(x, y) + d
					if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and seen[r.y * w + r.x] == 1 and img.get_pixelv(r).a > 0.1:
						any = true
				if not any:
					img.set_pixel(x, y, INK)


## Bottom band of the figure (lowest 4 % of its height): centre x and bottom y, in local px.
func _foot_band(img: Image) -> Vector2:
	var r: Rect2i = _solid_rect(img)
	var top: int = r.end.y - maxi(4, roundi(r.size.y * 0.04))
	var x0: int = r.end.x
	var x1: int = r.position.x
	for y: int in range(top, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	return Vector2((x0 + x1 + 1) / 2.0, r.end.y)


func _solid_rect(img: Image) -> Rect2i:
	var r := Rect2i()
	var first: bool = true
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				if first:
					r = Rect2i(x, y, 1, 1)
					first = false
				else:
					r = r.expand(Vector2i(x, y))
	r.size += Vector2i.ONE
	return r


## The cleaned cell scaled and placed on a 1024 white canvas: local px p lands at
## (p + off - anchor) * k + target. Colour is bled into transparent pixels first so the
## resampling never pulls background colour into the edge.
func _place(cell: Image, off: Vector2, anchor: Vector2, target: Vector2, k: float) -> Image:
	var img: Image = cell.duplicate() as Image
	var w: int = img.get_width()
	var h: int = img.get_height()
	var has := PackedByteArray()
	has.resize(w * h)
	for y: int in h:
		for x: int in w:
			if img.get_pixel(x, y).a > 0.0:
				has[y * w + x] = 1
			else:
				img.set_pixel(x, y, INK)
	for _pass: int in 4:
		var src: Image = img.duplicate() as Image
		var had: PackedByteArray = has.duplicate()
		for y: int in h:
			for x: int in w:
				if had[y * w + x] == 1:
					continue
				var sum := Vector3.ZERO
				var cnt: int = 0
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var r := Vector2i(x, y) + d
					if r.x >= 0 and r.y >= 0 and r.x < w and r.y < h and had[r.y * w + r.x] == 1:
						var o: Color = src.get_pixelv(r)
						sum += Vector3(o.r, o.g, o.b)
						cnt += 1
				if cnt > 0:
					img.set_pixel(x, y, Color(sum.x / cnt, sum.y / cnt, sum.z / cnt, 0.0))
					has[y * w + x] = 1
	var sw: int = roundi(w * k)
	var sh: int = roundi(h * k)
	img.resize(sw, sh, Image.INTERPOLATE_LANCZOS)
	var at: Vector2 = (off - anchor) * k + target
	var out := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	out.fill(Color.WHITE)
	var ox: int = roundi(at.x)
	var oy: int = roundi(at.y)
	for y: int in sh:
		for x: int in sw:
			var px: int = ox + x
			var py: int = oy + y
			if px < 0 or py < 0 or px >= 1024 or py >= 1024:
				continue
			var c: Color = img.get_pixel(x, y)
			var a: float = clampf(c.a, 0.0, 1.0)
			if a < 0.03:
				continue
			var o := Color(c.r * a + 1.0 - a, c.g * a + 1.0 - a, c.b * a + 1.0 - a).clamp()
			# a solid near-white body pixel (hair, a page, a blouse) must not read as background
			# to sprite_cutout's island pass: cap it just below its threshold
			var mn: float = minf(o.r, minf(o.g, o.b))
			if a > 0.9 and mn > 0.95:
				var d: float = mn - 0.95
				o = Color(o.r - d, o.g - d, o.b - d)
			out.set_pixel(px, py, o)
	return out
