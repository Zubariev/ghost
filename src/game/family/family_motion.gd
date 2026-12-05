## Where each family member is on screen and which way they look while they walk (stage 5c,
## roadmap step 1). Decided 2026-11-13: walking is shown only and costs no simulation time.
##
## [br]- Each person walks along a [RoomPaths] route around furniture toward where the
##   simulation says they should be: their activity spot, or, while the simulation walks
##   them between rooms, just inside the next room's door.
## [br]- Between rooms the route leaves by the door that leads to the next room and enters by
##   the matching door (the stairs between floors). The room someone is shown in changes only
##   there.
## [br]- The view may trail the simulation. When the route left is longer than
##   [code]walk_speed × catch_up_minutes[/code], they walk faster to catch up in that time, but
##   never faster than [code]max_rush[/code] times their pace.
## [br]- Pace (user decision 2026-11-15): each person's pace in the room they are in
##   ([method NpcRoutine.pace_in]: their own pace, slower in a run-down room). The simulation
##   times walks between rooms with the same pace, so the picture rarely needs to catch up.
##   Pace scales the whole walk: speed and how far behind the simulation they may trail.
## [br]- Head turns (user decision 2026-11-15): someone resting (standing or sitting, not
##   asleep, Broken or in an incident) glances to a random side now and then and looks back
##   ([method set_glances]); more often when anxious, less during focused work. Sight follows
##   the glance. Seeded, so the same day gives the same glances.
## [br]- People who set off on the same room-to-room route in the same frame leave one after
##   another, [code]stagger_minutes[/code] apart, instead of walking stacked on one spot.
## [br]- Stealth incidents: a searcher walks to the spot being searched; someone inspecting or
##   frightened stops and turns toward the sighting ("?" / "!").
## [br]- Stairs (sprint 003, S3-D1): where [code]stairs[/code] gives a room a staircase path
##   (points u, v, lift in metres, alpha; from the floor to its far end), a floor change walks the
##   left room's path out (rising up the steps or sinking into the stairwell, fading at the far end),
##   then the entered room's path in reverse (fading in), and steps off. [method person] then gives
##   [code]lift[/code], [code]alpha[/code] and [code]climb[/code]. A hold or a new goal that comes on
##   the stairs waits until the stair part is over, so nobody stops in mid-air.
##
## Pure logic over the simulation, which it never changes. Call [method update] every frame
## with the game minutes that passed. The room view draws from [method person] and the
## stealth system looks from it.
class_name FamilyMotion
extends RefCounted

## Person [param index] walked out of [param from_room] at [param exit_uv] and into
## [param to_room] at [param entry_uv] (the door pair, or the stairs).
signal door_crossed(index: int, from_room: String, to_room: String, exit_uv: Vector2, entry_uv: Vector2)

## Stealth incidents (search walks, turning to look); may be null.
var stealth: StealthSystem

var _routines: Array[NpcRoutine]
var _house: HouseState
var _layout: RoomLayout
var _paths: RoomPaths
var _speed: float
var _catch_up: float
var _door_inset: float
var _stagger: float
## Nobody moves faster than this many times their own pace, even when far behind.
var _max_rush: float = INF
## Steps per metre while fleeing, times the usual (movement.json flee_step_rate, 2026-12-05).
var _flee_step_rate: float = 1.0
## Head-turn rules (empty = no glances) and their random source.
var _glance: Dictionary = {}
var _glance_rng := RandomNumberGenerator.new()
## One per routine: {room, uv, facing, pose, marker, route, goal_room, goal_uv}.
## route: Array of {room, start, targets: PackedVector2Array}.
var _walkers: Array[Dictionary] = []
## room id -> staircase path: Array of [u, v, lift m, alpha], from the floor to the far end.
var _stairs: Dictionary = {}
var _time: float = 0.0


func _init(routines: Array[NpcRoutine], house: HouseState, layout: RoomLayout, paths: RoomPaths, config: Dictionary) -> void:
	_routines = routines
	_house = house
	_layout = layout
	_paths = paths
	_speed = float(config.get("walk_speed", 0.45))
	_catch_up = maxf(0.01, float(config.get("catch_up_minutes", 1.0)))
	_door_inset = float(config.get("door_inset", 0.12))
	_stagger = maxf(0.0, float(config.get("stagger_minutes", 0.15)))
	_max_rush = maxf(1.0, float(config.get("max_rush", INF)))
	_flee_step_rate = maxf(0.1, float(config.get("flee_step_rate", 1.0)))
	for room_id: String in config.get("stairs", {}):
		var path: Array = config["stairs"][room_id].get("path", [])
		if path.size() >= 2:   # a stair path needs a start and an end (code review 2026-11-29)
			_stairs[room_id] = path
	for i: int in routines.size():
		_walkers.append({"room": routines[i].room_id, "uv": Vector2(0.5, 0.6), "facing": Vector2(0, 1),
			"pose": "stand", "marker": "", "route": [], "goal_room": "", "goal_uv": Vector2(-1, -1), "wait": 0.0,
			"glance_next": 0.0, "glance_left": 0.0, "glance_angle": 0.0, "lift": 0.0, "alpha": 1.0})
	settle()


## Turns on head turns. [param config]: every_minutes [min, max] between glances,
## duration_minutes [min, max], max_angle_deg either side, focused_activities (animation or
## activity id) and focused_factor (how much less often during them), seed. The interval is
## divided by the person's anxiety.
func set_glances(config: Dictionary) -> void:
	_glance = config
	_glance_rng.seed = int(config.get("seed", 1))
	for i: int in _walkers.size():
		_walkers[i]["glance_left"] = 0.0
		_walkers[i]["glance_angle"] = 0.0
		_walkers[i]["glance_next"] = _next_glance_in(i)


## Puts everyone straight at where they should be, with no walking (game start, captures).
func settle() -> void:
	for i: int in _walkers.size():
		var goal: Dictionary = _goal(i)
		var walker: Dictionary = _walkers[i]
		walker["room"] = goal["room"]
		walker["uv"] = goal["uv"]
		walker["route"] = []
		walker["wait"] = 0.0
		walker["goal_room"] = goal["room"]
		walker["goal_uv"] = goal["uv"]
		_rest(walker, goal)


## Puts person [param index] at [param uv] in [param room_id], looking along [param facing] in
## [param pose], with no walk in progress: where a view had drawn them while it overrode their place
## (the puddle's wake point, user feedback 2026-12-05), so the next walk starts from there instead of
## jumping. Their goal becomes that point, so whatever the simulation next wants is a walk from it.
func place(index: int, room_id: String, uv: Vector2, facing: Vector2, pose: String = "stand") -> void:
	if index < 0 or index >= _walkers.size():
		return
	var walker: Dictionary = _walkers[index]
	walker["room"] = room_id
	walker["uv"] = uv
	walker["facing"] = facing
	walker["pose"] = pose
	walker["route"] = []
	walker["wait"] = 0.0
	walker["goal_room"] = room_id
	walker["goal_uv"] = uv
	walker["lift"] = 0.0
	walker["alpha"] = 1.0
	walker["glance_left"] = 0.0


## Walks everyone on by [param minutes] game minutes.
func update(minutes: float) -> void:
	if minutes <= 0.0:
		return
	_time += minutes
	var leaving: Dictionary[String, int] = {}   # "from>to" -> people who set off this frame
	for i: int in _walkers.size():
		var walker: Dictionary = _walkers[i]
		if _on_stairs(walker):
			# on the stairs: finish the stair part first (no hold, no new route in mid-air)
			_advance(i, walker, pace(i) * _speed * minutes)
			walker["pose"] = "walk"
			continue
		var goal: Dictionary = _goal(i)
		if bool(goal.get("hold", false)):
			walker["route"] = []
			walker["goal_room"] = walker["room"]
			walker["goal_uv"] = walker["uv"]
			_rest(walker, goal)
			continue
		var from_room: String = String(walker["room"])
		if _retarget(walker, goal):
			var key: String = from_room + ">" + String(goal["room"])
			walker["wait"] = float(leaving.get(key, 0)) * _stagger
			leaving[key] = int(leaving.get(key, 0)) + 1
		if float(walker["wait"]) > 0.0 and not (walker["route"] as Array).is_empty():
			walker["wait"] = float(walker["wait"]) - minutes
			continue   # about to set off; keeps the pose it had
		var left: float = remaining(i)
		# Pace scales both the speed and the catch-up time, so the whole walk scales with it.
		# ...capped at max_rush times their pace, so nobody ever rushes (2026-11-15).
		var rate: float = minf(maxf(_speed, left / _catch_up), _speed * _max_rush)
		_advance(i, walker, pace(i) * rate * minutes)
		if (walker["route"] as Array).is_empty():
			_rest(walker, goal)
			_look_around(i, walker, minutes)
		else:
			walker["pose"] = "walk"
			walker["marker"] = String(goal.get("marker", ""))


## Where person [param index] is shown and looks in [param room_id]: {uv, pose, facing,
## marker?}, or {} when they are not shown there.
func person(index: int, room_id: String) -> Dictionary:
	var walker: Dictionary = _walkers[index]
	if String(walker["room"]) != room_id:
		return {}
	var placed: Dictionary = {"uv": walker["uv"], "pose": walker["pose"], "facing": walker["facing"]}
	if not String(walker["marker"]).is_empty():
		placed["marker"] = walker["marker"]
	if _on_stairs(walker):
		placed["climb"] = true
	if String(walker["pose"]) == "walk" and _routines[index].is_fleeing():
		placed["walk_rate"] = _flee_step_rate   # a panicked run: quicker, shorter steps (2026-12-05)
	var lift: float = float(walker.get("lift", 0.0))
	var alpha: float = float(walker.get("alpha", 1.0))
	if lift != 0.0 or alpha < 1.0:
		placed["lift"] = lift
		placed["alpha"] = alpha
	return placed


## Person [param index]'s pace right now: their own pace times the room they are in, faster while
## fleeing an anomaly ([method NpcRoutine.walk_pace_in], user feedback 2026-12-05).
func pace(index: int) -> float:
	return _routines[index].walk_pace_in(String(_walkers[index]["room"]))


## The room person [param index] is shown in.
func room_of(index: int) -> String:
	return String(_walkers[index]["room"])


## True while person [param index] is walking a route.
func is_walking(index: int) -> bool:
	return not (_walkers[index]["route"] as Array).is_empty()


## Length of the route person [param index] still has to walk, in metres (2026-11-20).
func remaining(index: int) -> float:
	var walker: Dictionary = _walkers[index]
	var total: float = 0.0
	var first: bool = true
	for segment: Dictionary in walker["route"]:
		# The segment being walked starts where the walker is; later ones at their door.
		var at: Vector2 = walker["uv"] if first and String(segment["room"]) == String(walker["room"]) else segment["start"]
		first = false
		for point: Vector2 in segment["targets"]:
			total += _layout.distance(String(segment["room"]), at, point)
			at = point
	return total


# Where the simulation (and stealth) say person [param index] should be:
# {room, uv, pose, facing, marker?, hold?}.
func _goal(index: int) -> Dictionary:
	var routine: NpcRoutine = _routines[index]
	var walker: Dictionary = _walkers[index] if index < _walkers.size() else {}
	if stealth != null:
		var npc_id: String = routine.schedule.npc_id
		var phase: StealthSystem.Phase = stealth.phase_of(npc_id)
		if phase != StealthSystem.Phase.NONE and not walker.is_empty():
			var focus: Vector2 = stealth.incident_focus(npc_id)
			var marker: String = "!" if phase == StealthSystem.Phase.FRIGHT else "?"
			if phase == StealthSystem.Phase.SEARCH_WALK or phase == StealthSystem.Phase.SEARCH_CHECK:
				var spot := Vector2(clampf(focus.x, 0.05, 0.95), clampf(focus.y + 0.10, 0.05, 0.95))
				return {"room": walker["room"], "uv": spot, "pose": "stand", "facing": _toward(spot, focus), "marker": marker}
			return {"room": walker["room"], "uv": walker["uv"], "pose": "stand", "hold": true,
				"facing": _toward(Vector2(walker["uv"]), focus), "marker": marker}
	var walk: Dictionary = routine.get_walk_progress()
	if not walk.is_empty():
		var to_room: String = String(walk["to"])
		var entry: Vector2 = entry_uv(to_room, String(walk["from"]))
		return {"room": to_room, "uv": entry, "pose": "stand", "facing": Vector2(0, 1)}
	var placed: Dictionary = _layout.person(routine, index, routine.room_id, _routines, _time)
	if placed.is_empty():
		return {"room": routine.room_id, "uv": Vector2(0.5, 0.6), "pose": "stand", "facing": Vector2(0, 1)}
	return {"room": routine.room_id, "uv": placed["uv"], "pose": placed["pose"], "facing": placed["facing"]}


## Where someone coming from [param from_room] stops just inside [param room_id]'s door.
func entry_uv(room_id: String, from_room: String) -> Vector2:
	if _stairs_between(room_id, from_room):
		return _path_uv(_stairs[room_id][0])   # off the stairs, on the floor
	var door: Vector2 = _layout.door_uv(room_id, from_room)
	var inward: Vector2 = (Vector2(0.5, 0.5) - door) * _layout.size(room_id)   # metres
	var entry: Vector2 = door + (_layout.to_uv(room_id, inward.normalized() * _door_inset) if inward.length() > 0.0001 else Vector2.ZERO)
	return entry if _paths.is_free(room_id, entry) else _paths.nearest_free(room_id, entry)


# Plans a new route when the goal moved (returns true); a goal that only slid a little (the
# tricycle) moves the route's end instead.
func _retarget(walker: Dictionary, goal: Dictionary) -> bool:
	var goal_room: String = String(goal["room"])
	var goal_uv: Vector2 = goal["uv"]
	if goal_room == String(walker["goal_room"]) and goal_uv.distance_to(walker["goal_uv"]) < 0.0001:
		return false
	var route: Array = walker["route"]
	var same_room: bool = goal_room == String(walker["goal_room"])
	if same_room and goal_uv.distance_to(walker["goal_uv"]) < 0.03:
		if not route.is_empty():
			var last: Dictionary = route[route.size() - 1]
			var targets: PackedVector2Array = last["targets"]
			if not targets.is_empty():
				targets[targets.size() - 1] = goal_uv
				last["targets"] = targets
		elif String(walker["room"]) == goal_room and _paths.is_free(goal_room, goal_uv):
			walker["uv"] = goal_uv   # tiny slide while resting (the tricycle's sway)
		walker["goal_uv"] = goal_uv
		return false
	walker["goal_room"] = goal_room
	walker["goal_uv"] = goal_uv
	walker["route"] = _plan(String(walker["room"]), walker["uv"], goal_room, goal_uv)
	return true


# Route from a room and point to another: through the doors of the house's shortest path.
func _plan(from_room: String, from_uv: Vector2, to_room: String, to_uv: Vector2) -> Array:
	var route: Array = []
	var room: String = from_room
	var at: Vector2 = from_uv
	var rooms: Array[String] = _house.find_path(from_room, to_room)
	if from_room != to_room and rooms.is_empty():
		rooms = []   # unreachable: stay in this room and walk to the point nearest the goal
	for next: String in rooms:
		if _stairs_between(room, next):
			var out: Array = _stairs[room]
			var into: Array = (_stairs[next] as Array).duplicate()
			into.reverse()
			route.append({"room": room, "start": at, "targets": _targets(room, at, _path_uv(out[0]))})
			route.append(_stair_segment(room, out))
			route.append(_stair_segment(next, into))
			at = _path_uv(into[into.size() - 1])
			room = next
			continue
		var door: Vector2 = _layout.door_uv(room, next)
		route.append({"room": room, "start": at, "targets": _targets(room, at, door)})
		at = _layout.door_uv(next, room)
		room = next
	var finish: Vector2 = to_uv if room == to_room else at
	route.append({"room": room, "start": at, "targets": _targets(room, at, finish)})
	return route


func _targets(room_id: String, from_uv: Vector2, to_uv: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = _paths.find(room_id, from_uv, to_uv)
	points.remove_at(0)
	return points


# Moves the walker [param distance] metres along its route, through doors.
func _advance(index: int, walker: Dictionary, distance: float) -> void:
	var route: Array = walker["route"]
	while not route.is_empty():
		var segment: Dictionary = route[0]
		if String(segment["room"]) != String(walker["room"]):
			var from_room: String = String(walker["room"])
			var exit_uv: Vector2 = walker["uv"]
			walker["room"] = segment["room"]   # through the matching door
			walker["uv"] = segment["start"]
			walker["lift"] = float(segment.get("start_lift", 0.0))
			walker["alpha"] = float(segment.get("start_alpha", 1.0))
			door_crossed.emit(index, from_room, String(segment["room"]), exit_uv, Vector2(segment["start"]))
		var targets: PackedVector2Array = segment["targets"]
		if targets.is_empty():
			route.pop_front()
			continue
		var stairs: bool = segment.has("lifts")
		if not stairs:
			walker["lift"] = 0.0
			walker["alpha"] = 1.0
		if distance <= 0.0:
			break
		var at: Vector2 = walker["uv"]
		var to: Vector2 = targets[0]
		var gap: float = _layout.distance(String(segment["room"]), at, to)
		if gap > 0.0001:
			walker["facing"] = (to - at).normalized()
		if gap <= distance:
			walker["uv"] = to
			distance -= gap
			targets.remove_at(0)
			segment["targets"] = targets
			if stairs:   # the point reached: its lift and alpha exactly
				walker["lift"] = float(segment["lifts"][0])
				walker["alpha"] = float(segment["alphas"][0])
				segment["lifts"] = (segment["lifts"] as Array).slice(1)
				segment["alphas"] = (segment["alphas"] as Array).slice(1)
		else:
			if stairs:   # part of the way to the next point: part of the way to its lift and alpha
				var t: float = distance / gap
				walker["lift"] = lerpf(float(walker["lift"]), float(segment["lifts"][0]), t)
				walker["alpha"] = lerpf(float(walker["alpha"]), float(segment["alphas"][0]), t)
			walker["uv"] = at + (to - at) / gap * distance
			distance = 0.0
	walker["route"] = route


## True while person [param index] is on a staircase path (for the stairs sound, 2026-11-29).
func on_stairs(index: int) -> bool:
	return _on_stairs(_walkers[index])


# True when the walker is on a staircase path (sprint 003, S3-D1).
func _on_stairs(walker: Dictionary) -> bool:
	var route: Array = walker["route"]
	return not route.is_empty() and (route[0] as Dictionary).has("lifts")


# True when people go between [param a] and [param b] by staircase paths (other floors, both set).
func _stairs_between(a: String, b: String) -> bool:
	return _stairs.has(a) and _stairs.has(b) and _house.rooms[a].floor_level != _house.rooms[b].floor_level


static func _path_uv(point: Array) -> Vector2:
	return Vector2(float(point[0]), float(point[1]))


# A route segment along staircase [param path] (from its first point) in [param room_id].
static func _stair_segment(room_id: String, path: Array) -> Dictionary:
	var targets := PackedVector2Array()
	var lifts: Array = []
	var alphas: Array = []
	for point: Array in path.slice(1):
		targets.append(_path_uv(point))
		lifts.append(float(point[2]))
		alphas.append(float(point[3]))
	return {"room": room_id, "start": _path_uv(path[0]), "start_lift": float(path[0][2]), "start_alpha": float(path[0][3]),
		"targets": targets, "lifts": lifts, "alphas": alphas}


# Head turns while resting: count down to the next glance, hold it, look back.
func _look_around(index: int, walker: Dictionary, minutes: float) -> void:
	if _glance.is_empty():
		return
	var pose: String = String(walker["pose"])
	if pose != "stand" and pose != "sit":
		walker["glance_left"] = 0.0
		return
	if float(walker["glance_left"]) > 0.0:
		walker["glance_left"] = float(walker["glance_left"]) - minutes
		if float(walker["glance_left"]) <= 0.0:
			walker["glance_next"] = _next_glance_in(index)
	else:
		walker["glance_next"] = float(walker["glance_next"]) - minutes
		if float(walker["glance_next"]) <= 0.0:
			var duration: Array = _glance.get("duration_minutes", [1.0, 2.0])
			var reach: float = float(_glance.get("max_angle_deg", 90.0))
			walker["glance_left"] = _glance_rng.randf_range(float(duration[0]), float(duration[1]))
			walker["glance_angle"] = _glance_rng.randf_range(-reach, reach)
	if float(walker["glance_left"]) > 0.0:
		walker["facing"] = Vector2(walker["facing"]).rotated(deg_to_rad(float(walker["glance_angle"])))


# Game minutes until person [param index]'s next glance.
func _next_glance_in(index: int) -> float:
	var every: Array = _glance.get("every_minutes", [3.0, 7.0])
	var wait: float = _glance_rng.randf_range(float(every[0]), float(every[1]))
	var routine: NpcRoutine = _routines[index]
	wait /= maxf(0.1, routine.schedule.anxiety)
	var activity: Activity = routine.current
	if routine.current_task != null or (activity != null and _is_focused(activity)):
		wait /= maxf(0.01, float(_glance.get("focused_factor", 1.0)))
	return wait


func _is_focused(activity: Activity) -> bool:
	var focused: Array = _glance.get("focused_activities", [])
	return focused.has(activity.animation if not activity.animation.is_empty() else activity.id)


func _rest(walker: Dictionary, goal: Dictionary) -> void:
	walker["pose"] = goal["pose"]
	walker["facing"] = goal["facing"]
	walker["marker"] = String(goal.get("marker", ""))


static func _toward(from_uv: Vector2, to_uv: Vector2) -> Vector2:
	var direction: Vector2 = to_uv - from_uv
	return direction.normalized() if direction.length() > 0.0001 else Vector2(0, 1)


# --- Save (2026-11-16) ------------------------------------------------------------------

## Every person's place, walk and glance, the time, and the glance dice.
func save_state() -> Dictionary:
	return {"walkers": _walkers.duplicate(true), "time": _time, "rng": _glance_rng.state}


## Restores [method save_state]'s data (fresh copies, never the saved arrays themselves).
func load_state(data: Dictionary) -> void:
	var walkers: Array[Dictionary] = []
	walkers.assign((data["walkers"] as Array).duplicate(true))
	for walker: Dictionary in walkers:   # saves from before sprint 003 have no stair state
		if not walker.has("lift"):
			walker["lift"] = 0.0
		if not walker.has("alpha"):
			walker["alpha"] = 1.0
	if walkers.size() == _walkers.size():
		_walkers = walkers
	_time = float(data["time"])
	_glance_rng.state = int(data["rng"])
