## What the room shows of curses (sprint 004, S4-03; sprint-004.md curse rules 3 and 7): while a
## curse is dragged, a veil over the room with the furniture it can go on lifted above it in a thick
## ghost-cyan outline (brighter under the pointer, faint out of reach); a cyan ring filling over the
## spot while the curse is cast (no curse waits on a spot: user decision 2026-12-05); a
## short seep of cyan wisps into the spot when the cast starts (reduced motion: a still glow that
## fades). Drawn by [RoomStage] through [method items] (its one call site); [CurseUi] sets the drag
## state. Presentation only: it reads [AnomalySystem], never changes it.
## [br]The outline follows the painting's box as an ellipse (no outline shader): the furniture
## itself is redrawn above the veil, so its own shape reads clearly inside the ring.
class_name CurseMarks
extends RefCounted

## Sort keys: above every piece and person of the room, under the stage's markers.
const VEIL_Y: float = 100000.0
const SPOT_Y: float = 100001.0
const MARK_Y: float = 100002.0
## The veil over the room while a curse is dragged.
const VEIL_COLOR := Color(0.02, 0.03, 0.07, 0.55)
const VEIL_RECT := Rect2(-4000, -4000, 10000, 10000)
## Outline width (px at the front of the room) and its alpha: hovered, in reach, out of reach.
const OUTLINE_WIDTH: float = 5.0
const OUTLINE_ALPHA: Array[float] = [1.0, 0.8, 0.35]
## The cast ring: radius and width (px at the front), this high over the spot.
const RING_RISE: float = 150.0
const RING_RADIUS: float = 20.0
const RING_WIDTH: float = 5.0
## The seep on placing: how long (real seconds), how many wisps, from how high (px at the front).
const SEEP_SECONDS: float = 0.9
const SEEP_WISPS: int = 6
const SEEP_RISE: float = 110.0

## The curse being dragged ("" = none) and the spots it can go on now, those within reach, and the
## one under the pointer. Set by [CurseUi].
var dragging: String = ""
var valid: Array[String] = []
var reachable: Array[String] = []
var hovered: String = ""

var _system: AnomalySystem
var _stage: RoomStage
var _seep_hide: String = ""
var _seep_from: float = -1.0


## Builds the marks for [param system]'s curses, drawn by [param stage].
static func attach(system: AnomalySystem, stage: RoomStage) -> CurseMarks:
	var marks := CurseMarks.new()
	marks._system = system
	marks._stage = stage
	system.cast_started.connect(marks._on_cast_started)
	return marks


## Clears the drag state (the drag ended).
func clear_drag() -> void:
	dragging = ""
	valid.clear()
	reachable.clear()
	hovered = ""


## True while the seep of a cast just started is showing.
func is_seeping() -> bool:
	return _seep_from >= 0.0 and _now() - _seep_from < SEEP_SECONDS


## The depth-sorted [sort y, callable] items of [param room_id] for the stage.
func items(room_id: String) -> Array:
	var out: Array = []
	if not dragging.is_empty():
		out.append([VEIL_Y, _draw_veil])
	for piece: Dictionary in _stage.layout.pieces(room_id):
		if not piece.has("hide_id"):
			continue
		var hide_id: String = String(piece["hide_id"])
		var uv := Vector2(float(piece["u"]), float(piece["v"]))
		if not dragging.is_empty() and hide_id in valid:
			out.append([SPOT_Y, _draw_spot.bind(piece, uv, hide_id)])
		if _system.is_casting() and _system.cast_hide() == hide_id:
			out.append([MARK_Y, _draw_cast_ring.bind(uv, _system.cast_progress())])
		if hide_id == _seep_hide and is_seeping():
			out.append([MARK_Y, _draw_seep.bind(uv, clampf((_now() - _seep_from) / SEEP_SECONDS, 0.0, 1.0))])
	return out


func _on_cast_started(_anomaly_id: String, hide_id: String, _minutes: float) -> void:
	_seep_hide = hide_id
	_seep_from = _now()


func _draw_veil() -> void:
	_stage.draw_rect(VEIL_RECT, VEIL_COLOR)   # past every edge of the view, whatever its zoom


func _draw_spot(piece: Dictionary, uv: Vector2, hide_id: String) -> void:
	var rect: Rect2 = _spot_rect(piece, uv)
	var level: int = 0 if hide_id == hovered else (1 if hide_id in reachable else 2)
	var alpha: float = OUTLINE_ALPHA[level]
	Ink.glow(_stage, rect.get_center(), rect.size * 0.7, Color(Palette.SB_GHOST, 0.45 * alpha))
	var object_id: String = String(piece.get("object", ""))
	var state: StringName = _stage.sim.house.get_object_state(object_id) if not object_id.is_empty() else &""
	_stage._draw_piece(piece, uv, state, false, true, _stage.is_storybook())   # lifted above the veil
	var ring: PackedVector2Array = Ink.ellipse(rect.get_center(), rect.size.x * 0.6, rect.size.y * 0.6, 48)
	ring.append(ring[0])
	var width: float = OUTLINE_WIDTH * RoomGeometry.scale_at(uv.y) * (1.3 if level == 0 else 1.0)
	_stage.draw_polyline(ring, Color(Palette.SB_GHOST, alpha), width, true)


## The painting's box of the piece, or a box over its floor point when it is drawn in code.
func _spot_rect(piece: Dictionary, uv: Vector2) -> Rect2:
	var foot: Vector2 = RoomGeometry.to_screen(uv)
	var depth: float = RoomGeometry.scale_at(uv.y)
	var visuals: PropVisuals = _stage.visuals
	var kind: String = String(piece["kind"])
	var variant: String = String(piece.get("variant", ""))
	var room: String = _stage.navigator.room_id
	if visuals != null and visuals.texture_for(kind, variant, &"", room) != null:
		return visuals.sprite_rect(kind, variant, &"", foot, depth, room)
	var size := Vector2(150, 120) * depth
	return Rect2(foot - Vector2(size.x * 0.5, size.y), size)


func _draw_cast_ring(uv: Vector2, progress: float) -> void:
	var s: float = RoomGeometry.scale_at(uv.y)
	var centre: Vector2 = RoomGeometry.to_screen(uv) - Vector2(0, RING_RISE * s)
	_stage.draw_circle(centre, (RING_RADIUS + RING_WIDTH) * s, Color(0.05, 0.05, 0.1, 0.65))
	_stage.draw_arc(centre, RING_RADIUS * s, 0.0, TAU, 48, Color(Palette.SB_GHOST, 0.25), RING_WIDTH * s, true)
	if progress > 0.0:   # clockwise from the top
		_stage.draw_arc(centre, RING_RADIUS * s, -PI * 0.5, -PI * 0.5 + TAU * progress, maxi(4, int(48 * progress)),
			Palette.SB_GHOST, RING_WIDTH * s, true)


func _draw_seep(uv: Vector2, t: float) -> void:
	var s: float = RoomGeometry.scale_at(uv.y)
	var foot: Vector2 = RoomGeometry.to_screen(uv) - Vector2(0, 40 * s)
	if _stage.reduced_motion:   # no movement: a glow that fades
		Ink.glow(_stage, foot, Vector2(60, 40) * s, Color(Palette.SB_GHOST, 0.6 * (1.0 - t)))
		return
	for i: int in SEEP_WISPS:
		var lane: float = (float(i) / float(SEEP_WISPS - 1) - 0.5) * 70.0 * s
		var fall: float = clampf(t * 1.3 - float(i % 3) * 0.12, 0.0, 1.0)
		var at: Vector2 = foot + Vector2(lane * (1.0 - fall), -SEEP_RISE * s * (1.0 - fall))
		_stage.draw_circle(at, (5.0 - 3.0 * fall) * s, Color(Palette.SB_GHOST, 0.85 * (1.0 - fall)))


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
