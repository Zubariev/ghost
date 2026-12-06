## Plays the game's sound (2026-11-29, /team-audio; spec `production/audio/game-audio/sfx-spec.md`):
## music for the room the ghost is in (crossfaded, quieter at night, faded under the end
## summary), loops for the room on screen (footsteps, stairs, cooking, the computer, a meal, an
## open window by day; cooking layered when its data says so), now-and-then sounds (a page
## turning while someone reads), and one-shots from the game's signals (a window closed, a lamp out, a
## door, a search, a full bag, a note, crafting). Only the room on screen is heard (user decision:
## no sound from other rooms, so nothing is told by sound alone). [AudioEvents] decides what;
## this node only plays. Loops pause while the game is paused.
## [codeblock]
## var board := SoundBoard.attach(self, sim, navigator, motion, loot, hud, craft_screen, stealth)
## [/codeblock]
## Added 2026-12-01: a family member catching the ghost screams (their voice, then the caught
## sound), the ghost returning to its body sounds over the music, and a lost game ends with its
## own music. An event's `delay_seconds` and `cooldown_seconds` (see [AudioEvents]) are honoured.
## Added 2026-12-06 (user): while any anomaly runs, from its firing until it is over (its visual
## ended and its aftermath applied, [signal AnomalySystem.anomaly_ended], not when the targets have
## fled), the music is the data's "anomaly" track in every room ([method AudioEvents.music_choice]).
## Added 2026-12-06 (user, new SFX; spec `production/audio/new-sfx/sfx-spec.md` §8): a running
## anomaly's signature loop in its room ("anomaly_loops": the doll's tea party), and the view's sound
## cues ([signal RoomStage.sound_cue]: the doll's head snap and walk, the flicker's thunder, a pushed
## tricycle), each heard only when its room is on screen.
class_name SoundBoard
extends Node

## How often (real seconds) the room on screen is looked at for music and loops.
const POLL_SECONDS: float = 0.25
## Volume a fade starts from or ends at.
const SILENT_DB: float = -60.0
## Fade of a loop starting or stopping, seconds.
const LOOP_FADE_SECONDS: float = 0.4

var events: AudioEvents
var _sim: HouseSim
var _navigator: GhostNavigator
var _motion: FamilyMotion
var _anomalies: AnomalySystem   # null: no anomaly music
var _music: AudioStreamPlayer
var _music_id: String = ""
var _room: String = ""
var _is_day: bool = true
var _loops: Dictionary = {}   # event id -> Array of AudioStreamPlayer (several when its files are layered)
var _periodic: Dictionary = {}   # event id -> seconds until it sounds again
## Print every sound as it starts and stops (`bash tools/play.sh audio-log`).
var _log: bool = OS.get_cmdline_user_args().has("--audio-log")
var _poll: float = 0.0
var _ended: bool = false
var _last_ms: Dictionary = {}   # event id -> Time.get_ticks_msec() of its last request


## A sound board under [param parent], listening to the game's signals; music starts at once.
static func attach(parent: Node, sim: HouseSim, navigator: GhostNavigator, motion: FamilyMotion,
		loot: GhostLoot, hud: GameHud, craft_screen: CraftingScreen, stealth: StealthSystem,
		anomalies: AnomalySystem = null, stage: RoomStage = null) -> SoundBoard:
	var board := SoundBoard.new()
	board.name = "SoundBoard"
	board.events = AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))
	board._sim = sim
	board._navigator = navigator
	board._motion = motion
	board._anomalies = anomalies
	parent.add_child(board)
	sim.house.object_state_changed.connect(board._on_object_state)
	motion.door_crossed.connect(board._on_door_crossed)
	loot.searched.connect(board._on_searched)
	hud.slots_full_flashed.connect(board.play.bind("ui_inventory_full"))
	hud.note_shown.connect(board.play.bind("ui_note_open"))
	hud.outcome_shown.connect(board._on_outcome)
	craft_screen.crafted.connect(board._on_crafted)
	stealth.noticed.connect(board._on_noticed)
	stealth.contact.connect(board._on_contact)
	stealth.ghost_returned.connect(board.play.bind("sfx_ghost_returned"))
	if stage != null:
		stage.sound_cue.connect(board._on_cue)
	board._look()
	return board


## The main menu's music, playing under [param parent] in a board of its own (which frees it
## cleanly on quit); a new game starts its own board.
static func menu_music(parent: Node) -> SoundBoard:
	var board := SoundBoard.new()
	board.name = "MenuMusic"
	board.events = AudioEvents.new(JsonData.read(AudioEvents.DATA_PATH))
	board._ended = true   # no room to look at: the board only holds the music
	parent.add_child(board)
	var player := _player(board.events, "music_menu")
	board.add_child(player)
	player.play()
	return board


## Plays the one-shot [param id] (nothing when it has no file, is on cooldown, or the game has
## ended). An event with a `delay_seconds` starts that long after the request.
func play(id: String) -> void:
	if _ended:
		return
	_request(id)


# Checks [param id] (known, off cooldown) and starts it now or after its delay. The "ended" check
# is made by the caller at request time, so a sound requested before the end still plays.
func _request(id: String) -> void:
	if id.is_empty() or not events.has(id):
		return
	var now: int = Time.get_ticks_msec()
	var cooldown: float = events.cooldown_seconds(id)
	if cooldown > 0.0 and _last_ms.has(id) and float(now - int(_last_ms[id])) < cooldown * 1000.0:
		return
	_last_ms[id] = now
	var delay: float = events.delay_seconds(id)
	if delay <= 0.0:
		_start(id)
		return
	_say("queued %s (+%.2fs)" % [id, delay])
	var wait := create_tween()   # bound to the board: dies with it
	wait.tween_interval(delay)
	wait.tween_callback(_start.bind(id))


# Builds and starts the player for [param id].
func _start(id: String) -> void:
	_say("play " + id)
	var e: Dictionary = events.event(id)
	var player := _player(events, id)
	var pitch: float = float(e.get("pitch", 1.0))
	var spread: float = float(e.get("pitch_var", 0.0))
	player.pitch_scale = pitch * (1.0 + randf_range(-spread, spread))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play(events.start_seconds(id))
	if e.has("max_seconds"):
		var cut := create_tween()
		cut.tween_interval(float(e["max_seconds"]))
		cut.tween_property(player, "volume_db", SILENT_DB, 0.15)
		cut.tween_callback(player.queue_free)


## The event ids of the loops playing now.
func playing_loops() -> Array:
	return _loops.keys()


## The music event playing now ("" before the first look or after the end).
func music_id() -> String:
	return _music_id


# Stops and frees every player as the board goes away. Known engine behaviour (2026-11-29, Godot
# 4.7.2, reproduced with a seven-line scene and no game code): an MP3 still playing when the game
# is hard-quit (--quit-after) is reported "still in use" at exit whether or not it is stopped here;
# the report is harmless and is not a leak in the game's own code.
func _exit_tree() -> void:
	for child: Node in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()
			remove_child(child)
			child.free()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0 or _ended:
		return
	_poll = POLL_SECONDS
	_look()


# Looks at the room on screen: its music, the loops it should play, paused or not.
func _look() -> void:
	var room: String = _navigator.room_id
	var is_day: bool = _sim.house.is_day
	var music: String = music_now(events, room, _anomalies)
	if room != _room or is_day != _is_day or music != _music_id:
		_room = room
		_is_day = is_day
		_set_music(music)
	var wanted: Array[String] = events.wanted_loops(_people_in(room), is_day and _window_open(room))
	for id: String in anomaly_loops_now(events, room, _anomalies):
		if not wanted.has(id):
			wanted.append(id)
	for id: String in _loops.keys():
		if not wanted.has(id):
			_stop_loop(id)
	for id: String in wanted:
		if not _loops.has(id):
			_start_loop(id)
	for players: Array in _loops.values():
		for player: AudioStreamPlayer in players:
			player.stream_paused = _sim.clock.paused
	if not _sim.clock.paused:
		_tick_periodic(events.wanted_periodic(_people_in(room)))


## The music for [param room] on screen now: the anomaly track while [param anomalies] has any
## anomaly running (overlaps: until the last ends), else the room's ([method AudioEvents.music_choice]).
static func music_now(e: AudioEvents, room: String, anomalies: AnomalySystem) -> String:
	return e.music_choice(room, 0 if anomalies == null else anomalies.active_rooms().size())


## The signature loops of the anomalies running in [param room] on screen (none without
## [param anomalies]); each plays from the firing until the anomaly is over.
static func anomaly_loops_now(e: AudioEvents, room: String, anomalies: AnomalySystem) -> Array[String]:
	var running: Array = []
	if anomalies != null:
		for id: String in anomalies.ids():
			if anomalies.is_active(id) and String(anomalies.anomaly(id).get("room", "")) == room:
				running.append(id)
	return e.anomaly_loops(running)


## The one-shot for the view's cue [param key] made in [param cue_room], or "" when
## [param room_on_screen] is another room (only the room on screen is heard).
static func cue_choice(e: AudioEvents, key: String, cue_room: String, room_on_screen: String) -> String:
	return e.cue_event(key) if cue_room == room_on_screen else ""


# Now-and-then sounds (a page turning while someone reads): each sounds after a random wait in
# its range, then waits again; one that is no longer wanted is forgotten.
func _tick_periodic(wanted: Dictionary) -> void:
	for id: String in _periodic.keys():
		if not wanted.has(id):
			_periodic.erase(id)
	for id: String in wanted:
		var every: Array = wanted[id]
		if not _periodic.has(id):
			_periodic[id] = randf_range(every[0], every[1])
			continue
		_periodic[id] = float(_periodic[id]) - POLL_SECONDS
		if float(_periodic[id]) <= 0.0:
			play(id)
			_periodic[id] = randf_range(every[0], every[1])


func _people_in(room: String) -> Array:
	var people: Array = []
	for i: int in _sim.routines.size():
		if _motion.room_of(i) != room:
			continue
		var routine: NpcRoutine = _sim.routines[i]
		people.append({"walking": _motion.is_walking(i), "stairs": _motion.on_stairs(i),
			"animation": routine.current.animation if routine.is_doing_activity() else ""})
	return people


func _window_open(room: String) -> bool:
	for object: ObjectState in _sim.house.objects.values():
		if object.room_id == room and object.kind == "window" and object.state == &"open":
			return true
	return false


func _set_music(id: String) -> void:
	var target_db: float = events.music_volume_db(id, _is_day)
	if id == _music_id and _music != null:
		create_tween().tween_property(_music, "volume_db", target_db, events.crossfade_seconds())
		return
	_fade_out(_music, events.crossfade_seconds())
	_music_id = id
	_music = null
	if not events.has(id):
		return
	_say("music " + id)
	_music = _player(events, id)
	_music.volume_db = SILENT_DB
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", target_db, events.crossfade_seconds())


func _start_loop(id: String) -> void:
	_say("loop start " + id)
	var paths: Array = events.files(id) if events.together(id) else [events.files(id).pick_random()]
	var players: Array = []
	for path: String in paths:
		var player := _player(events, id, path)
		var target_db: float = player.volume_db
		player.volume_db = SILENT_DB
		add_child(player)
		player.play()
		create_tween().tween_property(player, "volume_db", target_db, LOOP_FADE_SECONDS)
		players.append(player)
	_loops[id] = players


func _stop_loop(id: String) -> void:
	_say("loop stop " + id)
	for player: AudioStreamPlayer in _loops[id]:
		_fade_out(player, LOOP_FADE_SECONDS)
	_loops.erase(id)


func _say(text: String) -> void:
	if _log:
		print("[sound %s] %s (room %s)" % [Time.get_time_string_from_system(), text, _room])


func _fade_out(player: AudioStreamPlayer, seconds: float) -> void:
	if player == null:
		return
	var fade := create_tween()
	fade.tween_property(player, "volume_db", SILENT_DB, seconds)
	fade.tween_callback(player.queue_free)


# A player for [param id]: [param path], or one of its files at random; its bus and volume,
# looping as the event says.
static func _player(e: AudioEvents, id: String, path: String = "") -> AudioStreamPlayer:
	var settings: Dictionary = e.event(id)
	var stream: AudioStream = load(path if not path.is_empty() else String(e.files(id).pick_random()))
	if "loop" in stream:
		stream.set("loop", bool(settings.get("loop", false)))
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = StringName(settings.get("bus", "Master"))
	player.volume_db = float(settings.get("volume_db", 0.0))
	return player


func _on_object_state(object_id: String, new_state: StringName) -> void:
	var object: ObjectState = _sim.house.objects.get(object_id)
	if object != null and object.room_id == _navigator.room_id:
		play(events.object_event(object.kind, new_state))


func _on_cue(key: String, room_id: String) -> void:
	play(cue_choice(events, key, room_id, _navigator.room_id))


func _on_door_crossed(_index: int, from_room: String, to_room: String, _exit_uv: Vector2, _entry_uv: Vector2) -> void:
	if _navigator.room_id in [from_room, to_room]:
		play("sfx_door")


func _on_searched(_spot_id: String, _slots: Array[String]) -> void:
	play("sfx_search_done")


func _on_crafted(upgrade: bool) -> void:
	play("ui_craft_upgrade" if upgrade else "ui_craft")


# A family member noticed the ghost: they gasp in their own voice the moment their "?" appears
# (user, 2026-12-01: the gasp on the catch came too late). No room check: the ghost is seen only in
# the person's own room, the room on screen.
func _on_noticed(npc_id: String) -> void:
	_request(events.voice_for(npc_id))


# A family member caught the ghost: the caught sound. No room check on purpose: contact always
# happens in the ghost's room, which is the room on screen, and it fires before the respawn moves
# the ghost; testing the motion room could wrongly silence a catch in a doorway.
func _on_contact(_npc_id: String, _how: String) -> void:
	_request("sfx_caught")


# The end summary: the music and every loop fade out; the ending music plays (a loss has one, a
# win has no file and stays silent); nothing else plays after.
func _on_outcome(won: bool) -> void:
	_fade_out(_music, events.end_fade_seconds())
	_music = null
	_music_id = ""
	for id: String in _loops.keys():
		_stop_loop(id)
	_ended = true
	_request("music_endgame_win" if won else "music_endgame_lose")
