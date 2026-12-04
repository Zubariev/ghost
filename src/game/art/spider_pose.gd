## The attic spider's pose (sprint 002, P4, task S2-05; painted sprite approved 2026-12-04): where
## each part is at one moment. Pure; pixels at depth 1 from the spider piece's floor point (y up is
## negative). Parts: the thread's top, the abdomen ("body"), the head, the mouth (the web leaves
## from it), and eight legs as {hip, knee, foot} for the code-drawn fallback; legs 0 and 1 are the
## front pair that eats. The painted spider hangs abdomen up, head down (the design), so the head is
## below the body; [SpiderArt] draws the sprite on the body point, scaled so its head lands here.
## The pose also carries its "anim", "t" and eased "drop" so the art can pick and blend rig clips.
##
## [br]- idle: a small sway and bob; hostile: the same, faster and wider.
## [br]- feed: the front pair folds in to the mouth and works it.
## [br]- telegraph: the head draws up toward the body (the web's wind-up; the sprite squashes).
## [br]- [param drop] (0..1, eased) lowers the body by up to [param drop_px] on a longer thread.
## [br]- [param size] scales the body and legs (the spider grows with calories).
class_name SpiderPose
extends RefCounted

const THREAD_TOP := Vector2(0, -330)
## The body's place at rest, high on the thread (2026-12-04: with the painted legs below the head,
## a size-1 spider's feet end about 110 px above the floor point, as the B2 rig's did, so a full
## drop still stops near the floor).
const BODY_REST := Vector2(0, -225)
## The head below the abdomen at size 1 (the painted sprite's abdomen-head distance is drawn this long).
const HEAD_OFFSET: float = 36.0
## The mouth below the head at size 1 (the sprite's fangs).
const MOUTH_OFFSET: float = 20.0
## How far the wind-up draws the head up at size 1.
const TELEGRAPH_RISE: float = 8.0


## The pose for animation [param anim] ("idle", "hostile", "feed" or "telegraph") at time [param t]
## seconds: [param size] scales it, [param drop] (0..1) lowers it by up to [param drop_px].
## Returns {anim, t, drop (eased), thread_top, body, head, mouth, legs: 8 × {hip, knee, foot}}, pixels at depth 1
## from the floor point.
static func compute(anim: String, t: float, size: float, drop: float, drop_px: float) -> Dictionary:
	var eased: float = smoothstep(0.0, 1.0, clampf(drop, 0.0, 1.0))
	var sway: float = (2.0 if anim == "hostile" else 1.0)
	var speed: float = (2.2 if anim == "hostile" else 1.0)
	var body: Vector2 = BODY_REST + Vector2(sin(t * 0.9 * speed) * 1.5 * sway, eased * drop_px + sin(t * 1.3 * speed) * 2.0)
	var head: Vector2 = body + Vector2(0, HEAD_OFFSET * size)
	if anim == "telegraph":
		head += Vector2(0, -TELEGRAPH_RISE * size)
	var mouth: Vector2 = head + Vector2(0, MOUTH_OFFSET * size)
	var legs: Array[Dictionary] = []
	for k: int in 4:
		for side: float in [-1.0, 1.0]:
			var phase: float = float(k) * 1.3 + (0.5 if side > 0.0 else 0.0)
			var wobble: float = sin(t * 2.0 * speed + phase) * 3.0 * sway
			var hip: Vector2 = Vector2(side * 10.0 * size, head.y - 12.0 * size + float(k) * 8.0 * size)
			var knee: Vector2 = hip + Vector2(side * (30.0 + float(k) * 4.0), -26.0 + float(k) * 6.0) * size + Vector2(0, wobble * 0.5)
			var foot: Vector2 = hip + Vector2(side * (52.0 + float(k) * 6.0), 24.0 + float(k) * 10.0) * size + Vector2(0, wobble)
			if k == 0 and anim == "feed":
				# the front pair folds in to the mouth and works it
				knee = hip + Vector2(side * 22.0, -18.0) * size
				foot = mouth + Vector2(side * 5.0 * size, -2.0 + sin(t * 12.0 + phase) * 2.0)
			elif k == 0 and anim == "telegraph":
				knee = hip + Vector2(side * 26.0, -40.0) * size
				foot = hip + Vector2(side * 40.0, -62.0) * size
			legs.append({"hip": hip, "knee": knee, "foot": foot})
	return {"anim": anim, "t": t, "drop": eased, "thread_top": THREAD_TOP, "body": body, "head": head, "mouth": mouth, "legs": legs}
