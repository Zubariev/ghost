## Layout rules for the shipped furniture (user decision 2026-12-06: the house is arranged in the
## prop editor, so tests check what the layout must keep — ids, pieces inside their room, gameplay
## footprints apart, hiding spots reachable — never a piece's exact place). Reads no files itself:
## callers pass the loaded data in.
extends RefCounted

## How near a walk must end to a hiding spot's floor point to count as reaching it (metres; the
## spot is a footprint, so people stop beside it). Same value as workshop_paths_test.
const REACH_M: float = 1.2


## True when the piece's floor point lies on its room's floor (uv 0..1 on both axes).
static func inside_room(piece: Dictionary) -> bool:
	var u: float = float(piece["u"])
	var v: float = float(piece["v"])
	return u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0


## The piece's footprint in metres (scaled as the prop editor scales it), or an empty Rect2 when
## its kind has none (windows, rugs, wall pieces).
static func footprint_m(piece: Dictionary, room_size_m: Vector2, footprints: Dictionary) -> Rect2:
	var half: Array = footprints.get(String(piece["kind"]), [])
	if half.is_empty():
		return Rect2()
	var h: Vector2 = PropPose.footprint_half(Vector2(float(half[0]), float(half[1])), piece)
	return Rect2(Vector2(float(piece["u"]), float(piece["v"])) * room_size_m - h, h * 2.0)


## "kind+kind" for every pair of gameplay (non-decor) pieces whose footprints overlap.
static func overlapping_gameplay(pieces: Array, room_size_m: Vector2, footprints: Dictionary) -> Array[String]:
	var rects: Array = []
	for piece: Dictionary in pieces:
		if bool(piece.get("decor", false)):
			continue
		var rect: Rect2 = footprint_m(piece, room_size_m, footprints)
		if rect.has_area():
			rects.append([String(piece["kind"]), rect])
	var out: Array[String] = []
	for i: int in rects.size():
		for j: int in range(i + 1, rects.size()):
			if (rects[i][1] as Rect2).intersects(rects[j][1]):
				out.append("%s+%s" % [rects[i][0], rects[j][0]])
	return out


## True when a walk from [param from_uv] ends within REACH_M of [param target_uv] in the room.
static func reaches(paths: RoomPaths, room_id: String, room_size_m: Vector2, from_uv: Vector2, target_uv: Vector2) -> bool:
	var path: PackedVector2Array = paths.find(room_id, from_uv, target_uv)
	if path.is_empty():
		return false
	return (path[path.size() - 1] * room_size_m).distance_to(target_uv * room_size_m) <= REACH_M


## The piece without its place: what the layout must keep when the piece is moved.
static func without_place(piece: Dictionary) -> Dictionary:
	var out: Dictionary = piece.duplicate(true)
	for key: String in ["u", "v", "flip", "scale", "rot_deg"]:
		out.erase(key)
	return out
