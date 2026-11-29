## Clears a solid pale-grey rim left round a cut-out by the generator's background (dev tool, sprint
## 003, S3-A3): flood-fills from the transparent area into neighbouring opaque pixels that are pale
## (luminance above [lum_min]) and grey (saturation below [sat_max]) and makes them transparent.
## Coloured paint and dark metal stop the flood, so only the rim attached to the outside goes.
##   godot --headless --path . --script tools/art/strip_rim.gd -- <in.png> <out.png> [lum_min=0.5] [sat_max=0.2]
extends SceneTree


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var lum_min: float = float(a[2]) if a.size() > 2 else 0.5
	var sat_max: float = float(a[3]) if a.size() > 3 else 0.2
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue: Array[Vector2i] = []
	for y: int in h:
		for x: int in w:
			if img.get_pixel(x, y).a < SpriteAlpha.EDGE_MIN:
				seen[y * w + x] = 1
				queue.append(Vector2i(x, y))
	var cleared: int = 0
	var head: int = 0
	while head < queue.size():
		var p: Vector2i = queue[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] == 1:
				continue
			var c: Color = img.get_pixel(q.x, q.y)
			if c.get_luminance() > lum_min and c.s < sat_max:
				seen[q.y * w + q.x] = 1
				img.set_pixel(q.x, q.y, Color(c, 0.0))
				cleared += 1
				queue.append(q)
	img.save_png(a[1])
	print("%s: %d rim pixels cleared -> %s" % [a[0].get_file(), cleared, a[1]])
	quit()
