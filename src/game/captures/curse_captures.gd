## Capture run of applying curses by drag (sprint 004, S4-03; `tools/play.sh curse-test`; user
## decision 2026-12-05 "works now or refused"): the one-time hint when the first curse enters the
## bar (the code-drawn paper icon), the room veiled with the spots outlined while a curse is dragged,
## the refusal tooltip and the refused drop's warning while grandma is not in the kitchen (the curse
## stays in the bar, nothing spent), then at 10:00 with grandma cooking: the tooltip over a valid
## spot, the accepted drop with the seep and the cast ring, and the tower firing at the end of the
## cast. A capture cannot hold a mouse drag, so the drag is shown through
## [method CurseUi.preview_drag] at each spot's own pointer point and let go through
## [method CurseUi.drop_at], as a drop does. The game clock is held still so the cast is stepped by
## hand; its end is resolved on the next game minute, played as in the game. Quits when done.
class_name CurseCaptures
extends RefCounted

const CURSE: String = "curse_clatter"
const TABLE: String = "hide_kitchen_table"
## Grandma rests in the living room at this time (grandma.json) and cooks lunch in the kitchen at the second.
const ABSENT_AT: String = "08:45"
const COOKING_AT: String = "10:00"

var g: HouseGame


func _init(game: HouseGame) -> void:
	g = game


## The kitchen's tower curse, from the hint to a refusal and an accepted cast that fires, saved to [param dir].
func run_curse_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	var ui: CurseUi = g.get_node("CurseUi") as CurseUi
	var system: AnomalySystem = g._anomalies.system
	var table_uv: Vector2 = _spot_uv("kitchen", TABLE)
	var drag: Dictionary = {"type": GameHud.DRAG_UNIT, "item": CURSE, "count": 1}
	# --- refused: grandma is not in the kitchen ---
	await g._show(dir, "c00-kitchen-grandma-away", ABSENT_AT, "kitchen", table_uv + Vector2(0.0, 0.06))
	g._sim.clock.paused = true
	system.owned_knots.assign(["R4"])   # the kitchen's knot of the roots
	g._loot.add(CURSE, 2)   # the first curse enters the bar: the hint (once)
	await _shot(dir, "c01-hint-first-curse-paper-icon")
	g._hud.hide_discovery()
	ui.preview_drag(CURSE, Vector2(640, 660))   # just lifted from the bar
	await _shot(dir, "c02-drag-veil-and-outlines")
	ui.preview_drag(CURSE, ui.spot_point(TABLE))
	await _shot(dir, "c03-tooltip-refusal-grandma-away")
	ui.end_preview()
	var held: int = g._loot.count(CURSE)
	var energy: float = g._energy.value
	print("refused drop: ", ui.drop_at(ui.spot_point(TABLE), drag), " held ", held, " -> ", g._loot.count(CURSE),
		" energy ", energy, " -> ", g._energy.value)
	await _shot(dir, "c04-refused-drop-warning-curse-kept")
	# --- accepted: grandma cooks ---
	g._sim.clock.paused = false
	await g._show(dir, "c05-kitchen-grandma-cooking", COOKING_AT, "kitchen", table_uv + Vector2(0.0, 0.06))
	g._sim.clock.paused = true
	ui.preview_drag(CURSE, ui.spot_point(TABLE))
	await _shot(dir, "c06-tooltip-valid-spot")
	ui.end_preview()
	print("accepted drop: ", ui.drop_at(ui.spot_point(TABLE), drag), " (\"\" = cast started) casting=", system.is_casting())
	await _shot(dir, "c07-seep-on-applying")
	var cast_minutes: float = float(system.anomaly("tower").get("cast_minutes", 5))
	g._anomalies.update(cast_minutes * 0.5)
	await _wait(CurseMarks.SEEP_SECONDS + 0.1)
	await _shot(dir, "c08-cast-ring-half")
	g._anomalies.update(cast_minutes)
	g._sim.clock.paused = false
	var minute: int = g._sim.clock.total_minutes
	while g._sim.clock.total_minutes == minute:   # the cast resolves on the next game minute
		g._sim.advance(0.05)
	g._sim.clock.paused = true
	print("fired at the cast's end: ", system.has_fired_today("tower"))
	await _wait(1.2)
	await _shot(dir, "c09-fired-at-cast-end")
	g.get_tree().quit()


func _spot_uv(room_id: String, hide_id: String) -> Vector2:
	for spot: Dictionary in g._stage.layout.hiding_spots(room_id):
		if String(spot["id"]) == hide_id:
			return spot["uv"]
	return Vector2(0.5, 0.5)


func _wait(seconds: float) -> void:
	var until: float = Time.get_ticks_msec() / 1000.0 + seconds
	while Time.get_ticks_msec() / 1000.0 < until:
		await g.get_tree().process_frame


func _shot(dir: String, shot_name: String) -> void:
	g._update_view()
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(dir.path_join(shot_name + ".png"))
	print("captured ", shot_name)
