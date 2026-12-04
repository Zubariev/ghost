## Which look each room and prop uses, so code-drawn placeholders can be swapped for painted
## sprites without touching gameplay (Whimsical Gothic Storybook art direction, 2026-11-15).
## Config: `assets/art/visual_style.json`.
##
## [br]- [code]storybook_rooms[/code]: rooms drawn in the storybook style (the rest keep the
##   original placeholder look until they are restyled).
## [br]- [code]sprites[/code]: per furniture kind (or [code]kind:variant[/code], or room-scoped
##   [code]room/kind[/code] / [code]room/kind:variant[/code], which win in that room), a painted
##   image to draw instead of the code-drawn shape, optionally one per visual state, with its
##   anchor (the point that sits on the piece's floor position) and scale. An empty or
##   missing file falls back to the code drawing.
##
## Gameplay never reads this: walking footprints, sight blockers, hiding spots and
## interaction ranges stay in `assets/data/` and do not depend on any image's size.
##
## [codeblock]
## var visuals := PropVisuals.new(JsonData.read(PropVisuals.STYLE_PATH))
## var tex: Texture2D = visuals.texture_for("armchair", "", &"free")   # null = draw in code
## [/codeblock]
class_name PropVisuals
extends RefCounted

const STYLE_PATH: String = "res://assets/art/visual_style.json"

var _storybook_rooms: Array = []
var _sprites: Dictionary = {}
var _night_lights: Dictionary = {}
## Room wear numbers (art Phase 2): see visual_style.json "_wear".
var _wear: Dictionary = {}
## room id -> side-wall portraits (art Phase 1): [{wall, v: [from, to], h: [from, to], variant}]
var _wall_portraits: Dictionary = {}
## room id -> its stairwell going down (2026-12-04, [StairWell]): {kind, size_m, sprite?}
var _stair_wells: Dictionary = {}
## A window's opening and closing ([WindowSwing]): visual_style.json "window_swing".
var _window_swing: Dictionary = {}
## Loads a texture by path; injectable for tests. Default: ResourceLoader when the file exists.
var _loader: Callable
var _cache: Dictionary = {}


func _init(config: Dictionary, loader: Callable = Callable()) -> void:
	_storybook_rooms = config.get("storybook_rooms", [])
	_sprites = config.get("sprites", {})
	_wall_portraits = config.get("wall_portraits", {})
	_wear = config.get("wear", {})
	_night_lights = config.get("night_lights", {})
	_stair_wells = config.get("stair_wells", {})
	_window_swing = config.get("window_swing", {})
	_loader = loader if loader.is_valid() else _load_texture


## The night-light mask of a prop kind (sprint 003, S3-A1: the oak's lantern), from visual_style.json
## "night_lights" (kind → path; made by tools/art/light_mask.gd from the prop's sprite, same size), or null.
func night_light(kind: String) -> Texture2D:
	var path: String = String(_night_lights.get(kind, ""))
	return null if path.is_empty() else _loader.call(path) as Texture2D


## True when [param room_id] is drawn in the storybook style.
func is_storybook(room_id: String) -> bool:
	return _storybook_rooms.has(room_id)


## The room-wear numbers ([RoomWear] and the room view), from visual_style.json "wear".
func wear_config() -> Dictionary:
	return _wear


## The window swing's numbers ([WindowSwing]), from visual_style.json "window_swing".
func window_swing_config() -> Dictionary:
	return _window_swing


## Framed portraits hung on the side walls of [param room_id] (art config only: never furniture,
## never an obstacle). Each: wall "left"/"right", v [from, to] along the wall (0 back .. 1 front),
## h [from, to] up the wall (0 floor .. 1 top), variant.
func wall_portraits(room_id: String) -> Array:
	return _wall_portraits.get(room_id, [])


## The stairwell of [param room_id] (user decision 2026-12-04: a floor opening drawn under people,
## the staircase sprite as its railing; [StairWell]): {kind, size_m: Vector2, color (the flat hole
## until the well is painted)}, empty when the room has
## none. Its people are cut at the opening's front edge whether or not the well image exists yet.
func stair_well(room_id: String) -> Dictionary:
	var well: Dictionary = _stair_wells.get(room_id, {})
	if well.is_empty():
		return {}
	var size: Array = well.get("size_m", [1.0, 1.0])
	return {"kind": String(well.get("kind", "stairs")), "size_m": Vector2(float(size[0]), float(size[1])),
		"color": Color(String(well.get("color", "000000"))), "cut_height_m": float(well.get("cut_height_m", 0.0))}


## The painted well (the opening and its top treads, painted straight from above as a floor
## texture) of [param room_id], or null: no well, or not painted yet ([code]tools/art/props.py[/code] adds its "sprite" once the image exists).
func stair_well_texture(room_id: String) -> Texture2D:
	var path: String = String((_stair_wells.get(room_id, {}) as Dictionary).get("sprite", ""))
	if path.is_empty():
		return null
	if not _cache.has(path):
		_cache[path] = _loader.call(path)
	return _cache[path]


## The image path for a prop: the state's own image if given, else the prop's image; "" when
## it is drawn in code. [param variant] picks "kind:variant" entries first.
func sprite_path(kind: String, variant: String, state: StringName, room: String = "") -> String:
	var entry: Dictionary = _entry(kind, variant, room)
	if entry.is_empty():
		return ""
	var by_state: Dictionary = entry.get("states", {})
	var path: String = String(by_state.get(String(state), ""))
	return path if not path.is_empty() else String(entry.get("sprite", ""))


## The painted image for a prop, or null when it is drawn in code (no entry, or the file is
## missing).
func texture_for(kind: String, variant: String, state: StringName, room: String = "") -> Texture2D:
	var path: String = sprite_path(kind, variant, state, room)
	if path.is_empty():
		return null
	if not _cache.has(path):
		_cache[path] = _loader.call(path)
	return _cache[path]


## Anchor of the prop's image (0..1 of its size) that sits on the floor position; default
## bottom centre.
func anchor(kind: String, variant: String, room: String = "") -> Vector2:
	var a: Array = _entry(kind, variant, room).get("anchor", [0.5, 1.0])
	return Vector2(float(a[0]), float(a[1]))


## Where the code-drawn animation of a painted prop sits (art Phase 3): the offset in screen
## px at depth 1 from the prop's floor point; e.g. the fire inside a painted fireplace's firebox.
func effects_offset(kind: String, variant: String, room: String = "") -> Vector2:
	var o: Array = (_entry(kind, variant, room).get("effects", {}) as Dictionary).get("offset", [0, 0])
	return Vector2(float(o[0]), float(o[1]))


## Scale of the code-drawn animation of a painted prop (1 = as in the code drawing).
func effects_scale(kind: String, variant: String, room: String = "") -> float:
	return float((_entry(kind, variant, room).get("effects", {}) as Dictionary).get("scale", 1.0))


## The painted layer drawn at the effects point while the prop is in [param state] (e.g. the
## burning logs and flames of a painted fireplace), replacing the code-drawn shapes of that
## state: {texture, anchor, scale, flicker}; empty when there is none or its file is missing.
func effect_layer(kind: String, variant: String, state: StringName, room: String = "") -> Dictionary:
	var effects: Dictionary = _entry(kind, variant, room).get("effects", {})
	var layer: Dictionary = (effects.get("states", {}) as Dictionary).get(String(state), {})
	var path: String = String(layer.get("sprite", ""))
	if path.is_empty():
		return {}
	if not _cache.has(path):
		_cache[path] = _loader.call(path)
	var tex: Texture2D = _cache[path]
	if tex == null:
		return {}
	var a: Array = layer.get("anchor", [0.5, 1.0])
	return {"texture": tex, "anchor": Vector2(float(a[0]), float(a[1])),
		"scale": float(layer.get("scale", 1.0)), "flicker": float(layer.get("flicker", 0.0))}


## Named points of a painted prop where the code draws its moving parts (2026-11-20: a clock's
## "dial" and "pendulum" pivot, a stove's "fire", a computer's "screen"): screen px at depth 1
## from the prop's floor point, from [code]effects.points[/code]. Empty when it has none.
func effect_points(kind: String, variant: String, room: String = "") -> Dictionary:
	var out: Dictionary = {}
	var points: Dictionary = (_entry(kind, variant, room).get("effects", {}) as Dictionary).get("points", {})
	for name: String in points:
		var p: Array = points[name]
		out[name] = Vector2(float(p[0]), float(p[1]))
	return out


## The glass mask of a painted window in [param state] (2026-11-20): an image the size of the
## window's own, opaque where its panes are; the code fills it with the sky behind the painting
## ([code]glass[/code]: {state: path}). Null when the prop has none.
func glass_mask(kind: String, variant: String, state: StringName, room: String = "") -> Texture2D:
	var by_state: Dictionary = _entry(kind, variant, room).get("glass", {})
	var path: String = String(by_state.get(String(state), ""))
	if path.is_empty():
		return null
	if not _cache.has(path):
		_cache[path] = _loader.call(path)
	return _cache[path]


## Where the prop's painted image is drawn on screen, foot at [param foot], depth scale
## [param depth]; empty Rect2 when it has no image.
func sprite_rect(kind: String, variant: String, state: StringName, foot: Vector2, depth: float, room: String = "") -> Rect2:
	var tex: Texture2D = texture_for(kind, variant, state, room)
	if tex == null:
		return Rect2()
	var size: Vector2 = tex.get_size() * scale(kind, variant, room) * depth
	return Rect2(foot - anchor(kind, variant, room) * size, size)


## Image scale at the front of the room (depth scaling is applied on top).
func scale(kind: String, variant: String, room: String = "") -> float:
	return float(_entry(kind, variant, room).get("scale", 1.0))


## Draws the painted image of a prop with its foot at [param foot] and depth scale
## [param depth]; [param highlighted] adds the interaction halo. False when there is no image.
## [param flip] mirrors the painting left to right about its foot (a chair turned the other way,
## 2026-11-20: furniture.json "flip").
func draw_sprite(canvas: CanvasItem, kind: String, variant: String, state: StringName, foot: Vector2, depth: float, highlighted: bool,
		room: String = "", flip: bool = false) -> bool:
	var tex: Texture2D = texture_for(kind, variant, state, room)
	if tex == null:
		return false
	var rect: Rect2 = sprite_rect(kind, variant, state, foot, depth, room)
	if flip:
		rect.position.x = 2.0 * foot.x - rect.end.x
	if highlighted:
		Ink.glow(canvas, rect.get_center(), rect.size * 0.62, Color(Palette.SB_HIGHLIGHT, 0.5))
	if flip:
		canvas.draw_set_transform(Vector2(2.0 * rect.get_center().x, 0.0), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect(tex, rect, false)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		canvas.draw_texture_rect(tex, rect, false)
	return true


## The most specific entry: "room/kind:variant", "room/kind", "kind:variant", then "kind"
## (room-scoped keys, user decision 2026-11-15: a shared kind such as a window or floor lamp can
## look different in each room).
func _entry(kind: String, variant: String, room: String = "") -> Dictionary:
	var keys: Array[String] = []
	if not room.is_empty():
		if not variant.is_empty():
			keys.append(room + "/" + kind + ":" + variant)
		keys.append(room + "/" + kind)
	if not variant.is_empty():
		keys.append(kind + ":" + variant)
	keys.append(kind)
	for key: String in keys:
		if _sprites.has(key):
			return _sprites[key]
	return {}


static func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("PropVisuals: missing sprite %s; drawing in code" % path)
		return null
	return load(path) as Texture2D
