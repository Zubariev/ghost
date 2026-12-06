## The new sound effects (user 2026-12-06; spec `production/audio/new-sfx/sfx-spec.md` §8): the doll
## anomaly's signature loop while it runs, the doll's head snap and stiff walk, the workshop
## flicker's thunder with its flashes, a lamp repaired, the back yard tricycle pushed by the ghost
## and the daughter riding her tricycle in the hall. Only the room on screen is heard.
extends GdUnitTestSuite

const F := preload("res://tests/unit/fixtures/anomaly_fixtures.gd")

const FIRED: float = 10.0
const HOME := Vector2(0.5, 0.0778)
const GIRL := Vector2(0.62, 0.6)
const FIRE_MINUTE: int = 9 * 60 + 20
## The new events and the file each must name.
const NEW_EVENTS := {
	"loop_doll_anomaly": "res://assets/audio/sfx/DollAnomaly.mp3",
	"sfx_doll_snap": "res://assets/audio/sfx/dollMoves.mp3",
	"sfx_doll_walk": "res://assets/audio/sfx/dollMoves.mp3",
	"sfx_flicker_thunder": "res://assets/audio/sfx/Flickerthunder.mp3",
	"sfx_lamp_fixed": "res://assets/audio/sfx/fatherFixedLamp.mp3",
	"sfx_tricycle_push": "res://assets/audio/sfx/freesound_community-bicycle-103280.mp3",
	"loop_tricycle": "res://assets/audio/sfx/freesound_community-bicycle-103280.mp3",
}


func _real() -> AudioEvents:
	return AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))


static func _visual(id: String) -> Dictionary:
	for a: Dictionary in JsonData.read(AnomalySystem.PATH)["anomalies"]:
		if String(a["id"]) == id:
			return a.get("visual", {})
	return {}


# --- data ------------------------------------------------------------------------------------

func test_each_new_event_names_its_existing_file_on_the_sfx_bus() -> void:
	var events := _real()
	for id: String in NEW_EVENTS:
		assert_bool(events.has(id)).override_failure_message("missing event " + id).is_true()
		assert_array(events.files(id)).is_equal([NEW_EVENTS[id]])
		assert_bool(ResourceLoader.exists(NEW_EVENTS[id])).override_failure_message("no file " + NEW_EVENTS[id]).is_true()
		assert_str(String(events.event(id).get("bus", ""))).is_equal("SFX")
		assert_str(String(events.event(id).get("credit", ""))).is_not_empty()


func test_the_bicycle_keeps_its_freesound_credit() -> void:
	assert_str(String(_real().event("sfx_tricycle_push")["credit"])).contains("freesound")
	assert_str(String(_real().event("loop_tricycle")["credit"])).contains("freesound")


func test_the_hooks_map_to_the_new_events() -> void:
	var events := _real()
	assert_str(events.cue_event("tea_party:snap")).is_equal("sfx_doll_snap")
	assert_str(events.cue_event("tea_party:walk")).is_equal("sfx_doll_walk")
	assert_str(events.cue_event("flicker:flash")).is_equal("sfx_flicker_thunder")
	assert_str(events.cue_event("push:tricycle_toy")).is_equal("sfx_tricycle_push")
	assert_str(events.object_event("lamp", &"lit")).is_equal("sfx_lamp_fixed")
	assert_str(events.object_event("lamp", &"out")).is_equal("sfx_lamp_out")
	assert_array(events.anomaly_loops(["tea_party"])).is_equal(["loop_doll_anomaly"])
	assert_array(events.wanted_loops([{"animation": "tricycle"}], false)).is_equal(["loop_tricycle"])


func test_the_doll_loop_loops_and_one_shots_do_not() -> void:
	var events := _real()
	assert_bool(bool(events.event("loop_doll_anomaly").get("loop", false))).is_true()
	assert_bool(bool(events.event("loop_tricycle").get("loop", false))).is_true()
	for id: String in ["sfx_doll_snap", "sfx_doll_walk", "sfx_flicker_thunder", "sfx_lamp_fixed", "sfx_tricycle_push"]:
		assert_bool(bool(events.event(id).get("loop", false))).is_false()


func test_the_thunder_has_a_cooldown_so_it_cannot_machine_gun() -> void:
	assert_float(_real().cooldown_seconds("sfx_flicker_thunder")).is_greater(0.0)


func test_an_unknown_cue_or_anomaly_is_silent() -> void:
	var events := _real()
	assert_str(events.cue_event("push:sofa")).is_empty()
	assert_str(events.cue_event("")).is_empty()
	assert_array(events.anomaly_loops(["tower", "nope"])).is_empty()


# --- the board: only the room on screen ---------------------------------------------------------

func test_a_cue_is_heard_only_in_its_room_on_screen() -> void:
	var events := _real()
	assert_str(SoundBoard.cue_choice(events, "flicker:flash", "workshop", "workshop")).is_equal("sfx_flicker_thunder")
	assert_str(SoundBoard.cue_choice(events, "flicker:flash", "workshop", "kitchen")).is_empty()


func test_the_running_anomalys_loop_plays_in_its_room_until_it_ends() -> void:
	var events := AudioEvents.new({"events": {"loop_x": {"file": "res://x.mp3", "loop": true}},
		"anomaly_loops": {"tower": "loop_x"}})
	var house: HouseState = F.house()
	var routines: Array[NpcRoutine] = F.routines(house)
	var config: Dictionary = F.config()
	config["anomalies"][0]["reaction"] = {"delay_minutes": 30}   # the tower runs until ended
	var sys := AnomalySystem.new(config, house, routines, F.morale(house, routines), F.energy(), F.loot())
	assert_array(SoundBoard.anomaly_loops_now(events, "kitchen", sys)).is_empty()
	sys.react("tower", [] as Array[String], FIRE_MINUTE)
	assert_array(SoundBoard.anomaly_loops_now(events, "kitchen", sys)).is_equal(["loop_x"])
	assert_array(SoundBoard.anomaly_loops_now(events, "attic", sys)).is_empty()   # another room: silent
	sys.end_anomaly("tower")
	assert_array(SoundBoard.anomaly_loops_now(events, "kitchen", sys)).is_empty()
	assert_array(SoundBoard.anomaly_loops_now(events, "kitchen", null)).is_empty()


# --- the doll: head snap and walk ------------------------------------------------------------------

func _doll() -> AnomalyDoll:
	var doll := AnomalyDoll.new(_visual(AnomalyDoll.ID))
	doll.start(FIRED, ["daughter"] as Array[String], HOME, GIRL)
	return doll


## Every cue over the whole run, sampled frame by frame: [cue, second].
func _all_cues(source: Variant, reduced: bool, until: float) -> Array:
	var out: Array = []
	var t: float = FIRED - 0.5
	while t < until:
		for cue: String in source.cues_between(t, t + 1.0 / 60.0, reduced):
			out.append([cue, t + 1.0 / 60.0])
		t += 1.0 / 60.0
	return out


func test_the_doll_snaps_its_head_then_its_steps_sound_for_the_whole_walk() -> void:
	# user 2026-12-06: she kept walking after her steps went quiet; the step sound repeats till she stops
	var doll := _doll()
	var cues := _all_cues(doll, false, doll.end_s(false) + 1.0)
	var every: float = float(_visual(AnomalyDoll.ID)["walk_sound_every_s"])
	var walk_start: float = FIRED + doll.phase_start("walk", false)
	var walk_end: float = walk_start + doll.walk_seconds(false)
	assert_str(String(cues[0][0])).is_equal("snap")
	assert_float(float(cues[0][1])).is_equal_approx(FIRED + doll.phase_start("turn", false), 1.0 / 60.0)
	var walks: Array = cues.slice(1)
	assert_int(walks.size()).is_equal(int(ceilf(doll.walk_seconds(false) / every)))
	for i: int in walks.size():
		assert_str(String(walks[i][0])).is_equal("walk")
		assert_float(float(walks[i][1])).is_equal_approx(walk_start + every * i, 1.0 / 60.0)
		assert_float(float(walks[i][1])).is_less(walk_end)


func test_with_reduced_motion_the_head_turns_smoothly_so_there_is_no_snap() -> void:
	var doll := _doll()
	var cues := _all_cues(doll, true, doll.end_s(true) + 1.0)
	for c: Array in cues:
		assert_str(String(c[0])).is_equal("walk")


func test_the_doll_is_silent_before_it_fires() -> void:
	var doll := AnomalyDoll.new(_visual(AnomalyDoll.ID))
	assert_array(doll.cues_between(0.0, 100.0, false)).is_empty()


# --- the flicker: thunder with the flashes ---------------------------------------------------------

func test_the_thunder_cracks_only_at_the_first_and_the_last_burst() -> void:
	# user 2026-12-06: "too many times; 2 times max: at the beginning of the scene and at the end"
	var f := AnomalyFlicker.new(_visual(AnomalyFlicker.ID))
	f.start(FIRED, ["father"] as Array[String])
	var cues := _all_cues(f, false, FIRED + f.sequence_seconds(false) + 1.0)
	assert_int(int(f.timing(false)["flashes"])).is_greater(1)
	assert_int(cues.size()).is_equal(2)
	assert_float(float(cues[0][1])).is_equal_approx(FIRED + float(f.timing(false)["start_delay"]), 1.0 / 60.0)
	for c: Array in cues:
		assert_str(String(c[0])).is_equal("flash")
		assert_int(f.flash_index(float(c[1]) + 0.001, false)).is_greater_equal(0)   # the room goes dark with it
	assert_int(f.flash_index(float(cues[1][1]) + 0.001, false)).is_equal(int(f.timing(false)["flashes"]) - 1)


func test_with_reduced_motion_the_thunder_sounds_once_at_the_start() -> void:
	var f := AnomalyFlicker.new(_visual(AnomalyFlicker.ID))
	f.start(FIRED, ["father"] as Array[String])
	var cues := _all_cues(f, true, FIRED + f.sequence_seconds(true) + 1.0)
	assert_int(cues.size()).is_equal(1)


# --- the pushed tricycle -------------------------------------------------------------------------

func test_a_push_is_announced_once_when_the_roll_starts() -> void:
	var push := PropPush.new()
	var heard: Array = []
	push.pushed.connect(func(room: String, kind: String) -> void: heard.append([room, kind]))
	var piece := {"kind": "tricycle_toy", "u": 0.5, "v": 0.5, "push": {"radius_m": 0.4, "roll_m": 0.8, "seconds": 0.9}}
	for i: int in 10:   # touching it while it rolls is not a new push
		push.update("back_yard", [piece], Vector2(0.45, 0.5), Vector2(4.0, 4.0), 0.05)
	assert_array(heard).is_equal([["back_yard", "tricycle_toy"]])
	assert_str(_real().cue_event("push:" + String(heard[0][1]))).is_equal("sfx_tricycle_push")
