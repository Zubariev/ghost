## Placing curses by dragging them from the slot bar onto furniture (sprint 004, S4-03; sprint-004.md
## curse rules 3 and 7; user decision 2026-12-05: drag and drop only, like the elixirs and the
## monocle). Takes over the [GameHud]'s drags of curse items: while one is dragged the room is veiled
## and the spots it can go on are outlined ([CurseMarks]); hovering a spot shows what the curse
## would do there, or why not; letting go on a valid spot within reach applies it
## ([method AnomalyHooks.try_place]) — only when every condition holds right now (user decision
## 2026-12-05: works now or refused; a refusal is a warning saying why, nothing spent); anywhere
## else, Esc or a right click, the drag snaps back and nothing is spent. Also: the "Curses: …" line
## of the room panel (a cast in progress), the log lines of the curses' events, and the one-time
## hint when the first curse enters the bar.
## [br]Shows state only: placing goes through [AnomalyHooks]; the decisions are [CurseTargeting].
##
## [codeblock]
## CurseUi.attach(self, hud, stage, anomalies, navigator, loot, hide_range, GameSettings.PATH)  # "" path: never saved
## [/codeblock]
class_name CurseUi
extends Node

## Where a spot is "under the pointer": this high over its floor point (m), within this radius (px).
const SPOT_HEIGHT_M: float = 0.5
const SPOT_RADIUS_PX: float = 70.0

## The marks the room draws (set on the stage at attach).
var marks: CurseMarks

var _hud: GameHud
var _stage: RoomStage
var _hooks: AnomalyHooks
var _nav: GhostNavigator
var _loot: GhostLoot
var _reach: float = 0.16
var _settings_path: String = ""
var _hints_seen: Array[String] = []
var _preview: bool = false


## Builds it under [param parent] and hooks it to the HUD, the stage and the curses' signals.
## [param reach] is the hiding range (the ghost must be that near a spot to place on it);
## [param settings_path] is where the hint's "seen" is saved ("" = kept in memory only: captures).
static func attach(parent: Node, hud: GameHud, stage: RoomStage, hooks: AnomalyHooks, navigator: GhostNavigator,
		loot: GhostLoot, reach: float, settings_path: String) -> CurseUi:
	var ui := CurseUi.new()
	ui.name = "CurseUi"
	ui._hud = hud
	ui._stage = stage
	ui._hooks = hooks
	ui._nav = navigator
	ui._loot = loot
	ui._reach = reach
	ui._settings_path = settings_path
	if not settings_path.is_empty():
		ui._hints_seen = GameSettings.load_saved(settings_path).hints_seen.duplicate()
	ui.marks = CurseMarks.attach(hooks.system, stage)
	stage.curse_marks = ui.marks
	hud.curse_drops = ui
	var sys: AnomalySystem = hooks.system
	sys.cast_started.connect(ui._on_cast_started)
	sys.cast_refunded.connect(ui._on_refunded)
	sys.cast_fizzled.connect(ui._on_fizzled)
	sys.cast_cancelled.connect(ui._on_cancelled)
	sys.anomaly_fired.connect(ui._on_fired)
	loot.inventory_changed.connect(ui.check_hint)
	parent.add_child(ui)
	ui.check_hint()
	return ui


## True when [param data] is a slot-bar drag of a curse item.
func is_curse_drag(data: Variant) -> bool:
	return data is Dictionary and String((data as Dictionary).get("type", "")) == GameHud.DRAG_UNIT \
		and _hooks.system.is_curse(String((data as Dictionary).get("item", "")))


## True when the curse in [param data] is over a hiding spot at [param at] (display px): the drop
## is taken there, applied or refused with a warning ([method drop_at]); elsewhere it snaps back.
func can_drop_at(at: Vector2, data: Variant) -> bool:
	return is_curse_drag(data) and decision_at(at, String(data["item"]))[1] != CurseTargeting.CANCEL


## Lets the curse in [param data] go at [param at]: applies it on a valid spot within reach; a
## refusal is shown as a warning saying why, no spot snaps back. Nothing is spent unless the cast
## starts. Returns the refusal key ("" = cast started, [constant CurseTargeting.CANCEL] = no spot).

func drop_at(at: Vector2, data: Variant) -> String:
	if not is_curse_drag(data):
		return CurseTargeting.CANCEL
	var item: String = String(data["item"])
	var decided: Array = decision_at(at, item)
	var refusal: String = String(decided[1])
	if refusal.is_empty():
		refusal = _hooks.try_place(item, String(decided[0]))
	if not refusal.is_empty() and refusal != CurseTargeting.CANCEL:
		_hud.add_log(CurseTargeting.refusal_text(_hooks.system, item, refusal))
		if refusal == AnomalySystem.REFUSED_ENERGY:
			_hud.flash_not_enough_energy()
	marks.clear_drag()
	_hud.set_curse_tip("", Vector2.ZERO)
	return refusal


## [spot under [param at] ("" none), its [method CurseTargeting.drop_decision]] for [param item].
func decision_at(at: Vector2, item: String) -> Array:
	var room: String = _nav.room_id
	var hide_id: String = CurseTargeting.spot_under(_screen_spots(), at, SPOT_RADIUS_PX)
	return [hide_id, CurseTargeting.drop_decision(_hooks.system, item, room, hide_id, _in_reach(hide_id))]


## The tooltip for [param item] over [param hide_id]: what it would do there, the refusal, or "".
func tip_text(item: String, hide_id: String, decision: String) -> String:
	if hide_id.is_empty() or decision == CurseTargeting.CANCEL:
		return ""
	if not decision.is_empty():
		return CurseTargeting.refusal_text(_hooks.system, item, decision)
	var anomaly: String = _hooks.system.anomaly_for_curse(item)
	return tr("CURSE_TIP") % [tr("ANOMALY_" + anomaly), tr("ANOMALY_WHEN_" + anomaly)]


## The "Curses: …" line for the ghost's room: the curse being cast there ("" when none).
func curse_line() -> String:
	var sys: AnomalySystem = _hooks.system
	if not sys.is_casting() or not _room_has(_nav.room_id, sys.cast_hide()):
		return ""
	return tr("CURSE_LINE") % (tr("CURSE_LINE_CASTING") % tr("ANOMALY_" + sys.cast_anomaly()))


## Shows the drag hint once, when the first curse is in the bar (remembered in the settings).
func check_hint() -> void:
	if not CurseTargeting.hint_due(_hooks.system, _hints_seen, _loot.slot_items()):
		return
	_hints_seen.append(CurseTargeting.HINT_ID)
	var curse: String = ""
	for item: String in _loot.slot_items():
		if _hooks.system.is_curse(item):
			curse = item
			break
	_hud.show_discovery(tr(_loot.name_key(curse)), tr("CURSE_HINT"))
	if not _settings_path.is_empty():
		var settings: GameSettings = GameSettings.load_saved(_settings_path)   # fresh: keep what else was saved
		if not CurseTargeting.HINT_ID in settings.hints_seen:
			settings.hints_seen.append(CurseTargeting.HINT_ID)
			settings.save(_settings_path)


func _process(_delta: float) -> void:
	var viewport: Viewport = get_viewport()
	var data: Variant = viewport.gui_get_drag_data() if viewport.gui_is_dragging() else null
	if is_curse_drag(data):
		_show_drag(String(data["item"]), _hud.pointer())
	elif not marks.dragging.is_empty() and not _preview:
		marks.clear_drag()
		_hud.set_curse_tip("", Vector2.ZERO)
	_hud.set_curse_line(curse_line())


# Esc or a right click while a curse is dragged: it snaps back, nothing spent.
func _input(event: InputEvent) -> void:
	if marks.dragging.is_empty():
		return
	var cancel: bool = (event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE) \
		or (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT)
	if cancel:
		get_viewport().gui_cancel_drag()
		marks.clear_drag()
		_hud.set_curse_tip("", Vector2.ZERO)
		get_viewport().set_input_as_handled()


## Shows the room and tooltip as if [param item] were dragged with the pointer at [param at]
## (display px), until [method end_preview]; for captures, which cannot hold a mouse drag.
func preview_drag(item: String, at: Vector2) -> void:
	_preview = true
	_show_drag(item, at)


## Ends a [method preview_drag].
func end_preview() -> void:
	_preview = false
	marks.clear_drag()
	_hud.set_curse_tip("", Vector2.ZERO)


## Where [param hide_id] counts as under the pointer (display px), or (-1, -1) when not in this room.
func spot_point(hide_id: String) -> Vector2:
	for spot: Dictionary in _screen_spots():
		if String(spot["id"]) == hide_id:
			return spot["at"]
	return Vector2(-1, -1)


func _show_drag(item: String, at: Vector2) -> void:
	var room: String = _nav.room_id
	marks.dragging = item
	marks.valid = _hooks.system.valid_spots(item, room)
	marks.reachable.clear()
	for hide_id: String in marks.valid:
		if _in_reach(hide_id):
			marks.reachable.append(hide_id)
	var decided: Array = decision_at(at, item)
	marks.hovered = String(decided[0])
	_hud.set_curse_tip(tip_text(item, String(decided[0]), String(decided[1])), at)


func _screen_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spot: Dictionary in _stage.layout.hiding_spots(_nav.room_id):
		out.append({"id": spot["id"], "at": RoomGeometry.to_display(RoomGeometry.project(spot["uv"], SPOT_HEIGHT_M))})
	return out


func _in_reach(hide_id: String) -> bool:
	for spot: Dictionary in _stage.layout.hiding_spots(_nav.room_id):
		if String(spot["id"]) == hide_id:
			return _stage.layout.distance(_nav.room_id, _nav.uv, spot["uv"]) <= _reach
	return false


func _room_has(room: String, hide_id: String) -> bool:
	for spot: Dictionary in _stage.layout.hiding_spots(room):
		if String(spot["id"]) == hide_id:
			return true
	return false


func _spot_name(hide_id: String) -> String:
	return tr("SPOT_ON_" + hide_id)


func _on_cast_started(_anomaly_id: String, hide_id: String, _minutes: float) -> void:
	_hud.add_log(tr("LOG_CURSE_CASTING") % _spot_name(hide_id))


func _on_refunded(anomaly_id: String, _hide_id: String, reason: String) -> void:
	_hud.add_log(tr("LOG_CURSE_REFUNDED") % CurseTargeting.refusal_text(_hooks.system,
		String(_hooks.system.anomaly(anomaly_id).get("curse", "")), reason))


func _on_fizzled(_anomaly_id: String, _hide_id: String) -> void:
	_hud.add_log(tr("LOG_CURSE_FIZZLED"))


func _on_cancelled(_anomaly_id: String, _hide_id: String) -> void:
	_hud.add_log(tr("LOG_CURSE_CANCELLED"))


func _on_fired(anomaly_id: String, _targets: Array[String]) -> void:
	_hud.add_log(tr("LOG_ANOMALY_FIRED") % tr("ANOMALY_" + anomaly_id))
	var beat: String = "LOG_ANOMALY_BEAT_" + anomaly_id   # an optional creepy line (the tea party: a giggle)
	if tr(beat) != beat:
		_hud.add_log(tr(beat))
