## The shipped sound data (2026-11-29, /team-audio): every event's file exists and loads as audio,
## every event names a bus of the bus layout, every rule points at a real event, and the user's
## music placement holds (attic: Spidersong, basement: Stone Whisper, elsewhere The Mischievous Ghost).
extends GdUnitTestSuite

const BUSES: Array[String] = ["Music", "SFX", "Ambience", "UI"]


func _data() -> Dictionary:
	return JsonData.read(AudioEvents.DATA_PATH)


func test_every_event_file_exists_and_is_audio() -> void:
	var events := AudioEvents.new(_data())
	assert_int(events.ids().size()).is_greater(10)
	for id: String in events.ids():
		var paths: Array = events.files(id)
		assert_bool(paths.is_empty()).override_failure_message("%s has no file" % id).is_false()
		for path: String in paths:
			assert_bool(ResourceLoader.exists(path)).override_failure_message("%s: %s missing" % [id, path]).is_true()
			assert_object(load(path)).override_failure_message("%s: %s is not audio" % [id, path]).is_instanceof(AudioStream)


func test_every_event_uses_a_bus_of_the_layout() -> void:
	var layout: AudioBusLayout = load("res://default_bus_layout.tres")
	assert_object(layout).is_not_null()
	for id: String in AudioEvents.new(_data()).ids():
		var bus: String = String(AudioEvents.new(_data()).event(id).get("bus", ""))
		assert_bool(BUSES.has(bus)).override_failure_message("%s: bus '%s'" % [id, bus]).is_true()


func test_every_rule_points_at_an_event() -> void:
	var data: Dictionary = _data()
	var events := AudioEvents.new(data)
	var named: Array = []
	named.append_array((data["objects"] as Dictionary).values())
	named.append_array((data["activity_loops"] as Dictionary).values())
	for rule: Dictionary in (data["activity_periodic"] as Dictionary).values():
		named.append(rule["event"])
	named.append_array((data["music"]["rooms"] as Dictionary).values())
	named.append_array([data["music"]["default"], data["walk_loop"], data["stairs_loop"], data["window_day_loop"]])
	for id: Variant in named:
		assert_bool(events.has(String(id))).override_failure_message("rule names '%s', not an event" % id).is_true()


func test_the_users_music_placement() -> void:
	var events := AudioEvents.new(_data())
	assert_str(events.files(events.music_for("attic"))[0]).contains("spidersong")
	assert_str(events.files(events.music_for("basement"))[0]).contains("stone_whisper")
	assert_str(events.files(events.music_for("living_room"))[0]).contains("mischievous_ghost")
	assert_str(events.files("music_menu")[0]).contains("mischievous_ghost")


## The user's tuning by ear (2026-11-29): doors quieter than footsteps, reading turns pages.
func test_the_users_tuning_holds() -> void:
	var events := AudioEvents.new(_data())
	assert_float(float(events.event("sfx_door")["volume_db"])).is_less(float(events.event("loop_footsteps")["volume_db"]))
	assert_dict(events.wanted_periodic([{"animation": "read"}])).contains_keys(["sfx_page_turn"])


## Cooking (user, 2026-11-29: "cooking1 & 2"): both files play together while grandma cooks.
func test_cooking_layers_the_two_chosen_files() -> void:
	var events := AudioEvents.new(_data())
	assert_bool(events.together("loop_cooking")).is_true()
	assert_array(events.files("loop_cooking")).contains_exactly(["res://assets/audio/ambience/cooking_1.mp3", "res://assets/audio/ambience/cooking_2.mp3"])
