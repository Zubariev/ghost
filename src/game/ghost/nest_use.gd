## Using a spider nest (sprint 003, task S3-F1): wraps [method SpiderTrade.dirty_room], whose effect
## on the house is unchanged, and tells the presentation when a use worked ([signal nest_used], once
## per use) and why one was refused ([method refusal_key]).
class_name NestUse
extends RefCounted

## A nest dirtied [param room_id]; [param at]: where the ghost is (floor uv), where the burst starts.
signal nest_used(room_id: String, at: Vector2)


## Dirties [param room_id] when it can; true and [signal nest_used] when it did.
func use(house: HouseState, room_id: String, at: Vector2) -> bool:
	if not SpiderTrade.dirty_room(house, room_id):
		return false
	nest_used.emit(room_id, at)
	return true


## Why a nest cannot be used in [param room_id] now: a strings.csv key, or "" when it can.
static func refusal_key(house: HouseState, room_id: String) -> String:
	if not house.rooms.has(room_id):
		return "LOG_CANNOT_USE"
	var room: RoomState = house.rooms[room_id]
	if room.outdoor:
		return "LOG_NEST_REFUSED_OUTDOORS"
	if room.cleanliness == RoomState.Cleanliness.DIRTY:
		return "LOG_NEST_REFUSED_DIRTY"
	return ""
