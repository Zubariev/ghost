## The puddle (sprint 004, S4-06; design/anomalies.md R8): while the father and the mother sleep, a
## dark wine-red pool with a faint ghost-cyan rim seeps out beside the parents' double bed and
## spreads, slowly and organically (a noisy, eased edge), toward the rug. Blood or old claret, never
## said: no splatter, no drips, no footprints. The sleepers wake and stand terrified by the bed (the
## fright clip, held) for the whole anomaly; when it ends the pool loses its gloss and dries to a dull
## stain that stays while the room is dirty (the aftermath makes it dirty; cleaning it takes the stain
## away — decision at build 2026-12-05, see design/anomalies.md "Open": mother cleaning the puddle).
## [br]Drawn in code on the FLOOR, in the floor pass ([constant SORT_Y]: after the rugs and the
## stairwell, before anything standing), as a projected shape like [StairWell]'s flat opening: a
## pool polygon in floor uv (clamped inside the floor), shaded as a gradient (an edge layer and darker
## inner layers), a glossy sheen and the rim. With [code]texture[/code] present (an image cut to
## assets) it fills the pool instead of the gradient.
## [br]Timing: the pool spreads over [code]spread_seconds[/code] (real time; longer with reduced
## motion, the only motion it has), stays [code]hold_minutes[/code] game minutes, then dries to
## the stain over [code]fade_seconds[/code]. No flashing (the lamps' flicker is [AnomalyLamps]).
## [br]Presentation only: [AnomalySystem] decides when it fires and the hit (and that it replaces the
## night's sleep penalty); this never changes the simulation and is never saved (a game loaded later
## shows the dirty room, not the stain). It tells the logic when the pool has dried
## ([method release_if_ended]), so the parents flee after it. Numbers: [code]anomalies.json[/code] →
## puddle → [code]visual[/code].
class_name AnomalyPuddle
extends RefCounted

const ID: String = "puddle"
const ROOM: String = "parents_bedroom"
## Draw order in the room view: on the floor, over the rugs (-10000) and a stairwell (-9600), under
## the sight cones (-9000) and everything standing.
const SORT_Y: float = -9500.0

var _cfg: Dictionary
var _stage: RoomStage
var _fired_s: float = -1.0
var _fired_min: int = -1
var _fade_from: float = -1.0
var _targets: Array[String] = []
var _stained: bool = false
## The logic told when the targets' fright ends (set by [method attach]; null in tests of the look).
var system: AnomalySystem
var _awaiting_end: bool = false


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data and listens for the anomaly firing ([param stage] draws it).
static func attach(anomaly_system: AnomalySystem, stage: RoomStage) -> AnomalyPuddle:
	var puddle := AnomalyPuddle.new(anomaly_system.anomaly(ID).get("visual", {}))
	puddle._stage = stage
	puddle.system = anomaly_system
	anomaly_system.set_fright_view(ID, true)
	anomaly_system.anomaly_fired.connect(puddle._on_fired)
	return puddle


## Starts the pool at [param now_s] (real seconds) and game minute [param minute].
func start(now_s: float, minute: int, targets: Array[String]) -> void:
	_fired_s = now_s
	_fired_min = minute
	_fade_from = -1.0
	_targets = targets.duplicate()
	_stained = false
	_awaiting_end = true


## True while the pool is wet (spreading, standing or drying).
func is_up() -> bool:
	return _fired_s >= 0.0


## The game minute the pool starts to dry.
func end_minute() -> int:
	return _fired_min + int(_cfg.get("hold_minutes", 25))


## How far the pool has spread, 0..1, eased (slower with reduced motion); 1 once it is a stain.
func spread(now_s: float, reduced_motion: bool) -> float:
	if not is_up():
		return 1.0 if _stained else 0.0
	var secs: float = float(_settings(reduced_motion).get("spread_seconds", 8.0))
	if secs <= 0.0:
		return 1.0
	return smoothstep(0.0, 1.0, clampf((now_s - _fired_s) / secs, 0.0, 1.0))


## How wet the pool is now: 1 while it runs, falling to 0 as it dries from the first moment seen at
## or after [method end_minute]; then it is a stain (no longer up). Seen more than a game minute
## late (the ghost was elsewhere), it has dried already. The clock going back (a load) forgets it.
func wetness(now_s: float, minute: int) -> float:
	if not is_up():
		return 0.0
	if minute < _fired_min:
		_clear()
		return 0.0
	if minute < end_minute():
		return 1.0
	if _fade_from < 0.0:
		if minute > end_minute() + 1:
			_dry()
			return 0.0
		_fade_from = now_s
	var w: float = 1.0 - (now_s - _fade_from) / maxf(0.001, float(_cfg.get("fade_seconds", 2.5)))
	if w <= 0.0:
		_dry()
		return 0.0
	return w


## Whether the dried stain shows: left by a run, until the room is no longer dirty ([param dirty]
## false forgets it: someone cleaned).
func shows_stain(dirty: bool) -> bool:
	if not dirty or not bool(_cfg.get("leave_stain", true)):   # data "leave_stain": false — the pool fades away completely (user 2026-12-05)
		_stained = false
	return _stained and not is_up()


## Whether [param npc_id] is terrified now: one of the targets, for the whole anomaly, until the
## pool has dried (the fright clip holds its last pose).
func is_frightened(npc_id: String, _now_s: float = 0.0) -> bool:
	return is_up() and _targets.has(npc_id)


## How a target of the pool is shown ([param placed], a [method FamilyMotion.person]) while it
## frightens [param npc_id]: awake, standing beside the bed at [method wake_uv] in the fright pose
## for the whole anomaly, whatever the walker still says (user feedback 2026-12-05: the sleepers were
## drawn asleep in bed because the room view kept the walker's last "sleep" pose until the next
## motion update). Anyone else, or after the anomaly: [param placed] unchanged.
func shown(placed: Dictionary, npc_id: String, bed_uv: Vector2, room_m: Vector2) -> Dictionary:
	if placed.is_empty() or not is_frightened(npc_id) or bed_uv.x < 0.0:
		return placed
	var out: Dictionary = placed.duplicate()
	out["uv"] = wake_uv(_targets.find(npc_id), bed_uv, room_m)
	out["pose"] = "stand"
	out["facing"] = Vector2(0, 1)
	out["marker"] = "!"
	out.erase("climb")
	out.erase("walk_rate")
	return out


## Where target number [param order] stands, terrified: [code]wake_m[/code] metres sideways from the
## bed's middle (the first on the left side, the second on the right, as they lie) and forward,
## nearer the camera, kept inside the floor.
func wake_uv(order: int, bed_uv: Vector2, room_m: Vector2) -> Vector2:
	var m: Array = _cfg.get("wake_m", [0.95, 0.35])
	var size: Vector2 = Vector2(maxf(room_m.x, 0.1), maxf(room_m.y, 0.1))
	var side: float = -1.0 if order % 2 == 0 else 1.0
	var edge: float = float(_cfg.get("edge", 0.06))
	return (bed_uv + Vector2(side * float(m[0]) / size.x, float(m[1]) / size.y)).clamp(Vector2(edge, edge), Vector2(1.0 - edge, 1.0 - edge))


## The bed's floor point in [param layout]'s bedroom (-1, -1 when it has none).
func bed_of(layout: RoomLayout) -> Vector2:
	if layout != null:
		for piece: Dictionary in layout.pieces(ROOM):
			if String(piece.get("kind", "")) == String(_cfg.get("anchor_kind", "double_bed")):
				return Vector2(float(piece["u"]), float(piece["v"]))
	return Vector2(-1, -1)


## Where the pool starts: beside the bed ([param bed_uv] + [code]origin_offset_uv[/code]).
func origin(bed_uv: Vector2) -> Vector2:
	var off: Array = _cfg.get("origin_offset_uv", [0.07, 0.13])
	return bed_uv + Vector2(float(off[0]), float(off[1]))


## The pool's outline in floor uv at spread [param s] (0..1): a noisy closed shape round a centre
## that creeps from [param from_uv] toward [param toward_uv] ([code]reach[/code] of the way) while
## its radius grows from [code]start_m[/code] to [code]max_m[/code] metres on a floor of
## [param room_m] metres. The edge's wobble is a fixed sum of sines (the same every run, no motion of
## its own). Every point is kept [code]edge[/code] inside the floor.
func outline(s: float, from_uv: Vector2, toward_uv: Vector2, room_m: Vector2) -> PackedVector2Array:
	var n: int = maxi(8, int(_cfg.get("points", 40)))
	var r_m: float = lerpf(float(_cfg.get("start_m", 0.12)), float(_cfg.get("max_m", 0.85)), s)
	var centre: Vector2 = from_uv.lerp(toward_uv, float(_cfg.get("reach", 0.55)) * s)
	var stretch: float = 1.0 + float(_cfg.get("stretch", 0.35))
	var edge: float = float(_cfg.get("edge", 0.06))
	var size: Vector2 = Vector2(maxf(room_m.x, 0.1), maxf(room_m.y, 0.1))
	var out := PackedVector2Array()
	for k: int in n:
		var ang: float = TAU * float(k) / float(n)
		var wob: float = 1.0
		for w: Array in _cfg.get("wobble", []):   # [lobes, amplitude, phase]: the edge creeps as it grows
			wob += float(w[1]) * sin(float(w[0]) * ang + float(w[2]) + s * 1.3)
		var p := Vector2(cos(ang) * r_m * stretch * wob / size.x, sin(ang) * r_m * wob / size.y)
		out.append((centre + p).clamp(Vector2(edge, edge), Vector2(1.0 - edge, 1.0 - edge)))
	return out


## The pool's colours at wetness [param wet] (1 wet .. 0 a dry stain): "edge", "core" (terracotta
## darkened toward night charcoal), "gloss" and "rim" (ghost cyan, gone when dry).
func colors(wet: float) -> Dictionary:
	var body: float = float(_cfg.get("body_alpha", 0.88)) * lerpf(float(_cfg.get("stain_alpha", 0.4)), 1.0, clampf(wet, 0.0, 1.0))
	return {
		"edge": Color(Palette.SB_TERRACOTTA.lerp(Palette.SB_CHARCOAL, float(_cfg.get("edge_mix", 0.42))), body),
		"core": Color(Palette.SB_TERRACOTTA.lerp(Palette.SB_CHARCOAL, float(_cfg.get("dark_mix", 0.62))), body),
		"gloss": Color(Palette.SB_GHOST.lightened(0.3), float(_cfg.get("gloss_alpha", 0.22)) * wet),
		"rim": Color(Palette.SB_GHOST, float(_cfg.get("rim_alpha", 0.35)) * wet),
	}


## The liquid look at wetness [param wet] and spread [param s] (0..1), [param now_s] real seconds:
## "layers" (from the rim inward: [scale, colour] — a darker rim band, the body, darker cores),
## "feather" ([scale, colour] the soft outer edge), "sheen" and "streak" (the glossy highlight),
## "dots" (specular dots: [offset in half-extents, radius px], fixed positions), "spec" (their colour),
## "ripples" ([scale, alpha] faint rings moving outward while it spreads; none with
## [param reduced_motion], fading out as it reaches full size). Highlights only while wet.
func look(wet: float, s: float, now_s: float, reduced_motion: bool) -> Dictionary:
	var c: Dictionary = colors(wet)
	var body: float = (c["edge"] as Color).a
	var w: float = clampf(wet, 0.0, 1.0)
	var rim := Color(Palette.SB_TERRACOTTA.lerp(Palette.SB_CHARCOAL, float(_cfg.get("rim_dark_mix", 0.72))), body)
	var deep := Color(Palette.SB_TERRACOTTA.lerp(Palette.SB_CHARCOAL, float(_cfg.get("deep_mix", 0.8))), body)
	var core: Color = c["core"]
	var out: Dictionary = {
		"feather": [float(_cfg.get("feather_scale", 1.05)), Color(rim, body * float(_cfg.get("feather_alpha", 0.3)))],
		"layers": [[1.0, rim], [0.93, c["edge"]], [0.72, Color(core, body * 0.7)], [0.5, core], [0.3, Color(deep, body * 0.85)]],
		"sheen": Color(c["gloss"]),
		"streak": Color(Palette.SB_GHOST.lightened(0.55), float(_cfg.get("streak_alpha", 0.4)) * w),
		"spec": Color(Palette.SB_GHOST.lightened(0.7), float(_cfg.get("spec_alpha", 0.55)) * w),
		"dots": [],
		"ripples": [],
	}
	if w > 0.0:
		var spots: Array = [Vector2(-0.42, -0.42), Vector2(-0.12, -0.5), Vector2(0.3, -0.28), Vector2(-0.55, -0.1), Vector2(0.12, 0.12),
			Vector2(0.45, 0.05), Vector2(-0.25, 0.3)]
		var px: float = float(_cfg.get("spec_px", 1.6))
		for i: int in mini(int(_cfg.get("spec_dots", 5)), spots.size()):
			out["dots"].append([spots[i], px * (1.0 if i % 2 == 0 else 0.65)])
	if not reduced_motion and s < 1.0 and w > 0.0:
		var rings: int = int(_cfg.get("ripple_rings", 2))
		var hz: float = float(_cfg.get("ripple_hz", 0.6))
		for k: int in rings:
			var ph: float = fposmod(now_s * hz + float(k) / float(maxi(1, rings)), 1.0)
			out["ripples"].append([lerpf(0.3, 0.95, ph), float(_cfg.get("ripple_alpha", 0.22)) * (1.0 - ph) * (1.0 - s) * w])
	return out


## Drawing for the room view: [[SORT_Y, callable]] while the pool or its stain shows, else empty.
func items(room_id: String) -> Array:
	if room_id != ROOM or _stage == null or _stage.layout == null or _stage.sim == null:
		return []
	var wet: float = wetness(_stage.elapsed(), _stage.sim.clock.total_minutes)
	var room: RoomState = _stage.sim.house.rooms.get(ROOM)
	if not is_up() and not shows_stain(room != null and room.cleanliness == RoomState.Cleanliness.DIRTY):
		return []
	var bed: Vector2 = bed_of(_stage.layout)
	var toward := Vector2(0.5, 0.65)
	for piece: Dictionary in _stage.layout.pieces(ROOM):
		if String(piece.get("kind", "")) == String(_cfg.get("toward_kind", "rug")):
			toward = Vector2(float(piece["u"]), float(piece["v"]))
	if bed.x < 0.0:
		return []
	var s: float = spread(_stage.elapsed(), _stage.reduced_motion)
	var shape: PackedVector2Array = outline(s, origin(bed), toward, _stage.layout.size(ROOM))
	return [[SORT_Y, _draw_pool.bind(shape, wet, look(wet, s, _stage.elapsed(), _stage.reduced_motion))]]


func _draw_pool(shape_uv: PackedVector2Array, wet: float, lk: Dictionary) -> void:
	var canvas: RoomStage = _stage
	var c: Dictionary = colors(wet)
	var pts := PackedVector2Array()
	var centre := Vector2.ZERO
	for p: Vector2 in shape_uv:
		centre += p
	centre /= float(maxi(1, shape_uv.size()))
	for p: Vector2 in shape_uv:
		pts.append(RoomGeometry.to_screen(p))
	var mid: Vector2 = RoomGeometry.to_screen(centre)
	var tex: Texture2D = _texture()
	if tex != null:   # the cut image as the fill, mapped over the pool's bounds
		var box: Rect2 = Rect2(pts[0], Vector2.ZERO)
		for p: Vector2 in pts:
			box = box.expand(p)
		var uvs := PackedVector2Array()
		for p: Vector2 in pts:
			uvs.append((p - box.position) / box.size.max(Vector2.ONE))
		canvas.draw_colored_polygon(pts, Color(1, 1, 1, (c["edge"] as Color).a), uvs, tex)
	else:   # depth: a soft feathered edge, a darker rim band, the body, then darker cores inward
		var feather: Array = lk["feather"]
		canvas.draw_colored_polygon(_scaled(pts, mid, float(feather[0])), feather[1])
		for layer: Array in lk["layers"]:
			canvas.draw_colored_polygon(_scaled(pts, mid, float(layer[0])), layer[1])
	var half: Vector2 = Vector2.ZERO
	for p: Vector2 in pts:
		half = half.max((p - mid).abs())
	for ripple: Array in lk["ripples"]:   # faint rings moving outward while it spreads
		var ring_in: PackedVector2Array = _scaled(pts, mid, float(ripple[0]))
		ring_in.append(ring_in[0])
		canvas.draw_polyline(ring_in, Color(c["gloss"], float(ripple[1])), 1.0, true)
	if wet > 0.0:   # the gloss: a soft sheen, a bright streak along it, small specular dots
		var sheen: Vector2 = mid + Vector2(-0.28 * half.x, -0.38 * half.y)
		canvas.draw_colored_polygon(Ink.ellipse(sheen, half.x * 0.34, half.y * 0.13, 16), lk["sheen"])
		var streak := PackedVector2Array()
		for i: int in 9:
			var x: float = lerpf(-0.24, 0.2, i / 8.0)
			streak.append(sheen + Vector2(x * half.x, -0.04 * half.y + 0.12 * half.y * pow(x / 0.24, 2.0)))
		canvas.draw_polyline(streak, lk["streak"], maxf(1.0, half.y * 0.05), true)
		for dot: Array in lk["dots"]:
			var at: Vector2 = mid + Vector2((dot[0] as Vector2).x * half.x, (dot[0] as Vector2).y * half.y)
			canvas.draw_circle(at, float(dot[1]), lk["spec"])
		var ring := pts.duplicate()
		ring.append(pts[0])
		canvas.draw_polyline(ring, c["rim"], float(_cfg.get("rim_px", 1.5)), true)


static func _scaled(pts: PackedVector2Array, mid: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(mid + (p - mid) * k)
	return out


func _texture() -> Texture2D:
	var path: String = String(_cfg.get("texture", ""))
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null


func _settings(reduced_motion: bool) -> Dictionary:
	var base: Dictionary = _cfg.duplicate()
	if reduced_motion:
		base.merge(_cfg.get("reduced", {}), true)
	return base


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	if anomaly_id == ID and _stage != null:
		start(_stage.elapsed(), _stage.sim.clock.total_minutes, targets)
		_listen_frames()


## Tells the logic ([method AnomalySystem.end_from_view]) once the pool has dried (the visual's
## end), so the parents stay terrified for the whole anomaly and flee after it, at any game speed.
## Advances the drying itself, so it ends with the bedroom off screen. True while still running.
func release_if_ended(now_s: float, minute: int) -> bool:
	if not _awaiting_end:
		return false
	wetness(now_s, minute)
	if is_up():
		return true
	_awaiting_end = false
	if system != null:
		system.end_from_view(ID)
	return false


func _listen_frames() -> void:
	if _stage != null and _stage.is_inside_tree() and not _stage.get_tree().process_frame.is_connected(_on_frame):
		_stage.get_tree().process_frame.connect(_on_frame)


func _on_frame() -> void:
	if not release_if_ended(_stage.elapsed(), _stage.sim.clock.total_minutes) and _stage.is_inside_tree():
		_stage.get_tree().process_frame.disconnect(_on_frame)


func _dry() -> void:
	_hand_back()
	_clear()
	_stained = true


## Hands the targets back to [FamilyMotion] where they were drawn ([method shown]: the wake point
## beside the bed, standing, facing the camera), the moment the pool dries and the override ends —
## from whichever caller dries it first (the frame hook or the drawing), so no frame shows them
## anywhere else and the flee walk starts from that point (user feedback 2026-12-05: they jumped
## from beside the bed to their old spot, then ran).
func _hand_back() -> void:
	if _stage == null or _stage.motion == null or _stage.sim == null or _stage.layout == null:
		return
	var bed: Vector2 = bed_of(_stage.layout)
	if bed.x < 0.0:
		return
	var room_m: Vector2 = _stage.layout.size(ROOM)
	for i: int in _stage.sim.routines.size():
		var order: int = _targets.find(_stage.sim.routines[i].schedule.npc_id)
		if order >= 0 and _stage.motion.room_of(i) == ROOM:
			_stage.motion.place(i, ROOM, wake_uv(order, bed, room_m), Vector2(0, 1), "stand")


func _clear() -> void:
	_fired_s = -1.0
	_fade_from = -1.0
	_targets.clear()
