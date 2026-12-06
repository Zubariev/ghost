## The painted yard above the roots screen's soil (2026-12-06, user request: "remove the
## code-generated tree with art already existing, also the background with the fence"): the back
## yard's own tree with the hollow and its fence wall, so the screen reads as the yard cut open.
## Presentation only; the roots still grow from [method RootsLayout.trunk_foot].
## Config: the [code]tree[/code] and [code]backdrop[/code] objects of
## [code]assets/data/crafting/roots_art.json[/code]; every field is optional (defaults below).
## [br]- [code]tree: {sprite, anchor [u, v], scale, offset [x, y], flip}[/code]: the image point
##   [code]anchor[/code] (0..1; where the trunk meets the ground, above the painted root flare) sits
##   on the trunk foot + [code]offset[/code]; the picture is cut at that row, so its painted roots
##   never show over the soil.
## [br]- [code]backdrop: {sprite, band [x, y, w, h]}[/code]: the image band (px) scaled to the strip's
##   height and tiled across its width.
## A missing picture leaves the screen's code-drawn tree / sky and fence ([RootsScreen]).
class_name RootsScene
extends RefCounted

## The back yard's tree (visual_style.json [code]back_yard/crafting_tree[/code]).
const TREE_SPRITE: String = "res://assets/art/props/back_yard/crafting_tree_v2.png"
## Where the trunk meets the ground in that picture: trunk centre, the row just above the root flare.
const TREE_ANCHOR := Vector2(0.496, 0.824)
## Drawn size: the hollow sits whole above the 150 px ground line, the crown is cut by the screen top.
const TREE_SCALE: float = 0.85
## The back yard's back wall (sky, trees, picket fence).
const BACKDROP_SPRITE: String = "res://assets/art/surfaces/wall_back_yard_fence.png"
## The band of the fence picture shown: the dusk sky, the picket tops, the top rail and the planks
## below it (the ivy-hung lower half is left out: at 150 px the pickets would be too small to read).
const BACKDROP_BAND := Rect2(0, 0, 512, 300)


## The tree's settings from [param config] (roots_art.json), defaults filled in.
static func tree_info(config: Dictionary) -> Dictionary:
	var raw: Dictionary = config.get("tree", {})
	return {
		"sprite": String(raw.get("sprite", TREE_SPRITE)),
		"anchor": _vec(raw.get("anchor", null), TREE_ANCHOR),
		"scale": float(raw.get("scale", TREE_SCALE)),
		"offset": _vec(raw.get("offset", null), Vector2.ZERO),
		"flip": bool(raw.get("flip", false)),
	}


## The backdrop's settings from [param config] (roots_art.json), defaults filled in.
static func backdrop_info(config: Dictionary) -> Dictionary:
	var raw: Dictionary = config.get("backdrop", {})
	var band: Rect2 = BACKDROP_BAND
	if raw.get("band", null) is Array and (raw["band"] as Array).size() == 4:
		var b: Array = raw["band"]
		band = Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))
	return {"sprite": String(raw.get("sprite", BACKDROP_SPRITE)), "band": band}


## How to draw the tree of [param info] ([method tree_info]) whose picture is [param image_size]
## px, its trunk on [param foot]: [code]{xf, region}[/code], the drawing transform and the part of
## the picture to draw at [code]-anchor px[/code] (cut at the anchor row).
static func tree_placement(info: Dictionary, image_size: Vector2, foot: Vector2) -> Dictionary:
	var anchor: Vector2 = info["anchor"]
	var s: float = info["scale"]
	var xf := Transform2D(0.0, Vector2(-s if bool(info["flip"]) else s, s), 0.0, foot + Vector2(info["offset"]))
	var pivot := Vector2(anchor.x * image_size.x, anchor.y * image_size.y)
	return {"xf": xf, "region": Rect2(Vector2.ZERO, Vector2(image_size.x, pivot.y)), "at": -pivot}


## The backdrop tiles across a [param width] × [param height] strip: each a screen rect for the band.
static func backdrop_tiles(info: Dictionary, width: float, height: float) -> Array[Rect2]:
	var band: Rect2 = info["band"]
	var out: Array[Rect2] = []
	if band.size.x <= 0.0 or band.size.y <= 0.0 or height <= 0.0:
		return out
	var tile_w: float = band.size.x * height / band.size.y
	var x: float = 0.0
	while x < width:
		out.append(Rect2(x, 0.0, tile_w, height))
		x += tile_w
	return out


## roots_art.json, or empty when it is missing (every default applies).
static func load_config() -> Dictionary:
	return JsonData.read(RootsArt.CONFIG_PATH) if FileAccess.file_exists(RootsArt.CONFIG_PATH) else {}


static func _vec(v: Variant, fallback: Vector2) -> Vector2:
	if v is Array and (v as Array).size() == 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback
