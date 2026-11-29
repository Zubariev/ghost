## What the HUD minimap shows (sprint 003, task S3-C1): the house's rooms and the ghost, nothing
## about the family. Pure: from the house and the ghost's room it lays out every room as a small
## rectangle in a map of [param area] pixels, the top floor first and each floor as tall as its
## rows (the attic, the basement and the yards' extra rows included), and puts the ghost's marker in
## the middle of its room.
##
## [codeblock]
## var model: Dictionary = MinimapModel.build(sim.house, navigator.room_id, Vector2(236, 120))
## for room: Dictionary in model["rooms"]: draw(room["rect"], room["outdoor"], room["here"])
## draw_ghost(model["ghost"])
## [/codeblock]
class_name MinimapModel
extends RefCounted

const MARGIN: float = 6.0
const CELL_W: float = 36.0
const FLOOR_GAP: float = 4.0
const MAX_ROW_H: float = 16.0


## {rooms: Array of {id, rect, outdoor, here, floor}, ghost: Vector2 (the marker's centre)}.
static func build(house: HouseState, ghost_room: String, area: Vector2) -> Dictionary:
	var rows: Dictionary = {}   # floor -> Vector2i(min row, max row)
	for room: RoomState in house.rooms.values():
		var r: Vector2i = rows.get(room.floor_level, Vector2i(room.grid.y, room.grid.y))
		rows[room.floor_level] = Vector2i(mini(r.x, room.grid.y), maxi(r.y, room.grid.y))
	var floors: Array = rows.keys()
	floors.sort()
	floors.reverse()
	var total_rows: int = 0
	for f: int in floors:
		total_rows += rows[f].y - rows[f].x + 1
	var row_h: float = minf(MAX_ROW_H, (area.y - 2.0 * MARGIN - FLOOR_GAP * float(floors.size() - 1)) / float(maxi(1, total_rows)))
	var out: Array[Dictionary] = []
	var ghost := Vector2(-1, -1)
	var y: float = MARGIN
	for f: int in floors:
		var span: Vector2i = rows[f]
		for room: RoomState in house.rooms.values():
			if room.floor_level != f:
				continue
			var rect := Rect2(Vector2(MARGIN + float(room.grid.x) * CELL_W, y + float(room.grid.y - span.x) * row_h),
				Vector2(CELL_W - 3.0, row_h - 2.0))
			var here: bool = room.id == ghost_room
			if here:
				ghost = rect.get_center()
			out.append({"id": room.id, "rect": rect, "outdoor": room.outdoor, "here": here, "floor": f})
		y += float(span.y - span.x + 1) * row_h + FLOOR_GAP
	return {"rooms": out, "ghost": ghost}
