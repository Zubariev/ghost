## Anomaly music (user 2026-12-06): while ANY anomaly runs (from its firing until it is over, i.e.
## its visual has ended and its aftermath is applied: [signal AnomalySystem.anomaly_ended]) the
## music is the "anomaly" track of audio_events.json (the basement's Stone Whisper) whatever room
## is on screen; with several running it stays until the last ends; then the room's own music.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const RUN_MINUTES: int = 30
const FIRE: int = 9 * 60 + 20

const DATA := {
	"events": {
		"music_house": {"file": "res://h.mp3", "bus": "Music", "loop": true},
		"music_attic": {"file": "res://a.mp3", "bus": "Music", "loop": true},
		"music_basement": {"file": "res://b.mp3", "bus": "Music", "loop": true},
	},
	"music": {"default": "music_house", "rooms": {"attic": "music_attic", "basement": "music_basement"},
		"anomaly": "music_basement"},
}


func _events(data: Dictionary = DATA) -> AudioEvents:
	return AudioEvents.new(data)


func _system() -> AnomalySystem:
	var house: HouseState = F.house()
	var routines: Array[NpcRoutine] = F.routines(house)
	var config: Dictionary = F.config()
	for i: int in 2:
		config["anomalies"][i]["reaction"] = {"delay_minutes": RUN_MINUTES}
	return AnomalySystem.new(config, house, routines, F.morale(house, routines), F.energy(), F.loot())


func test_no_anomaly_keeps_the_room_music() -> void:
	assert_str(_events().music_choice("kitchen", 0)).is_equal("music_house")
	assert_str(_events().music_choice("attic", 0)).is_equal("music_attic")


func test_a_running_anomaly_plays_the_anomaly_track_in_any_room() -> void:
	assert_str(_events().music_choice("kitchen", 1)).is_equal("music_basement")
	assert_str(_events().music_choice("attic", 1)).is_equal("music_basement")


func test_in_the_basement_the_track_is_the_same_so_nothing_restarts() -> void:
	assert_str(_events().music_choice("basement", 1)).is_equal(_events().music_choice("basement", 0))


func test_without_the_data_key_an_anomaly_changes_nothing() -> void:
	var data: Dictionary = DATA.duplicate(true)
	(data["music"] as Dictionary).erase("anomaly")
	assert_str(_events(data).music_choice("kitchen", 1)).is_equal("music_house")


func test_the_real_data_names_the_basement_track_for_anomalies() -> void:
	var real := AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))
	assert_str(real.music_choice("kitchen", 1)).is_equal("music_basement")
	assert_str(real.music_choice("kitchen", 0)).is_equal("music_house")


func test_start_then_end_returns_to_the_room_music() -> void:
	var sys := _system()
	var id: String = sys.ids()[0]
	assert_str(SoundBoard.music_now(_events(), "kitchen", sys)).is_equal("music_house")
	sys.react(id, [] as Array[String], FIRE)
	assert_str(SoundBoard.music_now(_events(), "kitchen", sys)).is_equal("music_basement")
	sys.end_anomaly(id)
	assert_str(SoundBoard.music_now(_events(), "kitchen", sys)).is_equal("music_house")


func test_overlapping_anomalies_keep_the_track_until_the_last_ends() -> void:
	var sys := _system()
	var first: String = sys.ids()[0]
	var second: String = sys.ids()[1]
	sys.react(first, [] as Array[String], FIRE)
	sys.react(second, [] as Array[String], FIRE)
	sys.end_anomaly(first)
	assert_str(SoundBoard.music_now(_events(), "attic", sys)).is_equal("music_basement")
	sys.end_anomaly(second)
	assert_str(SoundBoard.music_now(_events(), "attic", sys)).is_equal("music_attic")


func test_no_anomaly_system_keeps_the_room_music() -> void:
	assert_str(SoundBoard.music_now(_events(), "attic", null)).is_equal("music_attic")
