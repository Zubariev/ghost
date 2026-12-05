## Player settings (main menu, 2026-11-15): only options that really work — display mode, window
## size, and the game options (the controls help shown at the start of a game, the morale changes
## floating above people, less motion). Saved to [constant PATH] between launches.
## Sound (2026-11-29, /team-audio): a volume per group, applied to the buses of
## default_bus_layout.tres by [method apply_audio].
##
## [codeblock]
## var settings := GameSettings.load_saved()
## settings.apply_display(get_window())
## [/codeblock]
class_name GameSettings
extends RefCounted

const PATH: String = "user://settings.cfg"
## Window sizes offered in windowed mode (the game is laid out for 1280 × 720 and scales).
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

## Fullscreen instead of a window.
var fullscreen: bool = false
## Window size in windowed mode; one of WINDOW_SIZES.
var window_size: Vector2i = WINDOW_SIZES[0]
## Show the controls help for the first seconds of a game (it always shows while H is held).
var show_help_at_start: bool = true
## Show a person's morale change floating above them.
var show_morale_floats: bool = true
## "Менше руху" (sprint 002, user decision 2026-11-27): screens cut instead of sliding and glow
## instead of pulsing (the roots screen, design/ux/roots-progression.md).
var reduced_motion: bool = false
## One-time hints already shown (ids, e.g. "curse": the first curse in the bar, sprint 004 S4-03).
var hints_seen: Array[String] = []
## Volumes 0..1 (2026-11-29, /team-audio): all sound, the music, the sounds (effects and the
## interface), the atmosphere (room ambience and loops). 0 mutes.
var volume_master: float = 1.0
var volume_music: float = 0.8
var volume_sounds: float = 1.0
var volume_ambience: float = 0.8
## Each volume setting and the buses it sets.
const AUDIO_BUSES: Dictionary = {"volume_master": ["Master"], "volume_music": ["Music"], "volume_sounds": ["SFX", "UI"], "volume_ambience": ["Ambience"]}


## The settings a new player starts with.
static func defaults() -> GameSettings:
	return GameSettings.new()


## Settings from [param config]; missing or invalid values fall back to the defaults.
static func from_config(config: ConfigFile) -> GameSettings:
	var s := GameSettings.new()
	s.fullscreen = bool(config.get_value("display", "fullscreen", s.fullscreen))
	var size: Variant = config.get_value("display", "window_size", s.window_size)
	if size is Vector2i and WINDOW_SIZES.has(size):
		s.window_size = size
	s.show_help_at_start = bool(config.get_value("game", "show_help_at_start", s.show_help_at_start))
	s.show_morale_floats = bool(config.get_value("game", "show_morale_floats", s.show_morale_floats))
	s.reduced_motion = bool(config.get_value("game", "reduced_motion", s.reduced_motion))
	var seen: Variant = config.get_value("game", "hints_seen", [])
	if seen is Array:
		for id: Variant in seen:
			s.hints_seen.append(String(id))
	for key: String in AUDIO_BUSES:
		s.set(key, clampf(float(config.get_value("audio", key, s.get(key))), 0.0, 1.0))
	return s


## These settings as a config file.
func to_config() -> ConfigFile:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "window_size", window_size)
	config.set_value("game", "show_help_at_start", show_help_at_start)
	config.set_value("game", "show_morale_floats", show_morale_floats)
	config.set_value("game", "reduced_motion", reduced_motion)
	config.set_value("game", "hints_seen", hints_seen)
	for key: String in AUDIO_BUSES:
		config.set_value("audio", key, get(key))
	return config


## The saved settings, or the defaults when nothing is saved yet (or the file is unreadable).
static func load_saved(path: String = PATH) -> GameSettings:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return defaults()
	return from_config(config)


## Saves to [param path]; returns the error code (OK when saved).
func save(path: String = PATH) -> Error:
	return to_config().save(path)


## True when both hold the same values.
func equals(other: GameSettings) -> bool:
	return other != null and fullscreen == other.fullscreen and window_size == other.window_size \
		and show_help_at_start == other.show_help_at_start and show_morale_floats == other.show_morale_floats \
		and reduced_motion == other.reduced_motion and volume_master == other.volume_master \
		and volume_music == other.volume_music and volume_sounds == other.volume_sounds \
		and volume_ambience == other.volume_ambience and hints_seen == other.hints_seen


## A copy to edit without touching these settings.
func duplicate_settings() -> GameSettings:
	return from_config(to_config())


## Applies the display settings to [param window]: fullscreen, or a centred window of the size.
func apply_display(window: Window) -> void:
	if fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	window.size = window_size
	var screen: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	window.position = screen.position + (screen.size - window_size) / 2


## Sets the sound buses to these volumes (a bus missing from the layout is skipped; 0 mutes).
func apply_audio() -> void:
	for key: String in AUDIO_BUSES:
		var volume: float = float(get(key))
		for bus: String in AUDIO_BUSES[key]:
			var index: int = AudioServer.get_bus_index(bus)
			if index < 0:
				continue
			AudioServer.set_bus_mute(index, volume <= 0.001)
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
