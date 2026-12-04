## Draws the attic spider from its [SpiderPose] (sprint 002, P4, task S2-05), and the hostile
## spider's web: the marked spot on the floor during the wind-up and the web in flight.
## The look (user approval 2026-12-04, art/concepts/props/spider/spider_design.png): one painted
## sprite, body and legs together, hanging abdomen up from the code-drawn thread, which meets it at
## the sprite's "attach" point; it replaces the B2 rig's painted body with code-drawn legs
## (superseded). Its points and clips are data: [code]visual_style.json → spider[/code].
## Motion until frame sheets exist: the pose's sway and bob place it; the wind-up squashes it so its
## head lands on the pose's raised head; feeding pulses it; a hostile spider's painted eyes glow red.
## A clip with "frames" plays those images instead of the squash and pulse (like [CharacterRig]'s
## frame clips). Without the sprite the whole spider is drawn in code.
class_name SpiderArt
extends RefCounted

const LEG_WIDTH: float = 4.5
const INK_EXTRA: float = 2.5
const STYLE_PATH: String = "res://assets/art/visual_style.json"

static var _cfg: Dictionary = {}
static var _cfg_loaded: bool = false
static var _textures: Dictionary = {}


## Sets the spider's art settings (the [code]visual_style.json → spider[/code] entry); tests pass
## their own. Clears the loaded images.
static func configure(cfg: Dictionary) -> void:
	_cfg = cfg
	_cfg_loaded = true
	_textures.clear()


## Forgets the set or loaded settings and images: the next use reads [constant STYLE_PATH] again.
static func reset() -> void:
	_cfg = {}
	_cfg_loaded = false
	_textures.clear()


## The spider's art settings, read from [constant STYLE_PATH] the first time when none were set.
static func config() -> Dictionary:
	if not _cfg_loaded:
		_cfg_loaded = true
		var style: Variant = JSON.parse_string(FileAccess.get_file_as_string(STYLE_PATH)) if FileAccess.file_exists(STYLE_PATH) else null
		_cfg = (style as Dictionary).get("spider", {}) if style is Dictionary else {}
	return _cfg


## The clip pose animation [param anim] plays ("hostile" → "idle" by default; "clip_for" in the data).
static func clip_name(anim: String) -> String:
	return String(config().get("clip_for", {}).get(anim, anim))


## The image for animation [param anim] at [param t] seconds: the clip's frame (its "frames" stepped
## at "fps"; looping clips wrap, others hold the last) or the still sprite; null when neither loads.
static func texture_for(anim: String, t: float) -> Texture2D:
	var frames: Array = clip(anim).get("frames", [])
	if frames.is_empty():
		return _load(String(config().get("sprite", "")))
	var c: Dictionary = clip(anim)
	var step: int = int(floorf(maxf(0.0, t) * float(c.get("fps", 8.0))))
	var i: int = posmod(step, frames.size()) if bool(c.get("loop", true)) else mini(step, frames.size() - 1)
	var tex: Texture2D = _load(String(frames[i]))
	return tex if tex != null else _load(String(config().get("sprite", "")))


## The clip settings for animation [param anim] ({} when it has none).
static func clip(anim: String) -> Dictionary:
	return config().get("clips", {}).get(clip_name(anim), {})


## True when [param anim]'s clip plays painted frames (no code squash or pulse then).
static func has_frames(anim: String) -> bool:
	return not (clip(anim).get("frames", []) as Array).is_empty()


## Point [param key] ("attach", "abdomen", "head") in the image's px for [param anim]: the clip's
## own when its frames sit on another canvas, else the sprite's.
static func point(anim: String, key: String) -> Vector2:
	var c: Dictionary = clip(anim)
	var v: Array = c.get(key, []) if has_frames(anim) and c.has(key) else config().get(key, [0, 0])
	return Vector2(float(v[0]), float(v[1]))


## The painted eyes in the image's px for [param anim].
static func eyes(anim: String) -> Array[Vector2]:
	var c: Dictionary = clip(anim)
	var raw: Array = c.get("eyes", []) if has_frames(anim) and c.has("eyes") else config().get("eyes", [])
	var out: Array[Vector2] = []
	for e: Array in raw:
		out.append(Vector2(float(e[0]), float(e[1])))
	return out


## Where the image goes, unsquashed: its abdomen on the pose's body point, scaled so its head lies
## [constant SpiderPose.HEAD_OFFSET] × [param size] below at [param depth].
static func body_rect(pose: Dictionary, size: float, depth: float, foot: Vector2, tex_size: Vector2) -> Rect2:
	var anim: String = String(pose.get("anim", "idle"))
	var abdomen_px: Vector2 = point(anim, "abdomen")
	var k: float = absf(SpiderPose.HEAD_OFFSET) * size * depth / maxf(1.0, abdomen_px.distance_to(point(anim, "head")))
	var abdomen: Vector2 = foot + Vector2(pose["body"]) * depth
	return Rect2(abdomen - abdomen_px * k, tex_size * k)


## [param rect] after the code motion for the pose: the wind-up squashes it toward its attach point
## so the head lands on the pose's (raised) head, wider as it shortens; feeding pulses it. Unchanged
## when the clip has frames.
static func moved_rect(rect: Rect2, pose: Dictionary, size: float, depth: float, foot: Vector2, tex_size: Vector2) -> Rect2:
	var anim: String = String(pose.get("anim", "idle"))
	if has_frames(anim):
		return rect
	var k: Vector2 = rect.size / tex_size
	var attach: Vector2 = rect.position + point(anim, "attach") * k
	var head_y: float = rect.position.y + point(anim, "head").y * k.y
	var sy: float = 1.0
	if anim == "telegraph":
		var target_y: float = foot.y + Vector2(pose["head"]).y * depth
		sy = clampf((target_y - attach.y) / maxf(1.0, head_y - attach.y), 0.6, 1.0)
	elif anim == "feed":
		var m: Dictionary = config().get("motion", {})
		sy = 1.0 + float(m.get("feed_chew", 0.03)) * sin(float(pose.get("t", 0.0)) * float(m.get("feed_chew_speed", 14.0)))
	var sx: float = 1.0 - (sy - 1.0) * 0.5
	var size_v := Vector2(rect.size.x * sx, rect.size.y * sy)
	var pos := Vector2(attach.x - (attach.x - rect.position.x) * sx, attach.y - (attach.y - rect.position.y) * sy)
	return Rect2(pos, size_v)


## The spider at floor point [param foot] and [param depth], in [param pose], scaled by [param size].
## [param hostile] lights its eyes red; [param highlighted] adds the ghost's target halo.
static func draw(canvas: CanvasItem, foot: Vector2, depth: float, pose: Dictionary, size: float, hostile: bool, highlighted: bool) -> void:
	var anim: String = String(pose.get("anim", "idle"))
	var painted: Texture2D = texture_for(anim, float(pose.get("t", 0.0)))
	if painted != null:
		_draw_painted(canvas, foot, depth, pose, size, hostile, highlighted, painted)
		return
	_draw_code(canvas, foot, depth, pose, size, hostile, highlighted)


static func _draw_painted(canvas: CanvasItem, foot: Vector2, depth: float, pose: Dictionary, size: float, hostile: bool,
		highlighted: bool, texture: Texture2D) -> void:
	var anim: String = String(pose.get("anim", "idle"))
	var tex_size: Vector2 = texture.get_size()
	var rect: Rect2 = moved_rect(body_rect(pose, size, depth, foot, tex_size), pose, size, depth, foot, tex_size)
	var k: Vector2 = rect.size / tex_size
	canvas.draw_line(foot + Vector2(pose["thread_top"]) * depth, rect.position + point(anim, "attach") * k,
		Color(Palette.SB_CREAM, 0.7), 1.5, true)
	if highlighted:
		Ink.glow(canvas, rect.get_center(), rect.size * 0.62, Color(Palette.SB_HIGHLIGHT, 0.5))
	canvas.draw_texture_rect(texture, rect, false)
	if hostile:
		var r: float = float(config().get("eye_radius", 7.0)) * k.x
		for eye: Vector2 in eyes(anim):
			canvas.draw_circle(rect.position + eye * k, r * 1.6, Color(Palette.SB_EMBER.lightened(0.3), 0.35))
			canvas.draw_circle(rect.position + eye * k, r, Color(Palette.SB_EMBER.lightened(0.2), 0.8))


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
