## The family's days as text, for guarding that presentation work never changes the simulation
## (sprint 003, P0, task S3-D1: the stairs are display-only). Runs a fresh scenario simulation
## headless for [param days] game days, undisturbed (no ghost), and records every activity start,
## completion, skip and room entry with its game minute, plus each person's morale at every
## midnight. The same data always gives the same lines.
##
## [codeblock]
## var lines: PackedStringArray = DayLog.record(3)
## [/codeblock]
class_name DayLog
extends RefCounted


## The log of [param days] game days from the scenario start (stops early if the scenario ends).
static func record(days: int) -> PackedStringArray:
	var sim: HouseSim = HouseSim.from_data_files(true)
	var lines := PackedStringArray()
	var stamp := func() -> String:
		return "d%d %s" % [sim.clock.day_number(), GameClock.format_time(sim.clock.minute_of_day())]
	# the lambdas capture the simulation, which owns the routines that hold them: disconnected at
	# the end, or the cycle would never be freed (see the lambda-in-RefCounted leak, 2026-11-27)
	var links: Array[Array] = []   # [signal, callable]
	for routine: NpcRoutine in sim.routines:
		var who: String = routine.schedule.npc_id
		links.append([routine.activity_started, func(a: Activity) -> void: lines.append("%s %s start %s" % [stamp.call(), who, a.id])])
		links.append([routine.activity_completed, func(a: Activity) -> void: lines.append("%s %s done %s" % [stamp.call(), who, a.id])])
		links.append([routine.activity_skipped, func(a: Activity, worked: int) -> void:
			lines.append("%s %s skip %s (%d)" % [stamp.call(), who, a.id, worked])])
		links.append([routine.room_entered, func(room: String) -> void: lines.append("%s %s enters %s" % [stamp.call(), who, room])])
	for link: Array in links:
		(link[0] as Signal).connect(link[1])
	sim.start()
	var end_minute: int = sim.clock.total_minutes + days * GameClock.MINUTES_PER_DAY
	var last_day: int = sim.clock.day_number()
	while sim.clock.total_minutes < end_minute and not sim.is_over():
		sim.advance(1.0)
		if sim.clock.day_number() != last_day:
			last_day = sim.clock.day_number()
			for routine: NpcRoutine in sim.routines:
				lines.append("d%d morale %s %d" % [last_day, routine.schedule.npc_id, sim.morale.get_morale(routine.schedule.npc_id)])
	lines.append("end %s over=%s" % [stamp.call(), str(sim.is_over())])
	for link: Array in links:
		(link[0] as Signal).disconnect(link[1])
	return lines
