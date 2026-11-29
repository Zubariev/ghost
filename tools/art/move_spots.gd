## Moves small features (fallen leaves) inside a floor texture (dev tool, sprint 003, S3-A1, 2026-11-29).
## Floors repeat mirrored, so a leaf near a tile edge meets its own mirror image: pairs and a visible grid.
## Each listed spot is painted out with the same row shifted sideways (cobble rows stay in line), only the feature's own pixels
## (grown a little, feathered); then copies of chosen spots are stamped back well inside the tile.
## -- <in.png> <out.png> <spots> [stamps]
##   spots:  "x0,y0,x1,y1,dx;..."  a box around one feature, and the sideways shift to copy ground from
##   stamps: "x0,y0,x1,y1,tx,ty;..."  copy that box's feature (its saturated, bright pixels and their
##           near surroundings, from the input image) with its top-left at tx,ty
extends SceneTree

const FEATHER: int = 8
const MASK_GROW: int = 6   # px around a feature replaced in full
const STAMP_GROW: int = 5   # px around a feature's coloured pixels kept with it (outline, stem)


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var src := Image.load_from_file(a[0])
	src.convert(Image.FORMAT_RGBA8)
	var out: Image = src.duplicate()
	for spec: String in a[2].split(";", false):
		var p: PackedStringArray = spec.split(",")
		_paint_out(src, out, Rect2i(int(p[0]), int(p[1]), int(p[2]) - int(p[0]), int(p[3]) - int(p[1])), int(p[4]))
	if a.size() > 3:
		for spec: String in a[3].split(";", false):
			var p: PackedStringArray = spec.split(",")
			_stamp(src, out, Rect2i(int(p[0]), int(p[1]), int(p[2]) - int(p[0]), int(p[3]) - int(p[1])), Vector2i(int(p[4]), int(p[5])))
	out.save_png(a[1])
	print("moved spots")
	quit()


func _paint_out(src: Image, out: Image, box: Rect2i, dx: int) -> void:
	# Only the feature itself (its coloured pixels and stem, grown by MASK_GROW) is replaced, fading out
	# over FEATHER more px: far less ground is faked than with the whole box.
	var area: Rect2i = box.grow(MASK_GROW + FEATHER).intersection(Rect2i(Vector2i.ZERO, src.get_size()))
	var dist := {}   # px -> steps from the nearest feature pixel
	var frontier: Array[Vector2i] = []
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if _is_feature(src.get_pixel(x, y)) or _is_stem(src.get_pixel(x, y)):
				dist[Vector2i(x, y)] = 0
				frontier.append(Vector2i(x, y))
	for step: int in range(1, MASK_GROW + FEATHER + 1):
		var next: Array[Vector2i] = []
		for p: Vector2i in frontier:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if area.has_point(q) and not dist.has(q):
					dist[q] = step
					next.append(q)
		frontier = next
	for q: Vector2i in dist:
		var k: float = 1.0 - clampf(float(int(dist[q]) - MASK_GROW) / FEATHER, 0.0, 1.0)
		var sx: int = clampi(q.x + dx, 0, src.get_width() - 1)
		out.set_pixel(q.x, q.y, out.get_pixel(q.x, q.y).lerp(src.get_pixel(sx, q.y), k))


## A leaf's stem and dark veins: dark, saturated warm brown (the mortar is duller).
func _is_stem(c: Color) -> bool:
	return c.h > 0.02 and c.h < 0.12 and c.s > 0.6 and c.v > 0.2 and c.v < 0.55


func _is_feature(c: Color) -> bool:
	return c.h > 0.02 and c.h < 0.13 and c.s > 0.45 and c.v > 0.45


func _stamp(src: Image, out: Image, box: Rect2i, at: Vector2i) -> void:
	var keep := {}
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if _is_feature(src.get_pixel(x, y)):
				for gy: int in range(-STAMP_GROW, STAMP_GROW + 1):
					for gx: int in range(-STAMP_GROW, STAMP_GROW + 1):
						keep[Vector2i(x + gx, y + gy)] = true
	for p: Vector2i in keep:
		if not box.has_point(p):
			continue
		var t: Vector2i = p - box.position + at
		if t.x >= 0 and t.y >= 0 and t.x < out.get_width() and t.y < out.get_height():
			out.set_pixel(t.x, t.y, src.get_pixel(p.x, p.y))
