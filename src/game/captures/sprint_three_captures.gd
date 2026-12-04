## Capture runs added in sprint 003 (screenshots for review, `tools/play.sh <mode>`), moved out of
## [HouseGame] so the game class stays small (sprint 003 P5: house_game.gd may grow by about 120 net
## lines). Each run drives the game it is given and saves PNGs to [param dir]; none is used in play.
class_name SprintThreeCaptures
extends RefCounted

var g: HouseGame


func _init(game: HouseGame) -> void:
	g = game


## Capture only (sprint 003, S3-G1 and S3-B2): the end summary for a victory, a loss when the days run
## out, and a loss when the ghost is caught after its last recovery; the plaques with "Грати знову"
## focused, then with the mouse over "На головну".
func run_endgame_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	await g._show(dir, "e00-in-play", "10:00", "hall", Vector2(0.5, 0.7))
	g._stats.record_find("material")
	g._stats.record_noticed()
	g._sim.morale.outcome = MoraleSystem.OUTCOME_WON
	g._hud.show_outcome(true, g._key_events, g._stats, g._respawns)
	await g._frames(dir, "e01-victory", 0.3, 0.0)
	g._sim.morale.outcome = MoraleSystem.OUTCOME_LOST
	g._sim.morale.loss_reason = MoraleSystem.LOSS_DAYS
	g._hud.show_outcome(false, g._key_events, g._stats, g._respawns)
	await g._frames(dir, "e02-loss-days", 0.3, 0.0)
	g._respawns.used = g._respawns.max_count()
	g._stats.record_caught()
	g._sim.morale.loss_reason = MoraleSystem.LOSS_CAUGHT
	g._hud.show_outcome(false, g._key_events, g._stats, g._respawns)
	await g._frames(dir, "e03-loss-caught", 0.3, 0.0)
	g._hud.outcome_buttons()[1].grab_focus()   # what the mouse over "На головну" (or Tab) looks like
	await g._frames(dir, "e04-main-menu-plaque-lit", 0.3, 0.0)


## Capture only (sprint 003, S3-E2): the trash bin in the front yard. The ghost beside it with dust
## and a bone in the slots: frames through the shake after two dust go in (rocking, the "−2" text),
## the bone, the monocle's first drop (asks to confirm) and second (gone), then reduced motion.
func run_bin_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	var bin: Vector2 = g._stage.layout.kind_uv("front_yard", String(g._bin_cfg.get("kind", "trash_bin")))
	g._loot.add("dust", 4)
	g._loot.add("bone", 1)
	g._loot.add(Monocle.ITEM, 1)   # held, as if taken from the dresser
	g._refresh_slots()
	await g._show(dir, "b00-beside-the-bin", "10:00", "front_yard", bin + Vector2(-0.08, 0.05))
	g._discard_dropped("dust", 2)
	g._refresh_slots()
	for mark: Array in [[0.05, "b01-shake-0.05s"], [0.08, "b02-shake-0.13s"], [0.1, "b03-shake-0.23s"],
			[0.15, "b04-shake-0.38s"], [0.4, "b05-after"]]:
		await g._frames(dir, String(mark[1]), float(mark[0]), 0.0)
	g._discard_dropped("bone", 1)
	g._refresh_slots()
	await g._frames(dir, "b06-bone-0.1s", 0.1, 0.0)
	g._discard_dropped(Monocle.ITEM, 1)
	await g._frames(dir, "b07-monocle-asks", 0.5, 0.0)
	g._discard_dropped(Monocle.ITEM, 1)
	await g._frames(dir, "b08-monocle-gone-0.1s", 0.1, 0.0)
	await g._frames(dir, "b09-after-all", 1.2, 0.0)
	g._stage.reduced_motion = true
	g._discard_dropped("dust", 1)
	g._refresh_slots()
	await g._frames(dir, "b10-reduced-motion-0.1s", 0.1, 0.0)
	g._stage.reduced_motion = false


## Capture only (sprint 003, S3-F1): the spider nest's burst. The living room made clean, the
## nest dropped on the ghost: frames through the burst (about 0.1 to 1.3 s) and after it; a second
## nest in the now dirty room (refused, no burst); then the kitchen with reduced motion (a fade).
func run_nest_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	await g._show(dir, "n00-living-room-clean", "10:00", "living_room", Vector2(0.45, 0.62))
	g._sim.house.set_room_cleanliness("living_room", RoomState.Cleanliness.NORMAL)
	g._stage.settle_mood()
	await g._frames(dir, "n00-living-room-clean", 0.2, 0.0)
	g._loot.add("spider_nest", 3)
	g._use_item("spider_nest")
	var marks: Array = [[0.1, "n01-burst-0.1s"], [0.25, "n02-burst-0.35s"], [0.3, "n03-burst-0.65s"],
		[0.3, "n04-burst-0.95s"], [0.35, "n05-burst-1.3s"], [0.7, "n06-after-dirty"]]
	for mark: Array in marks:
		await g._frames(dir, String(mark[1]), float(mark[0]), 0.0)
	g._use_item("spider_nest")
	await g._frames(dir, "n07-refused-already-dirty", 0.3, 0.0)
	g._sim.house.set_room_cleanliness("kitchen", RoomState.Cleanliness.NORMAL)
	g._hud.add_log("")   # clear the refusal line before the kitchen shots
	await g._show(dir, "n08-kitchen-clean", "10:00", "kitchen", Vector2(0.5, 0.75))
	g._stage.reduced_motion = true
	g._use_item("spider_nest")
	await g._frames(dir, "n09-reduced-motion-0.1s", 0.1, 0.0)
	await g._frames(dir, "n10-reduced-motion-0.4s", 0.3, 0.0)
	await g._frames(dir, "n11-reduced-motion-after", 0.6, 0.0)
	g._stage.reduced_motion = false


## Capture only (sprint 003, S3-B3): the monocle's sight light. Walks the clock in 10-minute steps
## from the start and photographs the first rooms where someone who could notice the ghost faces into
## the room (not at the back wall, where the light would be on the wall); the ghost stands at a front
## corner away from them. Ends with the last room again without the monocle, for comparison.
func run_light_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	g._stage.show_cones = true
	var shot: int = 0
	var done: Dictionary = {}
	var last := ["", Vector2.ZERO, ""]
	while shot < 6 and g._sim.clock.day_number() <= 2 and not g._sim.is_over():
		var minute: int = g._sim.clock.minute_of_day() + 10
		var time_text: String = "%02d:%02d" % [(minute / 60) % 24, minute % 60]
		await advance_quiet(time_text)
		for room_id: String in g._sim.house.rooms:
			var key: String = room_id + ("-night" if not g._sim.clock.is_day() else "")
			if done.has(key) or g._sim.house.rooms[room_id].outdoor:
				continue
			var person: Dictionary = light_subject(room_id)
			if person.is_empty():
				continue
			done[key] = true
			var at := Vector2(0.88 if Vector2(person["uv"]).x < 0.5 else 0.12, 0.92)
			await g._show(dir, "l%02d-%s-%s" % [shot, room_id, time_text.replace(":", "")], time_text, room_id, at)
			last = [room_id, at, time_text]
			shot += 1
			break
	if not String(last[0]).is_empty():
		g._stage.show_cones = false
		await g._show(dir, "l%02d-%s-no-monocle" % [shot, last[0]], String(last[2]), String(last[0]), last[1])


## Capture only: advances the simulation to [param time_text] without drawing or screenshots.
func advance_quiet(time_text: String) -> void:
	var target: int = GameClock.parse_time(time_text)
	while g._sim.clock.minute_of_day() != target and not g._sim.is_over():
		g._sim.advance(1.0)
	g._motion.settle()


## Capture only: someone in [param room_id] who could notice the ghost and faces into the room, or {}.
func light_subject(room_id: String) -> Dictionary:
	for i: int in g._sim.routines.size():
		var placed: Dictionary = g._motion.person(i, room_id)
		if placed.is_empty() or not g._stealth.can_notice(g._sim.routines[i]):
			continue
		if Vector2(placed["facing"]).y > 0.2 and Vector2(placed["uv"]).y < 0.75:
			return placed
	return {}


## Capture only (sprint 003, S3-D1): the family on the stairs. The morning trip down (from 07:01):
## sinking behind the upper corridor's balustrade, then the same walk seen from the hall, coming down
## the staircase and stepping off; the children's trip up after breakfast (from 08:01) on the hall
## staircase and out from behind the corridor's railing. The ghost stands aside; frames run the
## walking on in real time.
func run_stairs_test(dir: String) -> void:
	# Settling puts anyone mid-walk at their goal, so each trip is settled before it starts and then
	# followed: the view switches rooms by placing the ghost only (no settling), the walking runs on.
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	var aside := Vector2(0.86, 0.86)
	await g._show(dir, "st01-corridor-setting-off", "07:03", "upper_corridor", aside, "07:01")
	for i: int in 5:
		await g._frames(dir, "st%02d-corridor-going-down" % (i + 2), 0.25, 0.04)
	g._navigator.place("hall", aside)   # the same walk, seen from below
	for i: int in 8:
		await g._frames(dir, "st%02d-hall-coming-down" % (i + 7), 0.25, 0.04)
	await g._show(dir, "st15-hall-after-breakfast", "08:04", "hall", aside, "08:01")
	for i: int in 8:
		await g._frames(dir, "st%02d-hall-going-up" % (i + 16), 0.25, 0.04)
	g._navigator.place("upper_corridor", aside)
	for i: int in 5:
		await g._frames(dir, "st%02d-corridor-coming-up" % (i + 24), 0.25, 0.04)
	# 2026-12-04: the morning trip again, followed long enough to see people step into the stairwell
	# at the left and sink below the rail (StairWell); the first five frames above end before that.
	await g._show(dir, "sw00-corridor-setting-off-again", "07:03", "upper_corridor", aside, "07:01")
	for i: int in 12:
		await g._frames(dir, "sw%02d-corridor-into-the-well" % (i + 1), 0.5, 0.04)
