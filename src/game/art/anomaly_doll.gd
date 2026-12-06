## The tea party (sprint 004; design/anomalies.md R10; easter egg in BEHAVIOUR only, user 2026-12-05):
## the ghost's dead daughter's porcelain doll (pale face, dark ringlets, a dark Edwardian dress, a
## black mourning sash) sits on the children's bedroom toy box. When the anomaly fires its head
## snaps round to the girl, it climbs down stiffly, walks toward her with a stiff, jerky waddle,
## stops in front of her, sets a tiny tea service on the floor beside itself (a teapot and a cup;
## user feedback 2026-12-05: by her, not by the toy box) and holds out a cup, its head tilting in small snaps, its painted smile a little too wide. Then it is simply back
## on the toy box and the tea set is gone. It never attacks. No film character's look, name, props
## or lines: only the behaviour nods (the still doll whose head turns, the stiff walk).
## [br]Placeholder until a painted sprite exists ([code]doll.sprite[/code], drops in without code
## changes): a small code-drawn cutout of shapes (head, body, arms, legs) so it can move. On the
## floor it is depth-sorted by its feet like a small person ([method RoomStage.person_sort_y]); on
## the lid just in front of the toy box.
## Its height is a share of the girl's ([code]doll.height_of_target[/code] of her rig's
## [code]height_m[/code], user feedback 2026-12-05: about 40-45%), in the room's depth scale.
## [br]Timing in real seconds from firing ([method timing]): start_delay, turn, stand, walk
## (distance / walk_speed, in steps), set, offer, return. The girl is terrified from the firing to the
## end ([method end_s]); then the view tells the logic ([method release_if_ended]) and she flees.
## Reduced motion: the [code]reduced[/code] numbers — slower, the head turns smoothly, the walk
## glides with no rock, the tilt is a slow sway, no snaps. Nothing flashes (the room's lamps
## flicker through [AnomalyLamps], capped at 3 flashes a second).
## [br]Presentation only: never changes the simulation, never saved.
## Numbers: [code]anomalies.json[/code] → tea_party → [code]visual[/code].
## [br]Sound (2026-12-06): [method cues_between] names the moments it makes a sound (the head snap,
## the walk); the stage passes them on ([signal RoomStage.sound_cue]) as "tea_party:<cue>".
class_name AnomalyDoll
extends RefCounted

const ID: String = "tea_party"
const ROOM: String = "children_bedroom"
const TARGET: String = "daughter"
## The phases in order ([method phase]).
const PHASES: Array[String] = ["sit", "turn", "stand", "walk", "set", "offer", "return"]
## Where the code-drawn figure's head top sits, as a share of its height unit (scales it to its height).
const FIGURE_TOP: float = 0.905

var _cfg: Dictionary
var _stage: RoomStage
var _fired_s: float = -1.0
var _targets: Array[String] = []
var _home := Vector2(0.5, 0.08)
var _stop := Vector2(0.5, 0.5)
var _girl := Vector2(0.5, 0.5)
## The logic told when the targets' fright ends (set by [method attach]; null in tests of the look).
var system: AnomalySystem
var _awaiting_end: bool = false
var _sprite: Texture2D
var _sprite_tried: bool = false
var _cue_s: float = -1.0   # the last second looked at for sound cues


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data and listens for the anomaly firing ([param stage] draws it).
static func attach(anomaly_system: AnomalySystem, stage: RoomStage) -> AnomalyDoll:
	var doll := AnomalyDoll.new(anomaly_system.anomaly(ID).get("visual", {}))
	doll._stage = stage
	doll.system = anomaly_system
	anomaly_system.set_fright_view(ID, true)
	anomaly_system.anomaly_fired.connect(doll._on_fired)
	return doll


## Starts the sequence at [param now_s]: the doll leaves the toy box at floor point [param home]
## and walks to stop in front of the girl at [param target_uv] ([method stop_uv]).
func start(now_s: float, targets: Array[String], home: Vector2, target_uv: Vector2) -> void:
	_fired_s = now_s
	_targets = targets.duplicate()
	_home = home
	_girl = target_uv
	_stop = stop_uv(target_uv)
	_awaiting_end = true
	_cue_s = now_s - 0.001


## True from the firing until the sequence has ended.
func is_running(now_s: float, reduced_motion: bool) -> bool:
	return _fired_s >= 0.0 and now_s >= _fired_s and now_s < end_s(reduced_motion)


## The timing numbers in use (the [code]reduced[/code] set over the normal one with reduced motion).
func timing(reduced_motion: bool) -> Dictionary:
	var t: Dictionary = {"start_delay": 0.6, "turn_seconds": 0.08, "stand_seconds": 0.8, "set_seconds": 1.5,
		"walk_speed": 0.1, "step_seconds": 0.4, "offer_seconds": 6.0, "return_seconds": 1.2,
		"tilt_deg": 16.0, "tilt_every": 1.6, "rock_deg": 7.0, "leg_deg": 14.0}
	for key: String in t.keys():
		t[key] = float(_cfg.get(key, t[key]))
	if reduced_motion:
		var r: Dictionary = _cfg.get("reduced", {})
		for key: String in r.keys():
			t[key] = float(r[key])
	return t


## The floor point the doll stops at: [code]stop_uv[/code] off the girl's shown floor point (beside
## and a little in front of her, nearer the camera, facing her), kept inside the floor
## ([code]edge[/code]); mirrored to her other side when that side is against a wall.
func stop_uv(target_uv: Vector2) -> Vector2:
	var off: Array = _cfg.get("stop_uv", [-0.05, 0.05])
	var side: Vector2 = Vector2(float(off[0]), float(off[1]))
	var e: float = float(_cfg.get("edge", 0.06))
	if target_uv.x + side.x < e or target_uv.x + side.x > 1.0 - e:
		side.x = -side.x
	return _inside(target_uv + side)


## Where the doll steps down to, in front of the toy box ([code]front_uv[/code] off its floor point).
func floor_start() -> Vector2:
	var off: Array = _cfg.get("front_uv", [0.0, 0.07])
	return _inside(_home + Vector2(float(off[0]), float(off[1])))


## Where the tea set stands on the floor: [code]tea_uv[/code] off the doll's stop in front of the
## girl, on the doll's far side from her ([code]tea_uv[/code].x away from her) and a little nearer
## the camera, so the set sits by her, between them and the viewer.
func tea_uv() -> Vector2:
	var off: Array = _cfg.get("tea_uv", [0.05, 0.03])
	return _inside(_stop + Vector2(-facing() * float(off[0]), float(off[1])))


## +1 when the girl is to the doll's right at its stop, -1 to its left (it faces her).
func facing() -> float:
	return 1.0 if _girl.x >= _stop.x else -1.0


## The doll's height in metres: [code]doll.height_of_target[/code] of [param target_height_m] (the
## girl's rig height), or [code]doll.height_m[/code] without a ratio.
func height_m(target_height_m: float) -> float:
	var d: Dictionary = _cfg.get("doll", {})
	if d.has("height_of_target") and target_height_m > 0.0:
		return float(d["height_of_target"]) * target_height_m
	return float(d.get("height_m", 0.4))


## Seconds from firing to the start of phase [param name] (-1 when there is no such phase).
func phase_start(name: String, reduced_motion: bool) -> float:
	var t: float = 0.0
	var d: Array[float] = durations(reduced_motion)
	for i: int in PHASES.size():
		if PHASES[i] == name:
			return t
		t += d[i]
	return -1.0


func _inside(uv: Vector2) -> Vector2:
	var e: float = float(_cfg.get("edge", 0.06))
	return uv.clamp(Vector2(e, e), Vector2(1.0 - e, 1.0 - e))


## Seconds the walk takes (its length over [code]walk_speed[/code] floor units a second, whole steps).
func walk_seconds(reduced_motion: bool) -> float:
	var t: Dictionary = timing(reduced_motion)
	var raw: float = floor_start().distance_to(_stop) / maxf(0.001, float(t["walk_speed"]))
	var step: float = maxf(0.05, float(t["step_seconds"]))
	return maxf(1.0, ceilf(raw / step)) * step


## Each phase's length in seconds, in [constant PHASES] order.
func durations(reduced_motion: bool) -> Array[float]:
	var t: Dictionary = timing(reduced_motion)
	return [float(t["start_delay"]), float(t["turn_seconds"]), float(t["stand_seconds"]), walk_seconds(reduced_motion),
		float(t["set_seconds"]), float(t["offer_seconds"]), float(t["return_seconds"])]


## Seconds from firing to the end (the doll back on the toy box, the tea set gone).
func sequence_seconds(reduced_motion: bool) -> float:
	var total: float = 0.0
	for d: float in durations(reduced_motion):
		total += d
	return total


## The real second the anomaly ends (-1 before firing).
func end_s(reduced_motion: bool) -> float:
	return _fired_s + sequence_seconds(reduced_motion) if _fired_s >= 0.0 else -1.0


## Where [param now_s] falls: {name (a [constant PHASES] entry, or "rest"), t (0..1 inside it),
## e (seconds into it)}. "rest" before firing and after the end.
func phase(now_s: float, reduced_motion: bool) -> Dictionary:
	if _fired_s < 0.0 or now_s < _fired_s or now_s >= end_s(reduced_motion):
		return {"name": "rest", "t": 0.0, "e": 0.0}
	var e: float = now_s - _fired_s
	var d: Array[float] = durations(reduced_motion)
	for i: int in PHASES.size():
		if e < d[i]:
			return {"name": PHASES[i], "t": clampf(e / maxf(0.001, d[i]), 0.0, 1.0), "e": e}
		e -= d[i]
	return {"name": "rest", "t": 0.0, "e": 0.0}


## How far the head has turned toward the girl, 0 (facing the room) .. 1: a snap in
## [code]turn_seconds[/code] (reduced motion: a slow eased turn); back to 0 at rest.
func head_turn(now_s: float, reduced_motion: bool) -> float:
	var p: Dictionary = phase(now_s, reduced_motion)
	match String(p["name"]):
		"rest", "sit":
			return 0.0
		"turn":
			return smoothstep(0.0, 1.0, float(p["t"])) if reduced_motion else (1.0 if float(p["t"]) >= 0.5 else 0.0)
		"return":
			return 1.0 if float(p["t"]) < 0.5 else 0.0
	return 1.0


## The head's tilt in degrees while it offers the cup: snapping between +-[code]tilt_deg[/code]
## every [code]tilt_every[/code] seconds (reduced motion: a slow small sway); 0 otherwise.
func head_tilt(now_s: float, reduced_motion: bool) -> float:
	var p: Dictionary = phase(now_s, reduced_motion)
	if String(p["name"]) != "offer":
		return 0.0
	var t: Dictionary = timing(reduced_motion)
	var local: float = float(p["t"]) * durations(reduced_motion)[5]
	if reduced_motion:
		return float(t["tilt_deg"]) * sin(TAU * local / maxf(0.1, float(t["tilt_every"]) * 2.0))
	var k: int = floori(local / maxf(0.05, float(t["tilt_every"])))
	return float(t["tilt_deg"]) * (1.0 if k % 2 == 0 else -1.0)


## How many tea pieces stand on the floor (0..2: the teapot, then its cup), and their opacity.
func tea(now_s: float, reduced_motion: bool) -> Dictionary:
	var p: Dictionary = phase(now_s, reduced_motion)
	match String(p["name"]):
		"set":
			return {"pieces": mini(2, 1 + floori(float(p["t"]) * 2.0)), "alpha": 1.0}
		"offer":
			return {"pieces": 2, "alpha": 1.0}
		"return":
			return {"pieces": 2, "alpha": 1.0 - float(p["t"])}
	return {"pieces": 0, "alpha": 0.0}


## The doll's pose now: {uv (floor point under it), lift_m (above the floor: the lid when seated),
## seated, rock_deg (the stiff side-to-side rock), leg (-1..1 legs apart), offer (cup held out),
## turn, tilt_deg, alpha, dir (+1 the girl is to its right)}.
func pose(now_s: float, reduced_motion: bool) -> Dictionary:
	var t: Dictionary = timing(reduced_motion)
	var lid: float = float(_cfg.get("lid_m", 0.42))
	var dir: float = facing()
	var out: Dictionary = {"uv": _home, "lift_m": lid, "seated": true, "rock_deg": 0.0, "leg": 0.0, "offer": false,
		"turn": head_turn(now_s, reduced_motion), "tilt_deg": head_tilt(now_s, reduced_motion), "alpha": 1.0, "dir": dir}
	var p: Dictionary = phase(now_s, reduced_motion)
	var u: float = float(p["t"])
	match String(p["name"]):
		"stand":
			var k: float = u if reduced_motion else floorf(u * 3.0) / 2.0   # stiff: three jerks down
			k = clampf(k, 0.0, 1.0)
			out["uv"] = _home.lerp(floor_start(), k)
			out["lift_m"] = lid * (1.0 - k)
			out["seated"] = k < 0.34
		"set":   # in front of her, laying the tea set down beside itself
			out["uv"] = _stop
			out["lift_m"] = 0.0
			out["seated"] = false
		"walk":
			out["seated"] = false
			out["lift_m"] = 0.0
			out["uv"] = floor_start().lerp(_stop, walk_progress(u, reduced_motion))
			var step: float = maxf(0.05, float(t["step_seconds"]))
			var n: int = floori(u * walk_seconds(reduced_motion) / step)
			var side: float = 1.0 if n % 2 == 0 else -1.0
			if reduced_motion:
				out["leg"] = 0.4 * sin(PI * u * walk_seconds(reduced_motion) / step)
			else:
				out["rock_deg"] = float(t["rock_deg"]) * side
				out["leg"] = side
		"offer":
			out["uv"] = _stop
			out["lift_m"] = 0.0
			out["seated"] = false
			out["offer"] = true
		"return":   # gone from in front of her, then back on the lid
			if u < 0.5:
				out["uv"] = _stop
				out["lift_m"] = 0.0
				out["seated"] = false
				out["offer"] = true
				out["alpha"] = 1.0 - u * 2.0
			else:
				out["alpha"] = (u - 0.5) * 2.0
	return out


## The walk's progress 0..1 at [param u] (0..1 of its time): whole steps, each a lurch over its
## first part then a dead stop (reduced motion: an even glide).
func walk_progress(u: float, reduced_motion: bool) -> float:
	if reduced_motion:
		return clampf(u, 0.0, 1.0)
	var step: float = maxf(0.05, float(timing(false)["step_seconds"]))
	var n: float = maxf(1.0, roundf(walk_seconds(false) / step))
	var x: float = clampf(u, 0.0, 1.0) * n
	var k: float = minf(floorf(x), n - 1.0)
	var lurch: float = clampf(float(_cfg.get("lurch", 0.35)), 0.05, 1.0)
	return (k + smoothstep(0.0, lurch, x - k)) / n


## Whether [param npc_id] is terrified now: a target, from the firing to the end.
func is_frightened(npc_id: String, now_s: float, reduced_motion: bool) -> bool:
	return _targets.has(npc_id) and is_running(now_s, reduced_motion)


## The doll's sort depth for [param p] (a [method pose]): seated, just in front of the toy box at
## [param home]; on the floor by its feet like a small person.
static func sort_y(p: Dictionary, home: Vector2) -> float:
	if bool(p["seated"]):
		return RoomGeometry.to_screen(home).y + 0.02
	return RoomStage.person_sort_y(p["uv"], false, INF)


## Depth-sorted drawing for the room view: [[screen y, callable], ...]. At rest the doll sits on the
## toy box ([code]show_at_rest[/code]).
func items(room_id: String) -> Array:
	if room_id != ROOM or _stage == null or _stage.layout == null:
		return []
	var now: float = _stage.elapsed()
	var rm: bool = _stage.reduced_motion
	var box := Vector2(-1, -1)
	for piece: Dictionary in _stage.layout.pieces(room_id):
		if String(piece["kind"]) == String(_cfg.get("anchor_kind", "toy_box")):
			box = Vector2(float(piece["u"]), float(piece["v"]))
	if box.x < 0.0:
		return []
	if not is_running(now, rm):
		_home = box
		if not bool(_cfg.get("show_at_rest", true)):
			return []
	var out: Array = []
	var p: Dictionary = pose(now, rm)
	out.append([sort_y(p, _home), _draw_doll.bind(p)])
	var tea_now: Dictionary = tea(now, rm)
	if int(tea_now["pieces"]) > 0:
		out.append([RoomGeometry.to_screen(tea_uv()).y, _draw_tea.bind(tea_uv(), int(tea_now["pieces"]), float(tea_now["alpha"]))])
	return out


func _draw_doll(p: Dictionary) -> void:
	var canvas: RoomStage = _stage
	var d: Dictionary = _cfg.get("doll", {})
	var uv: Vector2 = p["uv"]
	var ppm: float = RoomGeometry.ART_PX_PER_M * RoomGeometry.scale_at(uv.y)
	var h: float = height_m(_target_height_m()) * ppm / FIGURE_TOP
	var foot: Vector2 = RoomGeometry.to_screen(uv) - Vector2(0, float(p["lift_m"]) * ppm)
	var a: float = float(p["alpha"])
	if a <= 0.001:
		return
	if not bool(p["seated"]) and float(p["lift_m"]) < 0.01:
		canvas.draw_colored_polygon(Ink.ellipse(foot, h * 0.22, h * 0.06, 16), Color(Palette.SB_SHADOW, Palette.SB_SHADOW.a * a))
	var body_xf := Transform2D(deg_to_rad(float(p["rock_deg"])), foot) * Transform2D(0.0, -foot)
	canvas.draw_set_transform_matrix(body_xf)
	var tex: Texture2D = _doll_texture(String(d.get("sprite", "")))
	if tex != null:
		var size := Vector2(h * tex.get_width() / tex.get_height(), h)
		canvas.draw_texture_rect(tex, Rect2(foot - Vector2(size.x * 0.5, size.y), size), float(p["dir"]) < 0.0, Color(1, 1, 1, a))
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var stocking := Color(Palette.SB_CREAM, a)
	var boot := Color(Palette.SB_CONTOUR, a)
	var dress := Color(Palette.SB_CHARCOAL.darkened(0.25), a)
	var sash := Color(Palette.SB_CHARCOAL.darkened(0.8), a)
	var porcelain := Color(Palette.SB_MOON, a)
	var hair := Color(Palette.SB_CONTOUR.darkened(0.3), a)
	var seated: bool = bool(p["seated"])
	var hip: Vector2 = foot + Vector2(0, -(0.03 if seated else 0.24) * h)
	# legs: stiff, swinging from the hip (seated: dangling over the lid's front)
	for side: float in [-1.0, 1.0]:
		var top: Vector2 = hip + Vector2(side * 0.055 * h, 0)
		var swing: float = deg_to_rad(float(timing(false)["leg_deg"]) * float(p["leg"]) * side)
		var down: Vector2 = Vector2(0, (0.16 if seated else 0.24) * h).rotated(swing)
		canvas.draw_line(top, top + down, stocking, 0.07 * h, true)
		canvas.draw_colored_polygon(Ink.ellipse(top + down + Vector2(0, -0.01 * h), 0.045 * h, 0.03 * h, 10), boot)
	# the dark Edwardian dress: hem to shoulders
	var dress_poly := PackedVector2Array([hip + Vector2(-0.19, 0.04) * h, hip + Vector2(0.19, 0.04) * h,
		hip + Vector2(0.085, -0.24) * h, hip + Vector2(0.1, -0.38) * h, hip + Vector2(-0.1, -0.38) * h, hip + Vector2(-0.085, -0.24) * h])
	canvas.draw_colored_polygon(dress_poly, dress)
	# the black mourning sash at the waist, its tail hanging at one side
	canvas.draw_rect(Rect2(hip + Vector2(-0.09, -0.26) * h, Vector2(0.18, 0.045) * h), sash)
	canvas.draw_colored_polygon(PackedVector2Array([hip + Vector2(0.06, -0.22) * h, hip + Vector2(0.1, -0.1) * h, hip + Vector2(0.04, -0.12) * h]), sash)
	canvas.draw_colored_polygon(Ink.ellipse(hip + Vector2(0, -0.375) * h, 0.08 * h, 0.025 * h, 12), Color(Palette.SB_CREAM, a))   # lace collar
	# arms: hanging, or the girl-side arm held out with a cup
	var dir: float = float(p["dir"])
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector2 = hip + Vector2(side * 0.1, -0.36) * h
		var reach: Vector2 = Vector2(side * 0.04, 0.2) * h
		if bool(p["offer"]) and side == dir:
			reach = Vector2(side * 0.21, -0.03) * h
		canvas.draw_line(shoulder, shoulder + reach, dress, 0.06 * h, true)
		canvas.draw_circle(shoulder + reach, 0.03 * h, porcelain)
		if bool(p["offer"]) and side == dir:
			_draw_cup(shoulder + reach + Vector2(0, -0.02 * h), 0.06 * h, a)
	# the head: tilted round the neck; the face slides toward the girl as it turns
	var neck: Vector2 = hip + Vector2(0, -0.39) * h
	canvas.draw_set_transform_matrix(body_xf * Transform2D(deg_to_rad(float(p["tilt_deg"])), neck) * Transform2D(0.0, -neck))
	var c: Vector2 = neck + Vector2(0, -0.13) * h
	var look: float = float(p["turn"]) * dir * 0.06 * h
	canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(-look * 0.4, -0.02 * h), 0.145 * h, 0.145 * h, 20), hair)
	for side: float in [-1.0, 1.0]:   # dark ringlets down both sides
		for i: int in 3:
			canvas.draw_circle(c + Vector2(side * 0.13 * h - look * 0.4, (0.0 + 0.055 * i) * h), 0.035 * h, hair)
	canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(look * 0.3, 0.01 * h), 0.115 * h, 0.125 * h, 20), porcelain)
	canvas.draw_colored_polygon(Ink.ellipse(c + Vector2(look * 0.3, -0.09 * h), 0.12 * h, 0.04 * h, 14), hair)   # fringe
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = c + Vector2(side * 0.045 * h + look, 0.0)
		canvas.draw_circle(eye, 0.018 * h, Color(Palette.SB_CHARCOAL.darkened(0.6), a))
		canvas.draw_circle(eye + Vector2(0, 0.045 * h), 0.022 * h, Color(Palette.SB_ROSE, 0.35 * a))   # painted cheeks
	var smile := PackedVector2Array()   # the painted smile, a little too wide for the face
	var wide: float = float(d.get("smile_width", 0.16))
	for i: int in 9:
		var x: float = lerpf(-wide * 0.5, wide * 0.5, i / 8.0)
		smile.append(c + Vector2(x * h + look, (0.055 + 0.03 * (1.0 - pow(x / (wide * 0.5), 2.0))) * h))
	canvas.draw_polyline(smile, Color(Palette.SB_CONTOUR, a), maxf(1.0, 0.012 * h), true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## A tiny porcelain cup (and saucer) centred at [param at], [param w] px wide.
func _draw_cup(at: Vector2, w: float, a: float) -> void:
	_stage.draw_colored_polygon(Ink.ellipse(at + Vector2(0, w * 0.35), w * 0.75, w * 0.18, 12), Color(Palette.SB_CREAM.darkened(0.08), a))
	_stage.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.5, -0.3) * w, at + Vector2(0.5, -0.3) * w,
		at + Vector2(0.35, 0.3) * w, at + Vector2(-0.35, 0.3) * w]), Color(Palette.SB_CREAM, a))
	_stage.draw_line(at + Vector2(-0.5, -0.3) * w, at + Vector2(0.5, -0.3) * w, Color(Palette.SB_GOLD, a), maxf(1.0, w * 0.1))


## The tea service on the floor at [param uv]: the teapot, then a cup beside it ([param pieces]).
func _draw_tea(uv: Vector2, pieces: int, a: float) -> void:
	if a <= 0.001:
		return
	var ppm: float = RoomGeometry.ART_PX_PER_M * RoomGeometry.scale_at(uv.y)
	var f: Vector2 = RoomGeometry.to_screen(uv)
	var s: float = float(_cfg.get("tea_m", 0.12)) * ppm
	var china := Color(Palette.SB_CREAM, a)
	var gold := Color(Palette.SB_GOLD, a)
	_stage.draw_colored_polygon(Ink.ellipse(f + Vector2(0.2 * s, 0), s * 1.1, s * 0.25, 16), Color(Palette.SB_SHADOW, Palette.SB_SHADOW.a * a))
	var body: Vector2 = f + Vector2(0, -0.45 * s)
	_stage.draw_line(body + Vector2(0.4, 0.05) * s, body + Vector2(0.78, -0.3) * s, china, 0.12 * s, true)   # spout
	_stage.draw_arc(body + Vector2(-0.48, 0) * s, 0.2 * s, PI * 0.5, PI * 1.5, 10, china, 0.08 * s, true)   # handle
	_stage.draw_colored_polygon(Ink.ellipse(body, 0.48 * s, 0.42 * s, 18), china)
	_stage.draw_line(body + Vector2(-0.46, 0) * s, body + Vector2(0.46, 0) * s, gold, maxf(1.0, 0.06 * s))
	_stage.draw_circle(body + Vector2(0, -0.45) * s, 0.08 * s, gold)   # the lid's knob
	if pieces >= 2:
		_draw_cup(f + Vector2(0.95, -0.15) * s, 0.45 * s, a)


func _doll_texture(path: String) -> Texture2D:
	if not _sprite_tried:
		_sprite_tried = true
		if not path.is_empty() and ResourceLoader.exists(path):
			_sprite = load(path)
	return _sprite


## The girl's floor point in the room (the room's middle when she is not shown there).
func _target_uv() -> Vector2:
	for i: int in _stage.sim.routines.size():
		if _stage.sim.routines[i].schedule.npc_id == TARGET:
			var placed: Dictionary = _stage.motion.person(i, ROOM) if _stage.motion != null else {}
			if not placed.is_empty():
				return placed["uv"]
	return Vector2(0.5, 0.5)


## The girl's rig height in metres (data [code]target_height_m[/code] without a rig).
func _target_height_m() -> float:
	if _stage != null and _stage.rigs.has(TARGET):
		return (_stage.rigs[TARGET] as CharacterRig).height_m
	return float(_cfg.get("target_height_m", 1.15))


func _box_uv() -> Vector2:
	if _stage.layout != null:
		for piece: Dictionary in _stage.layout.pieces(ROOM):
			if String(piece["kind"]) == String(_cfg.get("anchor_kind", "toy_box")):
				return Vector2(float(piece["u"]), float(piece["v"]))
	return _home


## The sound cues that fall after [param from_s] up to [param to_s]: "snap" as the head snaps
## round (the turn; none with reduced motion, where it turns smoothly) and "walk" as it starts its
## stiff walk to her and again every [code]walk_sound_every_s[/code] while it walks. Empty before firing.
func cues_between(from_s: float, to_s: float, reduced_motion: bool) -> Array[String]:
	var out: Array[String] = []
	if _fired_s < 0.0:
		return out
	var snap: float = _fired_s + phase_start("turn", reduced_motion)
	if not reduced_motion and snap > from_s and snap <= to_s:
		out.append("snap")
	# the steps repeat every walk_sound_every_s until she stops (user 2026-12-06: the sound ended early)
	var walk: float = _fired_s + phase_start("walk", reduced_motion)
	var walk_end: float = walk + walk_seconds(reduced_motion)
	var every: float = maxf(0.1, float(_cfg.get("walk_sound_every_s", INF)))
	var at: float = walk
	while at < walk_end:
		if at > from_s and at <= to_s:
			out.append("walk")
		at += every
	return out


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	if anomaly_id == ID and _stage != null:
		start(_stage.elapsed(), targets, _box_uv(), _target_uv())
		_listen_frames()


## Tells the logic ([method AnomalySystem.end_from_view]) once [param now_s] passes the end, so the
## girl flees after it at any game speed (rule 7). Returns true while still running.
func release_if_ended(now_s: float, reduced_motion: bool) -> bool:
	if not _awaiting_end:
		return false
	if now_s < end_s(reduced_motion):
		return true
	_awaiting_end = false
	if system != null:
		system.end_from_view(ID)
	return false


func _listen_frames() -> void:
	if _stage != null and _stage.is_inside_tree() and not _stage.get_tree().process_frame.is_connected(_on_frame):
		_stage.get_tree().process_frame.connect(_on_frame)


func _on_frame() -> void:
	var now: float = _stage.elapsed()
	for cue: String in cues_between(_cue_s, now, _stage.reduced_motion):
		_stage.sound_cue.emit(ID + ":" + cue, ROOM)
	_cue_s = now
	if not release_if_ended(_stage.elapsed(), _stage.reduced_motion) and _stage.is_inside_tree():
		_stage.get_tree().process_frame.disconnect(_on_frame)
