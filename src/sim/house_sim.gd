## The house simulation: one clock, the house state, the task board, every NPC routine and
## their morale, stepped together one game minute at a time. Stops when the scenario ends
## (the family leaves, or the last day ends).
##
## [codeblock]
## var sim := HouseSim.from_data_files()
## sim.start()
## sim.advance(delta)   # from _process; honours pause and ×1/×2/×4
## [/codeblock]
class_name HouseSim
extends RefCounted

const CLOCK_PATH: String = "res://assets/data/time/clock.json"
const RULES_PATH: String = "res://assets/data/sim/rules.json"
const HOUSE_PATH: String = "res://assets/data/house/rooms.json"
const TASKS_PATH: String = "res://assets/data/sim/tasks.json"
const MORALE_PATH: String = "res://assets/data/sim/morale.json"
## The demo scenario's starting state (run-down house, user decision 2026-11-15).
const SCENARIO_PATH: String = "res://assets/data/sim/scenario.json"
const SCHEDULE_PATHS: Array[String] = [
	"res://assets/data/schedules/father.json",
	"res://assets/data/schedules/mother.json",
	"res://assets/data/schedules/grandma.json",
	"res://assets/data/schedules/grandpa.json",
	"res://assets/data/schedules/son.json",
	"res://assets/data/schedules/daughter.json",
]

var clock: GameClock
var house: HouseState
var board: TaskBoard
var routines: Array[NpcRoutine] = []
var morale: MoraleSystem


func _init(game_clock: GameClock, house_state: HouseState, task_board: TaskBoard,
		npc_routines: Array[NpcRoutine], morale_rules: Dictionary) -> void:
	clock = game_clock
	house = house_state
	board = task_board
	routines = npc_routines
	morale = MoraleSystem.new(morale_rules, house_state, npc_routines)
	clock.phase_changed.connect(house.set_daylight)
	clock.minute_advanced.connect(_on_minute_advanced)


## Builds the simulation from the game's data files. [param scenario_start]: start in the
## scenario's run-down state (the game); false keeps the house as rooms.json defines it
## (tests of the schedule rules on an undisturbed house).
static func from_data_files(scenario_start: bool = true) -> HouseSim:
	var game_clock: GameClock = GameClock.from_config(JsonData.read(CLOCK_PATH))
	var house_state: HouseState = HouseState.from_dict(JsonData.read(HOUSE_PATH))
	if scenario_start:
		house_state.apply_start_state(JsonData.read(SCENARIO_PATH).get("start_state", {}))
	var task_board := TaskBoard.new(house_state, JsonData.read(TASKS_PATH))
	var rules: Dictionary = JsonData.read(RULES_PATH)
	var step_minutes: int = int(rules.get("work_step_minutes", 15))
	var npc_routines: Array[NpcRoutine] = []
	for path: String in SCHEDULE_PATHS:
		var routine := NpcRoutine.new(Schedule.from_dict(JsonData.read(path)), house_state, step_minutes, task_board)
		routine.people_slowest = float(rules.get("people_slowest", 1.0))
		routine.flee_speed = float(rules.get("flee_speed", 1.0))
		npc_routines.append(routine)
	return HouseSim.new(game_clock, house_state, task_board, npc_routines, JsonData.read(MORALE_PATH))


## Puts every NPC on the activity due at the clock's current time.
func start() -> void:
	house.set_daylight(clock.is_day())
	morale.begin_scenario(clock.minute_of_day(), clock.total_minutes)
	for routine: NpcRoutine in routines:
		routine.begin(clock.minute_of_day())
	morale.end_scenario_start()


## Advances real time; returns game minutes passed. Nothing passes once the scenario is over.
func advance(real_seconds: float) -> int:
	if is_over():
		return 0
	return clock.advance(real_seconds)


func is_over() -> bool:
	return not morale.outcome.is_empty()


func _on_minute_advanced(total_minutes: int) -> void:
	if is_over():
		return
	var spent: int = posmod(total_minutes - 1, GameClock.MINUTES_PER_DAY)
	morale.begin_minute(spent, total_minutes - 1)
	for routine: NpcRoutine in routines:
		routine.step(spent)
	morale.end_minute()


# --- Save (2026-11-16) ------------------------------------------------------------------

## The whole simulation's exact state: clock, house, task claims, every routine, morale.
## Loading it into a freshly built simulation and running both on gives the same day.
func save_state() -> Dictionary:
	var routine_data: Dictionary = {}
	for routine: NpcRoutine in routines:
		routine_data[routine.schedule.npc_id] = routine.save_state()
	return {"clock": clock.save_state(), "house": house.save_state(), "board": board.save_state(),
		"routines": routine_data, "morale": morale.save_state()}


## Restores [method save_state]'s data into this (freshly built, started) simulation.
func load_state(data: Dictionary) -> void:
	clock.load_state(data["clock"])
	house.load_state(data["house"])
	board.load_state(data["board"])
	var routine_data: Dictionary = data["routines"]
	for routine: NpcRoutine in routines:
		if routine_data.has(routine.schedule.npc_id):
			routine.load_state(routine_data[routine.schedule.npc_id])
	morale.load_state(data["morale"])

