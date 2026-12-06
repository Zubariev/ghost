## The figure in the flicker (sprint 004, S4-05; design/anomalies.md R6, nod: Lights Out): when the
## workshop's anomaly fires, the hanging bulb fails like lightning (user feedback 2026-12-05): in
## [code]flashes[/code] irregular bursts the light cuts hard to near black and pops back on
## ([code]patterns[/code]: dark/lit seconds per burst, lit gaps of [code]gap_seconds[/code] between).
## A dark cut is a blackout over the room's shell, a veil over everything, plus the room view's grade
## ([method RoomStage.shown_warmth] / [method RoomStage.shown_night] read [method darkness]). In each
## burst's dark cuts a tall silhouette is revealed: first outside the window, then inside the room,
## closer each burst, the last right behind the father. Then he plays fright. The bulb shows lit
## (warm glow, larger on a pop) or off (dark glass).
## [br]Placeholders until the paintings exist (both drop in without code changes): the bulb is the
## decor piece [code]hanging_bulb[/code] (furniture.json); without its sprite it is drawn here in
## code; with one ([code]tools/art/props.py cut hanging_bulb[/code]) the room view draws it and this
## only adds its glow. The silhouette is a code-drawn near-black man with a thin ghost-cyan rim until
## [code]silhouette.sprite[/code] exists. In the room he is depth-sorted by his feet like a person.
## [br]Reduced motion: the gentler [code]reduced[/code] numbers (fewer, slower, shallower flashes):
## rapid full-dark flashing is a photosensitivity risk.
## [br]Presentation only: never changes the simulation, never saved; it only tells the logic when
## the sequence has ended ([method release_ended_frights]), so he flees after it.
## Numbers: [code]anomalies.json[/code] → flicker → [code]visual[/code].
## [br]Sound (2026-12-06): [method cues_between] names the moments it makes a sound (thunder as the first
## and the last burst cut dark); the stage passes them on ([signal RoomStage.sound_cue]) as "flicker:flash".
class_name AnomalyFlicker
extends RefCounted

const ID: String = "flicker"
const ROOM: String = "workshop"
const TARGET: String = "father"
## Sort depth of the dark cut's veil: above everything in the room (the figure included).
const BLACKOUT_Y: float = 100000.0
## Sort depth of the dark cut's blackout over the room's shell: under every sorted item.
const SHELL_DARK_Y: float = -20000.0
## Sort depth of the figure seen through the window: just above the window (a wall piece, -5000).
const WINDOW_Y: float = -4999.5

var _cfg: Dictionary
var _stage: RoomStage
var _fired_s: float = -1.0
## The workshop window's drawing shift ([method PropPose.lift_offset]): its glass is where it is drawn.
var _window_lift := Vector2.ZERO
var _targets: Array[String] = []
## The logic told when the targets' fright ends (set by [method attach]; null in tests of the look).
var system: AnomalySystem
## The logic still waits to hear that this run's visual has ended.
var _awaiting_end: bool = false
var _sprite: Texture2D
var _sprite_tried: bool = false
var _cue_s: float = -1.0   # the last second looked at for sound cues


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data and listens for the anomaly firing ([param stage] draws it).
static func attach(system: AnomalySystem, stage: RoomStage) -> AnomalyFlicker:
	var flicker := AnomalyFlicker.new(system.anomaly(ID).get("visual", {}))
	flicker._stage = stage
	flicker.system = system
	system.set_fright_view(ID, true)
	system.anomaly_fired.connect(flicker._on_fired)
	return flicker


## Starts the sequence at [param now_s] (real seconds, any steady clock).
func start(now_s: float, targets: Array[String]) -> void:
	_fired_s = now_s
	_targets = targets.duplicate()
	_awaiting_end = true
	_cue_s = now_s - 0.001


## The timing numbers in use: the reduced set over the normal one with reduced motion. A burst's
## [code]patterns[/code] entry alternates dark and lit seconds (dark first); burst k plays
## patterns[k % size]. Old data with only [code]dark_seconds[/code] / [code]period_seconds[/code]
## reads as one dark cut per burst.
func timing(reduced_motion: bool) -> Dictionary:
	var t: Dictionary = _read(_cfg, {"start_delay": 0.4, "flashes": 4, "dark_level": 0.92, "fright_seconds": 3.0})
	if reduced_motion:
		t = _read(_cfg.get("reduced", {}), t)
	return t


static func _read(src: Dictionary, base: Dictionary) -> Dictionary:
	var t: Dictionary = base.duplicate(true)
	for key: String in ["start_delay", "dark_level", "fright_seconds"]:
		if src.has(key):
			t[key] = float(src[key])
	if src.has("flashes"):
		t["flashes"] = int(src["flashes"])
	if src.has("patterns"):
		t["patterns"] = src["patterns"]
		t["gap_seconds"] = float(src.get("gap_seconds", 0.6))
	elif src.has("dark_seconds"):
		var dark: float = float(src["dark_seconds"])
		t["patterns"] = [[dark]]
		t["gap_seconds"] = maxf(0.0, float(src.get("period_seconds", dark * 2.0)) - dark)
	elif not t.has("patterns"):
		t["patterns"] = [[0.4]]
		t["gap_seconds"] = 0.5
	return t


## Where [param now_s] falls: {burst, dark, pop}: burst = which burst is playing (-1 outside them),
## dark = a dark cut, pop = a lit cut inside a burst.
func _phase(now_s: float, reduced_motion: bool) -> Dictionary:
	var out: Dictionary = {"burst": -1, "dark": false, "pop": false}
	if _fired_s < 0.0:
		return out
	var t: Dictionary = timing(reduced_motion)
	var e: float = now_s - _fired_s - float(t["start_delay"])
	if e < 0.0:
		return out
	var patterns: Array = t["patterns"]
	for k: int in int(t["flashes"]):
		var segs: Array = patterns[k % patterns.size()] if not patterns.is_empty() else [0.4]
		for i: int in segs.size():
			var d: float = float(segs[i])
			if e < d:
				return {"burst": k, "dark": i % 2 == 0, "pop": i % 2 == 1}
			e -= d
		e -= float(t["gap_seconds"])
		if e < 0.0:
			return out
	return out


## The sound cues that fall after [param from_s] up to [param to_s]: "flash" as the first and the
## last burst's first dark cut starts (the thunder; user 2026-12-06: two cracks at most, at the
## beginning of the scene and at its end). With reduced motion only the first burst sounds.
func cues_between(from_s: float, to_s: float, reduced_motion: bool) -> Array[String]:
	var out: Array[String] = []
	if _fired_s < 0.0:
		return out
	var t: Dictionary = timing(reduced_motion)
	var patterns: Array = t["patterns"]
	var at: float = _fired_s + float(t["start_delay"])
	var bursts: int = mini(1, int(t["flashes"])) if reduced_motion else int(t["flashes"])
	for k: int in bursts:
		if (k == 0 or k == bursts - 1) and at > from_s and at <= to_s:
			out.append("flash")
		for d: Variant in patterns[k % patterns.size()]:
			at += float(d)
		at += float(t["gap_seconds"])
	return out


## Which burst's dark cut is on at [param now_s]: 0 .. flashes-1, or -1 while the bulb is lit.
func flash_index(now_s: float, reduced_motion: bool) -> int:
	var p: Dictionary = _phase(now_s, reduced_motion)
	return int(p["burst"]) if bool(p["dark"]) else -1


## True in a lit cut inside a burst: the bulb pops back on, brighter, for a moment.
func is_pop(now_s: float, reduced_motion: bool) -> bool:
	return bool(_phase(now_s, reduced_motion)["pop"])


## How dark the room is now: 0 lit .. [code]dark_level[/code] during a dark cut.
func darkness(now_s: float, reduced_motion: bool) -> float:
	return float(timing(reduced_motion)["dark_level"]) if flash_index(now_s, reduced_motion) >= 0 else 0.0


## Where the silhouette stands in flash [param k] of [param n]: -1 outside the window (the first),
## else 0..1 along the way from inside the window to right behind the father (1 = the last flash).
static func step_t(k: int, n: int) -> float:
	if k <= 0:
		return -1.0
	return 1.0 if n <= 2 else float(k) / float(n - 1)


## Seconds from firing to the end of the last burst (when the fright starts).
func sequence_seconds(reduced_motion: bool) -> float:
	var t: Dictionary = timing(reduced_motion)
	var n: int = int(t["flashes"])
	var patterns: Array = t["patterns"]
	var total: float = float(t["start_delay"]) + maxi(0, n - 1) * float(t["gap_seconds"])
	for k: int in n:
		for d: Variant in patterns[k % patterns.size()]:
			total += float(d)
	return total


## Whether [param npc_id] is terrified now: one of the targets, from the firing to the end of the
## sequence (the last burst, then [code]fright_seconds[/code]; user decision 2026-12-05).
func is_frightened(npc_id: String, now_s: float, reduced_motion: bool) -> bool:
	if _fired_s < 0.0 or not _targets.has(npc_id):
		return false
	return now_s >= _fired_s and now_s < fright_end_s(reduced_motion)


## Room-grade darkness for the view (0 outside the workshop or the sequence).
func view_darkness(room_id: String) -> float:
	if room_id != ROOM or _stage == null:
		return 0.0
	return darkness(_stage.elapsed(), _stage.reduced_motion)


## Depth-sorted drawing for the room view: [[screen y, callable], ...]. A dark cut darkens the room in
## two layers (user feedback 2026-12-05: the figure stands IN the room, not over it): a blackout over
## the room's shell before every sorted item ([constant SHELL_DARK_Y]), and a lighter veil over the
## whole room after them ([constant BLACKOUT_Y]) — so furniture and people stay as dark shapes, and
## the figure, sorted by his feet like a person, is hidden by whatever stands in front of him and
## darkened like everything else; only his thin ghost-cyan rim shows him. Seen through the window, he
## is cut to the glass, just above the window on the back wall.
func items(room_id: String) -> Array:
	if room_id != ROOM or _stage == null or _stage.layout == null:
		return []
	var now: float = _stage.elapsed()
	var rm: bool = _stage.reduced_motion
	var k: int = flash_index(now, rm)
	var dark: float = darkness(now, rm)
	var pop: bool = is_pop(now, rm)
	var out: Array = []
	var bulb: Dictionary = _cfg.get("bulb", {})
	var window_uv := Vector2(-1, -1)
	for piece: Dictionary in _stage.layout.pieces(room_id):
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		if String(piece["kind"]) == String(bulb.get("kind", "hanging_bulb")):
			out.append([RoomGeometry.to_screen(uv).y + 0.01, _draw_bulb.bind(uv, k < 0, pop)])
		elif String(piece["kind"]) == "window":
			window_uv = uv
			_window_lift = PropPose.lift_offset(piece)   # a window raised in the prop layout editor (2026-12-06)
	if k < 0:
		return out
	var sil: Dictionary = _cfg.get("silhouette", {})
	var split: Vector2 = dark_split(dark, float(sil.get("veil", 0.6)))
	out.append([SHELL_DARK_Y, _draw_blackout.bind(split.x)])
	out.append([BLACKOUT_Y, _draw_blackout.bind(split.y)])
	var reveal: float = clampf(dark / maxf(0.001, float(timing(false)["dark_level"])), 0.0, 1.0)
	var at: Vector2 = floor_uv(k, int(timing(rm)["flashes"]), window_uv, _target_uv())
	if at.x < -0.5:
		if window_uv.x >= 0.0:
			out.append([WINDOW_Y, _draw_at_window.bind(window_uv, reveal)])
		return out
	out.append(figure_item(at, reveal))
	return out


## Where he stands on the floor in flash [param k] of [param n]: from just inside the window
## ([code]inside_v[/code], under [param window_uv]) to right behind [param target_uv]
## ([code]behind_uv[/code]: farther from the camera, so the target is drawn in front of him), closer
## each flash. (-1, -1) in the first flash: he is outside the window.
func floor_uv(k: int, n: int, window_uv: Vector2, target_uv: Vector2) -> Vector2:
	var t: float = step_t(k, n)
	if t < 0.0:
		return Vector2(-1, -1)
	var sil: Dictionary = _cfg.get("silhouette", {})
	var from := Vector2(window_uv.x if window_uv.x >= 0.0 else 0.5, float(sil.get("inside_v", 0.08)))
	var off: Array = sil.get("behind_uv", [0.05, -0.05])
	var to: Vector2 = target_uv + Vector2(float(off[0]), float(off[1]))
	return from.lerp(to, t).clamp(Vector2.ZERO, Vector2.ONE)


## The in-room figure as a depth-sorted item standing at floor point [param uv]: sorted by his feet
## exactly like a person ([method RoomStage.person_sort_y]), drawn at his depth's scale.
func figure_item(uv: Vector2, reveal: float) -> Array:
	return [RoomStage.person_sort_y(uv, false, INF), _draw_in_room.bind(uv, reveal)]


## The dark cut's two layers for room darkness [param dark]: x the blackout over the room's shell
## (under every sorted item), y the veil over everything (at most [param veil]); together exactly
## [param dark]: (1 - x) * (1 - y) = 1 - dark.
static func dark_split(dark: float, veil: float) -> Vector2:
	var after: float = clampf(minf(veil, dark), 0.0, 0.99)
	var before: float = clampf(1.0 - (1.0 - dark) / (1.0 - after), 0.0, 1.0)
	return Vector2(before, after)


## A darkening layer over the whole view ([param alpha] its opacity).
func _draw_blackout(alpha: float) -> void:
	if alpha > 0.001:
		_stage.draw_rect(Rect2(-10000, -10000, 20000, 20000), Color(Palette.SB_CHARCOAL.darkened(0.85), alpha))


## The father's floor point in the workshop (the room's middle when he is not shown there).
func _target_uv() -> Vector2:
	for i: int in _stage.sim.routines.size():
		if _stage.sim.routines[i].schedule.npc_id == TARGET:
			var placed: Dictionary = _stage.motion.person(i, ROOM) if _stage.motion != null else {}
			if not placed.is_empty():
				return placed["uv"]
	return Vector2(0.5, 0.5)


func _draw_bulb(uv: Vector2, lit: bool, pop: bool) -> void:
	var canvas: RoomStage = _stage
	var bulb: Dictionary = _cfg.get("bulb", {})
	var at: Vector2 = RoomGeometry.project(uv, float(bulb.get("bulb_m", 1.95)))
	var s: float = RoomGeometry.scale_at(uv.y)
	var kind: String = String(bulb.get("kind", "hanging_bulb"))
	var painted: bool = canvas.visuals != null and canvas.visuals.texture_for(kind, "", &"", ROOM) != null
	if not painted:
		# placeholder until hanging_bulb.png is painted: cord, brass socket, glass bulb (off: dark
		# glass, its fittings barely seen in the dark cut)
		var dim: float = 0.0 if lit else 0.7
		canvas.draw_line(RoomGeometry.project(uv, RoomGeometry.WALL_HEIGHT_M), at + Vector2(0, -7 * s), Palette.SB_CONTOUR.darkened(dim), 1.5 * s, true)
		canvas.draw_rect(Rect2(at + Vector2(-3.5, -9) * s, Vector2(7, 6) * s), Palette.SB_PARCHMENT.darkened(0.35 + dim * 0.5))
		canvas.draw_colored_polygon(Ink.ellipse(at + Vector2(0, 1) * s, 5.5 * s, 7.0 * s, 16),
			Palette.SB_CANDLELIGHT if lit else Palette.SB_CHARCOAL.darkened(0.3))
	if lit:
		var g: float = float(bulb.get("pop_glow", 1.8)) if pop else 1.0
		Ink.glow(canvas, at, Vector2(38, 38) * s * g, Color(Palette.SB_CANDLELIGHT, minf(0.9, 0.35 * g)))


## The first flash: the figure outside, seen through the window glass (cut to the window's rect).
func _draw_at_window(window_uv: Vector2, reveal: float) -> void:
	var canvas: RoomStage = _stage
	var depth: float = RoomGeometry.scale_at(0.0)
	var rect := Rect2()
	if canvas.visuals != null:
		var state: StringName = canvas.sim.house.get_object_state("window_workshop")
		rect = canvas.visuals.sprite_rect("window", "", state, RoomGeometry.to_screen(window_uv) + _window_lift, depth, ROOM)
	if rect.size.x <= 0.0:
		return
	var glass: Rect2 = rect.grow_individual(-rect.size.x * 0.12, -rect.size.y * 0.1, -rect.size.x * 0.12, -rect.size.y * 0.1)
	var s: float = depth * float((_cfg.get("silhouette", {}) as Dictionary).get("window_depth", 0.8))
	var foot := Vector2(glass.get_center().x, glass.end.y + 1.1 * RoomGeometry.ART_PX_PER_M * s)   # standing below the sill outside
	var sil: Dictionary = _cfg.get("silhouette", {})
	canvas.draw_rect(glass, Color(Palette.SB_GHOST, float(sil.get("window_glow", 0.55)) * reveal))   # the sky lit up behind it
	_draw_figure(foot, s, glass, reveal)


func _draw_in_room(uv: Vector2, reveal: float) -> void:
	_draw_figure(RoomGeometry.to_screen(uv), RoomGeometry.scale_at(uv.y), Rect2(), reveal)


## The figure with its feet at [param foot], [param s] screen px per art px; cut to [param clip] when
## it has a size; [param reveal] 0..1 how strongly the dark cut shows him (his rim). The painting
## when it exists, else the code-drawn placeholder: a near-black body, a very faint glow hugging the
## outline ([code]glow_px[/code], no halo beyond it) and a thin ghost-cyan rim.
func _draw_figure(foot: Vector2, s: float, clip: Rect2, reveal: float) -> void:
	var canvas: RoomStage = _stage
	var sil: Dictionary = _cfg.get("silhouette", {})
	var h: float = float(sil.get("height_m", 2.1)) * RoomGeometry.ART_PX_PER_M * s
	var a: float = float(sil.get("alpha", 0.92))
	var tex: Texture2D = _silhouette_texture(String(sil.get("sprite", "")))
	if tex != null:
		var size := Vector2(h * tex.get_width() / tex.get_height(), h)
		var full := Rect2(foot - Vector2(size.x * 0.5, size.y), size)
		var shown: Rect2 = full.intersection(clip) if clip.size.x > 0.0 else full
		if shown.size.x > 0.0 and shown.size.y > 0.0:
			var src := Rect2((shown.position - full.position) / size * tex.get_size(), shown.size / size * tex.get_size())
			canvas.draw_texture_rect_region(tex, shown, src, Color(1, 1, 1, a))
		return
	var body: PackedVector2Array = figure_outline(foot, h)
	var clip_poly := PackedVector2Array([clip.position, Vector2(clip.end.x, clip.position.y), clip.end, Vector2(clip.position.x, clip.end.y)])
	var glow: PackedVector2Array = glow_outline(body, float(sil.get("glow_px", 2.5)) * s / RoomGeometry.scale_at(1.0))
	for layer: Array in [[glow, Color(Palette.SB_GHOST, float(sil.get("glow_alpha", 0.12)) * reveal)], [body, Color(Palette.SB_CHARCOAL.darkened(0.75), a)]]:
		var parts: Array = [layer[0]] if clip.size.x <= 0.0 else Geometry2D.intersect_polygons(layer[0], clip_poly)
		for part: PackedVector2Array in parts:
			if part.size() >= 3:
				canvas.draw_colored_polygon(part, layer[1])
	var rim: Array = [body] if clip.size.x <= 0.0 else Geometry2D.intersect_polygons(body, clip_poly)
	for part: PackedVector2Array in rim:   # the thin ghost-cyan rim
		var closed: PackedVector2Array = part.duplicate()
		closed.append(part[0])
		canvas.draw_polyline(closed, Color(Palette.SB_GHOST.lightened(0.2), lerpf(0.35, float(sil.get("rim_alpha", 0.9)), reveal)), maxf(1.0, 1.2 * s / RoomGeometry.scale_at(1.0)), true)


## The faint glow hugging [param body]: the outline grown by [param px] screen px, no more (no halo).
static func glow_outline(body: PackedVector2Array, px: float) -> PackedVector2Array:
	var grown: Array = Geometry2D.offset_polygon(body, maxf(0.0, px), Geometry2D.JOIN_ROUND)
	return grown[0] if not grown.is_empty() else body


## The placeholder's shape until silhouette.png exists: a tall, gaunt man [param h] px high standing
## at [param foot]: round head, neck, square shoulders, long arms hanging apart from the body with the
## hands low on the thighs, two legs with a gap between them. Symmetric; one closed outline.
static func figure_outline(foot: Vector2, h: float) -> PackedVector2Array:
	# the right half from the neck down and round to the crotch, as fractions of h (x right, y up)
	var right: Array[Vector2] = [
		Vector2(0.03, 0.89), Vector2(0.10, 0.845), Vector2(0.135, 0.815),   # neck, shoulder
		Vector2(0.148, 0.70), Vector2(0.152, 0.55), Vector2(0.150, 0.40),   # arm, outer side
		Vector2(0.155, 0.33), Vector2(0.140, 0.285), Vector2(0.120, 0.30),  # the long hand
		Vector2(0.118, 0.40), Vector2(0.112, 0.55), Vector2(0.100, 0.69),   # arm, inner side
		Vector2(0.088, 0.62), Vector2(0.082, 0.50), Vector2(0.088, 0.45),   # flank to hip
		Vector2(0.078, 0.25), Vector2(0.068, 0.035), Vector2(0.085, 0.0),   # leg, outer, to the foot
		Vector2(0.022, 0.0), Vector2(0.022, 0.25), Vector2(0.0, 0.43)]      # leg, inner, to the crotch
	var pts := PackedVector2Array()
	for p: Vector2 in right:
		pts.append(foot + Vector2(p.x, -p.y) * h)
	for i: int in range(right.size() - 2, -1, -1):   # the left half, mirrored, back up to the neck
		pts.append(foot + Vector2(-right[i].x, -right[i].y) * h)
	var head: PackedVector2Array = Ink.ellipse(foot + Vector2(0, -h * 0.93), h * 0.05, h * 0.065, 16)
	var merged: Array = Geometry2D.merge_polygons(pts, head)
	var best: PackedVector2Array = pts
	for poly: PackedVector2Array in merged:   # the outer outline (the largest one; no holes here)
		if poly.size() > best.size():
			best = poly
	return best


func _silhouette_texture(path: String) -> Texture2D:
	if not _sprite_tried:
		_sprite_tried = true
		if not path.is_empty() and ResourceLoader.exists(path):
			_sprite = load(path)
	return _sprite


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	if anomaly_id == ID and _stage != null:
		start(_stage.elapsed(), targets)
		_listen_frames()


## When the targets' fright clip ends (real seconds on the start clock; -1 before firing).
func fright_end_s(reduced_motion: bool) -> float:
	if _fired_s < 0.0:
		return -1.0
	return _fired_s + sequence_seconds(reduced_motion) + float(timing(reduced_motion)["fright_seconds"])


## Tells the logic ([method AnomalySystem.end_from_view]) that the anomaly has ended once
## [param now_s] passes the end of the sequence, so the targets flee after it at any game speed
## (rule 7, user decision 2026-12-05). Returns how many targets are still terrified.
func release_ended_frights(now_s: float, reduced_motion: bool) -> int:
	if not _awaiting_end or now_s < fright_end_s(reduced_motion):
		return maxi(1, _targets.size()) if _awaiting_end else 0
	_awaiting_end = false
	if system != null:
		system.end_from_view(ID)
	return 0


func _listen_frames() -> void:
	if _stage != null and _stage.is_inside_tree() and not _stage.get_tree().process_frame.is_connected(_on_frame):
		_stage.get_tree().process_frame.connect(_on_frame)


func _on_frame() -> void:
	var now: float = _stage.elapsed()
	for cue: String in cues_between(_cue_s, now, _stage.reduced_motion):
		_stage.sound_cue.emit(ID + ":" + cue, ROOM)
	_cue_s = now
	if release_ended_frights(_stage.elapsed(), _stage.reduced_motion) == 0 and _stage.is_inside_tree():
		_stage.get_tree().process_frame.disconnect(_on_frame)
