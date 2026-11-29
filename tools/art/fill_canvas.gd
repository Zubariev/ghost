## Repairs a painted sprite's flat surface (dev tool, sprint 003, S3-F3: the easel's paper).
##   fill  <in> <out> fill x0 y0 x1 y1        every pixel in the rectangle is laid over the paper colour
##         (the median of the rectangle's opaque light pixels), so holes become paper and the drawing stays
##   clear <in> <out> clear x0 y0 x1 y1 [lum=0.7] [opaque]   pale, part-transparent pixels in the rectangle
##         (with "opaque" also opaque pale greys) become fully transparent (a white smear left by the cut)
##   godot --headless --path . --script tools/art/fill_canvas.gd -- <in.png> <out.png> fill 8 51 84 150
extends SceneTree


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(int(a[3]), int(a[4]), int(a[5]) - int(a[3]), int(a[6]) - int(a[4]))
	if a[2] == "fill":
		var paper: Color = _paper(img, r)
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				var c: Color = img.get_pixel(x, y)
				if c.a < 0.98 and c.get_luminance() > 0.5 and c.s < 0.3:
					img.set_pixel(x, y, paper)   # a pale cut edge: paper, not a grey ring
				else:
					img.set_pixel(x, y, Color(paper.lerp(Color(c, 1.0), c.a), 1.0))
		print("filled with paper ", paper.to_html(false))
	else:
		var lum: float = float(a[7]) if a.size() > 7 else 0.7
		var opaque_too: bool = a.size() > 8 and a[8] == "opaque"   # also opaque pale greys (a shadow smear)
		var cleared: int = 0
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				var c: Color = img.get_pixel(x, y)
				var pale: bool = c.get_luminance() > lum and c.s < 0.25
				if c.a > 0.0 and pale and (c.a < 0.98 or opaque_too):
					img.set_pixel(x, y, Color(c, 0.0))
					cleared += 1
		print("cleared ", cleared)
	img.save_png(a[1])
	quit()


func _paper(img: Image, r: Rect2i) -> Color:
	var lights: Array[Color] = []
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.98 and c.get_luminance() > 0.8:
				lights.append(c)
	lights.sort_custom(func(p: Color, q: Color) -> bool: return p.get_luminance() < q.get_luminance())
	return lights[lights.size() / 2] if not lights.is_empty() else Color(0.95, 0.93, 0.88)
