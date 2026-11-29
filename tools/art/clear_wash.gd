## Clears the pale blue-grey shadow wash the image model paints round an object (dev tool, sprint 003,
## 2026-11-29): inside the given boxes, light low-saturation pixels and light blue-leaning pixels
## become white, so the usual cut-out (tools/sprite_cutout.gd) removes them. Dark ink (even dark
## blue) and warm paint stay. Only the boxes are touched: keep them clear of the object's own pale
## parts (glass, paper).
##   godot --headless --path . -s res://tools/art/clear_wash.gd -- <in.png> <out.png> <x,y,w,h> [<x,y,w,h> ...]
## A box written !x,y,w,h is whitened whole (stray specks clear of the object).
extends SceneTree

const PALE_LUMA: float = 0.45   # a light pixel …
const PALE_SAT: float = 0.35    # … with little colour is wash
const BLUE_LEAN: float = 0.02   # blue above red by this much …
const BLUE_LUMA: float = 0.35   # … and not dark ink is wash


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var cleared: int = 0
	for k: int in range(2, a.size()):
		var whole: bool = a[k].begins_with("!")
		var b: PackedStringArray = a[k].trim_prefix("!").split(",")
		var box := Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3])).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		for y: int in range(box.position.y, box.end.y):
			for x: int in range(box.position.x, box.end.x):
				var c: Color = img.get_pixel(x, y)
				var l: float = c.get_luminance()
				if whole or (l >= PALE_LUMA and c.s <= PALE_SAT) or (c.b > c.r + BLUE_LEAN and l >= BLUE_LUMA):
					img.set_pixel(x, y, Color.WHITE)
					cleared += 1
	img.save_png(a[1])
	print("cleared ", cleared)
	quit()
