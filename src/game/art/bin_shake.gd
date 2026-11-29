## The trash bin's shake (sprint 003, task S3-E2 (7)): when something goes into the bin it rocks on
## its base and hops a little, a decaying wobble from rest to rest. The whole bin moves (the painted
## bin of S3-A1 has its lid in the painting). Presentation only, never saved; reduced motion: still.
## Numbers: [code]visual_style.json[/code] [code]bin_shake[/code].
class_name BinShake
extends RefCounted

var _seconds: float
var _degrees: float
var _hop_px: float
var _wobbles: float
var _time: float = -1.0
var _still: bool = false


func _init(config: Dictionary) -> void:
	_seconds = float(config.get("seconds", 0.5))
	_degrees = float(config.get("degrees", 6.0))
	_hop_px = float(config.get("hop_px", 4.0))
	_wobbles = float(config.get("wobbles", 3.0))


## Starts (or restarts) the shake; [param reduced]: reduced motion, the bin stays still.
func start(reduced: bool) -> void:
	_time = 0.0
	_still = reduced


## Moves the shake on by [param delta] real seconds.
func tick(delta: float) -> void:
	if is_active():
		_time += delta
		if _time >= _seconds:
			_time = -1.0


## True while the bin moves.
func is_active() -> bool:
	return _time >= 0.0


## The bin's tilt now, in degrees round its base (positive: clockwise on screen).
func angle_deg() -> float:
	if not is_active() or _still:
		return 0.0
	var t: float = _time / _seconds
	return _degrees * sin(TAU * _wobbles * t) * (1.0 - t)


## How far the bin is lifted now, in pixels at full scale.
func hop_px() -> float:
	if not is_active() or _still:
		return 0.0
	var t: float = _time / _seconds
	return _hop_px * absf(sin(PI * 2.0 * t)) * (1.0 - t)
