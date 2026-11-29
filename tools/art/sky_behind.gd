## Puts a cut-out wall piece (a fence with transparent sky) in front of a painted dusk sky, as one
## opaque square side-wall tile (dev tool, sprint 003, S3-A1, 2026-11-29). Side walls are drawn
## opaque, so the sky is part of the tile, as in the sprint 002 picket fence texture.
## -- <cutout.png> <out.png> <size px> <sky top r,g,b> <sky bottom r,g,b> [trim px=0]
## A sky colour of "none" leaves the sky transparent (an open side wall, room_surfaces.gd side_wall_open).
## [trim]: the transparent margin tools/sprite_cutout.gd pads with (4), cut off so the piece meets the tile's edges.
## The piece is scaled to the tile's width and stands on its bottom edge; above it a vertical
## gradient with a little paper grain. The tile repeats mirrored, so the piece should be cut from
## the middle of one post to the middle of the next.
extends SceneTree


func _color(s: String) -> Color:
	if s == "none":
		return Color(0, 0, 0, 0)
	var c: PackedStringArray = s.split(",")
	return Color(float(c[0]), float(c[1]), float(c[2]))


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var piece := Image.load_from_file(a[0])
	piece.convert(Image.FORMAT_RGBA8)
	var trim: int = int(a[5]) if a.size() > 5 else 0
	if trim > 0:
		piece = piece.get_region(Rect2i(trim, trim, piece.get_width() - 2 * trim, piece.get_height() - 2 * trim))
	var size: int = int(a[2])
	var top: Color = _color(a[3])
	var bottom: Color = _color(a[4])
	var h: int = roundi(float(piece.get_height()) * size / piece.get_width())
	piece.resize(size, h, Image.INTERPOLATE_LANCZOS)
	var tile := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y: int in size:
		var base: Color = top.lerp(bottom, float(y) / size)
		for x: int in size:
			var grain: float = rng.randf_range(-0.012, 0.012)
			tile.set_pixel(x, y, Color(base.r + grain, base.g + grain, base.b + grain, base.a))
	tile.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(0, size - h))
	tile.save_png(a[1])
	print("tile ", size, "x", size, ", piece ", size, "x", h)
	quit()
