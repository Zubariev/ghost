## The sound events (2026-11-29, /team-audio): the user's music placement (attic, basement, the
## house), quieter music at night, object sounds only for the states that have one, and the
## loops the room on screen plays (walking, stairs, cooking, the computer, a meal, an open window).
extends GdUnitTestSuite

const DATA := {
	"events": {
		"music_house": {"file": "res://h.mp3", "bus": "Music", "volume_db": -10.0, "loop": true},
		"music_attic": {"file": "res://a.mp3", "bus": "Music", "volume_db": -10.0, "loop": true},
		"loop_footsteps": {"file": "res://f.mp3", "bus": "SFX", "loop": true},
		"loop_stairs": {"file": "res://s.mp3", "bus": "SFX", "loop": true},
		"loop_cooking": {"files": ["res://c1.mp3", "res://c2.mp3"], "bus": "Ambience", "loop": true, "together": true},
		"amb_window": {"file": "res://w.mp3", "bus": "Ambience", "loop": true},
		"sfx_lamp_out": {"file": "res://l.mp3", "bus": "SFX"},
		"sfx_m": {"file": "res://m.mp3", "bus": "SFX", "delay_seconds": 0.25, "cooldown_seconds": 1.0, "start_seconds": 0.17},
		"sfx_c": {"file": "res://c.mp3", "bus": "SFX"},
	},
	"scare_voices": {"father": "sfx_m", "son": "sfx_c", "mother": "sfx_missing"},
	"music": {"default": "music_house", "rooms": {"attic": "music_attic"}, "night_offset_db": -4.0},
	"objects": {"lamp:out": "sfx_lamp_out"},
	"activity_loops": {"cook": "loop_cooking", "computer": "loop_missing_file"},
	"walk_loop": "loop_footsteps",
	"stairs_loop": "loop_stairs",
	"window_day_loop": "amb_window",
	"activity_periodic": {"read": {"event": "sfx_lamp_out", "every": [5.0, 11.0]}},
}


func _events() -> AudioEvents:
	return AudioEvents.new(DATA)


func test_a_room_with_its_own_track_plays_it_and_others_play_the_house_track() -> void:
	assert_str(_events().music_for("attic")).is_equal("music_attic")
	assert_str(_events().music_for("kitchen")).is_equal("music_house")


func test_music_is_quieter_at_night() -> void:
	assert_float(_events().music_volume_db("music_house", true)).is_equal(-10.0)
	assert_float(_events().music_volume_db("music_house", false)).is_equal(-14.0)


func test_only_states_with_a_sound_make_one() -> void:
	assert_str(_events().object_event("lamp", &"out")).is_equal("sfx_lamp_out")
	assert_str(_events().object_event("lamp", &"lit")).is_empty()


func test_walking_and_stairs_and_activities_give_their_loops_once_each() -> void:
	var people: Array = [{"walking": true}, {"walking": true}, {"stairs": true, "walking": true}, {"animation": "cook"}]
	assert_array(_events().wanted_loops(people, false)).contains_exactly_in_any_order(["loop_footsteps", "loop_stairs", "loop_cooking"])


func test_an_open_window_by_day_adds_its_ambience() -> void:
	assert_array(_events().wanted_loops([], true)).contains_exactly(["amb_window"])
	assert_array(_events().wanted_loops([], false)).is_empty()


func test_an_activity_without_a_file_or_a_rule_stays_silent() -> void:
	assert_array(_events().wanted_loops([{"animation": "computer"}, {"animation": "read"}], false)).is_empty()


func test_an_event_with_several_files_offers_them_all() -> void:
	assert_array(_events().files("loop_cooking")).contains_exactly(["res://c1.mp3", "res://c2.mp3"])
	assert_array(_events().files("sfx_lamp_out")).contains_exactly(["res://l.mp3"])


## Reading (user, 2026-11-29: "paper for grandpa when he is reading"): a page turns now and then
## while someone in the room reads; a walker or a person doing something else makes none.
func test_someone_reading_makes_a_now_and_then_sound() -> void:
	var periodic: Dictionary = _events().wanted_periodic([{"animation": "read"}, {"animation": "read"}])
	assert_dict(periodic).contains_keys(["sfx_lamp_out"])
	assert_array(periodic["sfx_lamp_out"]).contains_exactly([5.0, 11.0])
	assert_dict(_events().wanted_periodic([{"animation": "read", "walking": true}, {"animation": "cook"}])).is_empty()


## Layering (user, 2026-11-29: cooking sounds "played together"): an event can play all its files.
func test_an_event_can_play_its_files_together() -> void:
	assert_bool(_events().together("loop_cooking")).is_true()
	assert_bool(_events().together("sfx_lamp_out")).is_false()


## Scare voices (2026-12-01): a family member who catches the ghost cries out in their own voice.
func test_a_mapped_family_member_has_a_scare_voice() -> void:
	assert_str(_events().voice_for("father")).is_equal("sfx_m")
	assert_str(_events().voice_for("son")).is_equal("sfx_c")


func test_a_voice_without_an_event_or_an_unmapped_person_is_silent() -> void:
	assert_str(_events().voice_for("mother")).is_empty()
	assert_str(_events().voice_for("ghost")).is_empty()


func test_delay_and_cooldown_are_read_and_default_to_zero() -> void:
	assert_float(_events().delay_seconds("sfx_m")).is_equal(0.25)
	assert_float(_events().cooldown_seconds("sfx_m")).is_equal(1.0)
	assert_float(_events().delay_seconds("sfx_c")).is_equal(0.0)
	assert_float(_events().cooldown_seconds("sfx_c")).is_equal(0.0)


func test_the_real_data_gives_all_six_family_members_a_voice_whose_file_exists() -> void:
	var real := AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))
	for npc: String in ["father", "mother", "grandpa", "grandma", "son", "daughter"]:
		var id: String = real.voice_for(npc)
		assert_str(id).is_not_empty()
		for path: String in real.files(id):
			assert_bool(ResourceLoader.exists(path)).is_true()


func test_start_seconds_skips_a_silent_lead_in_and_defaults_to_zero() -> void:
	assert_float(_events().start_seconds("sfx_m")).is_equal_approx(0.17, 0.0001)
	assert_float(_events().start_seconds("sfx_c")).is_equal(0.0)
