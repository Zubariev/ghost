## Picks and times the attic spider's cutout-rig clips (2026-12-04, user decision: the spider is
## animated like the family's walks — a rig cut from the approved painting, not frame sheets).
## Visual only, never saved. The pose animation ("idle", "hostile", "feed", "telegraph") names the
## clip through "clip_for" (hostile → idle); a clip restarts when the animation changes and the new
## pose blends in over "blend_seconds". Settings come from [code]visual_style.json → spider[/code]:
## [br]- "hostile": {"speed", "amount"}: the hostile idle plays faster and its motion is stronger.
## [br]- "clip_seconds": {clip: seconds}: a clip is stretched to last this long (the telegraph is
##   stretched to the web's wind-up, so the snap open lands as the web leaves).
## [br]- the "drop" clip is blended in by the pose's drop amount (legs splay while lowering).
class_name SpiderAnimator
extends RefCounted

var _anim: String = ""
var _start: float = 0.0
var _last_t: float = 0.0
var _from: Dictionary = {}
var _blend_start: float = -1.0
var _last: Dictionary = {}


## The rig pose for pose animation [param anim] at [param t] seconds (a running clock), with the
## drop clip blended in by [param drop] (0..1). [param cfg] is the spider's art settings.
func pose(rig: CharacterRig, anim: String, t: float, drop: float, cfg: Dictionary) -> Dictionary:
	if anim != _anim or t < _last_t:
		if not _anim.is_empty() and t >= _last_t:
			_from = _last
			_blend_start = t
		else:
			_blend_start = -1.0
		_anim = anim
		_start = t
	_last_t = t
	var clip: String = clip_name(anim, cfg)
	var local: float = clip_time(rig, anim, t - _start, cfg)
	var p: Dictionary = rig.sample(clip, local)
	if anim == "hostile":
		p = scaled(p, float(cfg.get("hostile", {}).get("amount", 1.0)))
	if drop > 0.0 and rig.has_clip("drop"):
		p = CharacterRig.blend(p, rig.sample("drop", t), clampf(drop, 0.0, 1.0))
	var blend_s: float = float(cfg.get("blend_seconds", 0.25))
	if _blend_start >= 0.0 and t - _blend_start < blend_s:
		p = CharacterRig.blend(_from, p, smoothstep(0.0, 1.0, (t - _blend_start) / maxf(0.001, blend_s)))
	_last = p
	return p


## The clip pose animation [param anim] plays ("clip_for" in [param cfg]; else its own name).
static func clip_name(anim: String, cfg: Dictionary) -> String:
	return String(cfg.get("clip_for", {}).get(anim, anim))


## Clip time for [param elapsed] seconds into [param anim]: hostile plays faster; a clip with
## "clip_seconds" is stretched to last that long.
static func clip_time(rig: CharacterRig, anim: String, elapsed: float, cfg: Dictionary) -> float:
	var clip: String = clip_name(anim, cfg)
	var t: float = elapsed
	if anim == "hostile":
		t *= float(cfg.get("hostile", {}).get("speed", 1.0))
	var want: float = float(cfg.get("clip_seconds", {}).get(clip, 0.0))
	if want > 0.0:
		t *= rig.clip_length(clip) / want
	return t


## [param p] with every part's motion (rotation, offset, stretch away from 1) times [param amount].
static func scaled(p: Dictionary, amount: float) -> Dictionary:
	var out: Dictionary = {}
	for part: String in p:
		var v: Array = p[part]
		out[part] = [float(v[0]) * amount, float(v[1]) * amount, float(v[2]) * amount, 1.0 + (float(v[3]) - 1.0) * amount]
	return out
