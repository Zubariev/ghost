## Room anomalies and the curses that set them off (sprint 004, S4-01; design/anomalies.md, approved
## 2026-12-05; production/sprints/sprint-004.md "Curse rules" 3–8). Logic only: no drawing, no UI.
## Data: [constant PATH].
##
## [br]- [b]Applying[/b] (rules 3-4, user decision 2026-12-05 "works now or refused"): a curse item
##   is dropped on one of its room's hiding spots and is accepted only if, AT THAT MOMENT, every
##   condition holds ([method can_place]): its knot owned, the right room and spot, not fired today,
##   nobody at the spot, the anomaly's condition met (the things it needs in the state it needs,
##   [code]condition.objects[/code] {object id: state}, e.g. the son's computer [code]working[/code]
##   for the screen, user decision 2026-12-05: [constant REFUSED_OBJECT] otherwise; the target(s) in
##   the room doing the activity: [constant REFUSED_ABSENT] / [constant REFUSED_ACTIVITY] otherwise)
##   and energy above the cost.
##   A refusal spends nothing; the curse stays in the inventory. Accepted, it is the cast: it costs
##   [code]place_energy[/code] (after room bonds: the roots' [code]energy.action_cost[/code]
##   multiplier for that room) and the curse item, both paid up front; the ghost hides in the spot
##   for the anomaly's [code]cast_minutes[/code]. Spotted during the cast ([method fizzle]) → both
##   are lost (the stealth system applies the usual detection penalty itself). Leaving the spot
##   ([method cancel]) gives both back.
## [br]- [b]Firing[/b] (rule 4): at the end of the cast (the first game minute after its time is up,
##   [method on_minute]) the anomaly fires if its condition still holds; if the target(s) left or
##   stopped meanwhile, or a thing it needs changed state (the computer broke), the curse and the
##   energy come back ([signal cast_refunded], with the reason): a refund, not a fizzle — a fizzle is
##   only the ghost being spotted.
##   Nothing ever waits in a room (the old "placed curse waits until dawn" trap is gone). Each
##   target loses [code]hit[/code] resolve ([code]hit_each[/code] when several are hit) through
##   [MoraleSystem]. The puddle also replaces that night's sleep penalty for whoever it hit
##   ([method MoraleSystem.waive_sleep_penalty]): never both.
## [br]- [b]Reaction[/b] (rule 7, user decisions 2026-12-05): with [code]reaction.flee[/code] each
##   target stops what it is doing at once and stands terrified in place for the WHOLE anomaly,
##   at any game speed: the room view's helper that plays it calls [method end_from_view] when its
##   visual ends (the tower: the chairs settled; the flicker: last burst and fright over). With
##   such a view ([method set_fright_view]) the wait is capped at [code]reaction.max_fright_minutes[/code]
##   (+ [code]max_fright_margin[/code]); with none (headless, sim-only, or a game loaded
##   mid-anomaly) it is [code]reaction.delay_minutes[/code]. Either value may be
##   [code]"until_visual_end"[/code]: the visual's [code]hold_minutes[/code] / [code]to_hour_end[/code]
##   end, as [AnomalyTower] counts it ([method visual_minutes]). Then the anomaly ends
##   ([method end_anomaly]): its aftermath is applied and the targets leave for
##   [code]reaction.refuge[/code] (default: the nearest room through a door), keep out of the
##   room for [code]reaction.avoid_minutes[/code] game minutes counted from the end, then resume
##   their schedule ([method NpcRoutine.flee]: interrupted work is finished late).
## [br]- [b]Aftermath[/b] (rule 8, user decision 2026-12-05 "flee, then fix"): when the anomaly
##   ends, [code]aftermath[/code] {lamps_off, dirty, windows_open, objects} sets real state in its room
##   through [HouseState] (lamps out, the room dirty, windows open), so the family's normal tasks
##   ([TaskBoard]) and the usual dark/cold/dirt effects take it from there.
## [br]- [b]Limits[/b] (rule 5): one cast at a time; each anomaly fires once per day (dawn to dawn).
## [br]- [code]enabled: false[/code] in the data: the anomaly is not built yet; it cannot be placed
##   and never fires.
##
## [b]API for the placing UI (S4-03)[/b] — every refusal is a strings.csv key ([code]REFUSED_*[/code]),
## "" means allowed:
## [codeblock]
## sys.is_curse(item_id)                       # does this inventory item place an anomaly?
## sys.anomaly_for_curse(item_id)              # -> anomaly id ("" for none); sys.anomaly(id) -> its data
## sys.valid_spots(item_id, room_id)           # hide ids a drop would be accepted on right now
## sys.can_place(item_id, room_id, hide_id)    # "" or a REFUSED_* key (tooltip and refusal text)
## sys.condition_refusal(anomaly_id)           # "", REFUSED_OBJECT, REFUSED_ABSENT or REFUSED_ACTIVITY: its condition now
## sys.place_cost(room_id)                     # energy a placement costs there (20, 14 when bonded)
## hooks.try_place(item_id, hide_id)           # AnomalyHooks: checks, hides the ghost, starts the cast
## sys.is_casting(); sys.cast_progress(); sys.cast_hide(); sys.cast_anomaly()
## sys.has_fired_today(anomaly_id)
## sys.react(anomaly_id, targets, minute)       # the anomaly runs: targets terrified (called on firing)
## sys.set_fright_view(anomaly_id, true)        # a view plays this anomaly and will call
## sys.end_from_view(anomaly_id)                #   this when its visual ends: aftermath, targets flee
## sys.is_active(anomaly_id); sys.active_rooms() # running anomalies (the lamp flicker reads them)
## [/codeblock]
## Signals tell the presentation what happened; it never reads the internals.
class_name AnomalySystem
extends RefCounted

const PATH: String = "res://assets/data/anomalies/anomalies.json"

## Refusal reasons (strings.csv keys). Checked in this order.
const REFUSED_UNKNOWN: String = "CURSE_REFUSED_UNKNOWN"     # not a curse item
const REFUSED_NOT_HELD: String = "CURSE_REFUSED_NOT_HELD"   # none in the inventory
const REFUSED_DISABLED: String = "CURSE_REFUSED_DISABLED"   # its anomaly is not built yet
const REFUSED_KNOT: String = "CURSE_REFUSED_KNOT"           # the room's knot is not owned
const REFUSED_BUSY: String = "CURSE_REFUSED_BUSY"           # another curse is being cast
const REFUSED_ROOM: String = "CURSE_REFUSED_ROOM"           # wrong room for this curse
const REFUSED_SPOT: String = "CURSE_REFUSED_SPOT"           # not one of its hiding spots
const REFUSED_FIRED: String = "CURSE_REFUSED_FIRED"         # the anomaly already fired today
const REFUSED_SOMEONE: String = "CURSE_REFUSED_SOMEONE"     # someone is at that furniture
const REFUSED_ABSENT: String = "CURSE_REFUSED_ABSENT"       # the target(s) are not in the room
const REFUSED_ACTIVITY: String = "CURSE_REFUSED_ACTIVITY"   # the target(s) are there, not doing the activity
const REFUSED_ENERGY: String = "CURSE_REFUSED_ENERGY"       # energy not above the cost
const REFUSED_OBJECT: String = "CURSE_REFUSED_OBJECT"       # a thing it needs is not in the state it needs (condition.objects)

## A cast began: the ghost hides in [param hide_id] for [param minutes] game minutes.
signal cast_started(anomaly_id: String, hide_id: String, minutes: float)
## The cast ended but the condition no longer held: curse and energy came back; [param reason] is
## the REFUSED_* key of what was missing ([method condition_refusal]).
signal cast_refunded(anomaly_id: String, hide_id: String, reason: String)
## The ghost was spotted during the cast: curse and energy are lost.
signal cast_fizzled(anomaly_id: String, hide_id: String)
## The ghost left the spot during the cast: curse and energy were given back.
signal cast_cancelled(anomaly_id: String, hide_id: String)
## A cast curse went off; [param targets] are the family members it hit.
signal anomaly_fired(anomaly_id: String, targets: Array[String])
## A running anomaly ended in [param room_id]: its aftermath is applied, its targets flee.
signal anomaly_ended(anomaly_id: String, room_id: String)

## The roots knots owned (kept in step by [AnomalyHooks] from [CraftingProgression]).
var owned_knots: Array[String] = []
## The lamp flicker's numbers ([code]lamp_flicker[/code]; read by [AnomalyLamps]).
var lamp_flicker: Dictionary = {}
## Minute of the day at which the daily limits reset.
var dawn_minute: int = 360

var _house: HouseState
var _routines: Array[NpcRoutine]
var _morale: MoraleSystem
var _energy: GhostEnergy
var _loot: GhostLoot
var _place_energy: float
var _action_key: String
var _reason: String
## anomaly id -> its data; curse item id -> anomaly id
var _by_id: Dictionary[String, Dictionary] = {}
var _by_curse: Dictionary[String, String] = {}
var _order: Array[String] = []
## anomaly ids fired since dawn
var _fired: Dictionary[String, bool] = {}
## anomaly ids whose fright a room view plays and ends ([method set_fright_view])
var _fright_views: Dictionary[String, bool] = {}
## Running anomalies: id -> {room, targets, left (minutes to the cap), nominal_left (minutes to the
## no-view end), no_view (a load: the view no longer plays it)} ([method react]).
var _active: Dictionary[String, Dictionary] = {}
## The running cast: {anomaly, hide_id, cost, total, elapsed}; empty when none.
var _cast: Dictionary = {}


func _init(config: Dictionary, house: HouseState, routines: Array[NpcRoutine], morale: MoraleSystem,
		energy: GhostEnergy, loot: GhostLoot) -> void:
	_house = house
	_routines = routines
	_morale = morale
	_energy = energy
	_loot = loot
	_place_energy = float(config.get("place_energy", 20))
	_action_key = String(config.get("action_key", "curse"))
	lamp_flicker = config.get("lamp_flicker", {})
	_reason = String(config.get("morale_reason", "anomaly"))
	for a: Variant in config.get("anomalies", []):
		var data: Dictionary = a
		var id: String = String(data["id"])
		_by_id[id] = data
		_by_curse[String(data["curse"])] = id
		_order.append(id)


# --- Data ------------------------------------------------------------------------------------

## Anomaly ids in data order.
func ids() -> Array[String]:
	return _order.duplicate()


## The anomaly's data row ({} for an unknown id).
func anomaly(anomaly_id: String) -> Dictionary:
	return _by_id.get(anomaly_id, {})


## True when [param item_id] is a curse that places an anomaly.
func is_curse(item_id: String) -> bool:
	return _by_curse.has(item_id)


## The anomaly [param item_id] places, or "".
func anomaly_for_curse(item_id: String) -> String:
	return _by_curse.get(item_id, "")


## True when the anomaly's visual is built ([code]enabled[/code] in the data).
func is_enabled(anomaly_id: String) -> bool:
	return bool(anomaly(anomaly_id).get("enabled", false))


# --- Placing ---------------------------------------------------------------------------------

## Energy placing a curse costs in [param room_id], after room bonds.
func place_cost(room_id: String) -> float:
	if _energy.modifiers == null:
		return _place_energy
	return _energy.modifiers.value("energy.action_cost", _place_energy, {"room": room_id, "action": _action_key})


## Why [param curse_id] cannot be placed on [param hide_id] by a ghost in [param room_id]: a
## REFUSED_* key, or "" when it can. Range to the spot is the caller's check.
func can_place(curse_id: String, room_id: String, hide_id: String) -> String:
	var id: String = anomaly_for_curse(curse_id)
	if id.is_empty():
		return REFUSED_UNKNOWN
	if _loot.count(curse_id) <= 0:
		return REFUSED_NOT_HELD
	if not is_enabled(id):
		return REFUSED_DISABLED
	var data: Dictionary = anomaly(id)
	if not owned_knots.has(String(data.get("knot", ""))):
		return REFUSED_KNOT
	if is_casting():
		return REFUSED_BUSY
	if room_id != String(data["room"]):
		return REFUSED_ROOM
	if not (data.get("hide_ids", []) as Array).has(hide_id):
		return REFUSED_SPOT
	if _fired.has(id):
		return REFUSED_FIRED
	if _someone_at(room_id, hide_id):
		return REFUSED_SOMEONE
	var unmet: String = condition_refusal(id)
	if not unmet.is_empty():
		return unmet
	if _energy.value <= place_cost(room_id):
		return REFUSED_ENERGY
	return ""


## The hiding spots in [param room_id] that [param curse_id] could be placed on now.
func valid_spots(curse_id: String, room_id: String) -> Array[String]:
	var out: Array[String] = []
	for hide: Variant in anomaly(anomaly_for_curse(curse_id)).get("hide_ids", []):
		if can_place(curse_id, room_id, String(hide)).is_empty():
			out.append(String(hide))
	return out


## Starts placing [param curse_id] on [param hide_id]: pays the curse and the energy and starts
## the cast. Returns "" when started, else the refusal (nothing paid). Hiding the ghost in the
## spot is the caller's part ([method AnomalyHooks.try_place]).
func place(curse_id: String, room_id: String, hide_id: String) -> String:
	var refusal: String = can_place(curse_id, room_id, hide_id)
	if not refusal.is_empty():
		return refusal
	var id: String = anomaly_for_curse(curse_id)
	var cost: float = place_cost(room_id)
	_loot.remove(curse_id, 1)
	_energy.drain(cost, _action_key)
	_cast = {"anomaly": id, "hide_id": hide_id, "cost": cost,
		"total": float(anomaly(id).get("cast_minutes", 0)), "elapsed": 0.0}
	cast_started.emit(id, hide_id, float(_cast["total"]))
	return ""


func is_casting() -> bool:
	return not _cast.is_empty()


## The anomaly being cast, or "".
func cast_anomaly() -> String:
	return String(_cast.get("anomaly", ""))


## The spot the ghost hides in while casting, or "".
func cast_hide() -> String:
	return String(_cast.get("hide_id", ""))


## How far the cast is, 0..1 (0 when none).
func cast_progress() -> float:
	if not is_casting() or float(_cast["total"]) <= 0.0:
		return 0.0
	return clampf(float(_cast["elapsed"]) / float(_cast["total"]), 0.0, 1.0)


## True when the cast's time is up: it resolves on the next game minute ([method on_minute]).
func is_cast_done() -> bool:
	return is_casting() and float(_cast["elapsed"]) >= float(_cast["total"])


## Runs the cast on by [param minutes] game minutes.
func update(minutes: float) -> void:
	if not is_casting() or minutes <= 0.0:
		return
	_cast["elapsed"] = minf(float(_cast["elapsed"]) + minutes, float(_cast["total"]))


## The ghost was spotted while casting: the cast fails; the curse and the energy stay spent. A cast
## whose time is up is no longer at risk.
func fizzle() -> void:
	if not is_casting() or is_cast_done():
		return
	var id: String = cast_anomaly()
	var hide: String = cast_hide()
	_cast = {}
	cast_fizzled.emit(id, hide)


## The ghost left the spot while casting: the cast stops and the curse and energy come back.
func cancel() -> void:
	if not is_casting():
		return
	var id: String = cast_anomaly()
	var hide: String = cast_hide()
	var cost: float = float(_cast["cost"])
	_cast = {}
	_loot.add(String(anomaly(id)["curse"]), 1)
	_energy.restore(cost)
	cast_cancelled.emit(id, hide)


# The cast's time is up: the anomaly fires if its condition still holds, else curse and energy
# come back with the reason.
func _resolve_cast(minute_of_day: int) -> void:
	var id: String = cast_anomaly()
	var hide: String = cast_hide()
	var cost: float = float(_cast["cost"])
	_cast = {}
	var targets: Array[String] = targets_now(id)
	if is_enabled(id) and not _fired.has(id) and not targets.is_empty():
		_fire(id, targets, minute_of_day)
		return
	_loot.add(String(anomaly(id)["curse"]), 1)
	_energy.restore(cost)
	var reason: String = condition_refusal(id)
	cast_refunded.emit(id, hide, REFUSED_FIRED if _fired.has(id) else (REFUSED_ABSENT if reason.is_empty() else reason))


func has_fired_today(anomaly_id: String) -> bool:
	return _fired.has(anomaly_id)


# --- Each game minute ------------------------------------------------------------------------

## Call once per game minute with the current [param minute_of_day], after the family has moved:
## at dawn the daily limits reset; running anomalies count down; a cast whose time is up resolves
## (fires, or refunds when its condition no longer holds).
func on_minute(minute_of_day: int) -> void:
	if minute_of_day == dawn_minute:
		_fired.clear()
	for id: String in _active.keys():
		var run: Dictionary = _active[id]
		run["left"] = int(run["left"]) - 1
		run["nominal_left"] = int(run["nominal_left"]) - 1
		if int(run["left"]) <= 0:
			end_anomaly(id)
	if is_cast_done():
		_resolve_cast(minute_of_day)


## Whether [param anomaly_id]'s condition holds now: "" when it does, [constant REFUSED_OBJECT] when
## a thing it needs is not in the state it needs ([method objects_ready]), [constant REFUSED_ABSENT]
## when its target(s) are not in its room (with [code]require: all[/code], any of them missing), or
## [constant REFUSED_ACTIVITY] when they are there but not doing the activity.
func condition_refusal(anomaly_id: String) -> String:
	if not objects_ready(anomaly_id):
		return REFUSED_OBJECT
	if not targets_now(anomaly_id).is_empty():
		return ""
	var data: Dictionary = anomaly(anomaly_id)
	var npcs: Array = (data.get("condition", {}) as Dictionary).get("npcs", [])
	var all: bool = String((data.get("condition", {}) as Dictionary).get("require", "any")) == "all"
	var present: Array[String] = []
	for routine: NpcRoutine in _routines:
		var npc: String = routine.schedule.npc_id
		if (npcs.is_empty() or npcs.has(npc)) and not routine.is_broken() and routine.room_id == String(data.get("room", "")):
			present.append(npc)
	if present.is_empty() or (all and present.size() < npcs.size()):
		return REFUSED_ABSENT
	return REFUSED_ACTIVITY


## True when every house object the anomaly's [code]condition.objects[/code] names ({object id:
## state}) is in that state now (an object missing from the house is not ready). True when it names none.
func objects_ready(anomaly_id: String) -> bool:
	var need: Dictionary = (anomaly(anomaly_id).get("condition", {}) as Dictionary).get("objects", {})
	for id: Variant in need:
		if String(_house.get_object_state(String(id))) != String(need[id]):
			return false
	return true


## Who the anomaly would hit right now ([] when its condition does not hold, objects included).
func targets_now(anomaly_id: String) -> Array[String]:
	var data: Dictionary = anomaly(anomaly_id)
	var cond: Dictionary = data.get("condition", {})
	if not objects_ready(anomaly_id):
		return []
	var npcs: Array = cond.get("npcs", [])
	var activities: Array = cond.get("activities", [])
	var category: String = String(cond.get("category", ""))
	var out: Array[String] = []
	for routine: NpcRoutine in _routines:
		var npc: String = routine.schedule.npc_id
		if (not npcs.is_empty() and not npcs.has(npc)) or routine.is_broken() or routine.room_id != String(data["room"]):
			continue
		if not activities.is_empty() or not category.is_empty():
			if not routine.is_doing_activity():
				continue
			if not activities.has(routine.current.id) and (category.is_empty() or routine.current.category != category):
				continue
		out.append(npc)
	if String(cond.get("require", "any")) == "all" and out.size() < npcs.size():
		return []
	return out


func _fire(anomaly_id: String, targets: Array[String], minute_of_day: int) -> void:
	var data: Dictionary = anomaly(anomaly_id)
	_fired[anomaly_id] = true
	var hit: int = int(data.get("hit", 0)) if targets.size() == 1 else int(data.get("hit_each", data.get("hit", 0)))
	for npc: String in targets:
		if bool(data.get("replaces_sleep_penalty", false)):
			_morale.waive_sleep_penalty(npc)
		_morale.apply_penalty(npc, hit, _reason)
	react(anomaly_id, targets, minute_of_day)
	anomaly_fired.emit(anomaly_id, targets)


## [param anomaly_id] fired at [param minute_of_day]: it runs until its visual ends (rule 7).
## With [code]reaction.flee[/code] each target in the room stops and stands terrified in place
## ([method NpcRoutine.flee]) until [method end_anomaly]; others are untouched. An anomaly that
## runs no time (no reaction, no delay) ends at once (its aftermath applies now).
func react(anomaly_id: String, targets: Array[String], minute_of_day: int) -> void:
	var data: Dictionary = anomaly(anomaly_id)
	if data.is_empty():
		return
	var reaction: Dictionary = data.get("reaction", {})
	var room: String = String(data["room"])
	var nominal: int = fright_minutes(anomaly_id, minute_of_day)
	var left: int = fright_cap_minutes(anomaly_id, minute_of_day) if _fright_views.has(anomaly_id) else nominal
	_active[anomaly_id] = {"room": room, "targets": targets.duplicate(), "left": left, "nominal_left": nominal, "no_view": false}
	if bool(reaction.get("flee", false)):
		var refuge: String = String(reaction.get("refuge", ""))
		if refuge.is_empty():
			refuge = nearest_room(room)
		for routine: NpcRoutine in _routines:
			if targets.has(routine.schedule.npc_id) and routine.room_id == room:
				routine.flee(room, refuge, left, avoid_minutes(anomaly_id))
	if left <= 0:
		end_anomaly(anomaly_id)


## A room view plays [param anomaly_id] and calls [method end_from_view] when its visual ends
## ([param on]); without one the anomaly runs [code]reaction.delay_minutes[/code].
func set_fright_view(anomaly_id: String, on: bool) -> void:
	if on:
		_fright_views[anomaly_id] = true
	else:
		_fright_views.erase(anomaly_id)


## The room view says [param anomaly_id]'s visual has ended: the anomaly ends now. Ignored when it
## is not running, or after a load (the view no longer plays it: the data delay runs it out).
func end_from_view(anomaly_id: String) -> void:
	if _active.has(anomaly_id) and not bool(_active[anomaly_id].get("no_view", false)):
		end_anomaly(anomaly_id)


## Ends the running [param anomaly_id]: its targets' fright ends (they flee, the avoid time runs
## from now) and its aftermath is applied to its room ([method apply_aftermath]).
func end_anomaly(anomaly_id: String) -> void:
	if not _active.has(anomaly_id):
		return
	var run: Dictionary = _active[anomaly_id]
	_active.erase(anomaly_id)
	for routine: NpcRoutine in _routines:
		if (run["targets"] as Array).has(routine.schedule.npc_id) and routine.avoided_room() == String(run["room"]):
			routine.end_fright()
	apply_aftermath(anomaly_id)
	anomaly_ended.emit(anomaly_id, String(run["room"]))


## True while [param anomaly_id] runs (fired, its visual not yet over).
func is_active(anomaly_id: String) -> bool:
	return _active.has(anomaly_id)


## The rooms with a running anomaly (the lamp flicker, [AnomalyLamps]).
func active_rooms() -> Array[String]:
	var out: Array[String] = []
	for id: String in _active:
		out.append(String(_active[id]["room"]))
	return out


## The anomaly's after-effect on its room (rule 8, user decision 2026-12-05), from
## [code]aftermath[/code]: [code]lamps_off[/code] every lamp out, [code]dirty[/code] the room dirty,
## [code]windows_open[/code] every window open, [code]objects[/code] {object id: state} each named
## object set to that state (the screen breaks the son's computer, user 2026-12-05). Real state through
## [HouseState] (the room's light and temperature follow; the family's tasks see it). Only that room.
func apply_aftermath(anomaly_id: String) -> void:
	var data: Dictionary = anomaly(anomaly_id)
	var after: Dictionary = data.get("aftermath", {})
	var room: String = String(data.get("room", ""))
	if after.is_empty() or not _house.rooms.has(room):
		return
	for obj: ObjectState in _house.objects.values():
		if obj.room_id != room:
			continue
		if obj.kind == "lamp" and bool(after.get("lamps_off", false)):
			_house.set_object_state(obj.id, dark_state(obj))
		elif obj.kind == "window" and bool(after.get("windows_open", false)) and obj.allows(obj.condition_state):
			_house.set_object_state(obj.id, obj.condition_state)
	var named: Dictionary = after.get("objects", {})
	for id: Variant in named:
		var obj: ObjectState = _house.objects.get(String(id))
		if obj != null and obj.room_id == room and obj.allows(StringName(String(named[id]))):
			_house.set_object_state(obj.id, StringName(String(named[id])))
	if bool(after.get("dirty", false)):
		_house.set_room_cleanliness(room, RoomState.Cleanliness.DIRTY)


## A lamp's dark state (also what [AnomalyLamps] draws for "out"): its repairable broken state, else the first state that gives no light.
static func dark_state(obj: ObjectState) -> StringName:
	var broken := StringName(obj.repair.get("broken", ""))
	if obj.allows(broken) and broken != obj.condition_state:
		return broken
	for st: StringName in obj.allowed_states:
		if st != obj.condition_state:
			return st
	return obj.state


## Game minutes [param anomaly_id] runs with no view (headless, a load): [code]reaction.delay_minutes[/code]
## ([code]"until_visual_end"[/code]: [method visual_minutes]). 0 when it has no reaction.
func fright_minutes(anomaly_id: String, minute_of_day: int) -> int:
	return _minutes(anomaly_id, "delay_minutes", minute_of_day)


## The safety cap on [param anomaly_id] with a view: [code]reaction.max_fright_minutes[/code]
## (or [code]"until_visual_end"[/code]) plus [code]max_fright_margin[/code]; the no-view length when unset.
func fright_cap_minutes(anomaly_id: String, minute_of_day: int) -> int:
	var reaction: Dictionary = anomaly(anomaly_id).get("reaction", {})
	if not reaction.has("max_fright_minutes"):
		return fright_minutes(anomaly_id, minute_of_day)
	return _minutes(anomaly_id, "max_fright_minutes", minute_of_day) + maxi(0, int(reaction.get("max_fright_margin", 0)))


func _minutes(anomaly_id: String, key: String, minute_of_day: int) -> int:
	var value: Variant = (anomaly(anomaly_id).get("reaction", {}) as Dictionary).get(key, 0)
	if typeof(value) == TYPE_STRING:
		return visual_minutes(anomaly_id, minute_of_day) if String(value) == "until_visual_end" else 0
	return maxi(0, int(value))


## Game minutes from firing at [param minute_of_day] to the visual's end, counted as
## [method AnomalyTower.end_minute] does ([code]hold_minutes[/code], rounded up to the hour with
## [code]to_hour_end[/code]). 0 when there is none.
func visual_minutes(anomaly_id: String, minute_of_day: int) -> int:
	var visual: Dictionary = anomaly(anomaly_id).get("visual", {})
	var end: int = minute_of_day + int(visual.get("hold_minutes", 0))
	if bool(visual.get("to_hour_end", false)):
		end = ceili(end / 60.0) * 60
	return end - minute_of_day


## Game minutes the targets keep out of the room after [param anomaly_id] ends:
## [code]reaction.avoid_minutes[/code] (0 when none).
func avoid_minutes(anomaly_id: String) -> int:
	return maxi(0, int((anomaly(anomaly_id).get("reaction", {}) as Dictionary).get("avoid_minutes", 0)))


## The room nearest [param room_id] through one door (shortest walk; ties: house order), or "".
func nearest_room(room_id: String) -> String:
	var best: String = ""
	var best_minutes: int = -1
	for other: String in _house.rooms:
		var minutes: int = _house.walk_minutes(room_id, other)
		if other != room_id and minutes >= 0 and (best_minutes < 0 or minutes < best_minutes):
			best = other
			best_minutes = minutes
	return best


## Someone is using the furniture: the same test as [method StealthSystem.hide].
func _someone_at(room_id: String, hide_id: String) -> bool:
	for routine: NpcRoutine in _routines:
		if routine.room_id == room_id and routine.state == NpcRoutine.State.PERFORMING \
				and routine.current != null and routine.current.target_object_id == hide_id:
			return true
	return false


# --- Save ------------------------------------------------------------------------------------

## Today's fired anomalies, running anomalies and a cast in progress.
func save_state() -> Dictionary:
	var fired: Array = []
	for id: String in _fired:
		fired.append(id)
	var active: Dictionary = {}
	for id: String in _active:
		active[id] = _active[id].duplicate(true)
	return {"fired": fired, "cast": _cast.duplicate(), "active": active}


## Restores [method save_state]'s data; ids no longer in the data are dropped; an empty
## dictionary (a save from before sprint 004) starts clean. A [code]placed[/code] entry (the old
## waiting curses, before the user decision of 2026-12-05) is ignored.
func load_state(data: Dictionary) -> void:
	_fired.clear()
	_cast = {}
	_active.clear()
	var active: Dictionary = data.get("active", {})
	for id: Variant in active:   # the view no longer plays it: the no-view length runs it out
		var run: Dictionary = active[id]
		if _by_id.has(String(id)):
			var left: int = maxi(1, int(run.get("nominal_left", run.get("left", 1))))
			_active[String(id)] = {"room": String(run.get("room", _by_id[String(id)]["room"])),
				"targets": (run.get("targets", []) as Array).duplicate(), "left": left, "nominal_left": left, "no_view": true}
	for id: Variant in data.get("fired", []):
		if _by_id.has(String(id)):
			_fired[String(id)] = true
	var cast: Dictionary = data.get("cast", {})
	if not cast.is_empty() and _by_id.has(String(cast.get("anomaly", ""))):
		_cast = {"anomaly": String(cast["anomaly"]), "hide_id": String(cast["hide_id"]), "cost": float(cast["cost"]),
			"total": float(cast["total"]), "elapsed": float(cast["elapsed"])}
