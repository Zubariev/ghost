## The tower (sprint 004, S4-04; design/anomalies.md R4, nod: Poltergeist): when the kitchen's
## anomaly fires, the counter's cupboard doors hang open and the room's own chairs (only those in
## the furniture data, never duplicated: [method chairs]) lift off the floor and float slowly
## around the room, bobbing and turning over a faint ghost-cyan shadow, then settle back to their
## places (user feedback 2026-12-05: two chairs are not enough for a tower). With
## [code]mode[/code] "stack" and at least [code]stack_from[/code] chairs they stack on the table
## instead (the original tower). Whoever it hit (grandma) plays her fright clip.
## Drawn in code from the existing paintings, no new image: the chair sprites stacked and turned
## (the top sways most), each counter door shown as a dark opening with its own painted door
## narrowed beside it, swung toward the room (as [WindowSwing] turns its leaves).
## [br]Timing: the chairs lift (or drop into the stack) over [code]rise_seconds[/code] (real time),
## stay up [code]hold_minutes[/code] game minutes (to the end of that hour with
## [code]to_hour_end[/code]), then settle back (or the stack fades) over [code]fade_seconds[/code].
## Reduced motion: the chairs only rise and settle slowly, no bob, drift, turn or sway.
## [br]Presentation only: [AnomalySystem] decides when it fires and the resolve hit; this never
## changes the simulation, is never saved, and the floor chairs it hides are drawn-only pieces.
## It only tells the logic when the chairs have settled ([method release_if_ended]), so
## she backs out after it.
## Numbers: [code]anomalies.json[/code] → tower → [code]visual[/code].
class_name AnomalyTower
extends RefCounted

const ID: String = "tower"
const ROOM: String = "kitchen"

var _cfg: Dictionary
var _stage: RoomStage
var _fired_s: float = -1.0
var _fired_min: int = -1
var _fade_from: float = -1.0
var _targets: Array[String] = []
## The logic told when the targets' fright ends (set by [method attach]; null in tests of the look).
var system: AnomalySystem
## The logic still waits to hear that this run's visual has ended.
var _awaiting_end: bool = false


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data and listens for the anomaly firing ([param stage] draws it).
static func attach(system: AnomalySystem, stage: RoomStage) -> AnomalyTower:
	var tower := AnomalyTower.new(system.anomaly(ID).get("visual", {}))
	tower._stage = stage
	tower.system = system
	system.set_fright_view(ID, true)
	system.anomaly_fired.connect(tower._on_fired)
	return tower


## Starts the beat at [param now_s] (real seconds, any steady clock) and game minute [param minute].
func start(now_s: float, minute: int, targets: Array[String]) -> void:
	_fired_s = now_s
	_fired_min = minute
	_fade_from = -1.0
	_targets = targets.duplicate()
	_awaiting_end = true


## True while the tower is up (risen, standing or fading).
func is_up() -> bool:
	return _fired_s >= 0.0


## The game minute the tower starts to fade.
func end_minute() -> int:
	var end: int = _fired_min + int(_cfg.get("hold_minutes", 45))
	if bool(_cfg.get("to_hour_end", false)):
		end = ceili(end / 60.0) * 60
	return end


## How far the chairs have dropped into place, 0..1 (1 at once with reduced motion).
func rise(now_s: float, reduced_motion: bool) -> float:
	var secs: float = float(_cfg.get("rise_seconds", 0.8))
	if not is_up():
		return 0.0
	if reduced_motion or secs <= 0.0:
		return 1.0
	return smoothstep(0.0, 1.0, clampf((now_s - _fired_s) / secs, 0.0, 1.0))


## The tower's opacity now: fades in with the rise (reduced motion: the only motion), stands at 1,
## and fades out from the first moment seen at or after [method end_minute]. Seen more than one game
## minute late (the ghost was elsewhere), it is simply gone. Clears itself once faded.
func alpha(now_s: float, minute: int, reduced_motion: bool) -> float:
	if not is_up():
		return 0.0
	if minute < _fired_min:   # the clock went back (a load): forget it
		_clear()
		return 0.0
	var a: float = 1.0
	if reduced_motion:
		a = clampf((now_s - _fired_s) / maxf(0.001, float(_cfg.get("rise_seconds", 0.8))), 0.0, 1.0)
	if minute >= end_minute():
		if _fade_from < 0.0:
			if minute > end_minute() + 1:
				_clear()
				return 0.0
			_fade_from = now_s
		var fade: float = 1.0 - (now_s - _fade_from) / maxf(0.001, float(_cfg.get("fade_seconds", 1.5)))
		if fade <= 0.0:
			_clear()
			return 0.0
		a = minf(a, fade)
	return a


## Sway of stack layer [param layer] (0 = bottom) in degrees: higher chairs sway more; none with
## reduced motion.
func wobble_deg(now_s: float, layer: int, reduced_motion: bool) -> float:
	if reduced_motion or not is_up():
		return 0.0
	var n: int = maxi(1, (_cfg.get("stack", []) as Array).size())
	var hz: float = float(_cfg.get("wobble_hz", 0.6))
	return float(_cfg.get("wobble_deg", 2.5)) * sin(TAU * hz * (now_s - _fired_s)) * float(layer + 1) / float(n)


## The room's own chairs among [param pieces] (the floor pieces of [code]hide_kinds[/code]): the
## only chairs the anomaly moves; it never adds any.
func chairs(pieces: Array) -> Array:
	var kinds: Array = _cfg.get("hide_kinds", ["chair"])
	var out: Array = []
	for piece: Dictionary in pieces:
		if kinds.has(String(piece.get("kind", ""))):
			out.append(piece)
	return out


## "stack" (a tower on the table) only with [code]mode[/code] "stack" and at least
## [code]stack_from[/code] chairs; else "float" (the default).
func mode(chair_count: int) -> String:
	if String(_cfg.get("mode", "float")) == "stack" and chair_count >= int(_cfg.get("stack_from", 3)):
		return "stack"
	return "float"


## Where floating chair [param i] (home [param home] on the floor) is now: {uv (floor point under
## it), lift_m (height above the floor), rot_deg, up (0 on the floor .. 1 fully up)}. Home and on
## the floor when not up; back home as it settles.
func float_pose(i: int, home: Vector2, now_s: float, minute: int, reduced_motion: bool) -> Dictionary:
	var a: float = alpha(now_s, minute, reduced_motion)
	if not is_up():
		return {"uv": home, "lift_m": 0.0, "rot_deg": 0.0, "up": 0.0}
	var f: Dictionary = _cfg.get("float", {})
	var lift: float = float(f.get("lift_m", 0.9))
	if reduced_motion:
		return {"uv": home, "lift_m": lift * a, "rot_deg": 0.0, "up": a}
	var up: float = rise(now_s, false) * smoothstep(0.0, 1.0, a)
	var e: float = now_s - _fired_s
	var ph: float = float(i) * 2.1
	var w: float = TAU * float(f.get("drift_hz", 0.08))
	var drift := Vector2((sin(w * e + ph) - sin(ph)) * float(f.get("drift_u", 0.15)),
		(sin(w * 0.73 * e + ph * 1.7) - sin(ph * 1.7)) * float(f.get("drift_v", 0.1)))
	var edge: float = float(f.get("edge", 0.08))
	var uv: Vector2 = (home + drift * up).clamp(Vector2(edge, edge), Vector2(1.0 - edge, 1.0 - edge))
	var bob: float = float(f.get("bob_m", 0.06)) * sin(TAU * float(f.get("bob_hz", 0.5)) * e + ph)
	var rot: float = float(f.get("rot_deg", 12.0)) * sin(TAU * float(f.get("rot_hz", 0.2)) * e + ph * 0.6)
	return {"uv": uv, "lift_m": (lift + bob) * up, "rot_deg": rot * up, "up": up}


## Whether [param npc_id] is terrified now: one of the targets, for the whole anomaly, until the
## chairs have settled (user decision 2026-12-05; the fright clip holds its last pose).
func is_frightened(npc_id: String, _now_s: float = 0.0) -> bool:
	return is_up() and _targets.has(npc_id)


## Whether the floor [param piece] in [param room_id] is hidden (its chair is up on the tower).
func hides(piece: Dictionary, room_id: String) -> bool:
	return is_up() and room_id == ROOM and (_cfg.get("hide_kinds", []) as Array).has(String(piece.get("kind", "")))


## Depth-sorted drawing for the room view: [[screen y, callable], ...] (empty when not shown).
func items(room_id: String) -> Array:
	if room_id != ROOM or not is_up() or _stage == null or _stage.visuals == null:
		return []
	var now: float = _stage.elapsed()
	var a: float = alpha(now, _stage.sim.clock.total_minutes, _stage.reduced_motion)
	if a <= 0.0:
		return []
	var out: Array = []
	var doors: Dictionary = _cfg.get("doors", {})
	var pieces: Array = _stage.layout.pieces(room_id)
	var own: Array = chairs(pieces)
	var stacking: bool = mode(own.size()) == "stack"
	if not stacking:
		for i: int in own.size():
			var home := Vector2(float(own[i]["u"]), float(own[i]["v"]))
			var pose: Dictionary = float_pose(i, home, now, _stage.sim.clock.total_minutes, _stage.reduced_motion)
			out.append([RoomGeometry.to_screen(pose["uv"]).y, _draw_floating.bind(own[i], pose)])
	for piece: Dictionary in pieces:
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		var y: float = RoomGeometry.to_screen(uv).y
		if stacking and String(piece["kind"]) == "kitchen_table":
			out.append([y + 0.02, _draw_tower.bind(uv, now, a, own.size())])
		elif String(piece["kind"]) == String(doors.get("kind", "counter")):
			out.append([y + 0.01, _draw_doors.bind(uv, a)])
	return out


## One of the room's chairs afloat: its faint ghost-cyan shadow on the floor, the chair lifted and
## turned above it, a little cold tint the higher it is.
func _draw_floating(piece: Dictionary, pose: Dictionary) -> void:
	var canvas: RoomStage = _stage
	var kind: String = String(piece["kind"])
	var variant: String = String(piece.get("variant", ""))
	var tex: Texture2D = canvas.visuals.texture_for(kind, variant, &"", ROOM)
	if tex == null:
		return
	var f: Dictionary = _cfg.get("float", {})
	var uv: Vector2 = pose["uv"]
	var up: float = float(pose["up"])
	var depth: float = RoomGeometry.scale_at(uv.y)
	var px_m: float = RoomGeometry.ART_PX_PER_M * depth
	var foot: Vector2 = RoomGeometry.to_screen(uv)
	var shadow_r: float = float(f.get("shadow_m", 0.28)) * px_m
	canvas.draw_colored_polygon(Ink.ellipse(foot, shadow_r, shadow_r * 0.3, 20), Color(Palette.SB_GHOST, float(f.get("shadow_alpha", 0.22)) * up))
	var rect: Rect2 = canvas.visuals.sprite_rect(kind, variant, &"", foot - Vector2(0, float(pose["lift_m"]) * px_m), depth, ROOM)
	var c: Vector2 = rect.get_center()
	var flip: float = -1.0 if bool(piece.get("flip", false)) else 1.0
	canvas.draw_set_transform_matrix(Transform2D(deg_to_rad(float(pose["rot_deg"])), Vector2(flip, 1.0), 0.0, c))
	canvas.draw_texture_rect(tex, Rect2(-rect.size * 0.5, rect.size), false, Color.WHITE.lerp(Palette.SB_GHOST, float(f.get("tint", 0.18)) * up))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_tower(uv: Vector2, now: float, a: float, chair_count: int) -> void:
	var canvas: RoomStage = _stage
	var depth: float = RoomGeometry.scale_at(uv.y)
	var px_m: float = RoomGeometry.ART_PX_PER_M * depth
	var base: Vector2 = RoomGeometry.project(uv, float(_cfg.get("table_top_m", 0.66)))
	var r: float = rise(now, canvas.reduced_motion)
	var drop: float = (1.0 - r) * float(_cfg.get("drop_m", 0.5)) * px_m
	var stack: Array = _cfg.get("stack", [])
	var sway := 0.0
	for i: int in mini(stack.size(), chair_count):   # never more chairs than the room has
		var layer: Dictionary = stack[i]
		var key: PackedStringArray = String(layer.get("kind", "chair")).split(":")
		var variant: String = key[1] if key.size() > 1 else ""
		var tex: Texture2D = canvas.visuals.texture_for(key[0], variant, &"", ROOM)
		if tex == null:
			continue
		sway += wobble_deg(now, i, canvas.reduced_motion)
		var size: Vector2 = tex.get_size() * canvas.visuals.scale(key[0], variant, ROOM) * depth
		var centre: Vector2 = base + Vector2(float(layer.get("dx_m", 0.0)), -float(layer.get("centre_m", 0.5))) * px_m
		centre.y -= drop * float(i + 1)   # later chairs fall from higher up
		# the whole stack sways round the table top; each chair keeps its own turn
		var around: Transform2D = Transform2D(deg_to_rad(sway), base) * Transform2D(0.0, -base)
		canvas.draw_set_transform_matrix(around * Transform2D(deg_to_rad(float(layer.get("rot_deg", 0.0))), centre))
		canvas.draw_texture_rect(tex, Rect2(-size * 0.5, size), bool(layer.get("flip", false)), Color(1, 1, 1, a * clampf(r * 1.5 - i * 0.15, 0.0, 1.0)))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_doors(uv: Vector2, a: float) -> void:
	var canvas: RoomStage = _stage
	var doors: Dictionary = _cfg.get("doors", {})
	var kind: String = String(doors.get("kind", "counter"))
	var tex: Texture2D = canvas.visuals.texture_for(kind, "", &"", ROOM)
	if tex == null:
		return
	var rect: Rect2 = canvas.visuals.sprite_rect(kind, "", &"", RoomGeometry.to_screen(uv), RoomGeometry.scale_at(uv.y), ROOM)
	var img: Vector2 = tex.get_size()
	var shade: float = 1.0 - float(doors.get("shade", 0.3))
	for d: Array in doors.get("rects", []):
		var frac := Rect2(float(d[0]), float(d[1]), float(d[2]), float(d[3]))
		var opening := Rect2(rect.position + frac.position * rect.size, frac.size * rect.size)
		canvas.draw_rect(opening, Color(Palette.SB_CHARCOAL.darkened(0.45), float(doors.get("opening_alpha", 0.85)) * a))
		var leaf_w: float = opening.size.x * float(doors.get("leaf", 0.32))
		var left: bool = String(d[4]) == "l"
		var leaf := Rect2(Vector2(opening.position.x - leaf_w if left else opening.end.x, opening.position.y - opening.size.y * 0.04),
			Vector2(leaf_w, opening.size.y * 1.08))   # turned toward the room: a little taller at its free edge
		canvas.draw_texture_rect_region(tex, leaf, Rect2(frac.position * img, frac.size * img), Color(shade, shade, shade, a))


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	if anomaly_id == ID and _stage != null:
		start(_stage.elapsed(), _stage.sim.clock.total_minutes, targets)
		_listen_frames()


## Tells the logic ([method AnomalySystem.end_from_view]) once the chairs have settled (the
## visual's end: [method alpha] cleared it), so the targets stay terrified for the whole anomaly
## and flee after it, at any game speed (rule 7, user decision 2026-12-05). Advances the fade
## itself, so it ends even with the kitchen off screen. Returns true while still running.
func release_if_ended(now_s: float, minute: int, reduced_motion: bool) -> bool:
	if not _awaiting_end:
		return false
	alpha(now_s, minute, reduced_motion)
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
	if not release_if_ended(_stage.elapsed(), _stage.sim.clock.total_minutes, _stage.reduced_motion) and _stage.is_inside_tree():
		_stage.get_tree().process_frame.disconnect(_on_frame)


func _clear() -> void:
	_fired_s = -1.0
	_fade_from = -1.0
	_targets.clear()
