## Icons for collectable items (loot grid, slot bar, hollow, journal), in the storybook style.
## An icon key from loot.json picks the art: the painted image [code]assets/art/items/<key>.png[/code]
## when it exists (sprint 002, P6, task S2-07), otherwise the code drawing below; unknown keys get a
## plain token. Item definitions never change for art: a new painting is a file, nothing else.
class_name ItemArt
extends RefCounted

const PAINTED_DIR: String = "res://assets/art/items/"
## Icon keys with a code drawing (the fallback for every item without a painting).
const CODE_ICONS: Array[String] = ["dust", "cobweb", "candle", "nail", "thread", "key", "letter", "page", "photo",
	"horse", "map", "bone", "feather", "ectoplasm", "ink", "fly", "nest", "elixir_energy", "elixir_speed", "monocle", "curse"]

## icon key -> Texture2D or null (looked up once per run).
static var _painted: Dictionary = {}


## Draws icon [param icon] centred at [param c], fitting a square of [param size] px.
static func draw(canvas: CanvasItem, icon: String, c: Vector2, size: float) -> void:
	var texture: Texture2D = painted(icon)
	if texture != null:
		canvas.draw_texture_rect(texture, fit_rect(texture.get_size(), c, size), false)
		return
	var s: float = size / 40.0
	match icon:
		"dust":
			for p: Vector2 in [Vector2(-7, 3), Vector2(4, -2), Vector2(8, 7), Vector2(-2, -8)]:
				canvas.draw_colored_polygon(Ink.ellipse(c + p * s, 6 * s, 5 * s, 12), Color(Palette.SB_ASH, 0.8))
		"cobweb":
			for k: int in 6:
				var a: float = TAU * float(k) / 6.0
				canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * 15 * s, Palette.SB_CREAM, 1.2, true)
			for r: float in [5.0, 10.0, 15.0]:
				canvas.draw_arc(c, r * s, 0, TAU, 12, Color(Palette.SB_CREAM, 0.8), 1.0, true)
		"candle":
			var body := StorybookArt._rect(c.x - 5 * s, c.y - 4 * s, c.x + 5 * s, c.y + 14 * s)
			Ink.shape(canvas, body, Palette.SB_CREAM, Ink.Tier.INTERACTIVE, 1.0)
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(0, -10) * s, 3 * s, 5 * s, 10), Palette.SB_CANDLELIGHT)
		"nail":
			canvas.draw_line(c + Vector2(-10, 10) * s, c + Vector2(9, -9) * s, Palette.SB_TERRACOTTA.darkened(0.3), 3.0 * s, true)
			canvas.draw_line(c + Vector2(5, -13) * s, c + Vector2(13, -5) * s, Palette.SB_BROWN_GREY, 4.0 * s, true)
		"thread":
			var pts := PackedVector2Array()
			for i: int in 14:
				var t: float = float(i) / 13.0
				pts.append(c + Vector2(lerpf(-14, 14, t), sin(t * 9.0) * 6) * s)
			canvas.draw_polyline(pts, Palette.SB_ROSE, 2.5 * s, true)
		"key":
			canvas.draw_arc(c + Vector2(-8, 0) * s, 6 * s, 0, TAU, 14, Palette.SB_GOLD, 3.0 * s, true)
			canvas.draw_line(c + Vector2(-2, 0) * s, c + Vector2(14, 0) * s, Palette.SB_GOLD, 3.0 * s, true)
			canvas.draw_line(c + Vector2(10, 0) * s, c + Vector2(10, 5) * s, Palette.SB_GOLD, 3.0 * s, true)
			canvas.draw_line(c + Vector2(14, 0) * s, c + Vector2(14, 6) * s, Palette.SB_GOLD, 3.0 * s, true)
		"letter", "page":
			var sheet := PackedVector2Array([c + Vector2(-11, -14) * s, c + Vector2(11, -13) * s, c + Vector2(12, 14) * s, c + Vector2(-12, 13) * s])
			Ink.shape(canvas, sheet, Palette.SB_CREAM, Ink.Tier.INTERACTIVE, 2.0)
			for k: int in 4:
				var y: float = (-7.0 + 6.0 * float(k)) * s
				canvas.draw_line(c + Vector2(-7 * s, y), c + Vector2(7 * s - (4.0 * s if k == 3 else 0.0), y), Color(Palette.SB_BROWN_GREY, 0.7), 1.2, true)
			if icon == "letter":
				canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(6, 9) * s, 3.5 * s, 3.5 * s, 10), Palette.SB_TERRACOTTA)
		"photo":
			Ink.shape(canvas, StorybookArt._rect(c.x - 13 * s, c.y - 11 * s, c.x + 13 * s, c.y + 11 * s), Palette.SB_GOLD, Ink.Tier.INTERACTIVE, 3.0)
			canvas.draw_rect(Rect2(c - Vector2(9, 7) * s, Vector2(18, 14) * s), Palette.SB_BROWN_GREY.lightened(0.3))
			for x: float in [-5.0, 0.0, 5.0]:
				canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(x, -1) * s, 2 * s, 2 * s, 8), Palette.SB_CHARCOAL)
		"horse":
			var horse := PackedVector2Array([c + Vector2(-12, 8) * s, c + Vector2(-10, -2) * s, c + Vector2(4, -2) * s, c + Vector2(8, -12) * s,
				c + Vector2(14, -10) * s, c + Vector2(12, -6) * s, c + Vector2(10, 8) * s, c + Vector2(6, 8) * s, c + Vector2(5, 2) * s,
				c + Vector2(-6, 2) * s, c + Vector2(-7, 8) * s])
			Ink.shape(canvas, horse, Palette.SB_WALNUT_LIGHT, Ink.Tier.INTERACTIVE, 4.0)
		"map":
			# A folded house plan: parchment, fold lines, rooms in pencil.
			var sheet := PackedVector2Array([c + Vector2(-14, -11) * s, c + Vector2(14, -12) * s, c + Vector2(13, 11) * s, c + Vector2(-13, 12) * s])
			Ink.shape(canvas, sheet, Palette.SB_CREAM.darkened(0.08), Ink.Tier.INTERACTIVE, 2.0)
			for x: float in [-4.5, 4.5]:
				canvas.draw_line(c + Vector2(x, -11) * s, c + Vector2(x, 11) * s, Color(Palette.SB_BROWN_GREY, 0.35), 1.0, true)
			canvas.draw_rect(Rect2(c + Vector2(-9, -6) * s, Vector2(10, 7) * s), Color(Palette.SB_CHARCOAL, 0.75), false, 1.2)
			canvas.draw_rect(Rect2(c + Vector2(1, -6) * s, Vector2(8, 12) * s), Color(Palette.SB_CHARCOAL, 0.75), false, 1.2)
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(-5, 4) * s, 2 * s, 2 * s, 8), Palette.SB_TERRACOTTA)
		# Sprint 001 (2026-11-26): crafting materials, spider nest, elixirs, monocle.
		"bone":
			canvas.draw_line(c + Vector2(-9, 7) * s, c + Vector2(9, -7) * s, Palette.SB_CREAM, 4.5 * s, true)
			for end: Vector2 in [Vector2(-10, 8), Vector2(10, -8)]:
				for side: Vector2 in [Vector2(-2.5, -2.5), Vector2(2.5, 2.5)]:
					canvas.draw_colored_polygon(Ink.ellipse(c + (end + side) * s, 3.5 * s, 3.5 * s, 10), Palette.SB_CREAM)
		"feather":
			var vane := PackedVector2Array([c + Vector2(-11, 12) * s, c + Vector2(-6, -2) * s, c + Vector2(6, -13) * s,
				c + Vector2(9, -9) * s, c + Vector2(2, 4) * s])
			Ink.shape(canvas, vane, Palette.SB_CREAM.darkened(0.1), Ink.Tier.INTERACTIVE, 5.0)
			canvas.draw_line(c + Vector2(-12, 13) * s, c + Vector2(8, -12) * s, Palette.SB_BROWN_GREY, 1.4, true)
		"ectoplasm":
			var blob := PackedVector2Array()
			for i: int in 16:
				var a: float = TAU * float(i) / 16.0
				blob.append(c + Vector2(cos(a), sin(a)) * (11.0 + 2.5 * sin(a * 3.0)) * s)
			canvas.draw_colored_polygon(blob, Color(Palette.SB_GHOST, 0.85))
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(-3, -4) * s, 3 * s, 2 * s, 8), Color(1, 1, 1, 0.6))
		"ink":
			Ink.shape(canvas, StorybookArt._rect(c.x - 8 * s, c.y - 4 * s, c.x + 8 * s, c.y + 12 * s), Palette.SB_CHARCOAL, Ink.Tier.INTERACTIVE, 6.0)
			canvas.draw_rect(Rect2(c + Vector2(-4, -10) * s, Vector2(8, 6) * s), Palette.SB_WALNUT)
			canvas.draw_line(c + Vector2(2, -6) * s, c + Vector2(13, -16) * s, Palette.SB_CREAM, 1.6 * s, true)
		"fly":
			for wing: float in [-1.0, 1.0]:
				canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(6 * wing, -6) * s, 6 * s, 3.5 * s, 10), Color(Palette.SB_CREAM, 0.6))
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(0, 2) * s, 5 * s, 8 * s, 12), Palette.SB_CHARCOAL)
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(0, -7) * s, 3.5 * s, 3 * s, 10), Palette.SB_CHARCOAL.lightened(0.15))
		"nest":
			for r: float in [13.0, 9.0, 5.0]:
				canvas.draw_arc(c + Vector2(0, 3) * s, r * s, PI * 0.05, PI * 0.95, 10, Palette.SB_CREAM.darkened(0.15), 1.4, true)
			for k: int in 5:
				var a: float = PI * (0.1 + 0.2 * float(k))
				canvas.draw_line(c + Vector2(0, 3) * s, c + Vector2(0, 3) * s + Vector2(cos(a), sin(a)) * 14 * s, Palette.SB_CREAM, 1.0, true)
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(0, -6) * s, 3 * s, 3 * s, 8), Palette.SB_CHARCOAL)
		"elixir_energy", "elixir_speed":
			var liquid: Color = Palette.SB_GHOST if icon == "elixir_energy" else Palette.SB_CANDLELIGHT
			Ink.shape(canvas, Ink.ellipse(c + Vector2(0, 5) * s, 10 * s, 9 * s, 18), Color(Palette.SB_CREAM, 0.35), Ink.Tier.INTERACTIVE, 7.0)
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(0, 8) * s, 8 * s, 5.5 * s, 16), liquid)
			canvas.draw_rect(Rect2(c + Vector2(-3, -11) * s, Vector2(6, 8) * s), Color(Palette.SB_CREAM, 0.5))
			canvas.draw_rect(Rect2(c + Vector2(-4, -14) * s, Vector2(8, 4) * s), Palette.SB_WALNUT)
			if icon == "elixir_speed":
				canvas.draw_line(c + Vector2(-2, 2) * s, c + Vector2(2, 7) * s, Palette.SB_WALNUT_DARK, 1.5, true)
				canvas.draw_line(c + Vector2(2, 7) * s, c + Vector2(-1, 8) * s, Palette.SB_WALNUT_DARK, 1.5, true)
				canvas.draw_line(c + Vector2(-1, 8) * s, c + Vector2(3, 13) * s, Palette.SB_WALNUT_DARK, 1.5, true)
		"monocle":
			canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(-3, -2) * s, 9 * s, 9 * s, 18), Color(Palette.SB_GHOST, 0.3))
			canvas.draw_arc(c + Vector2(-3, -2) * s, 9 * s, 0, TAU, 20, Palette.SB_GOLD, 3.0 * s, true)
			var chain := PackedVector2Array()
			for i: int in 8:
				var t: float = float(i) / 7.0
				chain.append(c + Vector2(lerpf(5, 13, t), lerpf(4, 14, t) + sin(t * PI) * 3.0) * s)
			canvas.draw_polyline(chain, Palette.SB_GOLD, 1.4, true)
		"curse":   # every curse (user decision 2026-12-05): a scrap of old paper with a sigil, code drawn
			_draw_curse_paper(canvas, c, s)
		_:
			canvas.draw_colored_polygon(Ink.ellipse(c, 9 * s, 9 * s, 14), Palette.SB_GOLD)


## The outline of the curse's paper scrap centred at [param c] (scale [param s] = size / 40): a
## slightly tilted sheet whose edges are torn (a fixed jag, no randomness: the icon never flickers).
static func curse_paper_outline(c: Vector2, s: float) -> PackedVector2Array:
	var corners: Array[Vector2] = [Vector2(-11, -14), Vector2(12, -12), Vector2(11, 14), Vector2(-12, 12)]
	var out := PackedVector2Array()
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var normal: Vector2 = (b - a).orthogonal().normalized()
		for k: int in 6:
			var t: float = float(k) / 6.0
			var tear: float = 1.4 * sin(float(side * 6 + k) * 2.7) if k > 0 else 0.0
			out.append(c + (a.lerp(b, t) + normal * tear) * s)
	return out


# The curse icon (user decision 2026-12-05, replaces the wax-seal placeholder): aged yellow-brown
# paper with torn edges and a scorched rim, a faint ink sigil, scrawled lines, a ghost-cyan glint.
static func _draw_curse_paper(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var sheet: PackedVector2Array = curse_paper_outline(c, s)
	canvas.draw_colored_polygon(sheet, Palette.SB_PARCHMENT.lerp(Palette.SB_CREAM, 0.45))
	var closed := sheet.duplicate()
	closed.append(sheet[0])
	canvas.draw_polyline(closed, Color(Palette.SB_WALNUT, 0.55), 2.2 * s, true)   # the aged, darkened rim
	canvas.draw_polyline(closed, Palette.SB_CONTOUR, 1.0, true)
	canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(5, 7) * s, 4 * s, 2.5 * s, 10), Color(Palette.SB_WALNUT, 0.22))   # a stain
	var ink := Color(Palette.SB_CONTOUR, 0.7)
	var o: Vector2 = c + Vector2(0, -3) * s
	canvas.draw_arc(o, 6.5 * s, 0, TAU, 20, ink, 1.2, true)   # the sigil: a ring, a triangle, a cross stroke
	for k: int in 3:
		var a: float = -PI * 0.5 + TAU * float(k) / 3.0
		var b: float = -PI * 0.5 + TAU * float(k + 1) / 3.0
		canvas.draw_line(o + Vector2(cos(a), sin(a)) * 6.5 * s, o + Vector2(cos(b), sin(b)) * 6.5 * s, ink, 1.1, true)
	canvas.draw_line(o + Vector2(0, -8.5) * s, o + Vector2(0, 8.5) * s, ink, 1.0, true)
	for k: int in 2:   # scrawled lines below it
		var y: float = (7.5 + 3.5 * float(k)) * s
		var line := PackedVector2Array()
		for i: int in 7:
			var t: float = float(i) / 6.0
			line.append(c + Vector2(lerpf(-8.0, 6.0 - 4.0 * float(k), t) * s, y + sin(t * 11.0 + float(k)) * 0.8 * s))
		canvas.draw_polyline(line, Color(Palette.SB_CONTOUR, 0.5), 1.0, true)
	canvas.draw_line(c + Vector2(7, -10) * s, c + Vector2(10, -7) * s, Color(Palette.SB_GHOST, 0.9), 1.6 * s, true)   # the glint
	canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(8.5, -8.5) * s, 1.4 * s, 1.4 * s, 8), Palette.SB_HIGHLIGHT)


## True when [param icon] has a code drawing.
static func has_code_drawing(icon: String) -> bool:
	return CODE_ICONS.has(icon)


static func painted_path(icon: String) -> String:
	return PAINTED_DIR + icon + ".png"


## The painted image for [param icon], or null when there is none.
static func painted(icon: String) -> Texture2D:
	if not _painted.has(icon):
		var path: String = painted_path(icon)
		_painted[icon] = load(path) as Texture2D if not icon.is_empty() and ResourceLoader.exists(path) else null
	return _painted[icon]


## A rectangle of [param image_size]'s shape, as large as fits a [param size] square centred at [param c].
static func fit_rect(image_size: Vector2, c: Vector2, size: float) -> Rect2:
	var scale: float = size / maxf(maxf(image_size.x, image_size.y), 1.0)
	var fitted: Vector2 = image_size * scale
	return Rect2(c - fitted * 0.5, fitted)
