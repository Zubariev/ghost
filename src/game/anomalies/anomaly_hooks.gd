## Wires the [AnomalySystem] into the running game (sprint 004, S4-01), so [code]house_game.gd[/code]
## needs only a few lines: the clock's minutes fire curses, the roots' owned knots unlock them, the
## stealth system's sightings make a cast fizzle, and the ghost hides in the spot while casting.
## No lambdas: every connection is to a method (lambdas in RefCounted keep it alive).
##
## [codeblock]
## var hooks := AnomalyHooks.attach(sim, energy, loot, progression, stealth, navigator)
## hooks.try_place("curse_clatter", "hide_kitchen_table")  # "" = cast started, else a REFUSED_* key
## hooks.update(minutes)                                   # every frame, in game minutes
## hooks.system.is_casting()                               # the rest of the API: see AnomalySystem
## [/codeblock]
class_name AnomalyHooks
extends RefCounted

## The anomalies and curses themselves.
var system: AnomalySystem

var _sim: HouseSim
var _stealth: StealthSystem
var _nav: GhostNavigator
var _progression: CraftingProgression


## Builds the system from [constant AnomalySystem.PATH] and connects it to the game.
static func attach(sim: HouseSim, energy: GhostEnergy, loot: GhostLoot, progression: CraftingProgression,
		stealth: StealthSystem, navigator: GhostNavigator) -> AnomalyHooks:
	var hooks := AnomalyHooks.new()
	hooks.system = AnomalySystem.new(JsonData.read(AnomalySystem.PATH), sim.house, sim.routines, sim.morale, energy, loot)
	hooks.system.dawn_minute = GameClock.parse_time(String(JsonData.read(HouseSim.CLOCK_PATH).get("day_start", "06:00")))
	hooks._sim = sim
	hooks._stealth = stealth
	hooks._nav = navigator
	hooks._progression = progression
	sim.clock.minute_advanced.connect(hooks._on_minute)
	progression.changed.connect(hooks._sync_knots)
	stealth.noticed.connect(hooks._on_noticed)
	stealth.contact.connect(hooks._on_contact)
	hooks._sync_knots()
	return hooks


## Applies [param curse_id] on [param hide_id] in the ghost's room (user decision 2026-12-05: works
## now or refused): checks every condition at this moment ([method AnomalySystem.can_place]), hides
## the ghost there and starts the cast. Returns "" when the cast started, else the REFUSED_* key
## (nothing spent, the curse stays in the inventory). Range to the spot is the caller's check.
func try_place(curse_id: String, hide_id: String) -> String:
	var room_id: String = _nav.room_id
	var refusal: String = system.can_place(curse_id, room_id, hide_id)
	if not refusal.is_empty():
		return refusal
	if _stealth.hidden_in != hide_id and not _stealth.hide(hide_id):
		return AnomalySystem.REFUSED_SOMEONE
	return system.place(curse_id, room_id, hide_id)


## Runs a cast on by [param minutes]; a ghost no longer hidden in the cast's spot (floated off,
## returned after a catch) cancels it, unless its time is already up (it resolves on the next minute).
func update(minutes: float) -> void:
	if system.is_casting() and not system.is_cast_done() and _stealth.hidden_in != system.cast_hide():
		system.cancel()
	system.update(minutes)


func _on_minute(total_minutes: int) -> void:
	if not _sim.is_over():
		system.on_minute(total_minutes % GameClock.MINUTES_PER_DAY)


func _sync_knots() -> void:
	var owned: Array[String] = []
	for n: Dictionary in _progression.nodes():
		var id: String = String(n.get("id", ""))
		if _progression.state(id) == CraftingProgression.NodeState.OWNED:
			owned.append(id)
	system.owned_knots = owned


func _on_noticed(_npc_id: String) -> void:
	system.fizzle()


func _on_contact(_npc_id: String, _how: String) -> void:
	system.fizzle()
