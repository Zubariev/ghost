## Morale for every NPC: penalties, bonuses, Broken and the scenario's end.
##
## Agreed rules (GDD §8, Demo Specification §7):
## [br]- morale 0–100 per NPC; fixed values per event, no personal multipliers;
## [br]- one-off penalties when the event happens (missed meal at its window's end;
##   poor sleep on waking);
## [br]- periodic penalties only for cold and dirt, every 30 game minutes, only while the NPC
##   is doing an activity in that room that those conditions affect (never when passing);
## [br]- condition penalties within one activity stack up to a cap;
## [br]- at ≤ [code]broken_at[/code] the NPC is Broken at once: no schedule, no penalties;
##   morale recovers gradually to [code]recover_to[/code], then the NPC rejoins its schedule;
## [br]- the family leaves (win) when the family's average morale is at or below
##   [code]family_leaves_at_average[/code] (decision 2026-11-15; before it, all had to be
##   at [code]broken_at[/code] at once, which the probe showed was out of reach), checked
##   immediately on each change; the scenario is lost when its last day ends;
## [br]- late food (decision 2026-11-15): food that becomes ready after a meal window has
##   ended since its cooking started makes a poor meal (reason [code]meal_cold[/code]).
## Bonuses: values in morale.json (halved 2026-11-15 so an undisturbed family heals slower).
##
## Call [method begin_minute] before the routines step and [method end_minute] after.
class_name MoraleSystem
extends RefCounted

signal morale_changed(npc_id: String, value: int, delta: int, reason: String)
signal npc_broke(npc_id: String)
signal npc_recovered(npc_id: String)
signal family_left(total_minutes: int)
signal scenario_lost(total_minutes: int)

const OUTCOME_WON: String = "won"
const OUTCOME_LOST: String = "lost"
## Why a game was lost (sprint 003, S3-B2): the last day ended, or the ghost was caught after its
## last recovery.
const LOSS_DAYS: String = "days"
const LOSS_CAUGHT: String = "caught"
## The ghost's energy reached 0 (user decision 2026-12-04).
const LOSS_VAPORISED: String = "vaporised"

## "" while the scenario runs, then [constant OUTCOME_WON] or [constant OUTCOME_LOST].
var outcome: String = ""
## For a lost game: [constant LOSS_DAYS], [constant LOSS_CAUGHT] or [constant LOSS_VAPORISED];
## "" otherwise.
var loss_reason: String = ""

var _rules: Dictionary
var _penalties: Dictionary
var _bonuses: Dictionary
var _house: HouseState
var _routines: Dictionary[String, NpcRoutine] = {}
var _morale: Dictionary[String, int] = {}
var _broken: Dictionary[String, bool] = {}
var _recover_minutes: Dictionary[String, int] = {}
## Per NPC, for the activity being done: condition penalties charged, bad conditions seen,
## darkness charged, and when it started.
var _charged: Dictionary[String, int] = {}
var _bad: Dictionary[String, bool] = {}
var _dark_charged: Dictionary[String, bool] = {}
var _started_at: Dictionary[String, int] = {}
var _minute: int = 0
var _total: int = 0
## True while the scenario is starting: activities already running count as on time.
var _starting: bool = false
## Late food: the food object and its ready state ("" = rule off).
var _food_id: String = ""
var _food_ready: StringName = &""
## A meal window ended since the current cooking started.
var _meal_missed_while_cooking: bool = false
## The food now on the table was cooked late.
var _food_late: bool = false
## Per NPC: the meal being eaten is late food.
var _eating_late: Dictionary[String, bool] = {}
## Per NPC: tonight's sleep penalty was replaced by an anomaly's hit (the puddle, sprint 004).
var _sleep_waived: Dictionary[String, bool] = {}


func _init(rules: Dictionary, house: HouseState, routines: Array[NpcRoutine]) -> void:
	_rules = rules
	_penalties = rules.get("penalties", {})
	_bonuses = rules.get("bonuses", {})
	_house = house
	var late_food: Dictionary = rules.get("late_food", {})
	_food_id = String(late_food.get("object", ""))
	_food_ready = StringName(late_food.get("ready_state", "ready"))
	if not _food_id.is_empty():
		house.object_state_changed.connect(_on_object_state_changed)
	for routine: NpcRoutine in routines:
		var npc_id: String = routine.schedule.npc_id
		_routines[npc_id] = routine
		_morale[npc_id] = int(rules.get("start", 80))
		_broken[npc_id] = false
		_reset_activity(npc_id)
		routine.activity_started.connect(_on_activity_started.bind(npc_id))
		routine.activity_completed.connect(_on_activity_completed.bind(npc_id))
		routine.activity_skipped.connect(_on_activity_skipped.bind(npc_id))
		routine.task_completed.connect(_on_task_completed.bind(npc_id))


func get_morale(npc_id: String) -> int:
	return _morale.get(npc_id, 0)


## How many days the scenario lasts before it is lost.
func scenario_days() -> int:
	return int(_rules.get("scenario_days", 3))


## The family's average morale; the family leaves at [code]family_leaves_at_average[/code].
func family_average() -> float:
	if _morale.is_empty():
		return 0.0
	var total: int = 0
	for npc_id: String in _morale:
		total += _morale[npc_id]
	return float(total) / _morale.size()


## The family average at or below which the family leaves.
func leave_threshold() -> int:
	return int(_rules.get("family_leaves_at_average", _rules.get("broken_at", 10)))


func is_broken(npc_id: String) -> bool:
	return _broken.get(npc_id, false)


## A one-off penalty from an event outside the schedule (contact with the ghost); ignored
## while Broken, like every penalty.
func apply_penalty(npc_id: String, amount: int, reason: String) -> void:
	_change(npc_id, -amount, reason)


## Replaces this night's sleep penalty ([code]sleep_late[/code] / [code]sleep_skipped[/code]) for
## [param npc_id]: an anomaly that hit them in their sleep (the puddle, sprint 004, curse rule 8)
## counts as their poor night, so the two never stack. Cleared when their next sleep starts.
func waive_sleep_penalty(npc_id: String) -> void:
	_sleep_waived[npc_id] = true


## True while [param npc_id]'s sleep penalty for this night is waived.
func is_sleep_penalty_waived(npc_id: String) -> bool:
	return _sleep_waived.get(npc_id, false)


## Sets morale directly (debug tools and tests); Broken and the win are checked as usual.
func set_morale(npc_id: String, value: int) -> void:
	_set_value(npc_id, value, "set")


## Wraps the routines' [method NpcRoutine.begin] at the scenario's start, so an activity
## already in progress then (sleep at 06:00) counts as started on time, not late.
func begin_scenario(minute_of_day: int, total_minutes: int) -> void:
	_minute = minute_of_day
	_total = total_minutes
	_starting = true


func end_scenario_start() -> void:
	_starting = false


## Call before the routines spend [param minute_of_day]; [param total_minutes] counts the
## minutes spent since day 1, 00:00.
func begin_minute(minute_of_day: int, total_minutes: int) -> void:
	_minute = minute_of_day
	_total = total_minutes


## Call after the routines have spent the minute: conditions, periodic penalties,
## Broken recovery and the scenario's end.
func end_minute() -> void:
	if not outcome.is_empty():
		return
	var periodic_every: int = maxi(1, int(_penalties.get("periodic_every_minutes", 30)))
	for npc_id: String in _routines:
		if _broken[npc_id]:
			_recover(npc_id)
			continue
		var routine: NpcRoutine = _routines[npc_id]
		if not routine.is_doing_activity():
			continue
		var activity: Activity = routine.current
		var room: RoomState = _house.rooms[routine.room_id]
		var cold: bool = activity.affected_by.has("temperature") and room.temperature == RoomState.Temperature.COLD
		var dirty: bool = activity.affected_by.has("cleanliness") and room.cleanliness == RoomState.Cleanliness.DIRTY
		var dark: bool = activity.affected_by.has("light") and room.light == RoomState.Light.DARK
		if cold or dirty or dark:
			_bad[npc_id] = true
		if dark and not _dark_charged[npc_id]:
			_dark_charged[npc_id] = true
			_charge_condition(npc_id, int(_penalties.get("dark", 0)), "dark")
		if _minute % periodic_every == 0:
			if cold:
				_charge_condition(npc_id, int(_penalties.get("cold", 0)), "cold")
			if dirty:
				_charge_condition(npc_id, int(_penalties.get("dirty", 0)), "dirty")
		if not outcome.is_empty():
			return
	var last_minute: int = int(_rules.get("scenario_days", 3)) * GameClock.MINUTES_PER_DAY
	if outcome.is_empty() and _total + 1 >= last_minute:
		outcome = OUTCOME_LOST
		loss_reason = LOSS_DAYS
		scenario_lost.emit(_total + 1)


func _on_activity_started(activity: Activity, npc_id: String) -> void:
	_reset_activity(npc_id)
	_started_at[npc_id] = activity.start_minute if _starting else _minute
	if _cooks_food(activity):
		_meal_missed_while_cooking = false
	if activity.category == "meal":
		_eating_late[npc_id] = _food_late
	if activity.category == "sleep":
		_sleep_waived.erase(npc_id)   # a waiver covers one night only


func _on_activity_completed(activity: Activity, npc_id: String) -> void:
	if activity.kind == Activity.Kind.TASKS:
		return
	if activity.category == "sleep":
		var late_by: int = posmod(_started_at[npc_id] - activity.start_minute, GameClock.MINUTES_PER_DAY)
		if late_by > int(_penalties.get("sleep_late_after_minutes", 30)) and not _sleep_waived.get(npc_id, false):
			_change(npc_id, -int(_penalties.get("sleep_late", 0)), "sleep_late")
	var good: bool = not _bad[npc_id]
	if activity.category == "meal":
		if _eating_late.get(npc_id, false):
			_change(npc_id, int(_bonuses.get("meal_poor", 0)), "meal_cold")
		else:
			_change(npc_id, int(_bonuses.get("meal_good" if good else "meal_poor", 0)), "meal_good" if good else "meal_poor")
	else:
		_change(npc_id, int(_bonuses.get("activity_good" if good else "activity_poor", 0)), "activity_good" if good else "activity_poor")


func _on_activity_skipped(activity: Activity, _work_done: int, npc_id: String) -> void:
	match activity.category:
		"meal":
			_meal_missed_while_cooking = true
			_change(npc_id, -int(_penalties.get("missed_meal", 0)), "missed_meal")
		"sleep":
			if not _sleep_waived.get(npc_id, false):
				_change(npc_id, -int(_penalties.get("sleep_skipped", 0)), "sleep_skipped")


func _on_task_completed(_task: HouseTask, npc_id: String) -> void:
	_change(npc_id, int(_bonuses.get("task_done", 0)), "task_done")


## A condition penalty (dark, cold, dirt), limited by the cap for the current activity.
func _charge_condition(npc_id: String, amount: int, reason: String) -> void:
	var cap: int = int(_penalties.get("cap_per_activity", 10))
	var allowed: int = mini(amount, cap - _charged[npc_id])
	if allowed <= 0:
		return
	_charged[npc_id] += allowed
	_change(npc_id, -allowed, reason)


func _recover(npc_id: String) -> void:
	_recover_minutes[npc_id] = _recover_minutes.get(npc_id, 0) + 1
	if _recover_minutes[npc_id] % maxi(1, int(_rules.get("recover_every_minutes", 10))) != 0:
		return
	_set_value(npc_id, _morale[npc_id] + int(_rules.get("recover_step", 1)), "recovery")
	if _morale[npc_id] >= int(_rules.get("recover_to", 15)):
		_broken[npc_id] = false
		_routines[npc_id].leave_broken((_minute + 1) % GameClock.MINUTES_PER_DAY)
		npc_recovered.emit(npc_id)


## A gameplay change: ignored while Broken (no penalties, no bonuses) or after the end.
func _change(npc_id: String, delta: int, reason: String) -> void:
	if delta == 0 or _broken[npc_id]:
		return
	_set_value(npc_id, _morale[npc_id] + delta, reason)


func _set_value(npc_id: String, value: int, reason: String) -> void:
	if not outcome.is_empty() or not _morale.has(npc_id):
		return
	var old: int = _morale[npc_id]
	var new_value: int = clampi(value, int(_rules.get("min", 0)), int(_rules.get("max", 100)))
	_morale[npc_id] = new_value
	if new_value != old:
		morale_changed.emit(npc_id, new_value, new_value - old, reason)
	if not _broken[npc_id] and new_value <= int(_rules.get("broken_at", 10)):
		_broken[npc_id] = true
		_recover_minutes[npc_id] = 0
		_routines[npc_id].enter_broken()
		npc_broke.emit(npc_id)
	_check_win()


func _check_win() -> void:
	if not outcome.is_empty() or _morale.is_empty():
		return
	if family_average() > float(leave_threshold()):
		return
	outcome = OUTCOME_WON
	family_left.emit(_total)


func _reset_activity(npc_id: String) -> void:
	_charged[npc_id] = 0
	_bad[npc_id] = false
	_dark_charged[npc_id] = false
	_started_at[npc_id] = _minute


## True for cooking: an activity whose success puts the food on the table.
func _cooks_food(activity: Activity) -> bool:
	if _food_id.is_empty():
		return false
	for effect: Dictionary in activity.on_success:
		if String(effect.get("object", "")) == _food_id and StringName(effect.get("set", "")) == _food_ready:
			return true
	return false


func _on_object_state_changed(object_id: String, new_state: StringName) -> void:
	if object_id != _food_id:
		return
	_food_late = new_state == _food_ready and _meal_missed_while_cooking


# --- Save (2026-11-16) ------------------------------------------------------------------

## Ends a running scenario as lost for [param reason] (e.g. [constant LOSS_CAUGHT]) at once; does
## nothing once the scenario is over (won or lost).
func lose(reason: String) -> void:
	if not outcome.is_empty():
		return
	outcome = OUTCOME_LOST
	loss_reason = reason
	scenario_lost.emit(_total)


## Every NPC's morale and Broken state and everything charged for the activity in hand.
func save_state() -> Dictionary:
	return {"outcome": outcome, "loss_reason": loss_reason, "morale": _morale.duplicate(), "broken": _broken.duplicate(),
		"recover": _recover_minutes.duplicate(), "charged": _charged.duplicate(), "bad": _bad.duplicate(),
		"dark": _dark_charged.duplicate(), "started_at": _started_at.duplicate(), "minute": _minute, "total": _total,
		"starting": _starting, "meal_missed": _meal_missed_while_cooking, "food_late": _food_late,
		"eating_late": _eating_late.duplicate(), "sleep_waived": _sleep_waived.duplicate()}


## Restores [method save_state]'s data, without emitting signals.
func load_state(data: Dictionary) -> void:
	outcome = String(data["outcome"])
	# a lost save from before sprint 003 could only have run out of days
	loss_reason = String(data.get("loss_reason", LOSS_DAYS if outcome == OUTCOME_LOST else ""))
	_morale.assign(data["morale"])
	_broken.assign(data["broken"])
	_recover_minutes.assign(data["recover"])
	_charged.assign(data["charged"])
	_bad.assign(data["bad"])
	_dark_charged.assign(data["dark"])
	_started_at.assign(data["started_at"])
	_minute = int(data["minute"])
	_total = int(data["total"])
	_starting = bool(data["starting"])
	_meal_missed_while_cooking = bool(data["meal_missed"])
	_food_late = bool(data["food_late"])
	_eating_late.assign(data["eating_late"])
	_sleep_waived.assign(data.get("sleep_waived", {}))   # none before sprint 004
