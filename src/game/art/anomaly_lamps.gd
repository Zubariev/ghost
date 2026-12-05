## The lamps of a room with a running anomaly flicker on and off at random (sprint 004, user
## decision 2026-12-05; design/anomalies.md rule 8): while [method AnomalySystem.active_rooms] lists
## the room, every lamp in it is SHOWN lit or out per time segment, at random (a fixed hash of the
## lamp and the segment, so every run looks the same). Its real state is untouched: when the anomaly
## ends the logic's aftermath turns the lamps really off ([method AnomalySystem.apply_aftermath]).
## [br]Photosensitivity (user decision 2026-12-05: at most 3 flashes in any second): a segment
## lasts at least [code]1 / (2 * max_flashes_per_second)[/code] seconds, so no lamp changes more
## than 6 times (3 flashes) in any second. Reduced motion: the gentler [code]reduced[/code] numbers
## (long segments, mostly lit).
## [br]Presentation only, never saved. Numbers: [code]anomalies.json[/code] → [code]lamp_flicker[/code].
## [codeblock]
## var lamps := AnomalyLamps.attach(system)
## lamps.shown_state(house, "lamp_kitchen", now_s, reduced)   # &"lit" / &"out" as drawn now
## [/codeblock]
class_name AnomalyLamps
extends RefCounted

var _cfg: Dictionary
## The logic whose running anomalies make their rooms' lamps flicker (null: none flicker).
var system: AnomalySystem


func _init(config: Dictionary) -> void:
	_cfg = config


## Builds it from the system's data ([member AnomalySystem.lamp_flicker]).
static func attach(anomaly_system: AnomalySystem) -> AnomalyLamps:
	var lamps := AnomalyLamps.new(anomaly_system.lamp_flicker)
	lamps.system = anomaly_system
	return lamps


## Seconds one random lit/out segment lasts, never below the photosensitivity floor.
func segment_seconds(reduced_motion: bool) -> float:
	var src: Dictionary = _settings(reduced_motion)
	var cap: float = maxf(0.5, float(_cfg.get("max_flashes_per_second", 3)))
	return maxf(float(src.get("segment_seconds", 0.25)), 1.0 / (2.0 * cap))


## Whether the lamp [param object_id] shows lit at [param now_s] while flickering.
func flicker_lit(object_id: String, now_s: float, reduced_motion: bool) -> bool:
	var seg: int = floori(now_s / segment_seconds(reduced_motion))
	return roll(object_id, seg) < float(_settings(reduced_motion).get("lit_chance", 0.5))


## A fixed pseudo-random number 0..1 for lamp [param object_id] in segment [param seg] (an integer
## mix of the two: the same every run, uncorrelated between neighbouring segments).
static func roll(object_id: String, seg: int) -> float:
	var x: int = (hash(object_id) + seg * 0x9E3779B1) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x7feb352d) & 0xFFFFFFFF
	x = ((x ^ (x >> 15)) * 0x846ca68b) & 0xFFFFFFFF
	x = x ^ (x >> 16)
	return float(x & 0xFFFF) / 65536.0


## The state to draw [param object_id] in now: its real state, except a lamp in a room with a
## running anomaly, which shows lit or out at random.
func shown_state(house: HouseState, object_id: String, now_s: float, reduced_motion: bool) -> StringName:
	var real: StringName = house.get_object_state(object_id)
	if system == null or not house.objects.has(object_id):
		return real
	var obj: ObjectState = house.objects[object_id]
	if obj.kind != "lamp" or not system.active_rooms().has(obj.room_id):
		return real
	return obj.condition_state if flicker_lit(object_id, now_s, reduced_motion) else AnomalySystem.dark_state(obj)


func _settings(reduced_motion: bool) -> Dictionary:
	var base: Dictionary = _cfg.duplicate()
	if reduced_motion:
		base.merge(_cfg.get("reduced", {}), true)
	return base
