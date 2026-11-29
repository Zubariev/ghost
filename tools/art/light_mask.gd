## Makes a night-light mask from a painting (dev tool, sprint 003, S3-A1, 2026-11-29): the lit parts
## (warm, bright windows and lanterns) keep their colour, everything else is transparent. The room grade
## (assets/shaders/post_art_room_grade.gdshader) spares the screen pixels that still show these colours
## at night, so lit windows stay lit and whatever stands in front of them is graded as usual.
## -- <in.png> <out.png> [box x,y,w,h: only inside this box] [min luma=0.5]
## Lit: luma at least [min luma], red well above blue (warm), not grey; soft edge over a small range.
extends SceneTree

const LUMA := Vector3(0.299, 0.587, 0.114)
const WARM_MIN: float = 0.15   # red minus blue: orange window light scores ~0.6, grey stone ~0.0
const WARM_FULL: float = 0.3
const SOFT: float = 0.1        # luma range over which the mask fades in


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var box := Rect2i(Vector2i.ZERO, img.get_size())
	if a.size() > 2 and not a[2].is_empty():
		var b: PackedStringArray = a[2].split(",")
		box = Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
	var min_luma: float = float(a[3]) if a.size() > 3 else 0.5
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var lit: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			var m: float = 0.0
			if box.has_point(Vector2i(x, y)) and c.a > 0.5:
				var l: float = Vector3(c.r, c.g, c.b).dot(LUMA)
				m = smoothstep(min_luma, min_luma + SOFT, l) * smoothstep(WARM_MIN, WARM_FULL, c.r - c.b)
			if m > 0.5:
				lit += 1
			out.set_pixel(x, y, Color(c.r, c.g, c.b, m))
	out.save_png(a[1])
	print("lit share ", snappedf(float(lit) / (img.get_width() * img.get_height()), 0.001))
	quit()
