## The props capture run (`tools/play.sh props-test`), moved out of [HouseGame] on 2026-12-04 so the
## game class stays under its line cap, with the window swing's frames added. Saves PNGs to the
## directory it is given; never used in play.
class_name PropsCaptures
extends RefCounted

var g: HouseGame


func _init(game: HouseGame) -> void:
	g = game


## Painted props in every room (art Phase 4, 2026-11-20): each room by day with everything in
## its cozy state (lamps lit, windows shut, stove working, groceries in, computer on, the meal
## laid), then at night with every object in its haunted state. Then the window swing
## (2026-12-04, [WindowSwing]): see [method run_window_swing].
func run_props_test(dir: String) -> void:
	if OS.get_cmdline_user_args().has("--push-test"):
		await PushCaptures.new(g).run_push_test(dir)   # the tricycle push (2026-12-06)
		return
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	const COZY: Dictionary = {"lamp": &"lit", "window": &"closed", "stove": &"working", "grocery_basket": &"available",
		"computer": &"working", "meal_food": &"ready"}
	const HAUNTED: Dictionary = {"lamp": &"out", "window": &"open", "stove": &"broken", "grocery_basket": &"hidden",
		"computer": &"broken", "meal_food": &"none"}
	var rooms: Array = g._sim.house.rooms.keys()
	rooms.sort()
	for pass_states: Array in [[COZY, "10:00", "day"], [HAUNTED, "22:10", "night"]]:
		var target: int = GameClock.parse_time(pass_states[1])
		while g._sim.clock.minute_of_day() != target and not g._sim.is_over():
			g._sim.advance(1.0)   # first, so the family cannot undo the states set below
		for i: int in rooms.size():
			for object: ObjectState in g._sim.house.objects.values():
				var key: String = object.kind if (pass_states[0] as Dictionary).has(object.kind) else object.id
				if (pass_states[0] as Dictionary).has(key):
					g._sim.house.set_object_state(object.id, pass_states[0][key])
			await g._show(dir, "%s-%02d-%s" % [pass_states[2], i + 1, rooms[i]], pass_states[1], rooms[i], Vector2(0.5, 0.95))
	await run_window_swing(dir)


## The window opening and closing between its two paintings (user decision 2026-12-04): the
## living room at night (inward casements under curtains) and the kitchen (outward ones), each
## shut, then frames through the opening (about 0.15 / 0.3 / 0.45 s of the 0.6 s swing), open,
## and mid-way back; the living room once more with reduced motion (crossfade only).
func run_window_swing(dir: String) -> void:
	for room: Array in [["living_room", "22:10"], ["kitchen", "22:10"]]:
		var room_id: String = room[0]
		_set_windows(&"closed")
		await g._show(dir, "swing-%s-0-closed" % room_id, room[1], room_id, Vector2(0.5, 0.95))
		_set_windows(&"open")
		for mark: Array in [[0.15, "1-opening-0.15s"], [0.15, "2-opening-0.3s"], [0.15, "3-opening-0.45s"], [0.5, "4-open"]]:
			await g._frames(dir, "swing-%s-%s" % [room_id, mark[1]], float(mark[0]), 0.0)
		_set_windows(&"closed")
		await g._frames(dir, "swing-%s-5-closing-0.3s" % room_id, 0.3, 0.0)
	g._stage.reduced_motion = true
	_set_windows(&"closed")
	await g._show(dir, "swing-reduced-0-closed", "22:10", "living_room", Vector2(0.5, 0.95))
	_set_windows(&"open")
	await g._frames(dir, "swing-reduced-1-opening-0.15s", 0.15, 0.0)
	g._stage.reduced_motion = false


func _set_windows(state: StringName) -> void:
	for object: ObjectState in g._sim.house.objects.values():
		if object.kind == "window":
			g._sim.house.set_object_state(object.id, state)
