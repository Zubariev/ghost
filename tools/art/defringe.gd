## Removes white halos from a cut-out sprite (dev tool, sprint 003): every half-transparent edge
## pixel brighter than [lum] takes the average colour of the opaque pixels within [radius] (the
## figure's own colour) and keeps [alpha_scale] of its alpha, so the edge keeps its shape and its
## soft fall-off but loses the white. Opaque and fully transparent pixels are not touched.
##   godot --headless --path . --script tools/art/defringe.gd -- <in.png> <out.png> [lum=0.6] [radius=4] [alpha_scale=0.7]
extends SceneTree


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var lum: float = float(a[2]) if a.size() > 2 else 0.6
	var radius: int = int(a[3]) if a.size() > 3 else 4
	var alpha_scale: float = float(a[4]) if a.size() > 4 else 0.7
	var src: Image = img.duplicate() as Image
	var w: int = img.get_width()
	var h: int = img.get_height()
	var fixed: int = 0
	for y: int in h:
		for x: int in w:
			var c: Color = src.get_pixel(x, y)
			if c.a <= SpriteAlpha.EDGE_MIN or c.a >= SpriteAlpha.EDGE_MAX or c.get_luminance() <= lum:
				continue
			var sum := Vector3.ZERO
			var n: int = 0
			for dy: int in range(-radius, radius + 1):
				for dx: int in range(-radius, radius + 1):
					var px: int = x + dx
					var py: int = y + dy
					if px < 0 or py < 0 or px >= w or py >= h:
						continue
					var o: Color = src.get_pixel(px, py)
					if o.a >= SpriteAlpha.EDGE_MAX and o.get_luminance() <= lum:
						sum += Vector3(o.r, o.g, o.b)
						n += 1
			var rgb: Vector3 = sum / float(n) if n > 0 else Vector3(Palette.SB_CONTOUR.r, Palette.SB_CONTOUR.g, Palette.SB_CONTOUR.b)
			img.set_pixel(x, y, Color(rgb.x, rgb.y, rgb.z, c.a * alpha_scale))
			fixed += 1
	img.save_png(a[1])
	print("%s: %d edge pixels recoloured -> %s" % [a[0].get_file(), fixed, a[1]])
	quit()
