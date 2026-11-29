## Measures alpha defects in a painted sprite (sprint 003, P0; tasks S3-A3, S3-F2, S3-F3): white
## halos left by cutting a figure off a white background, and see-through holes inside a region
## that should be solid (a canvas, a window pane). Pure: reads an Image, changes nothing.
##
## [br]- [method bright_fringe_share]: of the half-transparent edge pixels (alpha 0.05..0.95), the
##   share that is bright (luminance above 0.8): a clean cut-out is near 0, a halo is high.
## [br]- [method hole_share]: the share of pixels in a rectangle that are not fully opaque.
class_name SpriteAlpha
extends RefCounted

const EDGE_MIN: float = 0.05
const EDGE_MAX: float = 0.95
const BRIGHT: float = 0.8


## Share (0..1) of the edge pixels that are bright; 0 when the image has no edge pixels.
static func bright_fringe_share(image: Image) -> float:
	var img: Image = _rgba(image)
	var edge: int = 0
	var bright: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > EDGE_MIN and c.a < EDGE_MAX:
				edge += 1
				if c.get_luminance() > BRIGHT:
					bright += 1
	return 0.0 if edge == 0 else float(bright) / float(edge)


## Share (0..1) of the edge pixels that are a halo: bright, next to a figure that is not (most of
## the opaque pixels within [param radius] are dark). Unlike [method bright_fringe_share] it does not
## count the soft edge of something white itself (lace, a towel, white paint).
static func halo_share(image: Image, radius: int = 3) -> float:
	var img: Image = _rgba(image)
	var edge: int = 0
	var halo: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a <= EDGE_MIN or c.a >= EDGE_MAX:
				continue
			edge += 1
			if c.get_luminance() > BRIGHT and is_halo_pixel(img, x, y, radius):
				halo += 1
	return 0.0 if edge == 0 else float(halo) / float(edge)


## Share (0..1) of the outline that is a solid white rim: opaque pixels touching transparency that
## are bright while the figure around them is mostly dark (white background left on by the cut-out).
static func white_rim_share(image: Image, radius: int = 3) -> float:
	var img: Image = _rgba(image)
	var outline: int = 0
	var rim: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a < EDGE_MAX or not _touches_clear(img, x, y):
				continue
			outline += 1
			if c.get_luminance() > BRIGHT and is_halo_pixel(img, x, y, radius):
				rim += 1
	return 0.0 if outline == 0 else float(rim) / float(outline)


## Share (0..1) of the outline that is pale grey (luminance above [param lum_min], saturation below
## [param sat_max]): the solid background rim a generator leaves round a cut-out (the tool rack's
## "paper shadow"). White paint can score too; read it with a look at the image.
static func grey_rim_share(image: Image, lum_min: float = 0.5, sat_max: float = 0.2) -> float:
	var img: Image = _rgba(image)
	var outline: int = 0
	var rim: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			# the outline: at least half opaque, next to a pixel that is less (a soft edge counts)
			if c.a < 0.5 or not _touches_clear(img, x, y, 0.5):
				continue
			outline += 1
			if c.get_luminance() > lum_min and c.s < sat_max:
				rim += 1
	return 0.0 if outline == 0 else float(rim) / float(outline)


static func _touches_clear(img: Image, x: int, y: int, below: float = EDGE_MIN) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var p: Vector2i = Vector2i(x, y) + d
		if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height() or img.get_pixel(p.x, p.y).a < below:
			return true
	return false


## True when the opaque pixels within [param radius] of ([param x], [param y]) are mostly dark (fewer
## than 30 % bright): a bright edge there is a halo, not the edge of a white thing.
static func is_halo_pixel(img: Image, x: int, y: int, radius: int) -> bool:
	var opaque: int = 0
	var bright: int = 0
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			var px: int = x + dx
			var py: int = y + dy
			if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height():
				continue
			var o: Color = img.get_pixel(px, py)
			if o.a >= EDGE_MAX:
				opaque += 1
				if o.get_luminance() > BRIGHT:
					bright += 1
	return opaque > 0 and float(bright) / float(opaque) < 0.3


## Share (0..1) of the pixels in [param rect] (image px, clipped to the image) that are not opaque.
static func hole_share(image: Image, rect: Rect2i) -> float:
	var img: Image = _rgba(image)
	var area: Rect2i = rect.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if area.size.x <= 0 or area.size.y <= 0:
		return 0.0
	var holes: int = 0
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if img.get_pixel(x, y).a < 0.999:
				holes += 1
	return float(holes) / float(area.size.x * area.size.y)


static func _rgba(image: Image) -> Image:
	if image.get_format() == Image.FORMAT_RGBA8:
		return image
	var copy: Image = image.duplicate() as Image
	copy.convert(Image.FORMAT_RGBA8)
	return copy
