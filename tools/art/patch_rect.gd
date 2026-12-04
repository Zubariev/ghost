## Copies a rectangle (fractions of the image) from one cut of a sprite into another cut of the same size
## (dev tool, 2026-12-04): restores white parts the normal cut took for background (pillows) while the rest
## keeps the normal cut (open gaps):
##   godot --headless --path . -s res://tools/art/patch_rect.gd -- <base.png> <donor.png> <out.png> <x0> <y0> <x1> <y1>
extends SceneTree


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var base := Image.load_from_file(a[0])
	var donor := Image.load_from_file(a[1])
	base.convert(Image.FORMAT_RGBA8)
	donor.convert(Image.FORMAT_RGBA8)
	var w: int = base.get_width()
	var h: int = base.get_height()
	if donor.get_size() != base.get_size():
		push_error("sizes differ")
		quit(1)
		return
	var r := Rect2i(int(float(a[3]) * w), int(float(a[4]) * h), 0, 0)
	r.end = Vector2i(int(float(a[5]) * w), int(float(a[6]) * h))
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var d: Color = donor.get_pixel(x, y)
			if d.a > base.get_pixel(x, y).a:
				base.set_pixel(x, y, d)
	base.save_png(a[2])
	quit()
