## The nest burst (sprint 003, task S3-F1): the short show when a spider nest dirties a room.
## Presentation only and never saved: the room's dirt itself is game state ([RoomWear] eases the
## dirty look in while this plays, so its end is the room's dirty look). Numbers:
## [code]visual_style.json[/code] [code]nest_burst[/code].
##
## [br]- [method spiders]: small spiders that run out from the ghost, each its own way, and fade.
## [br]- [method threads]: web threads that creep from the ghost to the floor's corners and fade.
## [br]- With reduced motion nothing moves: a brief [method veil_alpha] fade instead.
## [br]- The same room and spot always play the same way (seeded by the room).
class_name NestBurst
extends RefCounted

var _seconds: float
var _reduced_seconds: float
var _count: int
var _scatter_m: float
var _time: float = -1.0
var _reduced: bool = false
var _at: Vector2
var _size: Vector2
## Per spider: [direction (metres, unit), distance share 0.6..1, start delay share 0..0.2]
var _runs: Array = []


func _init(config: Dictionary) -> void:
	_seconds = float(config.get("seconds", 1.4))
	_reduced_seconds = float(config.get("reduced_seconds", 0.6))
	_count = int(config.get("spiders", 7))
	_scatter_m = float(config.get("scatter_m", 1.6))


## Starts the burst at [param at] (floor uv) in [param room_id], a floor of [param size] metres.
func start(room_id: String, at: Vector2, size: Vector2, reduced: bool) -> void:
	_time = 0.0
	_reduced = reduced
	_at = at
	_size = size
	_runs.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room_id)
	for i: int in _count:
		var angle: float = TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(_count)
		_runs.append([Vector2.from_angle(angle), rng.randf_range(0.6, 1.0), rng.randf_range(0.0, 0.2)])


## Ends the burst at once (a load, leaving the room).
func stop() -> void:
	_time = -1.0


## Moves the burst on by [param delta] real seconds.
func tick(delta: float) -> void:
	if is_active():
		_time += delta
		if _time > duration():
			_time = -1.0


## True while the burst plays.
func is_active() -> bool:
	return _time >= 0.0


## How long this burst plays, in real seconds.
func duration() -> float:
	return _reduced_seconds if _reduced else _seconds


## 0 at the start .. 1 at the end.
func progress() -> float:
	return clampf(_time / duration(), 0.0, 1.0) if is_active() else 1.0


## The spiders now: {uv, alpha, heading (radians, on screen up is -y)}; none with reduced motion.
func spiders() -> Array:
	var out: Array = []
	if not is_active() or _reduced:
		return out
	var t: float = progress()
	for run: Array in _runs:
		var local: float = clampf((t - float(run[2])) / (1.0 - float(run[2])), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - local, 2.0)
		var reach: Vector2 = Vector2(run[0]) * _scatter_m * float(run[1]) * eased / _size
		var uv: Vector2 = (_at + reach).clamp(Vector2(0.02, 0.02), Vector2(0.98, 0.98))
		out.append({"uv": uv, "alpha": 1.0 - smoothstep(0.55, 1.0, t), "heading": Vector2(run[0]).angle()})
	return out


## The web threads now: {from (uv), to (uv, a floor corner), reach 0..1, alpha}; none with reduced motion.
func threads() -> Array:
	var out: Array = []
	if not is_active() or _reduced:
		return out
	var t: float = progress()
	var reach: float = smoothstep(0.0, 0.7, t)
	for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0),
			Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(1.0, 0.5)]:
		out.append({"from": _at, "to": corner, "reach": reach, "alpha": 1.0 - smoothstep(0.7, 1.0, t)})
	return out


## The reduced-motion fade's opacity now (0 when not playing, or without reduced motion).
func veil_alpha() -> float:
	if not is_active() or not _reduced:
		return 0.0
	return 0.4 * (1.0 - progress())   # shows at once, then fades
