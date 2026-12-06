## Per-piece look overrides in furniture.json, set by the prop layout editor (user request
## 2026-12-06; docs/tools/prop-editor.md): optional fields on any room entry.
## [br]- [code]scale[/code]: size of the piece (1 = as painted / as today). It grows the picture
##   and, proportionally, the piece's walking footprint (movement.json footprints) and its sight
##   blocker ([code]blocks_sight[/code]); rugs grow their floor size ([code]size_m[/code]).
## [br]- [code]rot_deg[/code]: the picture's rotation on screen, degrees clockwise. It turns the
##   painting only: the walking footprint and sight blocker stay axis-aligned and unrotated (a
##   flat picture cannot show a piece turned on the floor; a quarter turn needs another painting).
## [br]- [code]flip[/code]: the picture mirrored left to right (existing field, 2026-11-20).
## [br]- [code]lift_m[/code]: metres the whole drawing is raised (negative: lowered) above where it
##   is painted (user request 2026-12-06: windows, pictures and shelves moved up and down the wall).
##   It moves the picture only: the floor point, and so the interaction point, hiding spot and
##   a window's open/close gameplay, stay where u/v put them.
## An entry without these fields draws, blocks and hides exactly as before. The piece is still
## sorted by its floor point; floor pieces turn and grow about that point, pieces hung on the
## wall (sprite anchor below the image) about the picture's centre so they keep their height.
##
## [codeblock]
## canvas.draw_set_transform_matrix(PropPose.transform(piece, pivot))
## var half: Vector2 = PropPose.footprint_half(footprints[kind], piece)
## [/codeblock]
class_name PropPose
extends RefCounted


## The piece's size factor (1 when absent).
static func scale_of(piece: Dictionary) -> float:
	return maxf(float(piece.get("scale", 1.0)), 0.01)


## The picture's rotation, degrees clockwise on screen (0 when absent).
static func rot_deg(piece: Dictionary) -> float:
	return float(piece.get("rot_deg", 0.0))


## True when the picture is mirrored left to right.
static func flipped(piece: Dictionary) -> bool:
	return bool(piece.get("flip", false))


## Metres the drawing is raised above where it is painted (0 when absent).
static func lift_m(piece: Dictionary) -> float:
	return float(piece.get("lift_m", 0.0))


## The screen shift of the whole drawing for [method lift_m] (px of the room drawing, at the
## piece's depth: a back-wall piece uses the back wall's px per metre).
static func lift_offset(piece: Dictionary) -> Vector2:
	var lift: float = lift_m(piece)
	if is_zero_approx(lift):
		return Vector2.ZERO
	return Vector2(0.0, -lift * RoomGeometry.px_per_m(float(piece.get("v", 0.0))))


## True when the entry looks exactly as it did before these fields existed.
static func is_default(piece: Dictionary) -> bool:
	return is_equal_approx(scale_of(piece), 1.0) and is_zero_approx(rot_deg(piece)) and not flipped(piece) \
		and is_zero_approx(lift_m(piece))


## The drawing transform of the piece about [param pivot] (screen px of the room drawing).
## [param with_scale] false leaves the size out (rugs grow their floor size instead). The lift
## ([method lift_offset]) is applied last, so the piece turns and grows about its painted pivot.
static func transform(piece: Dictionary, pivot: Vector2, with_scale: bool = true) -> Transform2D:
	var s: float = scale_of(piece) if with_scale else 1.0
	var size := Vector2(-s if flipped(piece) else s, s)
	return Transform2D(0.0, pivot + lift_offset(piece)) * Transform2D(deg_to_rad(rot_deg(piece)), size, 0.0, Vector2.ZERO) * Transform2D(0.0, -pivot)


## The point the piece turns and grows about: its floor point, or for a piece hung on the wall
## (its image wholly above the floor point: [param anchor_y] > 1) the image's centre.
static func pivot(foot: Vector2, sprite_rect: Rect2, anchor_y: float) -> Vector2:
	if sprite_rect.has_area() and anchor_y > 1.0:
		return sprite_rect.get_center()
	return foot


## Half size in metres of a footprint or sight blocker [param half] on this piece (scaled, never
## rotated).
static func footprint_half(half: Vector2, piece: Dictionary) -> Vector2:
	return half * scale_of(piece)
