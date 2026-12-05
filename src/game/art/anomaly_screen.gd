## The woman in the screen (sprint 004, S4-08; design/anomalies.md R10; an easter egg nodding to a
## well-known J-horror film, user 2026-12-05, within strict limits): the son's computer monitor in
## the children's bedroom flickers to static (cold cyan-grey noise), a pale figure appears far inside
## the screen, comes closer until her head and shoulders fill it, then pushes OUT through the glass
## into the room (user decision 2026-12-05 "she comes out further"): head, long black hair over her
## face, shoulders, upper body in the pale grey-cream gown and both arms reaching toward the son, at
## near life size (metres × [constant RoomGeometry.ART_PX_PER_M] × the desk's depth scale, like the
## family), attached to the screen from the waist — she never crawls out, never reaches the floor.
## She holds, hair swaying, a hand near him, withdraws back into the screen, and it goes black. The
## yūrei archetype only: no face is ever drawn, a faint ghost-cyan glow. No name, no well, no
## videotape, no "seven days", no film shot.
## [br]Drawing: the part inside the glass is clipped to the monitor's screen rect
## ([code]screen_rect_px[/code], measured on the desk sprite; data-driven) over the static; the
## emerged part is drawn unclipped outside it ([method shapes]) with a soft edge of
## [code]fade_bands[/code] bands over [code]emerge.fade_m[/code] just past the glass, her gown never
## below the glass's bottom edge. Size, reach, lean: [code]emerge[/code] ([method body]). Depth
## ([method sort_keys]): the in-glass part just over the desk, the emerged part just in front of it —
## in front of the monitor, behind the son when he stands nearer the camera.
## Placeholder until a painted [code]woman.sprite[/code] exists (drops in without code changes, for
## the emerged part too, scaled by depth).
## [br]Timing in real seconds from firing ([method timing]): start_delay, static, approach, lean
## (pushes out over [code]emerge.push_share[/code] of it, then holds), withdraw, black. The son is terrified from the firing to the end ([method end_s]); then the view
## tells the logic ([method release_if_ended]) and he flees; he stays in the fright pose until he
## actually runs ([method shown]). Photosensitivity: the static's noise
## changes no faster than [code]static_frame_seconds[/code], never above
## [code]max_flashes_per_second[/code] (a change every 1 / (2 × cap) s at most) and at a constant
## mean brightness (no flashing); the room's lamps flicker through [AnomalyLamps]. Reduced motion:
## a steady grey instead of noise, a slower approach, lean and withdrawal, no hair sway.
## [br]Presentation only: never changes the simulation, never saved.
## Numbers: [code]anomalies.json[/code] → screen → [code]visual[/code].
class_name AnomalyScreen
extends RefCounted

## Smallest clipped piece drawn, in px either way (smaller ones are invisible slivers).
const MIN_PIECE_PX: float = 0.1
const ID: String = "screen"
const ROOM: String = "children_bedroom"
const TARGET: String = "son"
## The phases in order ([method phase]).
const PHASES: Array[String] = ["wait", "static", "approach", "lean", "withdraw", "black"]
## The figure, in shares of her height f, with the head centre at the origin.
const HEAD_R: float = 0.075
## Where her feet are while she stands far inside the screen (rect heights from its top).
const FAR_FEET: float = 0.9
## Her head centre when her head and shoulders fill the screen (rect heights from its top).
const NEAR_HEAD: float = 0.36
const HAIR := Color(0.07, 0.07, 0.09)
## Her hair's lighter strands (the painted texture), the folds of her gown.
const HAIR_STRAND := Color(0.17, 0.17, 0.2)
const GOWN := Color(0.80, 0.79, 0.74)
const FOLD := Color(0.62, 0.61, 0.57)
const SKIN := Color(0.76, 0.79, 0.79)
## Her shortest lean out (a share of the full one), so she always comes out of the glass.
const MIN_LEAN: float = 0.25
## Her hair's shortest hang below her head centre, in head radii (it still covers her face).
const HAIR_MIN: float = 1.7
## Room kept for her ink and rim above the floor limit, and below a hand for the hand itself (metres).
const MARGIN_M: float = 0.05
const HAND_M: float = 0.16
const STATIC_DARK := Color(0.16, 0.19, 0.21)
const STATIC_LIGHT := Color(0.62, 0.70, 0.72)
const BLACK := Color(0.03, 0.035, 0.045)

var _cfg: Dictionary
var _stage: RoomStage
var _fired_s: float = -1.0
var _targets: Array[String] = []
## The logic told when the son's fright ends (set by [method attach]; null in tests of the look).
var system: AnomalySystem
var _awaiting_end: bool = false
var _sprite: Texture2D
var _sprite_tried: bool = false


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data and listens for the anomaly firing ([param stage] draws it).
static func attach(anomaly_system: AnomalySystem, stage: RoomStage) -> AnomalyScreen:
	var screen := AnomalyScreen.new(anomaly_system.anomaly(ID).get("visual", {}))
	screen._stage = stage
	screen.system = anomaly_system
	anomaly_system.set_fright_view(ID, true)
	anomaly_system.anomaly_fired.connect(screen._on_fired)
	return screen


## Starts the sequence at [param now_s].
func start(now_s: float, targets: Array[String]) -> void:
	_fired_s = now_s
	_targets = targets.duplicate()
	_awaiting_end = true


## True from the firing until the sequence has ended.
func is_running(now_s: float, reduced_motion: bool) -> bool:
	return _fired_s >= 0.0 and now_s >= _fired_s and now_s < end_s(reduced_motion)


## The timing numbers in use (the [code]reduced[/code] set over the normal one with reduced motion).
func timing(reduced_motion: bool) -> Dictionary:
	var t: Dictionary = {"start_delay": 0.6, "static_seconds": 2.5, "approach_seconds": 5.0, "lean_seconds": 5.0,
		"withdraw_seconds": 1.2, "black_seconds": 1.5}
	for key: String in t.keys():
		t[key] = float(_cfg.get(key, t[key]))
	if reduced_motion:
		var r: Dictionary = _cfg.get("reduced", {})
		for key: String in r.keys():
			t[key] = float(r[key])
	return t


## Each phase's length in seconds, in [constant PHASES] order.
func durations(reduced_motion: bool) -> Array[float]:
	var t: Dictionary = timing(reduced_motion)
	return [float(t["start_delay"]), float(t["static_seconds"]), float(t["approach_seconds"]), float(t["lean_seconds"]),
		float(t["withdraw_seconds"]), float(t["black_seconds"])]


## Seconds from firing to the end (the screen black, then back to normal).
func sequence_seconds(reduced_motion: bool) -> float:
	var total: float = 0.0
	for d: float in durations(reduced_motion):
		total += d
	return total


## The real second the anomaly ends (-1 before firing).
func end_s(reduced_motion: bool) -> float:
	return _fired_s + sequence_seconds(reduced_motion) if _fired_s >= 0.0 else -1.0


## Seconds from firing to the start of phase [param name] (-1 when there is no such phase).
func phase_start(name: String, reduced_motion: bool) -> float:
	var t: float = 0.0
	var d: Array[float] = durations(reduced_motion)
	for i: int in PHASES.size():
		if PHASES[i] == name:
			return t
		t += d[i]
	return -1.0


## Where [param now_s] falls: {name (a [constant PHASES] entry, or "rest"), t (0..1 inside it),
## e (seconds since firing)}. "rest" before firing and after the end.
func phase(now_s: float, reduced_motion: bool) -> Dictionary:
	if _fired_s < 0.0 or now_s < _fired_s or now_s >= end_s(reduced_motion):
		return {"name": "rest", "t": 0.0, "e": 0.0}
	var e: float = now_s - _fired_s
	var left: float = e
	var d: Array[float] = durations(reduced_motion)
	for i: int in PHASES.size():
		if left < d[i]:
			return {"name": PHASES[i], "t": clampf(left / maxf(0.001, d[i]), 0.0, 1.0), "e": e}
		left -= d[i]
	return {"name": "rest", "t": 0.0, "e": 0.0}


## What fills the glass now: "none" (the computer as it is), "static" (noise, the figure over it),
## "black" (the screen dead at the end).
func screen_fill(now_s: float, reduced_motion: bool) -> String:
	match String(phase(now_s, reduced_motion)["name"]):
		"static", "approach", "lean", "withdraw":
			return "static"
		"black":
			return "black"
	return "none"


# --- static (photosensitivity) -------------------------------------------------------------------

## Seconds one noise frame lasts: [code]static_frame_seconds[/code], never shorter than
## 1 / (2 × [code]max_flashes_per_second[/code]) (plus 2%, so no window holds one change too many).
func static_frame_seconds() -> float:
	var cap: float = maxf(0.5, float(_cfg.get("max_flashes_per_second", 3)))
	return maxf(float(_cfg.get("static_frame_seconds", 0.17)), 1.02 / (2.0 * cap))   # 2% under the cap: no frame lands on it


## The noise frame shown now (-1 when there is no static). Reduced motion: always frame 0 (a steady grey).
func static_frame(now_s: float, reduced_motion: bool) -> int:
	if screen_fill(now_s, reduced_motion) != "static":
		return -1
	if reduced_motion:
		return 0
	return floori((now_s - _fired_s - phase_start("static", false)) / static_frame_seconds())   # frames start with the static


## The noise cells' brightness (0..1, row by row, [code]static_cells[/code] [cols, rows]) for
## [param frame]: random per cell, shifted so every frame has the same mean (no flash). Frame 0 under
## reduced motion is flat: every cell the mean.
func static_cells(frame: int, reduced_motion: bool) -> PackedFloat32Array:
	var grid: Array = _cfg.get("static_cells", [8, 6])
	var n: int = maxi(1, int(grid[0]) * int(grid[1]))
	var out := PackedFloat32Array()
	out.resize(n)
	var mean: float = 0.5
	if reduced_motion or frame < 0:
		out.fill(mean)
		return out
	var sum: float = 0.0
	for i: int in n:
		out[i] = 0.5 + 0.8 * (AnomalyLamps.roll("screen_static_%d" % i, frame) - 0.5)
		sum += out[i]
	var shift: float = mean - sum / n
	for i: int in n:
		out[i] = clampf(out[i] + shift, 0.0, 1.0)
	return out


## The mean brightness of the static now (0 when there is none).
func static_mean(now_s: float, reduced_motion: bool) -> float:
	var frame: int = static_frame(now_s, reduced_motion)
	if frame < 0:
		return 0.0
	var cells: PackedFloat32Array = static_cells(frame, reduced_motion)
	var sum: float = 0.0
	for v: float in cells:
		sum += v
	return sum / maxf(1.0, cells.size())


# --- the figure ----------------------------------------------------------------------------------

## The monitor's glass on screen for the desk standing at [param foot] with depth scale [param depth].
func screen_rect(foot: Vector2, depth: float) -> Rect2:
	var r: Array = _cfg.get("screen_rect_px", [-12.75, -88.0, 24.0, 18.0])
	return Rect2(foot + Vector2(float(r[0]), float(r[1])) * depth, Vector2(float(r[2]), float(r[3])) * depth)


## The number of fading bands at the soft edge just past the glass.
func bands() -> int:
	return maxi(1, int(_cfg.get("fade_bands", 3)))


## The emerging numbers ([code]emerge[/code]) with defaults; see the data's [code]_screen[/code] note.
func emerge() -> Dictionary:
	var e: Dictionary = {"height_m": 0.85, "reach_m": 0.95, "head_m": 0.23, "neck_m": 0.05,
		"shoulder_m": 0.38, "waist_m": 0.26, "skirt_m": 0.35, "arm_m": 0.07, "hair_m": 0.62, "push_share": 0.35,
		"fade_m": 0.04, "glow_alpha": 0.3, "glow_m": 0.03, "ink_m": 0.012, "sway_m": 0.025, "sway_hz": 0.4,
		"floor_clear_m": 0.35, "sprite_waist": 0.55, "down_min": 0.5, "hair_w": 1.3, "hand_gap_m": 0.12, "waist_shift": 0.0}
	var cfg: Dictionary = _cfg.get("emerge", {})
	for key: String in e.keys():
		e[key] = float(cfg.get(key, e[key]))
	var d: Array = cfg.get("lean_dir", [-0.3, 0.95])
	e["lean_dir"] = Vector2(float(d[0]), float(d[1])).normalized()
	var a: Array = cfg.get("aside_m", [0.0, 0.0])
	e["aside"] = Vector2(float(a[0]), float(a[1]))
	return e


## The figure now: {visible, mode ("inside": the whole small figure in the glass; "emerged": out
## through it), height_rects (inside: her height in screen-rect heights), head (inside: her head centre,
## x off the glass's centre and y from its top, in rect heights), out (0..1 how far she has pushed out
## to her full lean), reach (0..1 her arms held out toward the son), sway (metres her hair hem swings
## now), alpha}. She is opaque whenever she is shown (alpha 1, user decision 2026-12-05).
func figure(now_s: float, reduced_motion: bool) -> Dictionary:
	var far: float = float(_cfg.get("far_scale", 0.45))
	var near: float = float(_cfg.get("near_scale", 2.9))
	var em: Dictionary = emerge()
	var push: float = clampf(float(em["push_share"]), 0.05, 0.9)
	var far_head: float = FAR_FEET - (1.0 - HEAD_R) * far
	var out: Dictionary = {"visible": false, "mode": "inside", "height_rects": 0.0, "head": Vector2.ZERO, "out": 0.0,
		"reach": 0.0, "sway": 0.0, "alpha": 1.0}
	var p: Dictionary = phase(now_s, reduced_motion)
	var u: float = float(p["t"])
	match String(p["name"]):
		"approach":
			var k: float = smoothstep(0.0, 1.0, u)
			out["height_rects"] = lerpf(far, near, k)
			out["head"] = Vector2(0.0, lerpf(far_head, NEAR_HEAD, k))
		"lean":   # pushes out through the glass, arms reaching, then holds
			out["mode"] = "emerged"
			out["height_rects"] = near
			out["out"] = smoothstep(0.0, push, u)
			out["reach"] = smoothstep(push * 0.6, minf(1.0, push + 0.25), u)
			if not reduced_motion:   # her hair sways slightly as she holds
				out["sway"] = float(em["sway_m"]) * float(out["out"]) * sin(TAU * float(em["sway_hz"]) * float(p["e"]))
		"withdraw":
			if u < 0.5:   # back into the screen
				out["mode"] = "emerged"
				out["height_rects"] = near
				out["out"] = 1.0 - smoothstep(0.0, 0.5, u)
				out["reach"] = 1.0 - smoothstep(0.0, 0.3, u)
			else:   # and away into it, shrinking into the noise
				var k: float = smoothstep(0.0, 1.0, (u - 0.5) * 2.0)
				out["height_rects"] = lerpf(near, far, k)
				out["head"] = Vector2(0.0, lerpf(NEAR_HEAD, far_head, k))
		_:
			return out
	out["visible"] = true
	return out


## Her head centre on screen in [param rect] for an inside figure [param fig] ([method figure]).
func head_centre(fig: Dictionary, rect: Rect2) -> Vector2:
	var h: Vector2 = fig["head"]
	return Vector2(rect.get_center().x + h.x * rect.size.y, rect.position.y + h.y * rect.size.y)


## Her head's radius in px in [param rect] for an inside figure.
func head_radius(fig: Dictionary, rect: Rect2) -> float:
	return HEAD_R * float(fig["height_rects"]) * rect.size.y


## The floor's screen y under the desk whose glass is [param rect] at depth [param depth].
func floor_y(rect: Rect2, depth: float) -> float:
	var r: Array = _cfg.get("screen_rect_px", [-12.75, -88.0, 24.0, 18.0])
	return rect.position.y - float(r[1]) * depth


## The way she leans out from [param waist]: toward [param toward] (the son's head) or, without him,
## [code]emerge.lean_dir[/code]; always down-forward (toward the camera) by at least
## [code]emerge.down_min[/code], never up or sideways (user feedback 2026-12-05).
func lean_direction(waist: Vector2, toward: Vector2) -> Vector2:
	var em: Dictionary = emerge()
	var dir: Vector2 = em["lean_dir"]
	if toward.is_finite() and waist.distance_to(toward) > 0.5:
		dir = (toward - waist).normalized()
	var down: float = clampf(float(em["down_min"]), 0.0, 1.0)
	if dir.y < down:
		dir = Vector2(signf(dir.x) * sqrt(1.0 - down * down) if dir.x != 0.0 else 0.0, down)
	return dir.normalized()


## The emerged body for [param fig] in the glass [param rect] at depth scale [param depth], leaning
## out beside the screen point [param toward] (the son's head; [code]Vector2.INF[/code]: along
## [code]emerge.lean_dir[/code]) — forward and down to his head plus [code]emerge.aside_m[/code] (life
## size), over his shoulder to the open side of the room, so the son in front does not hide her (user
## feedback 2026-12-05): her head moves from the glass (out 0) to the end of her lean (out 1),
## foreshortened to that point; her hands reach to his head from her side and stop
## [code]hand_gap_m[/code] short of it, within [code]reach_m[/code]; her waist moves
## [code]waist_shift[/code] of the glass's half width toward that side; her hair stays
## [code]floor_clear_m[/code] above the floor. Her size blends from the near
## figure in the glass to life size ([constant RoomGeometry.ART_PX_PER_M] × depth). Returns
## {px_per_m, life_px_per_m, waist, shoulder, head, r (head radius), up (waist to head), side (across
## her), lean (her lean's direction), hands [2], shoulders [2], target (where her hands reach to),
## floor_y, hair_len (px her hair hangs below her head centre)}.
func body(fig: Dictionary, rect: Rect2, depth: float, toward: Vector2 = Vector2.INF) -> Dictionary:
	var em: Dictionary = emerge()
	var k: float = float(fig["out"])
	var life: float = RoomGeometry.ART_PX_PER_M * depth
	var head_m: float = float(em["head_m"])
	var near_r: float = HEAD_R * float(_cfg.get("near_scale", 2.9)) * rect.size.y
	var ppm: float = lerpf(near_r / (head_m * 0.5), life, k)
	var r: float = head_m * 0.5 * ppm
	var waist := Vector2(rect.get_center().x, rect.end.y - 0.15 * rect.size.y)
	var beside: Vector2 = toward + Vector2(em["aside"]) * life if toward.is_finite() else Vector2.INF
	if beside.is_finite():   # she leans out from the glass's side nearer the open room (still inside it)
		waist.x += signf(Vector2(em["aside"]).x) * clampf(float(em["waist_shift"]), 0.0, 0.8) * rect.size.x * 0.5
	var dir: Vector2 = lean_direction(waist, beside)
	var fy: float = floor_y(rect, depth)
	var clear: float = fy - float(em["floor_clear_m"]) * life - MARGIN_M * ppm   # nothing of her below this
	var reach_px: float = float(em["reach_m"]) * ppm
	var gap: float = float(em["hand_gap_m"]) * ppm
	var head_up: float = float(em["height_m"]) - 1.18 * head_m * 0.5   # waist to head centre: the hair's dome tops it
	var torso: float = head_up - float(em["neck_m"]) - head_m * 0.5
	# foreshortened: her head goes no further than the point beside him, and her hair stays off the floor
	var head_px: float = head_up * ppm
	if beside.is_finite():
		head_px = minf(head_px, maxf(0.0, waist.distance_to(beside)))
	head_px = minf(head_px, maxf(MIN_LEAN * head_up * ppm, (clear - HAIR_MIN * 1.2 * r - waist.y) / maxf(0.01, dir.y)))
	var head_in := Vector2(rect.get_center().x, rect.position.y + NEAR_HEAD * rect.size.y)
	var head: Vector2 = head_in.lerp(waist + dir * head_px, k)
	var up: Vector2 = head - waist
	up = dir if up.length() < 0.5 else up.normalized()
	var side: Vector2 = up.orthogonal()
	var shoulder: Vector2 = waist + (head - waist) * (torso / head_up)
	var half: float = (float(em["shoulder_m"]) - float(em["arm_m"])) * 0.5 * ppm
	var shoulders: Array[Vector2] = [shoulder - side * half, shoulder + side * half]
	var target: Vector2 = waist + dir * maxf(reach_px, head_px)
	if toward.is_finite():   # to his head from her side, a hand short of him, within her reach
		var full: Vector2 = waist + dir * head_px
		var from_her: Vector2 = (full - toward) if full.distance_to(toward) > 0.5 else (waist - toward)
		target = toward + from_her.normalized() * gap
		if waist.distance_to(target) > reach_px:
			target = waist + (target - waist).normalized() * reach_px
	var lowest: float = clear - HAND_M * ppm
	target.y = minf(target.y, lowest)
	var hands: Array[Vector2] = []
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var hang: Vector2 = shoulders[i] + side * s * 0.03 * ppm + Vector2.DOWN * 0.3 * ppm
		var hand: Vector2 = hang.lerp(target + side * s * 0.06 * ppm, float(fig["reach"]))
		hand.y = minf(hand.y, lowest)
		hands.append(hand)
	var hair_len: float = clampf(float(em["hair_m"]) * ppm, HAIR_MIN * r, maxf(HAIR_MIN * r, (clear - head.y) / 1.2))
	hair_len = lerpf(3.2 * r, hair_len, k) if k < 1.0 else hair_len
	return {"px_per_m": ppm, "life_px_per_m": life, "waist": waist, "shoulder": shoulder, "head": head,
		"r": r, "up": up, "side": side, "lean": dir, "hands": hands, "shoulders": shoulders, "target": target,
		"floor_y": fy, "hair_len": hair_len}


## The figure's shapes in screen px, unclipped, back to front: [{poly, color, tag, inside_only}] with
## tags "glow" (her faint ghost-cyan rim), "ink" (her outline), "gown", "skirt" (below her waist: inside
## the glass only), "fold", "arm", "hand", "hair", "strand" — never a face: the hair covers the whole
## head. Everything but the glow is opaque. [param depth] and [param toward] place the emerged
## figure ([method body]).
func raw_shapes(fig: Dictionary, rect: Rect2, depth: float = 1.0, toward: Vector2 = Vector2.INF) -> Array:
	if not bool(fig["visible"]):
		return []
	if String(fig.get("mode", "inside")) == "emerged":
		return _emerged_shapes(fig, body(fig, rect, depth, toward))
	var f: float = float(fig["height_rects"]) * rect.size.y
	var c: Vector2 = head_centre(fig, rect)
	var r: float = HEAD_R * f
	var parts: Array = []
	parts.append(_part(PackedVector2Array([c + Vector2(-0.05, 0.08) * f, c + Vector2(0.05, 0.08) * f, c + Vector2(0.12, 0.14) * f,
		c + Vector2(0.18, 0.92) * f, c + Vector2(-0.18, 0.92) * f, c + Vector2(-0.12, 0.14) * f]), GOWN, "gown"))
	parts.append(_part(_bar(c + Vector2(0.03, 0.3) * f, c + Vector2(0.06, 0.85) * f, 0.012 * f), FOLD, "fold", false))
	for arm: Array in [[c + Vector2(-0.11, 0.15) * f, c + Vector2(-0.15, 0.5) * f], [c + Vector2(0.11, 0.15) * f, c + Vector2(0.15, 0.5) * f]]:
		parts.append(_part(_bar(arm[0], arm[1], 0.03 * f), SKIN, "arm"))
		parts.append(_part(Ink.ellipse(arm[1], 0.022 * f, 0.03 * f, 10), SKIN, "hand"))
	parts.append_array(_hair(c, r, 3.2 * r, 0.0))
	return _painted(parts, f / float(emerge()["height_m"]), false)


func _emerged_shapes(fig: Dictionary, b: Dictionary) -> Array:
	var em: Dictionary = emerge()
	var ppm: float = b["px_per_m"]
	var up: Vector2 = b["up"]
	var side: Vector2 = b["side"]
	var w: Vector2 = b["waist"]
	var s: Vector2 = b["shoulder"]
	var sh: float = float(em["shoulder_m"]) * 0.5 * ppm
	var wh: float = float(em["waist_m"]) * 0.5 * ppm
	var parts: Array = []
	var skirt := PackedVector2Array([w - Vector2(wh, 0.0), w + Vector2(wh, 0.0),
		w + Vector2(wh * 1.15, float(em["skirt_m"]) * ppm), w + Vector2(-wh * 1.15, float(em["skirt_m"]) * ppm)])
	var skirt_part: Dictionary = _part(skirt, GOWN, "skirt")
	skirt_part["inside_only"] = true
	parts.append(skirt_part)
	parts.append(_part(PackedVector2Array([w - side * wh, s - side * sh, s - side * 0.07 * ppm + up * 0.03 * ppm,
		s + side * 0.07 * ppm + up * 0.03 * ppm, s + side * sh, w + side * wh]), GOWN, "gown"))
	for x: float in [-0.35, 0.3]:   # a fold or two down the gown
		parts.append(_part(_bar(w + side * x * wh, s + side * x * 0.8 * sh, 0.012 * ppm), FOLD, "fold", false))
	var shoulders: Array[Vector2] = b["shoulders"]
	var hands: Array[Vector2] = b["hands"]
	for i: int in 2:
		parts.append(_part(_bar(shoulders[i], hands[i], float(em["arm_m"]) * ppm), SKIN, "arm"))
		var along: Vector2 = (hands[i] - shoulders[i]).normalized()
		parts.append(_part(_bar(hands[i] - along * 0.01 * ppm, hands[i] + along * 0.09 * ppm, 0.055 * ppm), SKIN, "hand"))
	parts.append_array(_hair(b["head"], b["r"], b["hair_len"], float(fig["sway"]) * ppm))
	return _painted(parts, ppm, true)


## A part of her: {poly, color, tag, inked (gets an ink outline and a rim)}.
static func _part(poly: PackedVector2Array, color: Color, tag: String, inked: bool = true) -> Dictionary:
	return {"poly": poly, "color": color, "tag": tag, "inked": inked, "inside_only": false}


## Her parts painted in the storybook way at [param ppm] px a metre: a faint ghost-cyan rim behind
## everything ([code]emerge.glow_m[/code], [code]glow_alpha[/code]; out of the glass only when
## [param rim]), then each part over its own ink outline ([code]emerge.ink_m[/code]).
func _painted(parts: Array, ppm: float, rim: bool) -> Array:
	var em: Dictionary = emerge()
	var ink: float = maxf(0.4, float(em["ink_m"]) * ppm)
	var out: Array = []
	if rim:
		for p: Dictionary in parts:
			if bool(p["inked"]):
				for g: PackedVector2Array in Geometry2D.offset_polygon(p["poly"], ink + float(em["glow_m"]) * ppm):
					out.append({"poly": g, "color": Color(Palette.SB_GHOST, float(em["glow_alpha"])), "tag": "glow", "inside_only": p["inside_only"]})
	for p: Dictionary in parts:
		if bool(p["inked"]):
			for o: PackedVector2Array in Geometry2D.offset_polygon(p["poly"], ink):
				out.append({"poly": o, "color": Palette.SB_CONTOUR, "tag": "ink", "inside_only": p["inside_only"]})
		out.append({"poly": p["poly"], "color": p["color"], "tag": p["tag"], "inside_only": p["inside_only"]})
	return out


## Her hair: a dome over the whole head, straight sides hanging [param length] px below the head
## centre (by gravity, whatever her lean), [code]emerge.hair_w[/code] head radii either side at the
## hem (narrower than her shoulders, user feedback 2026-12-05), with a ragged hem swung [param sway] px, two stray strands,
## and lighter strands painted down it.
func _hair(c: Vector2, r: float, length: float, sway: float) -> Array:
	var w: float = maxf(1.05, float(emerge()["hair_w"]))   # the hem's half width in head radii: never narrower than the face
	var hair := PackedVector2Array()
	for i: int in 13:
		hair.append(c + Vector2.from_angle(PI + PI * i / 12.0) * 1.18 * r)
	hair.append(c + Vector2((w - 0.08) * r, 1.5 * r))
	hair.append(c + Vector2(w * r + sway, length * 0.88))
	for i: int in 9:
		hair.append(c + Vector2(lerpf(w, -w, i / 8.0) * r + sway, length * (1.0 if i % 2 == 0 else 0.9)))
	hair.append(c + Vector2(-w * r + sway, length * 0.88))
	hair.append(c + Vector2(-(w - 0.08) * r, 1.5 * r))
	var out: Array = [_part(hair, HAIR, "hair")]
	for sgn: float in [-1.0, 1.0]:   # stray strands hanging a little lower
		out.append(_part(_bar(c + Vector2(sgn * 0.8 * r, 0.75 * length), c + Vector2(sgn * 0.85 * r + sway * 1.2, 1.08 * length), 0.14 * r), HAIR, "hair"))
	for x: float in [-0.7, -0.2, 0.3, 0.75]:   # lighter strands: the painted texture of her hair
		out.append(_part(_bar(c + Vector2(x * r, -0.7 * r), c + Vector2(x * 1.1 * r + sway, 0.82 * length), 0.07 * r), HAIR_STRAND, "strand", false))
	return out


## The room's inside on screen now: the walls' tops and the floor's front edge ([RoomGeometry]).
static func room_inside() -> PackedVector2Array:
	return PackedVector2Array([RoomGeometry.FRONT_LEFT + Vector2(0, -RoomGeometry.SIDE_WALL_FRONT_HEIGHT),
		RoomGeometry.BACK_LEFT + Vector2(0, -RoomGeometry.BACK_WALL_HEIGHT),
		RoomGeometry.BACK_RIGHT + Vector2(0, -RoomGeometry.BACK_WALL_HEIGHT),
		RoomGeometry.FRONT_RIGHT + Vector2(0, -RoomGeometry.SIDE_WALL_FRONT_HEIGHT), RoomGeometry.FRONT_RIGHT, RoomGeometry.FRONT_LEFT])


## The figure now split at the glass: {in: shapes clipped to [param rect]; out: the emerged part
## outside it (empty unless she is out), each with its "band": 0 .. bands-1 the narrow soft edge just
## past the glass (a few px), bands = beyond it, opaque. Her skirt never leaves the glass. Everything is
## clipped to [param room] (the room's inside on screen; empty: [method room_inside]): never past
## the walls or the ceiling. Empty lists when she is not shown.
func shapes(now_s: float, reduced_motion: bool, rect: Rect2, depth: float, toward: Vector2 = Vector2.INF,
		room: PackedVector2Array = PackedVector2Array()) -> Dictionary:
	var fig: Dictionary = figure(now_s, reduced_motion)
	var raw: Array = raw_shapes(fig, rect, depth, toward)
	var result: Dictionary = {"in": [], "out": []}
	if raw.is_empty():
		return result
	if room.is_empty():
		room = room_inside()
	var glass: PackedVector2Array = _rect_poly(rect)
	for s: Dictionary in raw:
		for poly: PackedVector2Array in Geometry2D.intersect_polygons(s["poly"], glass):
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(poly, room):
				if drawable(piece):
					(result["in"] as Array).append({"poly": piece, "color": s["color"], "tag": s["tag"]})
	if String(fig["mode"]) != "emerged" or float(fig["out"]) < 0.01:
		return result
	var fade: float = maxf(0.5, float(emerge()["fade_m"]) * RoomGeometry.ART_PX_PER_M * depth)
	var n: int = bands()
	for i: int in n + 1:
		var inner: Rect2 = rect.grow(fade * i / n) if i < n else rect.grow(fade)
		var outer: Rect2 = rect.grow(fade * (i + 1) / n) if i < n else rect.grow(1.0e4)
		var strength: float = (float(i) + 1.0) / (n + 1.0) if i < n else 1.0
		for strip: Rect2 in _ring(inner, outer):
			if not strip.has_area():
				continue
			for s: Dictionary in raw:
				if bool(s.get("inside_only", false)):
					continue
				for poly: PackedVector2Array in Geometry2D.intersect_polygons(s["poly"], _rect_poly(strip)):
					for piece: PackedVector2Array in Geometry2D.intersect_polygons(poly, room):
						if not drawable(piece):
							continue
						var col: Color = s["color"]
						(result["out"] as Array).append({"poly": piece, "color": Color(col, col.a * strength),
							"tag": s["tag"], "band": i})
	return result


## Whether a clipped piece can go to the canvas: at least 3 points, not a hole, at least a tenth of a
## pixel across both ways, and triangulable (clipping to the thin leaning bands leaves invisible slivers
## that the canvas refuses: "triangulation failed", screen-test 2026-12-05).
static func drawable(poly: PackedVector2Array) -> bool:
	if poly.size() < 3 or Geometry2D.is_polygon_clockwise(poly) != Geometry2D.is_polygon_clockwise(_rect_poly(Rect2(0, 0, 1, 1))):
		return false
	var lo: Vector2 = poly[0]
	var hi: Vector2 = poly[0]
	for v: Vector2 in poly:
		lo = lo.min(v)
		hi = hi.max(v)
	if hi.x - lo.x < MIN_PIECE_PX or hi.y - lo.y < MIN_PIECE_PX:
		return false
	return not Geometry2D.triangulate_polygon(poly).is_empty()


## The ring between [param inner] and [param outer] as four strips that do not overlap.
static func _ring(inner: Rect2, outer: Rect2) -> Array[Rect2]:
	return [Rect2(outer.position, Vector2(outer.size.x, inner.position.y - outer.position.y)),
		Rect2(Vector2(outer.position.x, inner.end.y), Vector2(outer.size.x, outer.end.y - inner.end.y)),
		Rect2(Vector2(outer.position.x, inner.position.y), Vector2(inner.position.x - outer.position.x, inner.size.y)),
		Rect2(Vector2(inner.end.x, inner.position.y), Vector2(outer.end.x - inner.end.x, inner.size.y))]


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## A thick segment from [param a] to [param b], [param width] px wide, as a quad.
static func _bar(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var n: Vector2 = (b - a).orthogonal().normalized() * width * 0.5
	return PackedVector2Array([a + n, b + n, b - n, a - n])


## Whether [param npc_id] is terrified now: a target, from the firing to the end.
func is_frightened(npc_id: String, now_s: float, reduced_motion: bool) -> bool:
	return _targets.has(npc_id) and is_running(now_s, reduced_motion)


## How the son ([param placed], a [method FamilyMotion.person]) is shown: terrified (marker "!", the
## fright clip) from the firing until he actually starts running out — after the sequence's end too,
## while he still keeps out of the room ([param avoiding]) but has not set off (user feedback
## 2026-12-05, s04: in the moment between the end and his flight the walker's activity pose showed
## him sitting reading comics). Standing where he was, so his run starts from there. Anyone else, his
## run itself (pose "walk"), or once he no longer keeps out: [param placed] unchanged.
func shown(placed: Dictionary, npc_id: String, now_s: float, reduced_motion: bool, avoiding: bool) -> Dictionary:
	if placed.is_empty() or not _targets.has(npc_id) or _fired_s < 0.0 or now_s < _fired_s:
		return placed
	if not is_running(now_s, reduced_motion) and (not avoiding or String(placed.get("pose", "")) == "walk"):
		return placed
	var out: Dictionary = placed.duplicate()
	out["marker"] = "!"
	out["pose"] = "stand"
	return out


## The sort keys for the desk at floor point [param desk_uv]: [in the glass (just over the desk),
## past the glass (just in front of it, still behind anyone standing in front of the desk)].
static func sort_keys(desk_uv: Vector2) -> Array[float]:
	var y: float = RoomGeometry.to_screen(desk_uv).y
	return [y + 0.01, y + 0.02]


# --- drawing in the room view --------------------------------------------------------------------

## Depth-sorted drawing for the room view: [[screen y, callable], ...] while it runs.
func items(room_id: String) -> Array:
	if room_id != ROOM or _stage == null or _stage.layout == null:
		return []
	var now: float = _stage.elapsed()
	var rm: bool = _stage.reduced_motion
	if not is_running(now, rm):
		return []
	var desk: Vector2 = _desk_uv()
	if desk.x < 0.0:
		return []
	var depth: float = RoomGeometry.scale_at(desk.y)
	var rect: Rect2 = screen_rect(RoomGeometry.to_screen(desk), depth)
	var keys: Array[float] = sort_keys(desk)
	var toward: Vector2 = _son_head()
	return [[keys[0], _draw_in.bind(rect, depth, now, rm, toward)], [keys[1], _draw_out.bind(rect, depth, now, rm, toward)]]


func _draw_in(rect: Rect2, depth: float, now: float, rm: bool, toward: Vector2) -> void:
	var fill: String = screen_fill(now, rm)
	if fill == "black":
		_stage.draw_rect(rect, BLACK)
		return
	if fill != "static":
		return
	var p: Dictionary = phase(now, rm)
	var dim: float = 1.0   # the noise sinks behind her as she comes, and dies as she withdraws
	match String(p["name"]):
		"approach", "lean":
			dim = 0.55
		"withdraw":
			dim = 0.55 * (1.0 - float(p["t"]))
	_stage.draw_rect(rect, BLACK)
	var grid: Array = _cfg.get("static_cells", [8, 6])
	var cols: int = maxi(1, int(grid[0]))
	var rows: int = maxi(1, int(grid[1]))
	var cells: PackedFloat32Array = static_cells(static_frame(now, rm), rm)
	var cell := Vector2(rect.size.x / cols, rect.size.y / rows)
	for i: int in cells.size():
		var col: Color = STATIC_DARK.lerp(STATIC_LIGHT, cells[i])
		_stage.draw_rect(Rect2(rect.position + cell * Vector2(i % cols, i / cols), cell), Color(col, dim))
	var fig: Dictionary = figure(now, rm)
	if bool(fig["visible"]):   # a faint cold glow on the glass, behind her (she stays opaque)
		_stage.draw_rect(rect, Color(Palette.SB_GHOST, 0.14))
	var tex: Texture2D = _texture()
	if tex != null:
		_draw_sprite_in(tex, rect, depth, fig, toward)
	else:
		for s: Dictionary in shapes(now, rm, rect, depth, toward)["in"]:
			_stage.draw_colored_polygon(s["poly"], s["color"])


func _draw_out(rect: Rect2, depth: float, now: float, rm: bool, toward: Vector2) -> void:
	var fig: Dictionary = figure(now, rm)
	var k: float = float(fig["out"])
	if not bool(fig["visible"]) or String(fig["mode"]) != "emerged" or k <= 0.0:
		return
	var tex: Texture2D = _texture()
	if tex != null:   # a painted sprite: not yet clipped to the room, nor posed for the forward lean
		_draw_sprite_out(tex, body(fig, rect, depth, toward), k)
		return
	for s: Dictionary in shapes(now, rm, rect, depth, toward)["out"]:
		_stage.draw_colored_polygon(s["poly"], s["color"])


## The painted figure's box for body [param b]: her height from the top of her hair to the hem of the
## gown, the waist at [code]emerge.sprite_waist[/code] of it, centred on her waist (unrotated).
func _sprite_box(tex: Texture2D, b: Dictionary) -> Rect2:
	var em: Dictionary = emerge()
	var h: float = (float(em["height_m"]) + float(em["skirt_m"])) * float(b["px_per_m"])
	var size := Vector2(h * tex.get_width() / tex.get_height(), h)
	var w: Vector2 = b["waist"]
	return Rect2(w - Vector2(size.x * 0.5, float(em["sprite_waist"]) * h), size)


## A painted figure (when one exists), shown only where it is inside the glass: the small standing
## figure, or (pushing out) her upright picture at the emerged size.
func _draw_sprite_in(tex: Texture2D, rect: Rect2, depth: float, fig: Dictionary, toward: Vector2) -> void:
	if not bool(fig["visible"]):
		return
	var box: Rect2
	if String(fig["mode"]) == "emerged":
		box = _sprite_box(tex, body(fig, rect, depth, toward))
	else:
		var h: float = float(fig["height_rects"]) * rect.size.y
		var size := Vector2(h * tex.get_width() / tex.get_height(), h)
		box = Rect2(head_centre(fig, rect) - Vector2(size.x * 0.5, HEAD_R * 2.0 * h), size)
	var shown: Rect2 = box.intersection(rect)
	if shown.has_area():
		var src := Rect2((shown.position - box.position) / box.size * tex.get_size(), shown.size / box.size * tex.get_size())
		_stage.draw_texture_rect_region(tex, shown, src, Color.WHITE)


## The painted figure's part above the waist, leaning with her body (turned about the waist), out in
## the room at the emerged size.
func _draw_sprite_out(tex: Texture2D, b: Dictionary, k: float) -> void:
	var box: Rect2 = _sprite_box(tex, b)
	var w: Vector2 = b["waist"]
	var waist_share: float = float(emerge()["sprite_waist"])
	var top := Rect2(box.position - w, Vector2(box.size.x, box.size.y * waist_share))
	_stage.draw_set_transform(w, Vector2.UP.angle_to(b["up"]))
	_stage.draw_texture_rect_region(tex, top, Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height() * waist_share)),
		Color(1, 1, 1, 1.0 if k > 0.0 else 0.0))
	_stage.draw_set_transform(Vector2.ZERO)


## The son's head on screen while he is shown in the room (where her hands reach), else
## [code]Vector2.INF[/code] (she leans along [code]emerge.lean_dir[/code]).
func _son_head() -> Vector2:
	if _stage.sim == null or _stage.motion == null:
		return Vector2.INF
	for i: int in _stage.sim.routines.size():
		if _stage.sim.routines[i].schedule.npc_id == TARGET:
			var placed: Dictionary = _stage.motion.person(i, ROOM)
			if not placed.is_empty():
				var h: float = (_stage.rigs[TARGET] as CharacterRig).height_m if _stage.rigs.has(TARGET) else float(_cfg.get("target_height_m", 1.3))
				return RoomGeometry.project(placed["uv"], h * 0.88)
	return Vector2.INF


func _texture() -> Texture2D:
	if not _sprite_tried:
		_sprite_tried = true
		var path: String = String((_cfg.get("woman", {}) as Dictionary).get("sprite", ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			_sprite = load(path)
	return _sprite


func _desk_uv() -> Vector2:
	for piece: Dictionary in _stage.layout.pieces(ROOM):
		if String(piece["kind"]) == String(_cfg.get("anchor_kind", "computer_desk")):
			return Vector2(float(piece["u"]), float(piece["v"]))
	return Vector2(-1, -1)


func _on_fired(anomaly_id: String, targets: Array[String]) -> void:
	if anomaly_id == ID and _stage != null:
		start(_stage.elapsed(), targets)
		_listen_frames()


## Tells the logic ([method AnomalySystem.end_from_view]) once [param now_s] passes the end, so the
## son flees after it at any game speed (rule 7). Returns true while still running.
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
	if not release_if_ended(_stage.elapsed(), _stage.reduced_motion) and _stage.is_inside_tree():
		_stage.get_tree().process_frame.disconnect(_on_frame)
