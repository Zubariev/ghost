## The game's sound events (2026-11-29, /team-audio; data `assets/data/audio/audio_events.json`,
## spec `production/audio/game-audio/sfx-spec.md`). Pure: which file, bus and volume an event
## uses, which music plays in a room, which sound an object's new state makes, and which loops
## the room on screen should be playing. [SoundBoard] plays what this decides.
## [codeblock]
## var events := AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))
## events.music_for("attic")                      # "music_attic"
## events.wanted_loops([{"walking": true}], false) # ["loop_footsteps"]
## [/codeblock]
class_name AudioEvents
extends RefCounted

const DATA_PATH: String = "res://assets/data/audio/audio_events.json"

var _events: Dictionary = {}
var _music: Dictionary = {}
var _objects: Dictionary = {}
var _activity_loops: Dictionary = {}
var _activity_periodic: Dictionary = {}
var _walk_loop: String = ""
var _stairs_loop: String = ""
var _window_day_loop: String = ""
var _scare_voices: Dictionary = {}


func _init(data: Dictionary) -> void:
	_scare_voices = data.get("scare_voices", {})
	_events = data.get("events", {})
	_music = data.get("music", {})
	_objects = data.get("objects", {})
	_activity_loops = data.get("activity_loops", {})
	_activity_periodic = data.get("activity_periodic", {})
	_walk_loop = String(data.get("walk_loop", ""))
	_stairs_loop = String(data.get("stairs_loop", ""))
	_window_day_loop = String(data.get("window_day_loop", ""))


## Every event id.
func ids() -> Array:
	return _events.keys()


## True when [param id] is an event with a file.
func has(id: String) -> bool:
	return not id.is_empty() and _events.has(id)


## The event's settings ({file or files, bus, volume_db, loop, pitch_var, pitch, max_seconds,
## delay_seconds, cooldown_seconds, start_seconds}), or {}.
func event(id: String) -> Dictionary:
	return _events.get(id, {})


## The files of [param id] (one, or several to pick from).
func files(id: String) -> Array:
	var e: Dictionary = event(id)
	if e.has("files"):
		return e["files"]
	return [e["file"]] if e.has("file") else []


## True when [param id] plays all its files at once (layers) rather than one picked at random.
func together(id: String) -> bool:
	return bool(event(id).get("together", false))


## Seconds between asking for [param id] and its start (0 when the event says nothing).
func delay_seconds(id: String) -> float:
	return float(event(id).get("delay_seconds", 0.0))


## Seconds into the file where [param id] starts playing, skipping a silent lead-in (2026-12-01:
## the new sounds opened with up to 0.8 s of silence and came late); 0 when the event says nothing.
func start_seconds(id: String) -> float:
	return float(event(id).get("start_seconds", 0.0))


## Seconds in which a repeat of [param id] is dropped (0 when the event says nothing: no limit).
func cooldown_seconds(id: String) -> float:
	return float(event(id).get("cooldown_seconds", 0.0))


## The cry [param npc_id] makes when they catch the ghost and are startled (2026-12-01,
## spec `production/audio/new-sfx/sfx-spec.md`): their event from "scare_voices", or "" when they
## have none or it has no file.
func voice_for(npc_id: String) -> String:
	var id: String = String(_scare_voices.get(npc_id, ""))
	return id if has(id) else ""


## The music event for [param room_id] (a room's own track, else the house track).
func music_for(room_id: String) -> String:
	return String((_music.get("rooms", {}) as Dictionary).get(room_id, _music.get("default", "")))


## The music's volume for [param id] by day or night (night is a little quieter).
func music_volume_db(id: String, is_day: bool) -> float:
	var base: float = float(event(id).get("volume_db", 0.0))
	return base if is_day else base + float(_music.get("night_offset_db", 0.0))


## Seconds a music change crossfades over / the music fades under the end summary.
func crossfade_seconds() -> float:
	return float(_music.get("crossfade_seconds", 2.0))


func end_fade_seconds() -> float:
	return float(_music.get("end_fade_seconds", 3.0))


## The one-shot an object of [param kind] makes on reaching [param state], or "" (silent).
func object_event(kind: String, state: StringName) -> String:
	return String(_objects.get("%s:%s" % [kind, state], ""))


## The loops the room on screen should play now. [param people]: one entry per person in that
## room, {walking: bool, stairs: bool, animation: String (the activity they are doing, or "")};
## [param window_open_by_day]: a window of the room is open and it is day.
func wanted_loops(people: Array, window_open_by_day: bool) -> Array[String]:
	var wanted: Array[String] = []
	for p: Dictionary in people:
		var loop: String = ""
		if bool(p.get("stairs", false)):
			loop = _stairs_loop
		elif bool(p.get("walking", false)):
			loop = _walk_loop
		else:
			loop = String(_activity_loops.get(String(p.get("animation", "")), ""))
		if has(loop) and not wanted.has(loop):
			wanted.append(loop)
	if window_open_by_day and has(_window_day_loop) and not wanted.has(_window_day_loop):
		wanted.append(_window_day_loop)
	return wanted


## The now-and-then one-shots the room on screen should make: event id -> [min, max] seconds
## between them, one entry per activity someone in the room is doing (reading: a page turns).
## [param people] as in [method wanted_loops]; walkers are not doing an activity.
func wanted_periodic(people: Array) -> Dictionary:
	var wanted: Dictionary = {}
	for p: Dictionary in people:
		if bool(p.get("walking", false)) or bool(p.get("stairs", false)):
			continue
		var rule: Dictionary = _activity_periodic.get(String(p.get("animation", "")), {})
		var id: String = String(rule.get("event", ""))
		if has(id):
			var every: Array = rule.get("every", [8.0, 8.0])
			wanted[id] = [float(every[0]), float(every[1])]
	return wanted
