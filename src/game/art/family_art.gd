## The six family members and the ghost, drawn in code as original placeholder figures.
## Each person has a distinct silhouette: father tall with a flat cap and overalls; mother
## with a headscarf and rolled sleeves; grandma short with a grey bun and shawl; grandpa
## thin and bald with glasses and a cane; the son in a striped jumper with messy hair; the
## daughter small with two pigtails (on a tricycle when riding).
class_name FamilyArt
extends RefCounted

const SKIN := Color("ecd2b4")
const OUTLINE: float = 2.5

## Presentation switch set by the room view before drawing a room: true draws the figures in
## the Whimsical Gothic Storybook style (palette clothing, brown hand-drawn contours, soft
## shadows, ghost cyan). Not game state.
static var storybook: bool = false
## How far shadows stretch away from the light (storybook rooms; longer when haunted).
static var shadow_stretch: float = 1.0

## npc id -> look: body colour, height, build, hair colour
const LOOKS: Dictionary = {
	"father": {"body": Color("3f5573"), "height": 1.18, "width": 1.15, "hair": Color("3a2a1e")},
	"mother": {"body": Color("4f6a46"), "height": 1.05, "width": 0.95, "hair": Color("5a3a22")},
	"grandma": {"body": Color("5c3049"), "height": 0.92, "width": 1.12, "hair": Color("b9b5b0")},
	"grandpa": {"body": Color("6b5a40"), "height": 1.08, "width": 0.85, "hair": Color("d8d4cc")},
	"son": {"body": Color("a0453a"), "height": 0.82, "width": 0.88, "hair": Color("4a3020")},
	"daughter": {"body": Color("d8b04a"), "height": 0.68, "width": 0.80, "hair": Color("8a5a2a")},
}


## Where the head of [param npc_id] is when drawn at [param foot] with scale [param s] in
## [param pose] (for effects such as breath; matches [method draw_person]).
static func head_point(npc_id: String, foot: Vector2, s: float, pose: String) -> Vector2:
	var look: Dictionary = LOOKS.get(npc_id, LOOKS["mother"])
	var h: float = float(look["height"]) * s
	var sit: bool = pose in ["sit", "broken"]
	var head: Vector2 = foot + Vector2(0, (-20.0 if sit else -34.0) * h - 46.0 * h - 15.0 * s)
	if pose == "broken":
		head += Vector2(0, 8 * s)
	return head


## Draws one family member standing (or posed) at [param foot].
## [param pose]: "stand", "walk", "sit", "sleep", "broken", "tricycle".
## [param bed]: for "sleep", the painted bed's "pillow" and "quilt" points (screen px at depth 1 from the
## bed's floor point, [method PropVisuals.effect_points]); missing ones keep the old code-bed offsets.
static func draw_person(canvas: CanvasItem, npc_id: String, foot: Vector2, s: float, pose: String, phase: float, facing_left: bool,
		bed: Dictionary = {}) -> void:
	var look: Dictionary = LOOKS.get(npc_id, LOOKS["mother"])
	if storybook:
		look = look.duplicate()
		look["body"] = Palette.SB_CLOTHES.get(npc_id, [look["body"]])[0]
	var h: float = float(look["height"]) * s
	var w: float = float(look["width"]) * s
	if pose != "sleep":
		_shadow(canvas, foot, 20 * w, 6 * s)
	if pose == "sleep":
		_draw_sleeping(canvas, npc_id, foot, s, look, bed)
		return
	var sit: bool = pose in ["sit", "broken"]
	var bob: float = absf(sin(phase)) * -2.0 * s if pose == "walk" else 0.0
	var swing: float = sin(phase) * 7.0 * s if pose == "walk" else 0.0
	var hip := foot + Vector2(0, (-20.0 if sit else -34.0) * h + bob)
	if pose == "tricycle":
		_draw_tricycle(canvas, foot, s, phase)
		hip = foot + Vector2(0, -40 * s)
	# Legs
	if sit:
		canvas.draw_line(hip + Vector2(-6 * w, 0), foot + Vector2(-16 * w, -2), _ink(), 4.0 * s, true)
		canvas.draw_line(hip + Vector2(6 * w, 0), foot + Vector2(16 * w, -2), _ink(), 4.0 * s, true)
	elif pose != "tricycle":
		canvas.draw_line(hip + Vector2(-6 * w, 0), foot + Vector2(-6 * w + swing, 0), _ink(), 4.0 * s, true)
		canvas.draw_line(hip + Vector2(6 * w, 0), foot + Vector2(6 * w - swing, 0), _ink(), 4.0 * s, true)
	# Body
	var shoulder := hip + Vector2(0, -46 * h)
	var body := PackedVector2Array([hip + Vector2(-20 * w, 4), hip + Vector2(20 * w, 4), shoulder + Vector2(13 * w, 0), shoulder + Vector2(-13 * w, 0)])
	_body_fill(canvas, body, look["body"])
	_details_body(canvas, npc_id, hip, shoulder, w, h, s)
	_outline(canvas, body)
	# Arms
	if pose == "broken":
		canvas.draw_line(shoulder + Vector2(-12 * w, 4), shoulder + Vector2(-8 * w, -26 * h), _ink(), 4.0 * s, true)
		canvas.draw_line(shoulder + Vector2(12 * w, 4), shoulder + Vector2(8 * w, -26 * h), _ink(), 4.0 * s, true)
	else:
		canvas.draw_line(shoulder + Vector2(-13 * w, 4), hip + Vector2(-21 * w - swing * 0.5, -10), _ink(), 4.0 * s, true)
		canvas.draw_line(shoulder + Vector2(13 * w, 4), hip + Vector2(21 * w + swing * 0.5, -10), _ink(), 4.0 * s, true)
	if npc_id == "grandpa" and not sit:
		canvas.draw_line(hip + Vector2(24 * w, -10), foot + Vector2(26 * w, 0), Palette.WOOD_DARK, 3.0 * s, true)
	# Head
	var head_center := shoulder + Vector2(0, -15 * s)
	if pose == "broken":
		head_center += Vector2(0, 8 * s)
	var head := _ellipse(head_center, 13 * s, 15 * s)
	_body_fill(canvas, head, _skin())
	_outline(canvas, head)
	_details_head(canvas, npc_id, head_center, s, look, facing_left, pose == "broken")


static func _details_body(canvas: CanvasItem, npc_id: String, hip: Vector2, shoulder: Vector2, w: float, h: float, s: float) -> void:
	match npc_id:
		"father":  # overall bib and straps
			canvas.draw_colored_polygon(PackedVector2Array([hip + Vector2(-12 * w, 2), hip + Vector2(12 * w, 2), shoulder + Vector2(8 * w, 18 * h), shoulder + Vector2(-8 * w, 18 * h)]), Color("2c3d55"))
			canvas.draw_line(shoulder + Vector2(-8 * w, 18 * h), shoulder + Vector2(-10 * w, 0), Color("2c3d55"), 3.0 * s)
			canvas.draw_line(shoulder + Vector2(8 * w, 18 * h), shoulder + Vector2(10 * w, 0), Color("2c3d55"), 3.0 * s)
		"grandma":  # shawl over the shoulders
			canvas.draw_colored_polygon(PackedVector2Array([shoulder + Vector2(-16 * w, 0), shoulder + Vector2(16 * w, 0), shoulder + Vector2(0, 22 * h)]), Color("8a7a9a"))
		"grandpa":  # waistcoat
			canvas.draw_colored_polygon(PackedVector2Array([hip + Vector2(-10 * w, 0), hip + Vector2(10 * w, 0), shoulder + Vector2(6 * w, 4), shoulder + Vector2(-6 * w, 4)]), Color("4a3e2c"))
		"son":  # jumper stripes
			for i: int in 3:
				var y: float = lerpf(hip.y, shoulder.y, 0.25 + i * 0.22)
				canvas.draw_line(Vector2(hip.x - 15 * w, y), Vector2(hip.x + 15 * w, y), Color("e8d8b0"), 3.0 * s)
		"mother":  # rolled sleeves: light cuffs
			canvas.draw_line(shoulder + Vector2(-14 * w, 14 * h), shoulder + Vector2(-16 * w, 20 * h), Palette.LINEN, 4.0 * s)
			canvas.draw_line(shoulder + Vector2(14 * w, 14 * h), shoulder + Vector2(16 * w, 20 * h), Palette.LINEN, 4.0 * s)


static func _details_head(canvas: CanvasItem, npc_id: String, c: Vector2, s: float, look: Dictionary, facing_left: bool, broken: bool) -> void:
	var hair: Color = look["hair"]
	match npc_id:
		"father":  # flat cap with a peak
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -6) * s, c + Vector2(15, -6) * s, c + Vector2(12, -17) * s, c + Vector2(-12, -17) * s]), Color("4b4038"))
			var peak: float = -1.0 if facing_left else 1.0
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(4 * peak, -7) * s, c + Vector2(22 * peak, -5) * s, c + Vector2(4 * peak, -2) * s]), Color("3a3028"))
			canvas.draw_line(c + Vector2(-6, 7) * s, c + Vector2(6, 7) * s, hair, 3.0 * s)
		"mother":  # headscarf
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -2) * s, c + Vector2(-13, -14) * s, c + Vector2(0, -19) * s, c + Vector2(13, -14) * s, c + Vector2(15, -2) * s]), Color("b4503c"))
			canvas.draw_colored_polygon(_ellipse(c + Vector2(15, 0) * s, 4 * s, 3 * s), Color("b4503c"))
		"grandma":  # bun
			canvas.draw_colored_polygon(_ellipse(c + Vector2(0, -9) * s, 14 * s, 9 * s), hair)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(0, -21) * s, 7 * s, 6 * s), hair)
		"grandpa":  # white side hair, glasses
			canvas.draw_colored_polygon(_ellipse(c + Vector2(-12, -2) * s, 4 * s, 6 * s), hair)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(12, -2) * s, 4 * s, 6 * s), hair)
			canvas.draw_arc(c + Vector2(-5, 1) * s, 4.5 * s, 0, TAU, 12, _ink(), 1.5 * s)
			canvas.draw_arc(c + Vector2(5, 1) * s, 4.5 * s, 0, TAU, 12, _ink(), 1.5 * s)
		"son":  # messy hair spikes
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -4) * s, c + Vector2(-10, -18) * s, c + Vector2(-4, -12) * s, c + Vector2(1, -20) * s, c + Vector2(6, -12) * s, c + Vector2(12, -17) * s, c + Vector2(13, -4) * s]), hair)
		"daughter":  # two pigtails
			canvas.draw_colored_polygon(_ellipse(c + Vector2(0, -8) * s, 13 * s, 8 * s), hair)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(-17, 2) * s, 5 * s, 8 * s), hair)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(17, 2) * s, 5 * s, 8 * s), hair)
	if broken:
		canvas.draw_line(c + Vector2(-7, 2) * s, c + Vector2(-3, 4) * s, _ink(), 2.0 * s)
		canvas.draw_line(c + Vector2(3, 4) * s, c + Vector2(7, 2) * s, _ink(), 2.0 * s)
	else:
		var look_x: float = -2.0 if facing_left else 2.0
		canvas.draw_colored_polygon(_ellipse(c + Vector2(-5 + look_x, 2) * s, 1.8 * s, 2.4 * s), _ink())
		canvas.draw_colored_polygon(_ellipse(c + Vector2(5 + look_x, 2) * s, 1.8 * s, 2.4 * s), _ink())


## Where a sleeper's head and body sit above the bed's floor point without a painted bed's points
## (the code bed, FurnitureArt, and beds painted at an angle).
const SLEEP_PILLOW := Vector2(0, -116)
const SLEEP_QUILT := Vector2(0, -78)
## How much of a painted front head (from the top) shows above the quilt: the rest — neck and
## collar — is under the turned-down quilt edge (2026-12-04).
const SLEEP_HEAD_SHOWN: float = 0.86
## Each sleeper's head lies slightly tilted on the pillow (degrees, + clockwise; presentation only).
const SLEEP_TILT: Dictionary = {"father": -6.0, "mother": 7.0, "grandma": 5.0, "grandpa": -8.0, "son": 9.0, "daughter": -7.0}
## A touch of shade on a sleeping face, so it sits in the bed rather than on top of it.
const SLEEP_HEAD_TINT := Color(0.9, 0.9, 0.94)

## npc id -> painted sleeping head ({} when there is none), loaded once ([method sleep_head]).
static var _sleep_heads: Dictionary = {}


## The painted front-view head of [param npc_id]'s character rig for lying in bed: {"texture",
## "region" (the part of the texture shown above the quilt), "neck_x" (texture px), "px_per_m"};
## {} without a rig or head texture (the code head is drawn instead). Cached per id.
static func sleep_head(npc_id: String) -> Dictionary:
	if not _sleep_heads.has(npc_id):
		var rig: CharacterRig = CharacterRig.load_for(npc_id)
		_sleep_heads[npc_id] = sleep_head_of(rig) if rig != null else {}
	return _sleep_heads[npc_id]


## [method sleep_head] for [param rig]: its "front" view's "head" part, cropped to the top
## [constant SLEEP_HEAD_SHOWN] of the texture; {} when the view, part or texture is missing.
static func sleep_head_of(rig: CharacterRig) -> Dictionary:
	if rig == null or not rig.views.has("front"):
		return {}
	var front: Dictionary = rig.views["front"]
	var part: Dictionary = front.get("parts", {}).get("head", {})
	var path: String = String(part.get("texture", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return {}
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return {}
	var size: Vector2 = tex.get_size()
	var neck_x: float = float(part.get("pivot", [0.0, 0.0])[0]) - float(part.get("origin", [0.0, 0.0])[0])
	return {"texture": tex, "region": Rect2(0, 0, size.x, roundf(size.y * SLEEP_HEAD_SHOWN)),
		"neck_x": clampf(neck_x, 0.0, size.x), "px_per_m": float(front.get("px_per_m", 227.0))}


## Lying in bed: [param foot] is the sleeper's place on the bed's floor point; the head rests on the
## pillow and the body is a bump under the blanket, at [param bed]'s "pillow" and "quilt" points
## (2026-12-04: beds painted from the foot end) or the code bed's offsets. On a painted bed
## (points given) the sleeper is their own painted head, tilted on the pillow with the neck under
## the quilt edge, over a soft shaded bump that lets the painted quilt show through; without points
## (or without a painted head) the old code figure.
static func _draw_sleeping(canvas: CanvasItem, npc_id: String, foot: Vector2, s: float, look: Dictionary, bed: Dictionary = {}) -> void:
	var at: Vector2 = foot + Vector2(bed.get("pillow", SLEEP_PILLOW)) * s
	var head: Dictionary = sleep_head(npc_id) if bed.has("pillow") else {}
	if head.is_empty():
		_draw_sleeping_code(canvas, foot, at, s, look, bed)
		return
	var quilt: Vector2 = foot + Vector2(bed.get("quilt", SLEEP_QUILT)) * s
	_quilt_bump(canvas, quilt, 15.0 * float(look["width"]) * s, 10.0 * float(look["height"]) * s)
	var k: float = RoomGeometry.ART_PX_PER_M * s / float(head["px_per_m"])
	var region: Rect2 = head["region"]
	var chin: Vector2 = at + Vector2(0, region.size.y * k * 0.5)
	canvas.draw_set_transform(chin, deg_to_rad(float(SLEEP_TILT.get(npc_id, 0.0))), Vector2(k, k))
	canvas.draw_texture_rect_region(head["texture"], Rect2(-float(head["neck_x"]), -region.size.y, region.size.x, region.size.y),
		region, SLEEP_HEAD_TINT)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_quilt_edge(canvas, chin, maxf(region.size.x * k * 0.75, 14.0 * s), s)
	canvas.draw_string(ThemeDB.fallback_font, at + Vector2(14, -16) * s, "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * s), Color(1, 1, 1, 0.8))


## The code sleeper (before painted heads): a round head and a flat body oval.
static func _draw_sleeping_code(canvas: CanvasItem, foot: Vector2, at: Vector2, s: float, look: Dictionary, bed: Dictionary) -> void:
	var bump := _ellipse(foot + Vector2(bed.get("quilt", SLEEP_QUILT)) * s, 30 * s, 22 * s)
	_body_fill(canvas, bump, Color(look["body"]).darkened(0.25))
	_outline(canvas, bump)
	var head := _ellipse(at, 12 * s, 10 * s)
	_body_fill(canvas, head, _skin())
	_outline(canvas, head)
	canvas.draw_colored_polygon(_ellipse(at + Vector2(0, -7) * s, 12 * s, 6 * s), look["hair"])
	canvas.draw_string(ThemeDB.fallback_font, at + Vector2(14, -16) * s, "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * s), Color(1, 1, 1, 0.8))


## A body under the painted quilt at [param c] (radii [param rx], [param ry]): no fill of its own —
## layered translucent shade, darker toward the lower edge, a lighter band across the top where
## the quilt catches the light, and a faint contour along the lower curve.
static func _quilt_bump(canvas: CanvasItem, c: Vector2, rx: float, ry: float) -> void:
	var shade := Color(_ink(), 0.07)
	for i: int in 3:
		var f: float = 1.0 - 0.15 * float(i)
		canvas.draw_colored_polygon(_ellipse(c + Vector2(0, ry * 0.25 * float(i)), rx * f, ry * f, 24), shade)
	var light := Color(1.0, 0.97, 0.9, 0.06)
	for i: int in 3:
		var f: float = 1.0 - 0.25 * float(i)
		canvas.draw_colored_polygon(_ellipse(c + Vector2(0, -ry * 0.4), rx * 0.8 * f, ry * 0.4 * f, 20), light)
	canvas.draw_polyline(_arc(c, rx, ry, 0.1, PI - 0.1), Color(_ink(), 0.28), maxf(1.0, ry * 0.12), true)


## The quilt's turned-down edge across the sleeper's neck at [param chin], [param half_w] each side:
## a soft fold shadow just below a light rim, both translucent so the painted quilt shows through.
static func _quilt_edge(canvas: CanvasItem, chin: Vector2, half_w: float, s: float) -> void:
	var rim: PackedVector2Array = _arc(chin + Vector2(0, -2.0 * s), half_w, 3.0 * s, 0.15, PI - 0.15)
	canvas.draw_polyline(rim, Color(1.0, 0.97, 0.9, 0.55), 3.0 * s, true)
	var fold: PackedVector2Array = _arc(chin + Vector2(0, 0.5 * s), half_w * 0.95, 3.0 * s, 0.2, PI - 0.2)
	canvas.draw_polyline(fold, Color(_ink(), 0.3), 1.6 * s, true)


## Points on the ellipse at [param c] from angle [param a0] to [param a1] (radians, y down: 0..PI is the lower half).
static func _arc(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int = 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in n + 1:
		var a: float = lerpf(a0, a1, float(i) / float(n))
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _draw_tricycle(canvas: CanvasItem, foot: Vector2, s: float, phase: float) -> void:
	for wheel: Vector2 in [Vector2(-22, -10), Vector2(24, -14)]:
		var r: float = (10.0 if wheel.x < 0 else 14.0) * s
		canvas.draw_arc(foot + wheel * s, r, 0, TAU, 16, _ink(), 3.0 * s)
		canvas.draw_line(foot + wheel * s, foot + wheel * s + Vector2(cos(phase), sin(phase)) * r, _ink(), 1.5 * s)
	canvas.draw_line(foot + Vector2(-22, -10) * s, foot + Vector2(24, -14) * s, Color("c0392b"), 4.0 * s)
	canvas.draw_line(foot + Vector2(18, -14) * s, foot + Vector2(20, -46) * s, Color("c0392b"), 3.0 * s)


## The ghost: a floating sheet with dark eyes. Its node position is the floor point below it.
static func draw_ghost(canvas: CanvasItem, foot: Vector2, s: float, time: float, over_floor: bool) -> void:
	var bob: float = sin(time * 3.0) * 5.0
	if over_floor:
		_shadow(canvas, foot, (24.0 - bob) * s, 7 * s)
	var head := foot + Vector2(0, -72 + bob) * s
	var body := PackedVector2Array()
	for i: int in 13:
		var a: float = PI + PI * float(i) / 12.0
		body.append(head + Vector2(cos(a), sin(a)) * 26.0 * s)
	body.append(foot + Vector2(30, -26 + bob) * s)
	for i: int in 9:
		var x: float = 30.0 - 60.0 * float(i) / 8.0
		var y: float = -18.0 + bob + (6.0 if i % 2 == 0 else -4.0) + sin(time * 4.0 + float(i)) * 2.0
		body.append(foot + Vector2(x, y) * s)
	body.append(foot + Vector2(-30, -26 + bob) * s)
	var eyes := Color(0.16, 0.18, 0.32)
	if storybook:
		# Ghost cyan, a faint supernatural glow, a soft dusk-blue contour.
		eyes = Palette.SB_CHARCOAL
		Ink.glow(canvas, head + Vector2(0, 26) * s, Vector2(46, 56) * s, Color(Palette.SB_GHOST, 0.35), 5)
		Ink.fill(canvas, body, Color(Palette.SB_GHOST, 0.9), 7.0, 0.12)
		Ink.outline(canvas, body, Ink.Tier.CHARACTER, 7.0, Palette.SB_DUSK_BLUE)
	else:
		canvas.draw_colored_polygon(body, Color(0.93, 0.96, 1.0, 0.84))
		var closed: PackedVector2Array = body.duplicate()
		closed.append(body[0])
		canvas.draw_polyline(closed, Color(0.16, 0.18, 0.32, 0.9), 2.5, true)
	canvas.draw_colored_polygon(_ellipse(head + Vector2(-9, 2) * s, 4.5 * s, 6.5 * s), eyes)
	canvas.draw_colored_polygon(_ellipse(head + Vector2(9, 2) * s, 4.5 * s, 6.5 * s), eyes)
	canvas.draw_colored_polygon(_ellipse(head + Vector2(0, 17) * s, 3.5 * s, 4.5 * s), eyes)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _outline(canvas: CanvasItem, poly: PackedVector2Array) -> void:
	if storybook:
		Ink.outline(canvas, poly, Ink.Tier.CHARACTER, Ink.seed_at(poly[0]))
		return
	var closed: PackedVector2Array = poly.duplicate()
	closed.append(poly[0])
	canvas.draw_polyline(closed, _ink(), OUTLINE, true)


static func _ink() -> Color:
	return Palette.SB_CONTOUR if storybook else Palette.INK


static func _skin() -> Color:
	return Palette.SB_SKIN if storybook else SKIN


static func _body_fill(canvas: CanvasItem, poly: PackedVector2Array, color: Color) -> void:
	if storybook:
		Ink.fill(canvas, poly, color, Ink.seed_at(poly[0]), 0.16)
	else:
		canvas.draw_colored_polygon(poly, color)


## A soft contact shadow; in storybook rooms it stretches (longer when the room is haunted).
static func _shadow(canvas: CanvasItem, foot: Vector2, rx: float, ry: float) -> void:
	if storybook:
		var stretch: float = maxf(1.0, shadow_stretch)
		canvas.draw_colored_polygon(_ellipse(foot + Vector2(rx * (stretch - 1.0) * 0.6, 0), rx * stretch, ry), Palette.SB_SHADOW)
	else:
		canvas.draw_colored_polygon(_ellipse(foot, rx, ry), Palette.SHADOW)
