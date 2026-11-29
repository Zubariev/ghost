## The house map as the daughter drew it (sprint 003, S3-C1, user review 2026-11-29: "drawn and
## lost by the daughter, so it must look like a children's drawing on crumpled paper"). Pure
## geometry for the HUD's minimap: wobbly crayon outlines and back-and-forth scribble fills for the
## room rectangles of [MinimapModel], and the crayon roof over the top floor. Every wobble comes from
## a fixed seed (the room's id), so the drawing never jitters from frame to frame. Presentation
## only: the rooms' places are still the house's real plan.
## [codeblock]
## for stroke: PackedVector2Array in CrayonMap.scribble(rect, "kitchen"):
##     draw_polyline(stroke, CrayonMap.room_colour("kitchen", false), 1.5)
## draw_polyline(CrayonMap.outline(rect, "kitchen"), CrayonMap.OUTLINE, 2.0)
## [/codeblock]
class_name CrayonMap
extends RefCounted

## A child's crayon box: indoor rooms take one of these by their id; the yards are green.
const CRAYONS: Array[Color] = [Color("c8553d"), Color("4f7cac"), Color("e0b23a"), Color("8e6bb0"), Color("e08a3c"), Color("3f8f8a")]
const YARD := Color("6c9a4b")
const OUTLINE := Color("3a3550")
const ROOF := Color("a0522d")
const SUN := Color("f0c040")
## The ring drawn round the ghost's room.
const CIRCLE := Color("d1342f")
## How far (px) a crayon line strays from the true edge, and how often it changes course.
const WOBBLE_PX: float = 1.2
const STEP_PX: float = 6.0
## Scribble rows: their spacing and how far in from the outline they stop.
const SCRIBBLE_GAP_PX: float = 2.5
## Scribble line width, and the light wash coloured in under it (capture 2026-11-29: thin rows alone
## left the small rooms looking empty).
const SCRIBBLE_WIDTH: float = 2.0
const WASH_ALPHA: float = 0.35
## How much darker than its fill a room's outline is drawn (a child outlines in the same crayon).
const OUTLINE_DARKEN: float = 0.45
const SCRIBBLE_INSET_PX: float = 1.5


## A repeatable number in -1..1 from a seed text and an index (no RNG state, no frame jitter).
static func jitter(seed_text: String, index: int) -> float:
	var x: float = sin(float(hash(seed_text) % 100000) * 12.9898 + float(index) * 78.233) * 43758.5453
	return (x - floorf(x)) * 2.0 - 1.0


## A closed hand-drawn outline of [param rect]: points every few pixels along its edges, each
## nudged off the line; the end overshoots the start a little, as a crayon does.
static func outline(rect: Rect2, seed_text: String) -> PackedVector2Array:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var points := PackedVector2Array()
	var i: int = 0
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var steps: int = maxi(1, int(a.distance_to(b) / STEP_PX))
		for s: int in steps:
			var p: Vector2 = a.lerp(b, float(s) / float(steps))
			points.append(p + Vector2(jitter(seed_text, i), jitter(seed_text, i + 7)) * WOBBLE_PX)
			i += 1
	points.append(points[0] + (points[1] - points[0]) * 0.6)   # the overshoot
	return points


## The fill of [param rect]: one back-and-forth scribble across it, row by row, kept inside.
static func scribble(rect: Rect2, seed_text: String) -> Array[PackedVector2Array]:
	var inner: Rect2 = rect.grow(-SCRIBBLE_INSET_PX)
	if inner.size.x <= 1.0 or inner.size.y <= 1.0:
		return []
	var line := PackedVector2Array()
	var y: float = inner.position.y
	var row: int = 0
	while y <= inner.end.y:
		var lean: float = jitter(seed_text, 100 + row) * 0.4 * SCRIBBLE_GAP_PX
		var x: float = inner.position.x if row % 2 == 0 else inner.end.x
		line.append(Vector2(x, clampf(y + lean, inner.position.y, inner.end.y)))
		y += SCRIBBLE_GAP_PX
		row += 1
	return [line]


## The crayon a room is coloured with: the yards green, other rooms one crayon each by their id.
static func room_colour(room_id: String, outdoor: bool) -> Color:
	if outdoor:
		return YARD
	return CRAYONS[absi(hash(room_id)) % CRAYONS.size()]


## The outline crayon for a room coloured [param fill]: the same colour, pressed harder.
static func outline_colour(fill: Color) -> Color:
	return fill.darkened(OUTLINE_DARKEN)


## The roof over the house: a wobbly triangle standing on the top edge of [param top_rooms]' union,
## [param height] px high. Empty without rooms.
static func roof(top_rooms: Array[Rect2], height: float) -> PackedVector2Array:
	if top_rooms.is_empty():
		return PackedVector2Array()
	var span: Rect2 = top_rooms[0]
	for r: Rect2 in top_rooms:
		span = span.merge(r)
	var left := Vector2(span.position.x - 4.0, span.position.y)
	var right := Vector2(span.end.x + 4.0, span.position.y)
	var apex := Vector2(span.get_center().x + jitter("roof", 1) * 6.0, span.position.y - height)
	return PackedVector2Array([left, apex + Vector2(0, jitter("roof", 2)), right])


## A wobbly ring round [param rect] (the ghost's room), a little larger than the room.
static func ring(rect: Rect2, seed_text: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	var centre: Vector2 = rect.get_center()
	var radius: Vector2 = rect.size * 0.5 + Vector2(5.0, 4.0)
	for i: int in 25:
		var a: float = TAU * float(i) / 24.0 + 0.3
		points.append(centre + Vector2(cos(a), sin(a)) * (radius + Vector2.ONE * jitter(seed_text, 200 + i) * WOBBLE_PX * 1.5))
	return points
