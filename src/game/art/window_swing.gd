## A painted window opening and closing (user decision 2026-12-04): drawn in code from the room's
## two approved paintings ([code]window_closed[/code] / [code]window_open[/code] and their glass
## masks), no extra images. Each window keeps a progress t (0 closed .. 1 open) that follows its
## object state over [code]seconds[/code], both ways; a reversal mid-way turns back from where it is.
## [br]Drawing between the two: the open painting fades in over the first half while the closed
## painting outside its sashes (the curtains, rod, sill, wall) fades out, so curtains never stretch;
## the closed painting's sash area (its glass mask's bounds) is split in two leaves that narrow
## toward their hinge sides and darken a little as they turn, carrying their glass with them.
## With reduced motion only the crossfade remains.
## [br]Presentation only: the object state, cold, room state and audio change at once; only the
## picture (and the window's light, [method light_gain]) lags by the duration. Never saved.
## Numbers: [code]visual_style.json[/code] [code]window_swing[/code].
class_name WindowSwing
extends RefCounted

## How far the turned leaves darken at their narrowest (0 = not at all).
const LEAF_SHADE: float = 0.22

var _seconds: float
var _forget_after: float
var _light_gain: float
## window key -> {from, start, target, seen}
var _windows: Dictionary = {}
## glass mask -> its sash bounds in image pixels (Rect2i(); empty when unknown)
var _sashes: Dictionary = {}


func _init(config: Dictionary) -> void:
	_seconds = float(config.get("seconds", 0.6))
	_forget_after = float(config.get("forget_after", 0.5))
	_light_gain = float(config.get("open_light_gain", 1.3))


## The window [param key]'s progress at time [param now] (seconds, any steadily growing clock):
## 0 closed .. 1 open, moving toward [param open] at 1 / seconds. A window seen for the first time,
## or not asked about for longer than [code]forget_after[/code] (another room was shown), starts
## settled: entering a room never replays an opening that happened while away.
func progress(key: String, open: bool, now: float) -> float:
	var target: float = 1.0 if open else 0.0
	var entry: Dictionary = _windows.get(key, {})
	if entry.is_empty() or now < float(entry["seen"]) or now - float(entry["seen"]) > _forget_after:
		entry = {"from": target, "start": now, "target": target}
	elif float(entry["target"]) != target:
		entry = {"from": _at(entry, now), "start": now, "target": target}
	entry["seen"] = now
	_windows[key] = entry
	return _at(entry, now)


## Forgets every window: the next one asked about starts settled (the room view calls this
## whenever it shows another room or a capture jumps there).
func settle() -> void:
	_windows.clear()


## Brightness factor of the window's light (beam and floor patch) at progress [param t]: 1 closed,
## [code]open_light_gain[/code] open, in between while it swings.
func light_gain(t: float) -> float:
	return lerpf(1.0, _light_gain, clampf(t, 0.0, 1.0))


## The open painting's opacity at progress [param t]: in over the first half (the closed one's
## parts outside the sashes take 1 minus this).
static func open_alpha(t: float) -> float:
	return smoothstep(0.0, 0.5, t)


## How wide each closed leaf still looks at progress [param t] (1 flat in the frame .. 0 edge-on),
## a casement turning on its hinge.
static func leaf_width(t: float) -> float:
	return cos(clampf(t, 0.0, 1.0) * PI * 0.5)


## The two leaves' on-screen rects at progress [param t] for the sash rect [param sash]: the
## left half pinned at its left edge, the right half at its right edge, both narrowed.
static func leaf_rects(sash: Rect2, t: float) -> Array[Rect2]:
	var half: float = sash.size.x * 0.5 * leaf_width(t)
	return [Rect2(sash.position, Vector2(half, sash.size.y)),
		Rect2(Vector2(sash.end.x - half, sash.position.y), Vector2(half, sash.size.y))]


## Draws the window between its two paintings at progress [param t] over [param rect] (the
## closed painting's screen rect; both paintings are the same size). False when there is nothing
## to draw between (settled, or a painting missing): the caller draws the settled sprite.
func draw_between(canvas: CanvasItem, closed: Texture2D, open: Texture2D, closed_glass: Texture2D, open_glass: Texture2D,
		rect: Rect2, t: float, is_day: bool, highlighted: bool, reduced_motion: bool) -> bool:
	if closed == null or open == null or t <= 0.0 or t >= 1.0:
		return false
	var a: float = open_alpha(t)
	var glass: Color = Palette.SB_GLASS_DAY if is_day else Palette.SB_GLASS_NIGHT
	if highlighted:
		Ink.glow(canvas, rect.get_center(), rect.size * 0.62, Color(Palette.SB_HIGHLIGHT, 0.5))
	if open_glass != null:   # the darker outside with its cold sheen (StorybookArt.draw_painted_glass), fading in
		canvas.draw_texture_rect(open_glass, rect, false, Color(glass.darkened(0.3), a))
		canvas.draw_texture_rect(open_glass, rect, false, Color(Palette.SB_MOON, 0.18 * a))
	canvas.draw_texture_rect(open, rect, false, Color(1, 1, 1, a))
	var sash_px: Rect2i = _sash(closed_glass)
	if reduced_motion or sash_px.size.x <= 0:
		if closed_glass != null:
			canvas.draw_texture_rect(closed_glass, rect, false, Color(glass, 1.0 - a))
		canvas.draw_texture_rect(closed, rect, false, Color(1, 1, 1, 1.0 - a))
		return true
	var px: Vector2 = rect.size / closed.get_size()
	var tex_rect := Rect2(Vector2.ZERO, closed.get_size())
	var sash := Rect2(sash_px)
	# the closed painting round its sashes: four strips, fading out unstretched
	for part: Rect2 in [Rect2(0, 0, tex_rect.size.x, sash.position.y),
			Rect2(0, sash.end.y, tex_rect.size.x, tex_rect.size.y - sash.end.y),
			Rect2(0, sash.position.y, sash.position.x, sash.size.y),
			Rect2(sash.end.x, sash.position.y, tex_rect.size.x - sash.end.x, sash.size.y)]:
		if part.size.x > 0.0 and part.size.y > 0.0:
			canvas.draw_texture_rect_region(closed, Rect2(rect.position + part.position * px, part.size * px), part, Color(1, 1, 1, 1.0 - a))
	# the two leaves, turning on their hinges with their glass
	var on_screen := Rect2(rect.position + sash.position * px, sash.size * px)
	var shade: float = 1.0 - LEAF_SHADE * (1.0 - leaf_width(t))
	var halves: Array[Rect2] = [Rect2(sash.position, Vector2(sash.size.x * 0.5, sash.size.y)),
		Rect2(sash.position + Vector2(sash.size.x * 0.5, 0.0), Vector2(sash.size.x * 0.5, sash.size.y))]
	var leaves: Array[Rect2] = leaf_rects(on_screen, t)
	for i: int in 2:
		if leaves[i].size.x < 0.5:
			continue
		if closed_glass != null:
			canvas.draw_texture_rect_region(closed_glass, leaves[i], halves[i], Color(glass * shade, 1.0))
		canvas.draw_texture_rect_region(closed, leaves[i], halves[i], Color(shade, shade, shade, 1.0))
	return true


## The sash bounds of a closed window: the used rect of its glass mask, read once per mask.
func _sash(mask: Texture2D) -> Rect2i:
	if mask == null:
		return Rect2i()
	if not _sashes.has(mask):
		var image: Image = mask.get_image()
		_sashes[mask] = image.get_used_rect() if image != null else Rect2i()
	return _sashes[mask]


func _at(entry: Dictionary, now: float) -> float:
	var target: float = float(entry["target"])
	if _seconds <= 0.0:
		return target
	return move_toward(float(entry["from"]), target, (now - float(entry["start"])) / _seconds)
