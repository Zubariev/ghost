## A staircase that goes DOWN through the floor (user decision 2026-12-04, upper corridor;
## docs/art/environments/UPPER_CORRIDOR.md §6): two painted layers instead of one image. The
## [i]well[/i] — the dark opening with its top treads, painted already in the floor's projection —
## is drawn on the floor under everyone, a texture painted straight from above projected onto the
## opening (a flat dark quad until it is painted); the [i]rail[/i] is the staircase's ordinary sprite,
## depth-sorted like a prop (people on the stairs go behind it, [method RoomStage.person_sort_y]).
## Someone going down sinks into the opening: below floor level their figure is cut at a screen
## line inside the rail's handrail ([method cut_line_y]), so only what rises above the rail shows.
##
## Config: [code]visual_style.json → stair_wells[/code], per room:
## [code]{kind, size_m: [w, d], color, cut_height_m?, sprite?}[/code] — the staircase piece's kind, the opening's
## size in metres (the stairs footprint, [code]movement.json → footprints[/code], times two; a data
## test keeps them equal), the hole's colour at its entry end until the well is painted
## ([method draw_flat_well]), the cut line's height above the front edge ([method cut_line_y]), and the well texture
## ([code]tools/art/props.py[/code] adds it once the image exists).
## Visual only: footprints, sight blockers and hiding spots never read it.
class_name StairWell
extends RefCounted

## Lifts above this (metres) count as standing on the floor: nothing is cut.
const ON_FLOOR_LIFT: float = -0.001


## The opening's screen corners [back left, back right, front right, front left], centred on the
## staircase's floor point [param uv], [param size_m] metres wide and deep, in the current room
## ([method RoomGeometry.set_room]).
static func quad(uv: Vector2, size_m: Vector2) -> PackedVector2Array:
	var half: Vector2 = size_m / RoomGeometry.ROOM_SIZE_M / 2.0
	return PackedVector2Array([RoomGeometry.to_screen(uv + Vector2(-half.x, -half.y)), RoomGeometry.to_screen(uv + Vector2(half.x, -half.y)),
		RoomGeometry.to_screen(uv + Vector2(half.x, half.y)), RoomGeometry.to_screen(uv + Vector2(-half.x, half.y))])


## Screen y of the opening's front edge on the floor.
static func front_edge_y(uv: Vector2, size_m: Vector2) -> float:
	return quad(uv, size_m)[2].y


## Screen y a sinking figure is cut at: [param height_m] metres above the opening's front edge
## (2026-12-04, st05/st06: cut at the bare edge, which is the rail's base, the whole body showed
## through the balusters and read as walking behind a fence; cut at the handrail, data
## [code]cut_height_m[/code], only what rises above the rail shows and the balusters frame the dark
## hole). Behind the rail at the path's depth this line is about floor level, so a figure shows
## its height plus its (negative) lift above the handrail. 0: the front edge itself.
static func cut_line_y(uv: Vector2, size_m: Vector2, height_m: float) -> float:
	var half_v: float = size_m.y / RoomGeometry.ROOM_SIZE_M.y / 2.0
	return RoomGeometry.project(Vector2(uv.x, uv.y + half_v), height_m).y


## Rows the well texture is cut into on the floor, so the projection stays close to perspective.
const ROWS: int = 8
## The code-drawn hole (until the well is painted; 2026-12-04): the data colour at the LEFT end (the
## top tread, where the flight is entered), lerped this far to black at the RIGHT end (the deep end).
const DEEP_TO_BLACK: float = 0.85
## Faint tread nosings near the left end: how many, their going and rise in metres (each next
## one a step further right and lower), the data colour lightened by this much, and their alpha
## (the first; each next one fainter by TREAD_FADE).
const TREADS: int = 3
const TREAD_GOING_M: float = 0.25
const TREAD_RISE_M: float = 0.18
const TREAD_LIGHTEN: float = 0.25
const TREAD_ALPHA: float = 0.7
const TREAD_FADE: float = 0.2


## The flat hole: [param color] at the left end fading to near black at the right, with [constant
## TREADS] faint tread lines near the left. Each tread line runs from the back of the opening to
## its front at its step's depth below the floor, cut where it passes under the front edge.
static func draw_flat_well(canvas: CanvasItem, uv: Vector2, size_m: Vector2, color: Color) -> void:
	var q: PackedVector2Array = quad(uv, size_m)
	var deep: Color = color.lerp(Color.BLACK, DEEP_TO_BLACK)
	canvas.draw_polygon(q, PackedColorArray([color, deep, deep, color]))
	var lines: Array[PackedVector2Array] = tread_lines(uv, size_m)
	for k: int in lines.size():
		var c: Color = color.lightened(TREAD_LIGHTEN)
		c.a = TREAD_ALPHA - TREAD_FADE * float(k)
		canvas.draw_line(lines[k][0], lines[k][1], c, 1.0)


## The [constant TREADS] tread lines' screen segments [back, front] (front cut at the opening's
## front edge on screen), left to right.
static func tread_lines(uv: Vector2, size_m: Vector2) -> Array[PackedVector2Array]:
	var half: Vector2 = size_m / RoomGeometry.ROOM_SIZE_M / 2.0
	var edge_y: float = front_edge_y(uv, size_m)
	var lines: Array[PackedVector2Array] = []
	for k: int in TREADS:
		var u: float = uv.x - half.x + float(k + 1) * TREAD_GOING_M / RoomGeometry.ROOM_SIZE_M.x
		var depth: float = -float(k + 1) * TREAD_RISE_M
		var back: Vector2 = RoomGeometry.project(Vector2(u, uv.y - half.y), depth)
		var front: Vector2 = RoomGeometry.project(Vector2(u, uv.y + half.y), depth)
		if front.y > edge_y and front.y > back.y:
			front = back.lerp(front, clampf((edge_y - back.y) / (front.y - back.y), 0.0, 1.0))
		lines.append(PackedVector2Array([back, front]))
	return lines


## Draws the opening on the floor: the painted well [param tex] (painted straight from above, edge to
## edge like a floor texture) projected onto the opening's quad, or, until it exists, the quad filled
## with [param color] (a flat dark hole).
static func draw_well(canvas: CanvasItem, uv: Vector2, size_m: Vector2, tex: Texture2D, color: Color) -> void:
	if tex == null:
		draw_flat_well(canvas, uv, size_m, color)
		return
	var half: Vector2 = size_m / RoomGeometry.ROOM_SIZE_M / 2.0
	for i: int in ROWS:
		var t0: float = float(i) / float(ROWS)
		var t1: float = float(i + 1) / float(ROWS)
		var v0: float = uv.y - half.y + 2.0 * half.y * t0
		var v1: float = uv.y - half.y + 2.0 * half.y * t1
		var points := PackedVector2Array([RoomGeometry.to_screen(Vector2(uv.x - half.x, v0)), RoomGeometry.to_screen(Vector2(uv.x + half.x, v0)),
			RoomGeometry.to_screen(Vector2(uv.x + half.x, v1)), RoomGeometry.to_screen(Vector2(uv.x - half.x, v1))])
		canvas.draw_polygon(points, PackedColorArray([Color.WHITE]),
			PackedVector2Array([Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]), tex)


## The screen y a person's figure is cut at, or INF (drawn whole): cut at [param edge_y] only while
## they are on the staircase path ([param on_stairs]) and below floor level ([param lift] < 0).
## [param edge_y] INF: the room has no well.
static func clip_y(on_stairs: bool, lift: float, edge_y: float) -> float:
	return edge_y if on_stairs and lift < ON_FLOOR_LIFT else INF


## The part of a convex polygon ([param points], with texture coordinates [param uvs]) that lies
## on screen above [param cut_y] (y <= cut_y): [points, uvs], both empty when nothing is left.
static func clip_above(points: PackedVector2Array, uvs: PackedVector2Array, cut_y: float) -> Array:
	var out_p := PackedVector2Array()
	var out_uv := PackedVector2Array()
	var n: int = points.size()
	for i: int in n:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % n]
		var a_in: bool = a.y <= cut_y
		if a_in:
			out_p.append(a)
			out_uv.append(uvs[i])
		if a_in != (b.y <= cut_y):
			var t: float = (cut_y - a.y) / (b.y - a.y)
			if t > 0.0 and t < 1.0:   # a corner on the line is kept once, as itself (no repeated points)
				out_p.append(a.lerp(b, t))
				out_uv.append(uvs[i].lerp(uvs[(i + 1) % n], t))
	return [out_p, out_uv]


## Draws [param anim]'s figure like [method CharacterAnimator.draw], each part cut at screen y
## [param cut_y] (exact for turned parts: each part's rectangle is clipped as a polygon). Mirrors
## [method CharacterRig.draw] and reads its draw order, part transforms and texture cache; keep
## the two in step (a public part-transform call on the rig would remove the duplication).
static func draw_cut(canvas: CanvasItem, anim: CharacterAnimator, foot: Vector2, s: float, tint: Color, cut_y: float) -> void:
	var rig: CharacterRig = anim.rig
	if not rig.views.has(anim.view):
		return
	var v: Dictionary = rig.views[anim.view]
	var flip: bool = anim.flip != bool(v.get("faces_left", false))
	var k: float = rig.screen_scale(anim.view, s)
	var squeeze: float = anim.squeeze()
	var foot_art := Vector2(float(v["foot"][0]), float(v["foot"][1]))
	var to_screen := Transform2D(Vector2(k * squeeze * (-1.0 if flip else 1.0), 0), Vector2(0, k), foot) * Transform2D(0.0, -foot_art)
	var pose: Dictionary = anim.current_pose()
	var frame: int = anim.current_frame()
	var world: Dictionary = {}
	var full_uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	for name: String in rig._order[anim.view]:
		world[name] = rig._world(v["parts"], name, pose, world)
	for name: String in rig._order[anim.view]:
		var shown: Dictionary = CharacterRig.frame_of(v["parts"][name], frame)
		var tex: Texture2D = rig._texture(String(shown["texture"]))
		if tex == null:
			continue
		var m: Transform2D = to_screen * (world[name] as Transform2D)
		var r := Rect2(Vector2(float(shown["origin"][0]), float(shown["origin"][1])), tex.get_size())
		var corners := PackedVector2Array([m * r.position, m * Vector2(r.end.x, r.position.y), m * r.end, m * Vector2(r.position.x, r.end.y)])
		var lowest: float = maxf(maxf(corners[0].y, corners[1].y), maxf(corners[2].y, corners[3].y))
		if lowest <= cut_y:   # wholly above the edge: as usual
			canvas.draw_set_transform_matrix(m)
			canvas.draw_texture(tex, r.position, tint)
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		var kept: Array = clip_above(corners, full_uv, cut_y)
		if (kept[0] as PackedVector2Array).size() >= 3:
			canvas.draw_polygon(kept[0], PackedColorArray([tint]), kept[1], tex)
