## The monocle's sight light (sprint 003, task S3-B3; user decision D3, 2026-11-28): while the
## monocle works, every person who could notice the ghost lights the floor in front of them.
## Presentation only; detection never reads this. Numbers: [code]visual_style.json[/code]
## [code]sight_light[/code]; the zones' range and angle come from [code]stealth.json[/code].
##
## [br]- The bright core of each zone is exactly the detection zone: [method fan] builds it as the
##   stealth system measures it (metres on the floor, round the person's facing).
## [br]- A soft glow reaches [code]glow_factor[/code] times further and fades to nothing, so the light
##   reads a little larger while its bright edge still marks where detection ends.
## [br]- The light is brightest at the person and dims with distance ([method core_alpha]), the deep
##   zone brighter; the room's light level scales it ([code]strength[/code]), so it reads by day and
##   through the dark colour grade at night.
class_name SightLight
extends RefCounted

## Points along a zone's arc.
const STEPS: int = 18


## A zone as a fan of floor points: the person at [param origin] (uv) first, then the arc
## [param reach_m] metres away across [param angle_deg] round [param look], on a floor of
## [param size] metres.
static func fan(origin: Vector2, look: Vector2, angle_deg: float, reach_m: float, size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([origin])
	var half: float = deg_to_rad(angle_deg) * 0.5
	var ahead: Vector2 = (look * size).normalized()
	for step: int in STEPS + 1:
		var direction: Vector2 = ahead.rotated(-half + 2.0 * half * float(step) / float(STEPS))
		points.append(origin + direction * reach_m / size)
	return points


## The core's opacity at [param t] (0 at the person .. 1 at the zone's edge); [param deep]: the
## close zone, brighter.
static func core_alpha(t: float, deep: bool) -> float:
	var near: float = 0.58 if deep else 0.4
	var far: float = 0.3 if deep else 0.17
	return lerpf(near, far, clampf(t, 0.0, 1.0))


## The glow's opacity at [param t] (0 at the person .. 1 at the glow's rim, where it is gone).
static func glow_alpha(t: float) -> float:
	return 0.13 * (1.0 - clampf(t, 0.0, 1.0))
