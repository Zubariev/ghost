## Draws the attic spider from its [SpiderPose] (sprint 002, P4, task S2-05), and the hostile
## spider's web: the marked spot on the floor during the wind-up and the web in flight.
## The look (user approval 2026-12-04, art/concepts/props/spider/spider_design.png) hangs abdomen up
## from the code-drawn thread. It is animated as a cutout rig (user decision 2026-12-04, like the
## family's walks; AI frame sheets dropped): the painting cut into abdomen, cephalothorax, fangs,
## pedipalps and eight two-segment legs ([code]assets/art/characters/spider/rig.json[/code], built by
## tools/art/rig_build.py), its clips (idle, feed, telegraph, drop) picked and timed by
## [SpiderAnimator]. The rig's abdomen sits on the pose's body point, scaled so its head lies
## [constant SpiderPose.HEAD_OFFSET] × size below; the thread meets the rig's spinnerets and a hostile
## spider's eyes glow red where the rig carries them. Fallbacks: without the rig, the single painted
## sprite (still, placed the same way); without that, the spider drawn in code.
## Settings are data: [code]visual_style.json → spider[/code].
class_name SpiderArt
extends RefCounted

const LEG_WIDTH: float = 4.5
const INK_EXTRA: float = 2.5
const STYLE_PATH: String = "res://assets/art/visual_style.json"
## The web's wind-up length (web.telegraph_seconds) stretches the telegraph clip to match.
const SPIDER_DATA_PATH: String = "res://assets/data/ghost/spider.json"
const RIG_DIR: String = "res://assets/art/characters"
const VIEW: String = "front"

static var _cfg: Dictionary = {}
static var _cfg_loaded: bool = false
static var _textures: Dictionary = {}
static var _rig: CharacterRig = null
static var _points: Dictionary = {}
static var _rig_loaded: bool = false
static var _animator: SpiderAnimator = SpiderAnimator.new()


## Sets the spider's art settings (the [code]visual_style.json → spider[/code] entry); tests pass
## their own. Clears the loaded images, rig and animation.
static func configure(cfg: Dictionary) -> void:
	_cfg = cfg
	_cfg_loaded = true
	_forget()


## Forgets the set or loaded settings, images and rig: the next use reads [constant STYLE_PATH] again.
static func reset() -> void:
	_cfg = {}
	_cfg_loaded = false
	_forget()


static func _forget() -> void:
	_textures.clear()
	_rig = null
	_points = {}
	_rig_loaded = false
	_animator = SpiderAnimator.new()


## The spider's art settings, read from [constant STYLE_PATH] the first time when none were set
## (with the telegraph clip stretched to the web's wind-up from [constant SPIDER_DATA_PATH]).
static func config() -> Dictionary:
	if not _cfg_loaded:
		_cfg_loaded = true
		var style: Variant = JSON.parse_string(FileAccess.get_file_as_string(STYLE_PATH)) if FileAccess.file_exists(STYLE_PATH) else null
		_cfg = ((style as Dictionary).get("spider", {}) as Dictionary).duplicate(true) if style is Dictionary else {}
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPIDER_DATA_PATH)) if FileAccess.file_exists(SPIDER_DATA_PATH) else null
		var wind_up: float = float((data as Dictionary).get("web", {}).get("telegraph_seconds", 0.0)) if data is Dictionary else 0.0
		if wind_up > 0.0:
			var seconds: Dictionary = _cfg.get("clip_seconds", {})
			seconds["telegraph"] = wind_up
			_cfg["clip_seconds"] = seconds
	return _cfg


## The spider's cutout rig ("rig" in the settings names it under [constant RIG_DIR]), or null when
## it has none or it is missing (the sprite or the code spider draws then).
static func rig() -> CharacterRig:
	if not _rig_loaded:
		_rig_loaded = true
		var id: String = String(config().get("rig", ""))
		var path: String = "%s/%s/rig.json" % [RIG_DIR, id]
		if not id.is_empty() and FileAccess.file_exists(path):
			var data: Dictionary = JsonData.read(path)
			_rig = CharacterRig.new(data)
			_points = data.get("points", {})
	return _rig


## Uses rig [param r] with its named [param points] ({name: {part, at}}, as in rig.json) instead of
## loading one (tests; null forces the sprite fallback).
static func use_rig(r: CharacterRig, points: Dictionary) -> void:
	_rig = r
	_points = points
	_rig_loaded = true
	_animator = SpiderAnimator.new()


## The clip pose animation [param anim] plays ("hostile" → "idle" by default; "clip_for" in the data).
static func clip_name(anim: String) -> String:
	return SpiderAnimator.clip_name(anim, config())


## The still painted sprite (the fallback without the rig), or null when it does not load.
static func sprite() -> Texture2D:
	return _load(String(config().get("sprite", "")))


## Sprite point [param key] ("attach", "abdomen", "head") in the sprite's px.
static func point(key: String) -> Vector2:
	var v: Array = config().get(key, [0, 0])
	return Vector2(float(v[0]), float(v[1]))


## The sprite's painted eyes in its px.
static func eyes() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e: Array in config().get("eyes", []):
		out.append(Vector2(float(e[0]), float(e[1])))
	return out


## Where the sprite goes: its abdomen on the pose's body point, scaled so its head lies
## [constant SpiderPose.HEAD_OFFSET] × [param size] below at [param depth].
static func body_rect(pose: Dictionary, size: float, depth: float, foot: Vector2, tex_size: Vector2) -> Rect2:
	var abdomen_px: Vector2 = point("abdomen")
	var k: float = absf(SpiderPose.HEAD_OFFSET) * size * depth / maxf(1.0, abdomen_px.distance_to(point("head")))
	var abdomen: Vector2 = foot + Vector2(pose["body"]) * depth
	return Rect2(abdomen - abdomen_px * k, tex_size * k)


## A rig point ("attach", "abdomen", "head", "eye_l", "eye_r", "mouth") as painted: {part, at}.
static func rig_point(name: String) -> Dictionary:
	rig()
	var p: Dictionary = _points.get(name, {})
	var at: Array = p.get("at", [0, 0])
	return {"part": String(p.get("part", "")), "at": Vector2(float(at[0]), float(at[1]))}


## Where the rig is drawn for [param pose]: {foot (screen point for [method CharacterRig.draw]),
## s (its room scale), k (screen px per rig px)} — its painted abdomen on the pose's body point,
## its head [constant SpiderPose.HEAD_OFFSET] × [param size] × [param depth] below.
static func rig_place(r: CharacterRig, pose: Dictionary, size: float, depth: float, foot: Vector2) -> Dictionary:
	var abdomen: Vector2 = rig_point("abdomen")["at"]
	var k: float = absf(SpiderPose.HEAD_OFFSET) * size * depth / maxf(1.0, abdomen.distance_to(rig_point("head")["at"]))
	var f: Array = r.views[VIEW]["foot"]
	var body: Vector2 = foot + Vector2(pose["body"]) * depth
	return {"foot": body + (Vector2(float(f[0]), float(f[1])) - abdomen) * k, "s": k / r.screen_scale(VIEW, 1.0), "k": k}


## Screen point of rig point [param name] in rig pose [param rig_pose] at [param place] ([method rig_place]).
static func rig_screen(r: CharacterRig, rig_pose: Dictionary, name: String, place: Dictionary) -> Vector2:
	var p: Dictionary = rig_point(name)
	return r.point_on(VIEW, rig_pose, String(p["part"]), p["at"], place["foot"], float(place["s"]), false)


## The rig pose for [param pose] (its anim, t and drop) from the spider's animator.
static func rig_pose(r: CharacterRig, pose: Dictionary) -> Dictionary:
	return _animator.pose(r, String(pose.get("anim", "idle")), float(pose.get("t", 0.0)), float(pose.get("drop", 0.0)), config())


## The spider at floor point [param foot] and [param depth], in [param pose], scaled by [param size].
## [param hostile] lights its eyes red; [param highlighted] adds the ghost's target halo.
static func draw(canvas: CanvasItem, foot: Vector2, depth: float, pose: Dictionary, size: float, hostile: bool, highlighted: bool) -> void:
	var r: CharacterRig = rig()
	if r != null:
		_draw_rig(canvas, r, foot, depth, pose, size, hostile, highlighted)
		return
	var painted: Texture2D = sprite()
	if painted != null:
		_draw_painted(canvas, foot, depth, pose, size, hostile, highlighted, painted)
		return
	_draw_code(canvas, foot, depth, pose, size, hostile, highlighted)


static func _draw_rig(canvas: CanvasItem, r: CharacterRig, foot: Vector2, depth: float, pose: Dictionary, size: float,
		hostile: bool, highlighted: bool) -> void:
	var rp: Dictionary = rig_pose(r, pose)
	var place: Dictionary = rig_place(r, pose, size, depth, foot)
	var k: float = float(place["k"])
	canvas.draw_line(foot + Vector2(pose["thread_top"]) * depth, rig_screen(r, rp, "attach", place),
		Color(Palette.SB_CREAM, 0.7), 1.5, true)
	if highlighted:
		var halo: Array = config().get("halo_px", [395, 395])
		var centre: Vector2 = (rig_screen(r, rp, "abdomen", place) + rig_screen(r, rp, "head", place)) * 0.5
		Ink.glow(canvas, centre, Vector2(float(halo[0]), float(halo[1])) * k * 0.62, Color(Palette.SB_HIGHLIGHT, 0.5))
	r.draw(canvas, VIEW, rp, place["foot"], float(place["s"]), false)
	if hostile:
		_glow_eyes(canvas, [rig_screen(r, rp, "eye_l", place), rig_screen(r, rp, "eye_r", place)], float(config().get("eye_radius", 7.0)) * k)


static func _draw_painted(canvas: CanvasItem, foot: Vector2, depth: float, pose: Dictionary, size: float, hostile: bool,
		highlighted: bool, texture: Texture2D) -> void:
	var tex_size: Vector2 = texture.get_size()
	var rect: Rect2 = body_rect(pose, size, depth, foot, tex_size)
	var k: Vector2 = rect.size / tex_size
	canvas.draw_line(foot + Vector2(pose["thread_top"]) * depth, rect.position + point("attach") * k,
		Color(Palette.SB_CREAM, 0.7), 1.5, true)
	if highlighted:
		Ink.glow(canvas, rect.get_center(), rect.size * 0.62, Color(Palette.SB_HIGHLIGHT, 0.5))
	canvas.draw_texture_rect(texture, rect, false)
	if hostile:
		var at: Array = []
		for eye: Vector2 in eyes():
			at.append(rect.position + eye * k)
		_glow_eyes(canvas, at, float(config().get("eye_radius", 7.0)) * k.x)


static func _glow_eyes(canvas: CanvasItem, at: Array, r: float) -> void:
	for eye: Vector2 in at:
		canvas.draw_circle(eye, r * 1.6, Color(Palette.SB_EMBER.lightened(0.3), 0.35))
		canvas.draw_circle(eye, r, Color(Palette.SB_EMBER.lightened(0.2), 0.8))


## The spider drawn in code (no sprite): thread, eight ink legs, abdomen above the head.
static func _draw_code(canvas: CanvasItem, foot: Vector2, depth: float, pose: Dictionary, size: float, hostile: bool, highlighted: bool) -> void:
	var at := func(p: Vector2) -> Vector2: return foot + p * depth
	var head: Vector2 = at.call(pose["head"])
	var body: Vector2 = at.call(pose["body"])
	canvas.draw_line(at.call(pose["thread_top"]), body + Vector2(0, -36.0 * size * depth), Color(Palette.SB_CREAM, 0.7), 1.5, true)
	for leg: Dictionary in pose["legs"]:
		var points := PackedVector2Array([at.call(leg["hip"]), at.call(leg["knee"]), at.call(leg["foot"])])
		canvas.draw_polyline(points, Palette.INK, (LEG_WIDTH + INK_EXTRA) * depth, true)
		canvas.draw_polyline(points, Palette.SB_CHARCOAL, LEG_WIDTH * depth, true)
	var abdomen: PackedVector2Array = Ink.ellipse(body, 30.0 * size * depth, 36.0 * size * depth, 22)
	var head_shape: PackedVector2Array = Ink.ellipse(head, 16.0 * size * depth, 14.0 * size * depth, 16)
	if highlighted:
		for shape: PackedVector2Array in [abdomen, head_shape]:
			canvas.draw_polyline(shape + PackedVector2Array([shape[0]]), Palette.HIGHLIGHT, 9.0, true)
	for shape: Array in [[abdomen, Palette.SB_CHARCOAL.lightened(0.08)], [head_shape, Palette.SB_CHARCOAL]]:
		var poly: PackedVector2Array = shape[0]
		canvas.draw_colored_polygon(poly, shape[1])
		canvas.draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.INK, 2.5, true)
	canvas.draw_colored_polygon(Ink.ellipse(body, 9.0 * size * depth, 13.0 * size * depth, 12), Palette.SB_TERRACOTTA.darkened(0.25))
	var eye: Color = Palette.SB_EMBER.lightened(0.3) if hostile else Palette.SB_CANDLELIGHT
	for side: float in [-6.0, 6.0]:
		canvas.draw_colored_polygon(Ink.ellipse(head + Vector2(side, 4.0) * size * depth, 3.5 * depth, 3.5 * depth, 8), eye)


static func _load(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


## The hostile spider's attack: during the wind-up a pale web mark on the floor at [param target]
## (screen point, depth [param depth]); in flight a web ball from [param mouth] toward it,
## [param progress] 0..1 of the way.
static func draw_web(canvas: CanvasItem, phase: SpiderWeb.Phase, mouth: Vector2, target: Vector2, depth: float, progress: float, t: float) -> void:
	if phase == SpiderWeb.Phase.TELEGRAPH:
		var grow: float = 0.85 + 0.15 * sin(t * 9.0)
		var r: float = 34.0 * depth * grow
		canvas.draw_colored_polygon(Ink.ellipse(target, r, r * 0.45, 20), Color(Palette.SB_CREAM, 0.18))
		for k: int in 8:
			var a: float = TAU * float(k) / 8.0
			canvas.draw_line(target, target + Vector2(cos(a) * r, sin(a) * r * 0.45), Color(Palette.SB_CREAM, 0.55), 1.2, true)
		canvas.draw_arc(target, r * 0.6, 0.0, TAU, 20, Color(Palette.SB_CREAM, 0.45), 1.2, true)
	elif phase == SpiderWeb.Phase.FLIGHT:
		var ball: Vector2 = mouth.lerp(target, progress)
		canvas.draw_line(mouth, ball, Color(Palette.SB_CREAM, 0.6), 1.5, true)
		canvas.draw_circle(ball, 9.0 * depth, Color(Palette.SB_CREAM, 0.85))
		canvas.draw_arc(ball, 9.0 * depth, 0.0, TAU, 14, Palette.INK, 1.5, true)
