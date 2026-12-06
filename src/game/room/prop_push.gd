## Decor pieces the ghost pushes (user request 2026-12-06: the back yard's tricycle rolls away
## from the side the ghost touches it, mirrored to face the way it rolls, the way the family turn
## round when they change side). Presentation only: no collision shapes, no gameplay effect, and
## the layout data is never changed — the pushed spot lives in this object for the session.
##
## A piece opts in with a "push" block in furniture.json:
## [br]- [code]radius_m[/code]: how near (metres, floor point to floor point) the ghost "touches" it.
## [br]- [code]roll_m[/code]: how far one push rolls it, metres, sideways (left/right on the floor).
## [br]- [code]seconds[/code]: how long the roll takes; it decelerates to a stop (ease-out).
## [br]- [code]edge_m[/code]: how near the side walls it may roll (metres); it stops there.
## [br]- [code]faces[/code]: the way the painting faces unmirrored ("right" or "left").
## [br]- [code]reduced_seconds[/code]: the roll's time with reduced motion (0: moved at once).
## Touched from the left (ghost's u below the piece's) it rolls right, else left. A new touch
## after it stops pushes it again. Until first pushed it is drawn as laid out (its own "flip").
##
## [codeblock]
## push.update(room_id, layout.pieces(room_id), navigator.uv, layout.size(room_id), delta, reduced)
## piece = push.posed(room_id, piece)   # u and flip of where it has rolled to
## [/codeblock]
class_name PropPush
extends RefCounted

## A push started: the ghost touched [param kind] in [param room_id] and it starts rolling (once per
## push, not every frame of the roll; the sound board plays its "push:<kind>" cue, 2026-12-06).
signal pushed(room_id: String, kind: String)

## Per pushed piece (key: [method _key]): {room, piece, from_u, to_u, t, seconds, flip}.
var _rolls: Dictionary = {}


## Advances rolling pieces by [param delta] seconds and starts a roll for any piece of
## [param room_id] with a "push" block that the ghost at [param ghost_uv] touches.
## [param room_size_m]: the room's floor size in metres (u and v to metres).
func update(room_id: String, pieces: Array, ghost_uv: Vector2, room_size_m: Vector2, delta: float, reduced_motion: bool = false) -> void:
	for piece: Dictionary in pieces:
		if not piece.has("push"):
			continue
		var key: String = _key(room_id, piece)
		var roll: Dictionary = _rolls.get(key, {})
		if not roll.is_empty() and float(roll["t"]) < 1.0:
			_advance(roll, delta)
			continue
		var push: Dictionary = piece["push"]
		var at := Vector2(_u(roll, piece), float(piece["v"]))
		if ((ghost_uv - at) * room_size_m).length() > float(push.get("radius_m", 0.4)):
			continue
		var right: bool = ghost_uv.x <= at.x   # touched from the left: rolls right
		var width: float = maxf(room_size_m.x, 0.001)
		var edge: float = clampf(float(push.get("edge_m", 0.3)) / width, 0.0, 0.5)
		var step: float = float(push.get("roll_m", 0.8)) / width
		var seconds: float = float(push.get("reduced_seconds", 0.0)) if reduced_motion else float(push.get("seconds", 0.9))
		var faces_right: bool = String(push.get("faces", "right")) != "left"
		roll = {"room": room_id, "piece": piece, "from_u": at.x, "to_u": clampf(at.x + (step if right else -step), edge, 1.0 - edge), "t": 0.0,
			"seconds": seconds, "flip": right != faces_right}
		_rolls[key] = roll
		_advance(roll, delta)
		pushed.emit(room_id, String(piece.get("kind", "")))


## The piece as drawn now: [param piece] itself until first pushed, else a copy with the "u" it
## has rolled to and the "flip" that makes it face the way it rolled.
func posed(room_id: String, piece: Dictionary) -> Dictionary:
	var roll: Dictionary = _rolls.get(_key(room_id, piece), {})
	if roll.is_empty():
		return piece
	var shown: Dictionary = piece.duplicate()
	shown["u"] = _u(roll, piece)
	shown["flip"] = bool(roll["flip"])
	return shown


## True while [param piece] is still rolling from its last push.
func is_rolling(room_id: String, piece: Dictionary) -> bool:
	var roll: Dictionary = _rolls.get(_key(room_id, piece), {})
	return not roll.is_empty() and float(roll["t"]) < 1.0


## Puts [param piece] back where the layout has it (the daughter takes the tricycle out for a
## ride and parks it at its place again).
func reset(room_id: String, piece: Dictionary) -> void:
	_rolls.erase(_key(room_id, piece))


## Puts back every pushed piece that is hidden now ([method RoomStage.hidden_while_used]: someone
## is doing an activity in its "hidden_during"), whatever room the ghost is in.
func reset_hidden(routines: Array[NpcRoutine]) -> void:
	for key: String in _rolls.keys():
		if RoomStage.hidden_while_used(_rolls[key]["piece"], routines):
			_rolls.erase(key)


func _advance(roll: Dictionary, delta: float) -> void:
	var seconds: float = float(roll["seconds"])
	roll["t"] = 1.0 if seconds <= 0.0 else minf(float(roll["t"]) + delta / seconds, 1.0)


## Where a roll has got to (ease-out: quick at the push, slowing to a stop).
func _u(roll: Dictionary, piece: Dictionary) -> float:
	if roll.is_empty():
		return float(piece["u"])
	var t: float = float(roll["t"])
	return lerpf(float(roll["from_u"]), float(roll["to_u"]), 1.0 - (1.0 - t) * (1.0 - t))


## A piece is known by its room, kind and laid-out floor point (the data is never changed).
func _key(room_id: String, piece: Dictionary) -> String:
	return "%s|%s|%s|%s" % [room_id, String(piece.get("kind", "")), str(piece.get("u", 0.0)), str(piece.get("v", 0.0))]
