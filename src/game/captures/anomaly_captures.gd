## Capture run of the room anomalies (sprint 004, S4-04/S4-05; `tools/play.sh anomaly-test`): the
## figure in the flicker in the workshop (each burst's last dark cut with the silhouette revealed,
## the first lit pop, the father terrified throughout) and the tower in the kitchen (its own chairs
## lifting and floating with grandma terrified in place for the whole anomaly, the room's lamps
## flickering, the chairs settling at the hour's end). The anomalies are set off through their
## signal ([signal AnomalySystem.anomaly_fired]), so no resolve is lost; the firing rules have their
## own tests. The reaction and aftermath (rules 7-8, user decisions 2026-12-05) run as in play
## ([method AnomalySystem.react]): when the visual ends the room is left dark, dirty, its window
## open; then the target flees, and later the family fixes the mess through its normal tasks.
## The flicker plays once (user 2026-12-05: a second, reduced-motion replay read as the anomaly
## firing twice; reduced motion is covered by the unit tests instead). Shots are timed on the room view's
## clock, not by summed waits; the flight shots wait on the routine itself, playing the game on
## frame by frame (capture runs stop the game's own _process), always at ×1 (user feedback 2026-12-05:
## grandma seemed to run back to the stove when the wait played at ×4); time nobody could see — no one
## walking in the room shown — is skipped a game minute at a time without drawing. Grandma back at
## the stove (t10, when her avoid time ends, before lunch) comes before the family fixing the kitchen
## (t09: the father repairs its lamp in his afternoon window: his morning goes on the house's other
## dark lamps, all out since the scenario's start). Quits when done.
class_name AnomalyCaptures
extends RefCounted

## Longest wait for a flight shot, in real seconds of frames drawn (the game clock runs at about a
## minute a second at ×1).
const WAIT_LIMIT: float = 30.0
## Longest wait for a flight shot in game minutes (skipped time included); the fixing waits longer.
const WAIT_MINUTES: int = 90
const FIXING_WAIT_MINUTES: int = 5 * 60

var g: HouseGame


func _init(game: HouseGame) -> void:
	g = game


## Both anomalies, workshop first (08:00-09:00 the father's tools), then the kitchen (grandma
## cooks lunch 09:00-12:00), saved to [param dir].
func run_anomaly_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	if OS.get_cmdline_user_args().has("--doll"):   # tools/play.sh doll-test: the tea party alone
		await run_doll(dir)
		g.get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--screen"):   # tools/play.sh screen-test: the woman in the screen alone
		await run_screen(dir)
		g.get_tree().quit()
		return
	var system: AnomalySystem = g._anomalies.system
	var flicker: AnomalyFlicker = g._stage.anomaly_views()[1]
	var tower: AnomalyTower = g._stage.anomaly_views()[0]
	# --- the figure in the flicker ---
	await g._show(dir, "f00-workshop-before", "08:30", "workshop", Vector2(0.1, 0.6))
	var t0: float = g._stage.elapsed()
	system.anomaly_fired.emit(AnomalyFlicker.ID, ["father"] as Array[String])
	system.react(AnomalyFlicker.ID, ["father"] as Array[String], g._sim.clock.minute_of_day())
	var t: Dictionary = flicker.timing(false)
	var patterns: Array = t["patterns"]
	var at: float = float(t["start_delay"])
	for k: int in int(t["flashes"]):   # each burst: hard dark cuts with lit pops between
		var segs: Array = patterns[k % patterns.size()]
		for i: int in segs.size():
			if k == 0 and i == 1:   # the first pop: the bulb back on, brighter, for a moment
				await _shot_at(dir, "f02-lit-between", t0 + at + float(segs[i]) * 0.5)
			at += float(segs[i])
		# the burst's last (longest) dark cut: near black, the silhouette revealed
		await _shot_at(dir, "f%02d-flash-%d" % [maxi(1, k * 2 + 1), k + 1], t0 + at - float(segs[segs.size() - 1]) * 0.5)
		at += float(t["gap_seconds"])
	await _shot_at(dir, "f10-father-terrified", t0 + flicker.sequence_seconds(false) + 0.5)
	await _shot_at(dir, "f11-aftermath-dark-dirty-window-open", flicker.fright_end_s(false) + 0.6)
	print("  workshop after: ", _room_line("workshop"))
	await _shot_when(dir, "f12-father-fled", _routine("father"), Until.GONE, "workshop")
	# --- the tower ---
	await g._show(dir, "t00-kitchen-before", "10:00", "kitchen", Vector2(0.12, 0.55))
	t0 = g._stage.elapsed()
	system.anomaly_fired.emit(AnomalyTower.ID, ["grandma"] as Array[String])
	system.react(AnomalyTower.ID, ["grandma"] as Array[String], g._sim.clock.minute_of_day())
	var grandma: NpcRoutine = _routine("grandma")
	await _shot_at(dir, "t01-lifting", t0 + 0.4)
	await _shot_at(dir, "t02-floating-grandma-terrified", t0 + 1.2)
	await _shot_at(dir, "t03-lamps-flickering", t0 + 4.0)
	await _shot_at(dir, "t04-still-terrified-mid-anomaly", t0 + 12.0)
	print("  mid-anomaly: ", _describe(grandma))
	play_to_minute(tower.end_minute())
	t0 = g._stage.elapsed()
	await _shot_at(dir, "t05-settling-at-hour-end", t0 + 0.6)
	await _shot_at(dir, "t06-aftermath-dark-dirty-window-open", t0 + 2.5)
	print("  kitchen after: ", _room_line("kitchen"))
	await _shot_when(dir, "t07-grandma-flees", grandma, Until.WALKING_OUT, "kitchen")
	await _shot_when(dir, "t08-kitchen-empty-after", grandma, Until.GONE, "kitchen")
	await _shot_when(dir, "t10-grandma-back-cooking", grandma, Until.BACK_AT_WORK, "kitchen")
	await _shot_when(dir, "t09-family-fixing", null, Until.FIXING, "kitchen")
	await run_puddle(dir)
	g.get_tree().quit()


## The puddle (S4-06) in the parents' bedroom that night: both asleep (p00), the pool seeping out
## beside the bed (p01), spreading with both parents terrified by the bed (p02), the lamp flickering
## (p03), the aftermath with the dried stain, dark and the window open (p04), both fled (p05).
func run_puddle(dir: String) -> void:
	var system: AnomalySystem = g._anomalies.system
	var puddle: AnomalyPuddle = g._stage.anomaly_views()[2]
	const ROOM: String = AnomalyPuddle.ROOM
	var parents: Array[String] = ["father", "mother"]
	await g._show(dir, "p00-parents-asleep", "22:40", ROOM, Vector2(0.86, 0.78))
	print("  asleep: ", _describe(_routine("father")), " | ", _describe(_routine("mother")))
	var t0: float = g._stage.elapsed()
	system.anomaly_fired.emit(AnomalyPuddle.ID, parents)
	system.react(AnomalyPuddle.ID, parents, g._sim.clock.minute_of_day())
	await _shot_at(dir, "p01-pool-starting", t0 + 0.8)
	await _shot_at(dir, "p02-spreading-parents-terrified", t0 + 5.0)
	await _shot_at(dir, "p03-lamps-flickering", t0 + 9.0)
	print("  mid-anomaly: ", _describe(_routine("father")))
	play_to_minute(puddle.end_minute())
	t0 = g._stage.elapsed()
	await _shot_at(dir, "p04-aftermath-stain-dark-window-open", t0 + float(system.anomaly(AnomalyPuddle.ID)["visual"].get("fade_seconds", 2.5)) + 1.0)
	print("  bedroom after: ", _room_line(ROOM))
	await _shot_when(dir, "p05-parents-fled", _routine("mother"), Until.GONE, ROOM)


## The room's lamps, windows and cleanliness, for the capture log.
func _room_line(room_id: String) -> String:
	var parts: Array[String] = []
	for obj: ObjectState in g._sim.house.objects.values():
		if obj.room_id == room_id and (obj.kind == "lamp" or obj.kind == "window"):
			parts.append("%s=%s" % [obj.id, obj.state])
	var room: RoomState = g._sim.house.rooms[room_id]
	parts.append("clean=%s light=%s temp=%s" % [RoomState.Cleanliness.keys()[room.cleanliness],
		RoomState.Light.keys()[room.light], RoomState.Temperature.keys()[room.temperature]])
	return " ".join(parts)


## One line of the target's flight state, for the capture log.
func _describe(routine: NpcRoutine) -> String:
	var i: int = g._sim.routines.find(routine)
	return "%s %s shown=%s%s room=%s state=%d frightened=%s avoid=%s left=%d walk=%s paused=%s speed=%d" % [
		"%02d:%02d" % [g._sim.clock.minute_of_day() / 60, g._sim.clock.minute_of_day() % 60],
		routine.schedule.npc_id, g._motion.room_of(i), " (walking)" if g._motion.is_walking(i) else "", routine.room_id, routine.state, routine.is_frightened(), routine.avoided_room(),
		routine.avoid_minutes_left(), routine.get_walk_progress(), g._sim.clock.paused, g._sim.clock.get_speed()]


func _routine(npc_id: String) -> NpcRoutine:
	for routine: NpcRoutine in g._sim.routines:
		if routine.schedule.npc_id == npc_id:
			return routine
	return null


## What a flight shot waits for.
enum Until { WALKING_OUT, GONE, BACK_AT_WORK, FIXING }


## Plays the game on (the clock runs, the family walks) until [param routine] reaches [param until]
## for [param room_id] (FIXING: anyone, [param routine] null), then saves the screen. Always at ×1:
## while someone walks in the room shown it plays frame by frame (capture runs switch the game's own
## [code]_process[/code] off, so this advances the simulation itself, as [code]_process[/code] would),
## at most [constant WAIT_LIMIT] real seconds; while nobody walks there the time is skipped a game
## minute at a time with nothing drawn (user feedback 2026-12-05: no walk is ever shown sped up).
## At most [constant WAIT_MINUTES] game minutes ([constant FIXING_WAIT_MINUTES] for FIXING). Logs the
## target once a second (every 10 game minutes skipped); warns on a timeout.
func _shot_when(dir: String, shot_name: String, routine: NpcRoutine, until: Until, room_id: String) -> void:
	var limit: float = g._stage.elapsed() + WAIT_LIMIT
	var end_minute: int = g._sim.clock.total_minutes + (FIXING_WAIT_MINUTES if until == Until.FIXING else WAIT_MINUTES)
	var next_log: float = g._stage.elapsed()
	var next_log_minute: int = g._sim.clock.total_minutes
	var speed_was: int = g._sim.clock.get_speeds().find(g._sim.clock.get_speed())
	g._sim.clock.set_speed_index(0)
	var minute_s: float = 1.0 / maxf(0.001, g._sim.clock.minutes_for(1.0))
	if until == Until.FIXING:
		routine = _fixer(room_id)
	while not reached(routine, until, room_id):
		if g._stage.elapsed() >= limit or g._sim.clock.total_minutes >= end_minute or g._sim.is_over():
			push_warning("anomaly capture: %s timed out waiting for %s (%s)" % [
				shot_name, Until.keys()[until], _describe(routine) if routine != null else _room_line(room_id)])
			print("WARNING: ", shot_name, " timed out: ", _describe(routine) if routine != null else _room_line(room_id))
			break
		if g._stage.elapsed() >= next_log or g._sim.clock.total_minutes >= next_log_minute:
			next_log = g._stage.elapsed() + 1.0
			next_log_minute = g._sim.clock.total_minutes + 10
			print("  ", _describe(routine) if routine != null else _room_line(room_id))
		if is_walking_in(room_id):
			await g.get_tree().process_frame
			var delta: float = g._stage.get_process_delta_time()
			var minutes: float = g._sim.clock.minutes_for(delta)
			g._sim.advance(delta)
			g._motion.update(minutes)
		else:
			g._sim.advance(minute_s)   # unseen: a game minute at once, nothing drawn
			g._motion.update(1.0)
		if until == Until.FIXING:
			routine = _fixer(room_id)
	g._sim.clock.set_speed_index(speed_was)
	if until == Until.FIXING and not reached(routine, until, room_id):
		print("WARNING: ", shot_name, " not saved: nobody shown fixing in ", room_id, " (", _room_line(room_id), ")")
		return   # a shot of an empty room would claim what it does not show
	if routine != null and until == Until.FIXING:
		print("  fixing: ", _describe(routine), " task=", routine.current_task.key if routine.current_task != null else "")
	await _shot_at(dir, shot_name, g._stage.elapsed())


## True when someone is shown walking in [param room_id] (the time there must be played, not skipped).
func is_walking_in(room_id: String) -> bool:
	for i: int in g._sim.routines.size():
		if g._motion.room_of(i) == room_id and g._motion.is_walking(i):
			return true
	return false


## Someone working on a task in [param room_id] (a repair or a clean) AND shown there working: the
## picture, not only the simulation (capture feedback 2026-12-05: t09 was taken with nobody in the
## kitchen) — drawn in that room ([method FamilyMotion.person]), not walking, arrived at their spot
## (no route left), in a working pose (not "walk"). Null when nobody is.
func _fixer(room_id: String) -> NpcRoutine:
	for i: int in g._sim.routines.size():
		var r: NpcRoutine = g._sim.routines[i]
		if r.current_task == null or r.current_task.room_id != room_id or r.state != NpcRoutine.State.PERFORMING \
				or r.room_id != room_id:
			continue
		var shown: Dictionary = g._motion.person(i, room_id)
		if not shown.is_empty() and not g._motion.is_walking(i) and g._motion.remaining(i) <= 0.0 \
				and String(shown.get("pose", "walk")) != "walk":
			return r
	return null


## Judged on screen ([FamilyMotion], which trails the simulation by a walk), not only in the logic:
## a shot taken when the logic arrived showed her still on her way (2026-12-05).
func reached(routine: NpcRoutine, until: Until, room_id: String) -> bool:
	if until == Until.FIXING:
		return routine != null and _fixer(room_id) != null
	var i: int = g._sim.routines.find(routine)
	var shown: String = g._motion.room_of(i)
	match until:
		Until.WALKING_OUT:
			var walk: Dictionary = routine.get_walk_progress()
			return shown != room_id or (g._motion.is_walking(i) and not walk.is_empty() and String(walk["from"]) == room_id \
				and float(walk["t"]) >= 0.3)
		Until.GONE:
			return routine.room_id != room_id and shown != room_id
		_:
			return routine.room_id == room_id and routine.state == NpcRoutine.State.PERFORMING and shown == room_id \
				and not g._motion.is_walking(i)


## Plays the game on to [param total_minutes] at once, a minute at a time, the family walking on
## with the clock. No settle: it snaps a walker to just inside the room she heads for, which put
## grandma in the kitchen doorway at the hour's end while she was still on her way back (2026-12-05).
func play_to_minute(total_minutes: int) -> void:
	while g._sim.clock.total_minutes < total_minutes and not g._sim.is_over():
		g._sim.advance(1.0)
		g._motion.update(1.0)


## Waits (the game stands still) until the room view's clock reaches [param at].
func _wait_until(at: float) -> void:
	while g._stage.elapsed() < at:
		await g.get_tree().process_frame


## Waits until the room view's clock reaches [param at], then saves the screen as [param shot_name].
func _shot_at(dir: String, shot_name: String, at: float) -> void:
	while g._stage.elapsed() < at:
		await g.get_tree().process_frame
	g._update_view()
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(dir.path_join(shot_name + ".png"))
	print("captured ", shot_name, " at +", snappedf(g._stage.elapsed() - at, 0.001), " s")


## The tea party (`tools/play.sh doll-test`): the daughter playing dolls in her bedroom in the
## morning with the doll still on the toy box (d00), its head snapped round (d01), walking stiffly to
## her (d02), laying the tea set down beside her (d02b), holding out the cup with her terrified (d03), the aftermath — the doll
## back on the lid, the tea set gone, dark, dirty, the window open (d04) — and her flight (d05).
func run_doll(dir: String) -> void:
	var system: AnomalySystem = g._anomalies.system
	var doll: AnomalyDoll = null
	for view: Variant in g._stage.anomaly_views():
		if view is AnomalyDoll:
			doll = view
	const ROOM: String = AnomalyDoll.ROOM
	var girl: Array[String] = [AnomalyDoll.TARGET]
	await g._show(dir, "d00-daughter-playing", "08:10", ROOM, Vector2(0.9, 0.85))
	print("  playing: ", _describe(_routine(AnomalyDoll.TARGET)))
	var t0: float = g._stage.elapsed()
	system.anomaly_fired.emit(AnomalyDoll.ID, girl)
	system.react(AnomalyDoll.ID, girl, g._sim.clock.minute_of_day())
	var d: Array[float] = doll.durations(false)
	await _shot_at(dir, "d01-doll-head-turn", t0 + d[0] + d[1] + 0.3)
	await _shot_at(dir, "d02-doll-walking", t0 + doll.phase_start("walk", false) + d[AnomalyDoll.PHASES.find("walk")] * 0.55)
	await _shot_at(dir, "d02b-doll-sets-tea-by-her", t0 + doll.phase_start("set", false) + d[AnomalyDoll.PHASES.find("set")] * 0.8)
	await _shot_at(dir, "d03-doll-offers-cup-daughter-terrified", t0 + doll.phase_start("offer", false) + d[AnomalyDoll.PHASES.find("offer")] * 0.5)
	print("  doll stop uv: ", doll.stop_uv(doll._girl), " daughter uv: ", doll._girl, " tea uv: ", doll.tea_uv())
	print("  mid-anomaly: ", _describe(_routine(AnomalyDoll.TARGET)))
	await _shot_at(dir, "d04-aftermath-doll-back-dark-window-open", doll.end_s(false) + 1.0)
	print("  bedroom after: ", _room_line(ROOM))
	await _shot_when(dir, "d05-daughter-fled", _routine(AnomalyDoll.TARGET), Until.GONE, ROOM)


## The woman in the screen (S4-08, `tools/play.sh screen-test`): the son at his computer in the
## morning (s00), the monitor gone to static (s01), the pale figure far inside the screen coming
## closer (s02), leaning out through the glass with the son terrified (s03), the aftermath — the
## screen back, dark, dirty, the window open (s04) — and his flight (s05).
func run_screen(dir: String) -> void:
	var system: AnomalySystem = g._anomalies.system
	var screen: AnomalyScreen = null
	for view: Variant in g._stage.anomaly_views():
		if view is AnomalyScreen:
			screen = view
	const ROOM: String = AnomalyScreen.ROOM
	var son: Array[String] = [AnomalyScreen.TARGET]
	# the scenario starts with the computer broken: repair it first (the curse needs it WORKING, user
	# decision 2026-12-05), so the shots show a working screen and the condition holds
	for id: Variant in (system.anomaly(AnomalyScreen.ID).get("condition", {}) as Dictionary).get("objects", {}):
		g._sim.house.set_object_state(String(id), StringName(system.anomaly(AnomalyScreen.ID)["condition"]["objects"][id]))
	await g._show(dir, "s00-son-at-the-computer", "08:10", ROOM, Vector2(0.12, 0.85))
	print("  playing: ", _describe(_routine(AnomalyScreen.TARGET)))
	print("  computer: ", g._sim.house.get_object_state("computer"), "  condition: '",
		system.condition_refusal(AnomalyScreen.ID), "' (empty = it would be accepted)")
	var t0: float = g._stage.elapsed()
	system.anomaly_fired.emit(AnomalyScreen.ID, son)
	system.react(AnomalyScreen.ID, son, g._sim.clock.minute_of_day())
	var d: Array[float] = screen.durations(false)
	await _shot_at(dir, "s01-static", t0 + screen.phase_start("static", false) + d[1] * 0.6)
	await _shot_at(dir, "s02-figure-approaching-inside-the-screen", t0 + screen.phase_start("approach", false) + d[2] * 0.55)
	await _shot_at(dir, "s03-leaning-out-son-terrified", t0 + screen.phase_start("lean", false) + d[3] * 0.7)
	print("  mid-anomaly: ", _describe(_routine(AnomalyScreen.TARGET)))
	await _shot_at(dir, "s04-aftermath-dark-window-open", screen.end_s(false) + 1.0)
	print("  bedroom after: ", _room_line(ROOM), " computer=", g._sim.house.get_object_state("computer"))
	print("  son after the end: ", _describe(_routine(AnomalyScreen.TARGET)))
	await _shot_when(dir, "s05-son-fled", _routine(AnomalyScreen.TARGET), Until.GONE, ROOM)
