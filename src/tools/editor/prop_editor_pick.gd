## Which prop is under the mouse in the prop layout editor (2026-12-06), and its outline on
## screen. Only furniture entries are candidates: the room's shell (walls, floor, wall surfaces,
## doors, side-wall portraits) is never a piece, so it can never be selected. A painted prop is
## hit where its picture is opaque; a code-drawn one inside a box of its footprint's width.
## The top-most is the one drawn last ([RoomStage]: rugs first, then wall pieces, then by floor depth).
##
## [codeblock]
## var index: int = PropEditorPick.pick(pieces, candidates, visuals, "kitchen", stage.get_local_mouse_position(), true, model)
## [/codeblock]
class_name PropEditorPick
extends RefCounted

## A code-drawn piece without a footprint is picked inside a box this wide and tall (metres).
const FALLBACK_SIZE_M := Vector2(0.8, 1.2)
## A pixel this opaque or more counts as the picture.
const ALPHA_HIT: float = 0.1

static var _images: Dictionary = {}


## The index of the top-most piece of [param candidates] (indices into [param pieces]) under
## [param point] (room-drawing px), or -1. [param model] gives footprint sizes for code-drawn pieces.
static func pick(pieces: Array, candidates: Array[int], visuals: PropVisuals, room_id: String, point: Vector2, storybook: bool,
		model: PropEditorModel) -> int:
	var best: int = -1
	var best_key: float = -INF
	for i: int in candidates:
		var piece: Dictionary = pieces[i]
		var key: float = sort_key(piece, storybook)
		if key < best_key or (key == best_key and i < best):
			continue
		if hits(piece, visuals, room_id, point, model):
			best = i
			best_key = key
	return best


## The piece's draw order in the room (as [RoomStage] sorts it).
static func sort_key(piece: Dictionary, storybook: bool) -> float:
	var kind: String = String(piece["kind"])
	if FurnitureArt.is_flat(kind):
		return -10000.0
	if FurnitureArt.is_wall(kind) or (storybook and StorybookArt.is_wall(kind)):
		return -5000.0
	return RoomGeometry.to_screen(_uv(piece)).y


## True when [param point] is on the piece's picture (or its box, when it is drawn in code).
static func hits(piece: Dictionary, visuals: PropVisuals, room_id: String, point: Vector2, model: PropEditorModel) -> bool:
	if not Geometry2D.is_point_in_polygon(point, outline(piece, visuals, room_id, model)):
		return false
	var tex: Texture2D = _texture(piece, visuals, room_id)
	if tex == null or String(piece["kind"]) == "rug":
		return true
	var foot: Vector2 = RoomGeometry.to_screen(_uv(piece))
	var rect: Rect2 = visuals.sprite_rect(String(piece["kind"]), String(piece.get("variant", "")), &"", foot, _depth(piece), room_id)
	var local: Vector2 = _pose(piece, visuals, room_id).affine_inverse() * point
	var image: Image = _image(tex)
	if image == null or not rect.has_area():
		return true
	var px := Vector2i(((local - rect.position) / rect.size * Vector2(image.get_size())).floor())
	px = px.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
	return image.get_pixelv(px).a >= ALPHA_HIT


## The piece's outline on screen (room-drawing px), posed (scale, turn, mirror).
static func outline(piece: Dictionary, visuals: PropVisuals, room_id: String, model: PropEditorModel) -> PackedVector2Array:
	var uv: Vector2 = _uv(piece)
	var kind: String = String(piece["kind"])
	var foot: Vector2 = RoomGeometry.to_screen(uv)
	var corners := PackedVector2Array()
	if kind == "rug":
		var size_m: Array = piece.get("size_m", [2.5, 1.8])
		var half: Vector2 = Vector2(float(size_m[0]), float(size_m[1])) * PropPose.scale_of(piece) / RoomGeometry.ROOM_SIZE_M / 2.0
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(RoomGeometry.to_screen(uv + half * c))
	else:
		var rect := Rect2()
		var tex: Texture2D = _texture(piece, visuals, room_id)
		if tex != null:
			rect = visuals.sprite_rect(kind, String(piece.get("variant", "")), &"", foot, _depth(piece), room_id)
		else:
			var width_m: float = model.footprint_half_m(piece).x * 2.0 / PropPose.scale_of(piece) if model != null and model.has_footprint(piece) else FALLBACK_SIZE_M.x
			var px: float = RoomGeometry.px_per_m(uv.y)
			rect = Rect2(foot.x - width_m * px * 0.5, foot.y - FALLBACK_SIZE_M.y * px, width_m * px, FALLBACK_SIZE_M.y * px)
		corners = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var pose: Transform2D = _pose(piece, visuals, room_id)
	return pose * corners


## The piece's drawing transform, exactly as [RoomStage] applies it.
static func _pose(piece: Dictionary, visuals: PropVisuals, room_id: String) -> Transform2D:
	var kind: String = String(piece["kind"])
	var foot: Vector2 = RoomGeometry.to_screen(_uv(piece))
	var pivot: Vector2 = foot
	if visuals != null:
		var variant: String = String(piece.get("variant", ""))
		pivot = PropPose.pivot(foot, visuals.sprite_rect(kind, variant, &"", foot, _depth(piece), room_id), visuals.anchor(kind, variant, room_id).y)
	return PropPose.transform(piece, pivot, kind != "rug")


static func _texture(piece: Dictionary, visuals: PropVisuals, room_id: String) -> Texture2D:
	if visuals == null:
		return null
	return visuals.texture_for(String(piece["kind"]), String(piece.get("variant", "")), &"", room_id)


static func _depth(piece: Dictionary) -> float:
	return RoomGeometry.scale_at(0.0) if StorybookArt.is_wall(String(piece["kind"])) else RoomGeometry.scale_at(float(piece["v"]))


## The texture's pixels for the opacity test (cached; null when they cannot be read).
static func _image(tex: Texture2D) -> Image:
	var key: int = tex.get_instance_id()
	if not _images.has(key):
		var image: Image = tex.get_image()
		if image != null and image.is_compressed():
			image = image.duplicate()
			if image.decompress() != OK:
				image = null
		_images[key] = image
	return _images[key]


static func _uv(piece: Dictionary) -> Vector2:
	return Vector2(float(piece["u"]), float(piece["v"]))
