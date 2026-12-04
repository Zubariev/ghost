## The playable game (stage 5a, Demo Specification §8.7): the house simulation, the ghost
## the player steers through walls and floors, one Hamlet-style room on screen at a time,
## and the HUD. Ghost actions go through [GhostActions]; the family reacts only through the
## simulation's own rules.
##
## Controls (user decision 3; floor keys and pause changed in stage 5e, 2026-11-15): WASD move ·
## W + Space / S + Space float up / down a floor · E act on the highlighted object · F hide /
## leave a hiding spot · Q sight zones (after the monocle is found, stage 5b) · H (hold) controls help · Esc pause ·
## 1/2/3 ×1/×2/×4.
## Stage 5d (Demo Specification §8.10): E starts harm that takes time and costs energy
## ([GhostCasting], [GhostEnergy]); floating off, hiding, changing floor or contact
## interrupts it at no cost. Energy refills by itself (faster hidden, in dark or cold rooms).
## Art test (2026-11-15): storybook rooms (assets/art/visual_style.json) get a colour-grade
## layer between the room and the HUD that follows the room's warm-to-haunted mood.
## Stage 6 (Demo Spec §10.4): a day card at each dawn, the ghost's stats ([GhostStats]) and
## the end summary with Play again (reloads this scene: a fresh run) and To title.
## Run with `--capture=<dir>` for a scripted tour that saves screenshots and quits; add
## `--art-test` to capture only the cozy and haunted living room, or `--capture-loss` to
## play three days without the ghost and capture the loss summary.
class_name HouseGame
extends Node2D

const STRINGS_PATH: String = "res://assets/i18n/strings.csv"
const LOCALE: String = "uk"
const FURNITURE_PATH: String = "res://assets/data/house/furniture.json"
const GHOST_PATH: String = "res://assets/data/ghost/ghost.json"
## Capture runs use this loot seed, so their searches find the same things every run (sprint 003).
const CAPTURE_LOOT_SEED: int = 1
const STEALTH_PATH: String = "res://assets/data/ghost/stealth.json"
const MOVEMENT_PATH: String = "res://assets/data/house/movement.json"
const ENERGY_PATH: String = "res://assets/data/ghost/energy.json"
const TITLE_SCENE: String = "res://src/game/menu/main_menu.tscn"   ## the main menu (2026-11-15)
const GRADE_SHADER_PATH: String = "res://assets/shaders/post_art_room_grade.gdshader"
## Draw order: room (0), colour grade (1), HUD (2).
const GRADE_LAYER: int = 1
const HUD_LAYER: int = 2
## Height above the floor (m) of the ghost's middle, where items are dropped on it (sprint 001).
const GHOST_DROP_HEIGHT_M: float = 0.9
## Where on the bin a dragged item is let go: this high above its floor point (metres, sprint 003).
const BIN_DROP_HEIGHT_M: float = 0.6
const KEYS: Dictionary = {
	&"ghost_left": KEY_A, &"ghost_right": KEY_D, &"ghost_up": KEY_W, &"ghost_down": KEY_S,
	&"interact": KEY_E, &"change_floor": KEY_SPACE, &"hide": KEY_F, &"sight_view": KEY_Q,
	&"pause": KEY_ESCAPE, &"journal": KEY_J, &"speed_1": KEY_1, &"speed_2": KEY_2, &"speed_3": KEY_3,
	&"help": KEY_H,
}

const MORALE_DROP_COLOR := Color("f08a78")
const MORALE_GAIN_COLOR := Color("a8e08c")

## A saved game to load when this scene starts (set by the Load screen, 2026-11-16).
static var pending_load: Dictionary = {}

var _sim: HouseSim
## The in-game pause menu (Esc).
var _pause_menu: PauseMenu
var _navigator: GhostNavigator
var _stage: RoomStage
var _tint: CanvasModulate
var _night_lights: ColorRect   # painted lights kept lit in tinted rooms at night (S3-A1)
## Colour grade for storybook rooms (full-screen, under the HUD).
var _grade_layer: CanvasLayer
## Rooms of different sizes on one zoom (user decision 2026-11-20).
var _room_view: RoomView
var _grade: ColorRect
var _hud: GameHud
var _stealth: StealthSystem
var _motion: FamilyMotion
var _energy: GhostEnergy
var _casting: GhostCasting
var _loot: GhostLoot
## Items dragged from the slot bar onto the ghost (sprint 001, phase C).
var _item_use: GhostItemUse
## The crafting tree in the back yard (sprint 001, phase D): its board, its screen, its data, and
## how long E has been held next to it (game minutes).
var _crafting: CraftingBoard
## The tree's roots (sprint 002, P3): owned nodes, and the value changes they give the ghost's
## systems (energy, inventory, stealth, speed, monocle).
var _progression: CraftingProgression
var _modifiers := GhostModifiers.new()
var _craft_screen: CraftingScreen
var _sound: SoundBoard   # music, loops and sounds of the room on screen (2026-11-29, /team-audio)
var _craft_cfg: Dictionary = {}
var _craft_hold: float = 0.0
## Timed effects on the ghost: the speed elixir (phase E), the monocle (phase G).
var _effects := GhostEffects.new()
## Spider nests (sprint 003, S3-F1): the use and its nest_used signal for the burst.
var _nest_use := NestUse.new()
## Why the last item use was refused: a strings.csv key set by the item's handler, or "".
var _refusal_key: String = ""
## The attic spider's trade (phase F) and its data (kind, reach).
var _spider: SpiderTrade
var _spider_cfg: Dictionary = {}
## Sprint 002 (P4): the spider's appetite and mood, its web attack and how it moves.
var _spider_eco: SpiderEcology
var _spider_web: SpiderWeb
var _spider_move: SpiderBehaviour
var _spider_room_id: String = "?"
var _hide_range: float = 0.16
## Grandpa's monocle (sprint 001, phase G): found on the dresser, kept in the inventory, active
## for a while when dropped on the ghost, then lost again in a random hiding spot.
var _monocle: Monocle
var _monocle_rng := RandomNumberGenerator.new()
var _ghost_speed: float = 0.5
## Ghost speed factor in a room in perfect order (1 when fully run-down).
var _ghost_slowest: float = 1.0
var _interact_range: float = 0.16
var _floor_keys: FloorInputBuffer   # Space and W/S in either order change floor (2026-12-04)
var _target: String = ""
var _key_events: Array[String] = []
var _stats := GhostStats.new()
## The ghost's recoveries after a catch (sprint 003, S3-B2).
var _respawns: GhostRespawns
## The front-yard bin's rules (loot.json "bin", sprint 003, S3-E2) and, for the monocle, until when
## (real seconds) a second drop confirms throwing it away.
var _bin_cfg: Dictionary = {}
var _monocle_confirm_until: float = 0.0
var _outcome_shown: bool = false
## Capture only: keep the day card in the next shot (the tour does not run the HUD's fade).
var _keep_day_card: bool = false


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280, 720)
	Localization.load_csv(STRINGS_PATH, LOCALE)
	UiFonts.apply()
	_setup_input()
	_sim = HouseSim.from_data_files()
	_sim.start()
	var ghost_cfg: Dictionary = JsonData.read(GHOST_PATH)
	_ghost_speed = float(ghost_cfg.get("speed", 0.5))
	_ghost_slowest = float(ghost_cfg.get("slowest_in_order", 1.0))
	_interact_range = float(ghost_cfg.get("interact_range", 0.16))
	_floor_keys = FloorInputBuffer.new(float(ghost_cfg.get("floor_key_window_s", 0.4)))
	var start_uv: Array = ghost_cfg.get("start_uv", [0.5, 0.7])
	_navigator = GhostNavigator.new(_sim.house)
	_navigator.place(String(ghost_cfg.get("start_room", "hall")), Vector2(float(start_uv[0]), float(start_uv[1])))
	_stage = RoomStage.new()
	_stage.sim = _sim
	_stage.navigator = _navigator
	var furniture_data: Dictionary = JsonData.read(FURNITURE_PATH)
	_stage.layout = RoomLayout.new(furniture_data.get("rooms", {}), _sim.house, furniture_data.get("seats", {}),
		furniture_data.get("object_seats", {}))
	add_child(_stage)
	var room_sizes: Dictionary = {}
	for room_id: String in _sim.house.rooms:
		if _sim.house.rooms[room_id].size_m != Vector2.ZERO:
			room_sizes[room_id] = _sim.house.rooms[room_id].size_m
	_room_view = RoomView.new(JsonData.read(RoomView.CONFIG_PATH), room_sizes)
	var stealth_cfg: Dictionary = JsonData.read(STEALTH_PATH)
	_hide_range = float(stealth_cfg.get("hide_range", 0.16))
	# Stage 5d: detection penalties live with the rest of the energy numbers.
	var energy_cfg: Dictionary = JsonData.read(ENERGY_PATH)
	stealth_cfg["energy_penalty"] = energy_cfg.get("detection_penalty", {})
	_energy = GhostEnergy.new(energy_cfg)
	_casting = GhostCasting.new(_sim.house, _energy)
	# a catch returns the ghost to the back yard (sprint 003, S3-B1); a new game still starts in the Hall
	var respawn_uv: Array = ghost_cfg.get("respawn_uv", start_uv)
	_stealth = StealthSystem.new(stealth_cfg, _sim.house, _sim.routines, _sim.morale, _stage.layout, _navigator,
		String(ghost_cfg.get("respawn_room", ghost_cfg.get("start_room", "hall"))), Vector2(float(respawn_uv[0]), float(respawn_uv[1])))
	_respawns = GhostRespawns.new(ghost_cfg)
	_stealth.respawns = _respawns
	_stage.stealth = _stealth
	# Stage 5c: the family walks around furniture and through doors; sight follows them.
	var movement_cfg: Dictionary = JsonData.read(MOVEMENT_PATH)
	_motion = FamilyMotion.new(_sim.routines, _sim.house, _stage.layout, RoomPaths.new(_stage.layout, movement_cfg), movement_cfg)
	_motion.stealth = _stealth
	_motion.set_glances(stealth_cfg.get("glance", {}))
	_stealth.person_source = _motion.person
	_stage.motion = _motion
	_stage.casting = _casting
	var loot_cfg: Dictionary = JsonData.read(GhostLoot.LOOT_PATH)
	_loot = GhostLoot.new(loot_cfg)
	_bin_cfg = loot_cfg.get("bin", {})
	# where items are likely (sprint 003, S3-E1; decision D4): a new seed per new game, kept by saves
	_loot.ecology = LootEcology.new(JsonData.read(LootEcology.PATH))
	_loot.ecology.run_seed = randi()
	_loot.set_places(_hiding_places())
	_item_use = GhostItemUse.new(_loot)   # effects are registered by the systems that own them
	_craft_cfg = JsonData.read(CraftingBoard.RECIPES_PATH)
	_crafting = CraftingBoard.new(_craft_cfg, _loot)
	var prog_cfg: Dictionary = JsonData.read(CraftingProgression.PROGRESSION_PATH)
	for problem: String in CraftingProgression.check(prog_cfg, _craft_cfg):
		push_error("progression.json: " + problem)
	_progression = CraftingProgression.new(prog_cfg, _crafting, _loot)
	_progression.changed.connect(func() -> void: _modifiers.set_effects(_progression.active_effects()))
	_energy.modifiers = _modifiers
	_loot.modifiers = _modifiers
	_stealth.modifiers = _modifiers
	_spider_cfg = JsonData.read(SpiderTrade.SPIDER_PATH)
	_spider = SpiderTrade.new(_spider_cfg, _loot)
	_spider_eco = SpiderEcology.new(_spider_cfg.get("ecology", {}))
	_spider_web = SpiderWeb.new(_spider_cfg.get("web", {}))
	_spider_move = SpiderBehaviour.new(_spider_cfg.get("behaviour", {}))
	_monocle_rng.randomize()
	_monocle = Monocle.new(_loot, _effects, _monocle_rng)
	_stage.loot = _loot
	_stage.spider_draw = _draw_spider
	_stage.spider_overlay = _draw_spider_web
	_spider_eco.mood_changed.connect(func(mood: int) -> void:
		_hud.add_log(tr(["LOG_SPIDER_FRIENDLY", "LOG_SPIDER_GROWN", "LOG_SPIDER_HOSTILE", "LOG_SPIDER_RECOVERING"][mood])))
	_stage.sight_config = stealth_cfg
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH)
	_stage.sight_light_config = style.get("sight_light", {})   # the monocle's light (sprint 003, S3-B3)
	_stage.nest_burst = NestBurst.new(style.get("nest_burst", {}))   # the nest's burst (sprint 003, S3-F1)
	_stage.bin_shake = BinShake.new(style.get("bin_shake", {}))   # the bin's shake on a drop (sprint 003, S3-E2)
	if OS.get_cmdline_user_args().has("--code-art"):
		style["sprites"] = {}   # comparison captures: every prop drawn in code (art Phase 3)
	_stage.visuals = PropVisuals.new(style)
	_stage.surfaces = RoomSurfaces.new(style.get("surfaces", {}))
	for routine: NpcRoutine in _sim.routines:   # painted family members (character pipeline pilot)
		var rig: CharacterRig = CharacterRig.load_for(routine.schedule.npc_id)
		if rig != null:
			_stage.rigs[routine.schedule.npc_id] = rig
	_stage.ghost_rig = CharacterRig.load_for("ghost")   # the painted ghost (Phase 3, 2026-11-21); null: code-drawn
	_stage.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR   # painted surfaces tile seamlessly; sprites stay inside 0..1
	_sim.clock.minute_advanced.connect(func(total: int) -> void:
		if not _sim.is_over():
			_stealth.on_minute(posmod(total - 1, GameClock.MINUTES_PER_DAY)))
	_tint = CanvasModulate.new()
	add_child(_tint)
	_grade_layer = CanvasLayer.new()
	_grade_layer.layer = GRADE_LAYER
	add_child(_grade_layer)
	_grade = ColorRect.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.position = Vector2.ZERO
	_grade.size = Vector2(1280, 720)
	var grade_material := ShaderMaterial.new()
	grade_material.shader = load(GRADE_SHADER_PATH)
	_grade.material = grade_material
	_grade_layer.add_child(_grade)
	_night_lights = NightLights.make_overlay(_grade.size)
	_grade_layer.add_child(_night_lights)
	_hud = GameHud.new()
	_hud.layer = HUD_LAYER
	add_child(_hud)
	_hud.setup(_sim, _navigator)
	_hud.ghost_point = func() -> Vector2: return RoomGeometry.to_display(RoomGeometry.project(_navigator.uv, GHOST_DROP_HEIGHT_M))
	_hud.set_energy(_energy)
	_hud.set_recoveries(_respawns.left(), _respawns.max_count())
	_craft_screen = CraftingScreen.new()
	add_child(_craft_screen)
	_craft_screen.closed.connect(_on_crafting_closed)
	# the roots (sprint 002, P5): a node unlocked there is logged, and the bar may have grown (G6)
	_craft_screen.node_unlocked.connect(func(id: String) -> void:
		_hud.add_log(tr("ROOTS_UNLOCKED") % tr(String(_progression.node(id).get("name", id))))
		_refresh_slots())
	_connect_events()
	_sound = SoundBoard.attach(self, _sim, _navigator, _motion, _loot, _hud, _craft_screen, _stealth)
	_update_view()
	_hud.show_day_card(_sim.clock.day_number())
	if not pending_load.is_empty():
		var state: Dictionary = pending_load
		pending_load = {}
		load_state(state)
		_hud.add_log(tr("LOG_GAME_LOADED"))
	var capture_dir: String = _capture_dir()
	if not capture_dir.is_empty():
		_run_capture(capture_dir)


func _exit_tree() -> void:
	RoomView.reset()   # the room geometry is shared (static): leave the full box for whatever runs next


func _process(delta: float) -> void:
	var minutes: float = _sim.clock.minutes_for(delta) if not _sim.is_over() else 0.0
	if _sim.advance(delta) > 0:
		_hud.refresh()
	_motion.update(minutes)
	_update_energy(minutes)
	_update_loot(minutes)
	_update_crafting_hold(minutes)
	_update_effects(minutes)
	_spider_eco.advance(minutes)
	_update_spider(delta)
	_hud.set_help_held(Input.is_action_pressed(&"help"))
	if _floor_keys.take_unanswered_floor(Time.get_ticks_msec() / 1000.0): _hud.add_log(tr("LOG_FLOOR_HOW"))   # Space, no W/S in time
	_hud.tick(delta)
	if not _sim.clock.paused and not _sim.is_over():
		var direction: Vector2 = Input.get_vector(&"ghost_left", &"ghost_right", &"ghost_up", &"ghost_down")
		if direction != Vector2.ZERO and not _stealth.hidden_in.is_empty():
			_stealth.unhide()   # floating off leaves the hiding spot
			_hud.add_log(tr("LOG_UNHIDDEN"))
		if direction != Vector2.ZERO:
			_casting.cancel()   # floating off interrupts harm
		_casting.hold(Input.is_action_pressed(&"interact"))   # hold E to act (2026-11-15)
		var room_factor: float = RoomCondition.ghost_factor(RoomCondition.run_down(_sim.house, _navigator.room_id),
			_modifiers.value("ghost.slowest_in_order", _ghost_slowest))
		# speed in metres per second: the same pace in a small room as in a big one (2026-11-20)
		var boost: float = _effects.speed_multiplier()   # the speed elixir (sprint 001); exactly 1 without it
		_navigator.move(_stage.layout.to_uv(_navigator.room_id, direction * _ghost_speed * room_factor * boost * delta))
		_stealth.observe()
	_update_view()
	_show_outcome_if_over()


## Shows the end summary once, when the scenario has ended.
func _show_outcome_if_over() -> void:
	if _sim.is_over() and not _outcome_shown:
		_outcome_shown = true
		_casting.cancel()
		_hud.show_outcome(_sim.morale.outcome == MoraleSystem.OUTCOME_WON, _key_events, _stats, _respawns)


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu.is_open() or _craft_screen.is_open():
		return   # the pause menu has the keys (it resumes the clock when it closes)
	if event.is_action_pressed(&"pause"):
		if not _sim.is_over():
			_sim.clock.paused = true
			_pause_menu.open()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact"):
		_act()
	elif event.is_action_pressed(&"journal"):
		_hud.toggle_journal(_journal_entries())
	elif event.is_action_pressed(&"hide"):
		_toggle_hide()
	elif event.is_action_pressed(&"sight_view"):
		if _monocle.is_active():   # sight zones while the monocle works (sprint 001: no longer for good)
			_stage.show_cones = not _stage.show_cones
		else:
			_hud.add_log(tr("LOG_NEED_MONOCLE"))
	elif event.is_action_pressed(&"change_floor") or event.is_action_pressed(&"ghost_up") or event.is_action_pressed(&"ghost_down"):
		# Space with W/S held, tapped just before or pressed just after (FloorInputBuffer); W/S still move (_process)
		var now: float = Time.get_ticks_msec() / 1000.0
		var direction: int = _floor_keys.press_floor(now, Input.is_action_pressed(&"ghost_up"), Input.is_action_pressed(&"ghost_down")) \
			if event.is_action_pressed(&"change_floor") else _floor_keys.press_direction(now, 1 if event.is_action_pressed(&"ghost_up") else -1)
		if direction != 0:
			_casting.cancel()
			if _navigator.change_floor(direction):
				_hud.add_log(tr("LOG_FLOOR_UP") if direction > 0 else tr("LOG_FLOOR_DOWN"))
			else:
				_hud.add_log(tr("LOG_NO_FLOOR"))
	else:
		for i: int in 3:
			if event.is_action_pressed(StringName("speed_%d" % (i + 1))):
				_sim.clock.set_speed_index(i)
	_hud.refresh()


func _setup_input() -> void:
	for action: StringName in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = KEYS[action]   # physical keys: works on Ukrainian layouts
		InputMap.action_add_event(action, key)


## Picks the nearest object with a ghost action in this room, highlights it and sets the
## prompt; sets the room's light tint.
func _update_view() -> void:
	var room_id: String = _navigator.room_id
	_room_view.apply(room_id, _stage)
	var best: String = ""
	var best_distance: float = _interact_range
	for piece: Dictionary in _stage.layout.pieces(room_id):
		var object_id: String = String(piece.get("object", ""))
		var at := Vector2(float(piece["u"]), float(piece["v"]))
		var distance: float = _stage.layout.distance(room_id, _navigator.uv, at)
		if String(piece.get("kind", "")) == _tree_kind() and _stealth.hidden_in.is_empty() \
				and distance <= maxf(best_distance, float(piece.get("reach_m", 0.0))):
			best = "craft"   # the crafting tree (sprint 001): hold E to look into the hollow
			best_distance = distance
			continue
		if String(piece.get("kind", "")) == String(_spider_cfg.get("kind", "spider")) and _stealth.hidden_in.is_empty() \
				and distance <= maxf(best_distance, float(_spider_cfg.get("reach_m", 0.0))):
			best = "spider"   # the attic spider (sprint 001): E trades flies for a nest
			best_distance = distance
			continue
		if piece.has("pickup") and not _monocle.found and distance <= best_distance:
			best = "pickup:" + String(piece["pickup"])
			best_distance = distance
			continue
		if object_id.is_empty() or _sim.house.objects[object_id].ghost.is_empty():
			continue
		if distance <= best_distance:
			best = object_id
			best_distance = distance
	_target = best
	_stage.target_object = best.trim_prefix("pickup:")
	_stage.monocle_taken = _monocle.found
	var hide_spot: String = _nearest_hiding_spot()
	if not _stealth.hidden_in.is_empty():
		var hidden_uv := Vector2(0.5, 0.5)
		for spot: Dictionary in _stage.layout.hiding_spots(room_id):
			if String(spot["id"]) == _stealth.hidden_in:
				hidden_uv = spot["uv"]
		if _loot.is_open():
			_hud.set_prompt("", Vector2.ZERO, false)
		else:
			_hud.set_prompt(tr("GHOST_SEARCH"), RoomGeometry.to_display(RoomGeometry.to_screen(hidden_uv) - Vector2(0, 150)), true)
	elif best.is_empty() and not hide_spot.is_empty() and _stealth.hidden_in.is_empty():
		var spot_uv := Vector2(0.5, 0.5)
		for spot: Dictionary in _stage.layout.hiding_spots(room_id):
			if String(spot["id"]) == hide_spot:
				spot_uv = spot["uv"]
		_hud.set_prompt(tr("GHOST_HIDE"), RoomGeometry.to_display(RoomGeometry.to_screen(spot_uv) - Vector2(0, 150)), true)
	elif best == "craft":
		var tree_uv: Vector2 = _stage.layout.kind_uv(room_id, _tree_kind())
		_hud.set_prompt(tr("CRAFT_OPEN"), RoomGeometry.to_display(RoomGeometry.to_screen(tree_uv) - Vector2(0, 150)), true)
	elif best == "spider":
		var spider_uv: Vector2 = _stage.layout.kind_uv(room_id, String(_spider_cfg.get("kind", "spider")))
		# under the hanging spider, above the floor (2026-11-26 capture: higher was off the top)
		var at_spider: Vector2 = RoomGeometry.to_display(RoomGeometry.to_screen(spider_uv) - Vector2(0, 40))
		if not _spider_eco.accepts_food():   # sprint 002: overfed, it will not trade
			_hud.set_prompt(tr("SPIDER_HOSTILE_PROMPT" if _spider_eco.mood == SpiderEcology.Mood.HOSTILE else "SPIDER_RECOVERING_PROMPT"), at_spider, false)
		elif _spider.can_trade():
			_hud.set_prompt(tr("SPIDER_TRADE_GROWN" if _spider_eco.mood == SpiderEcology.Mood.GROWN else "SPIDER_TRADE") % _loot.count("fly"), at_spider, true)
		else:
			_hud.set_prompt(tr("SPIDER_NEEDS") % [_spider.missing(), _loot.count("fly")], at_spider, false)
	elif best.begins_with("pickup:"):
		var pickup_uv: Vector2 = _stage.layout.kind_uv(room_id, "dresser")
		_hud.set_prompt(tr("GHOST_TAKE_MONOCLE"), RoomGeometry.to_display(RoomGeometry.to_screen(pickup_uv) - Vector2(0, 150)), true)
	elif best.is_empty():
		_hud.set_prompt("", Vector2.ZERO, false)
	else:
		var obj: ObjectState = _sim.house.objects[best]
		var at_screen: Vector2 = RoomGeometry.to_display(RoomGeometry.to_screen(_stage.layout.object_uv(room_id, best)) - Vector2(0, 150))
		var action: String = tr(String(obj.ghost.get("prompt", "")))
		var key: String = GhostEnergy.action_key(obj)
		var cost: int = roundi(_energy.action_cost(key))
		if _casting.object_id == best:
			_hud.set_prompt(tr("GHOST_ACTING") % action, at_screen - Vector2(0, 40), true)
		elif not GhostActions.can_act(_sim.house, best):
			_hud.set_prompt(tr("GHOST_ALREADY_DONE") % obj.display_name, at_screen, false)
		elif not _energy.can_afford(key):
			_hud.set_prompt(tr("GHOST_NO_ENERGY") % [action, cost], at_screen, false)
		else:
			_hud.set_prompt(tr("GHOST_COST") % [action, cost], at_screen, true)
	var room: RoomState = _sim.house.rooms[room_id]
	var lights: Array = _stage.night_lights(room_id)   # lit windows and lanterns stay lit at night (S3-A1)
	_grade.visible = _stage.is_storybook()
	if _grade.visible:
		# The grade carries the light in storybook rooms; the old whole-room tint stays neutral.
		_tint.color = Color.WHITE
		var grade_material: ShaderMaterial = _grade.material
		grade_material.set_shader_parameter(&"warmth", _stage.shown_warmth())
		grade_material.set_shader_parameter(&"night", _stage.shown_night())
		NightLights.apply(grade_material, lights, _stage.shown_night(), _grade.size)
	else:
		_set_placeholder_tint(room)
	NightLights.update_overlay(_night_lights, lights, _grade.visible, _stage.shown_night(), _tint.color)
	_hud.refresh()


## The original whole-room light tint (rooms not yet in the storybook style).
func _set_placeholder_tint(room: RoomState) -> void:
	match room.light:
		RoomState.Light.DARK:
			_tint.color = Palette.TINT_DARK
		RoomState.Light.DIM:
			_tint.color = Palette.TINT_DIM
		_:
			_tint.color = Palette.TINT_BRIGHT_DAY if _sim.house.is_day else Palette.TINT_BRIGHT_NIGHT


## The hiding spot within reach of the ghost in its room, or "".
func _nearest_hiding_spot() -> String:
	var best: String = ""
	var best_distance: float = _hide_range
	for spot: Dictionary in _stage.layout.hiding_spots(_navigator.room_id):
		var distance: float = _stage.layout.distance(_navigator.room_id, _navigator.uv, spot["uv"])
		if distance <= best_distance:
			best = String(spot["id"])
			best_distance = distance
	return best


func _toggle_hide() -> void:
	if _sim.is_over():
		return
	if not _stealth.hidden_in.is_empty():
		_stealth.unhide()
		_hud.add_log(tr("LOG_UNHIDDEN"))
		return
	var spot: String = _nearest_hiding_spot()
	if spot.is_empty():
		return
	_casting.cancel()   # hiding interrupts harm
	if _stealth.hide(spot):
		_hud.add_log(tr("LOG_HIDDEN"))


func _act() -> void:
	if _sim.is_over():
		return
	if not _stealth.hidden_in.is_empty():
		if _loot.is_open() and _loot.open_spot() == _stealth.hidden_in:
			# E again closes the searched spot's grid (user decision 2026-11-15); the ghost stays
			# hidden, and the next hold of E searches again.
			_loot.close()
			_hud.hide_loot_grid()
			return
		_loot.start_search(_stealth.hidden_in)   # hold E while hidden: search the spot
		return
	if _target == "spider":
		_trade_with_spider()
		return
	if _target.is_empty() or _target == "craft":
		return   # the tree opens by holding E (_update_crafting_hold)
	if _target.begins_with("pickup:"):
		if _monocle.take_from_dresser():
			_hud.show_discovery(tr("MONOCLE_FOUND_TITLE"), tr("MONOCLE_FOUND_TEXT"),
				[tr("MONOCLE_HINT_BEFORE"), tr("MONOCLE_HINT_STRUCK"), tr("MONOCLE_HINT_AFTER")])
			_hud.add_log(tr("LOG_MONOCLE"))
		else:
			_hud.flash_slots_full()
			_hud.add_log(tr("LOG_MONOCLE_NO_ROOM"))
		_update_view()
		return
	if _casting.object_id == _target:
		return   # already at it
	_casting.cancel()
	var key: String = GhostEnergy.action_key(_sim.house.objects[_target])
	if _casting.start(_target) == GhostCasting.NOT_ENOUGH_ENERGY:
		_hud.flash_not_enough_energy()
		_hud.add_log(tr("LOG_NO_ENERGY") % [roundi(_energy.action_cost(key)), floori(_energy.value)])


## Searching hiding spots (2026-11-15): runs while E is held; leaving or losing the spot
## closes it.
func _update_loot(minutes: float) -> void:
	if _stealth.hidden_in.is_empty() or (_loot.is_open() and _loot.open_spot() != _stealth.hidden_in):
		if _loot.is_open() or _loot.is_searching():
			_loot.close()
			_hud.hide_loot_grid()
		return
	_loot.hold(Input.is_action_pressed(&"interact"))
	_loot.update(minutes, _sim.clock.total_minutes)


func _show_loot_grid(spot_id: String, slots: Array[String]) -> void:
	var icons: Dictionary = {}
	var names: Dictionary = {}
	for item: String in slots:
		if not item.is_empty():
			icons[item] = _loot.icon(item)
			names[item] = tr(_loot.name_key(item))
	var spot_uv := Vector2(0.5, 0.5)
	for spot: Dictionary in _stage.layout.hiding_spots(_navigator.room_id):
		if String(spot["id"]) == spot_id:
			spot_uv = spot["uv"]
	_hud.show_loot_grid(slots, RoomGeometry.to_display(RoomGeometry.to_screen(spot_uv) - Vector2(0, 90)), icons, names)


func _take_loot(slot: int) -> void:
	if not _loot.can_take(slot):
		if _loot.is_open() and slot >= 0 and slot < _loot.grid().size() and not _loot.grid()[slot].is_empty():
			_hud.flash_slots_full()
			_hud.add_log(tr("LOG_SLOTS_FULL"))
		return
	var item: String = _loot.take(slot, _sim.clock.total_minutes)
	if item.is_empty():
		return
	_hud.update_loot_grid(_loot.grid())
	_hud.add_log(tr("LOG_FOUND") % tr(_loot.name_key(item)))
	_refresh_slots()
	if _loot.kind_of(item) == "map":
		_hud.show_map(true)
	if _loot.kind_of(item) == "lore" or _loot.kind_of(item) == "map":
		_hud.show_note(tr(_loot.name_key(item)), tr(_loot.text_key(item)))


## The HUD slot bar from the inventory (materials only, in the order first taken).
## E at the attic spider: six flies for a nest, or what is still missing.
func _trade_with_spider() -> void:
	if not _spider_eco.accepts_food():
		_hud.add_log(tr("SPIDER_REFUSES"))
	elif _spider.trade():
		_hud.add_log(tr("SPIDER_TRADED"))
		_spider_eco.feed(int(_spider.price().get("fly", 0)))   # sprint 002: the trade is the feeding (D4)
		_spider_move.feed()
	elif _spider.missing() > 0:
		_hud.add_log(tr("SPIDER_NEEDS") % [_spider.missing(), _loot.count("fly")])
	else:
		_hud.flash_slots_full()
		_hud.add_log(tr("SPIDER_NO_ROOM"))
	_update_view()


## The attic spider each frame (sprint 002, P4): how it moves (real seconds), and the hostile
## spider's web while the clock runs — only at a ghost in the attic and not hidden. A hit drains a
## share of the energy maximum once per web.
func _update_spider(delta: float) -> void:
	var spider_room: String = _spider_room()
	var exposed: bool = _navigator.room_id == spider_room and _stealth.hidden_in.is_empty()
	var size_m: Vector2 = _sim.house.rooms[spider_room].size_m if not spider_room.is_empty() else Vector2.ONE
	var spider_m: Vector2 = _stage.layout.kind_uv(spider_room, _spider_kind()) * size_m if not spider_room.is_empty() else Vector2.ZERO
	var ghost_m: Vector2 = _navigator.uv * size_m
	var running: bool = not _sim.clock.paused and not _sim.is_over()
	if running and not spider_room.is_empty():
		var hostile: bool = _spider_eco.mood == SpiderEcology.Mood.HOSTILE
		if _spider_web.update(delta, hostile, exposed, ghost_m, spider_m, _sim.clock.day_number()):
			var lost: float = _energy.drain(_spider_web.damage_for(_energy.max_value()), "web")
			_hud.add_log(tr("SPIDER_WEB_HIT") % roundi(lost))
	if not _sim.clock.paused:
		_spider_move.update(delta, ghost_m.distance_to(spider_m) if exposed else INF,
			_spider_eco.mood == SpiderEcology.Mood.HOSTILE, _spider_web.phase == SpiderWeb.Phase.TELEGRAPH)


func _spider_kind() -> String:
	return String(_spider_cfg.get("kind", "spider"))


## The bin's screen point while the ghost is in its room and within its reach, else (-1, -1)
## (sprint 003, S3-E2).
func _bin_point() -> Vector2:
	var room: String = _navigator.room_id
	var uv: Vector2 = _stage.layout.kind_uv(room, String(_bin_cfg.get("kind", "trash_bin")))
	if uv.x < 0.0:
		return Vector2(-1, -1)
	var size: Vector2 = _sim.house.rooms[room].size_m
	if (uv * size).distance_to(_navigator.uv * size) > float(_bin_cfg.get("reach_m", 1.6)):
		return Vector2(-1, -1)
	return RoomGeometry.to_display(RoomGeometry.project(uv, BIN_DROP_HEIGHT_M))


## The trash bin's floor point in the room shown (for its floating text), or (-1, -1).
func _bin_uv() -> Vector2:
	return _stage.layout.kind_uv(_navigator.room_id, String(_bin_cfg.get("kind", "trash_bin")))


## Units dropped on the bin are thrown away for good (any item, any number). The monocle, being
## the only one, goes only when dropped in again within the confirm time.
func _discard_dropped(item_id: String, count: int) -> void:
	if _sim.is_over() or _bin_point().x < 0.0:
		return
	var gone: int = 0
	if item_id == Monocle.ITEM:
		var now: float = Time.get_ticks_msec() / 1000.0
		if now > _monocle_confirm_until:
			_monocle_confirm_until = now + float(_bin_cfg.get("confirm_seconds", 8))
			_hud.add_log(tr("LOG_BIN_MONOCLE_CONFIRM"))
			return
		_monocle_confirm_until = 0.0
		gone = 1 if _monocle.discard() else 0
	else:
		gone = _loot.discard(item_id, count)
	if gone > 0:
		_stats.record_discard(gone)
		_hud.add_log(tr("LOG_DISCARDED") % [tr(_loot.name_key(item_id)), gone])
		_stage.bin_shake.start(_stage.reduced_motion)   # the bin rocks and "−n item" floats over it (S3-E2)
		_stage.float_at(_bin_uv(), tr("FLOAT_DISCARDED") % [gone, tr(_loot.name_key(item_id))], Color(0.93, 0.9, 0.84))


## The end summary's "Грати знову": a new game in a fresh scene (sprint 003, S3-G1).
func _restart() -> void:
	get_tree().reload_current_scene()


## The end summary's "На головну": back to the main menu; this scene and everything in it is freed.
func _go_to_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)


## Every hiding spot's place: spot id -> {room, kind} (the item ecology, sprint 003).
func _hiding_places() -> Dictionary:
	var places: Dictionary = {}
	for room_id: String in _sim.house.rooms:
		for piece: Dictionary in _stage.layout.pieces(room_id):
			if piece.has("hide_id"):
				places[String(piece["hide_id"])] = {"room": room_id, "kind": String(piece["kind"])}
	return places


## The room the spider lives in (the one whose furniture has the spider piece), or ""; found once.
func _spider_room() -> String:
	if _spider_room_id == "?":
		_spider_room_id = _find_spider_room()
	return _spider_room_id


func _find_spider_room() -> String:
	for room_id: String in _sim.house.rooms:
		for piece: Dictionary in _stage.layout.pieces(room_id):
			if String(piece["kind"]) == _spider_kind():
				return room_id
	return ""


## Draws the spider (the room stage calls this for the spider piece).
func _draw_spider(canvas: CanvasItem, foot: Vector2, depth: float, highlighted: bool) -> void:
	var pose: Dictionary = SpiderPose.compute(_spider_move.anim(), _stage.elapsed(), _spider_eco.size(), _spider_move.drop,
		float(_spider_cfg.get("behaviour", {}).get("drop_px", 0.0)))
	SpiderArt.draw(canvas, foot, depth, pose, _spider_eco.size(), _spider_eco.mood == SpiderEcology.Mood.HOSTILE, highlighted)


## Draws the web's wind-up mark or the web in flight, over everything, in the spider's room.
func _draw_spider_web(canvas: CanvasItem) -> void:
	var room: String = _spider_room()
	if _navigator.room_id != room or _spider_web.phase == SpiderWeb.Phase.READY:
		return
	var size_m: Vector2 = _sim.house.rooms[room].size_m
	var spider_uv: Vector2 = _stage.layout.kind_uv(room, _spider_kind())
	var target_uv: Vector2 = _spider_web.target / size_m
	var pose: Dictionary = SpiderPose.compute(_spider_move.anim(), _stage.elapsed(), _spider_eco.size(), _spider_move.drop,
		float(_spider_cfg.get("behaviour", {}).get("drop_px", 0.0)))
	var mouth: Vector2 = RoomGeometry.to_screen(spider_uv) + Vector2(pose["mouth"]) * RoomGeometry.scale_at(spider_uv.y)
	SpiderArt.draw_web(canvas, _spider_web.phase, mouth, RoomGeometry.to_screen(target_uv), RoomGeometry.scale_at(target_uv.y),
		_spider_web.flight_progress(), _stage.elapsed())


## Runs the ghost's timed effects on with game time and shows them under the energy bar.
func _update_effects(minutes: float) -> void:
	_effects.update(minutes)
	var lines: Array[String] = []
	for id: String in _effects.active():
		lines.append(tr("EFFECT_" + id) % ceili(_effects.remaining(id)))
	_hud.set_effects(lines)


func _tree_kind() -> String:
	return String(_craft_cfg.get("tree", {}).get("kind", "crafting_tree"))


## Holding E next to the crafting tree for the data's open_minutes opens the hollow (sprint 001,
## phase D; the same hold-E convention as searching). Letting go starts again.
func _update_crafting_hold(minutes: float) -> void:
	var holding: bool = _target == "craft" and Input.is_action_pressed(&"interact") and not _sim.clock.paused \
		and not _sim.is_over() and not _craft_screen.is_open()
	_craft_hold = _craft_hold + minutes if holding else 0.0
	var need: float = maxf(0.01, float(_craft_cfg.get("tree", {}).get("open_minutes", 2)))
	_stage.craft_progress = clampf(_craft_hold / need, 0.0, 1.0) if holding else 0.0
	_stage.craft_uv = _stage.layout.kind_uv(_navigator.room_id, _tree_kind())
	if holding and _craft_hold >= need:
		open_crafting()


## Opens the tree's hollow (pauses the clock, like the pause menu).
func open_crafting() -> void:
	_craft_hold = 0.0
	_stage.craft_progress = 0.0
	_casting.cancel()
	_sim.clock.paused = true
	_hud.set_prompt("", Vector2.ZERO, false)
	_craft_screen.open(_crafting, _loot, _progression)


func _on_crafting_closed(all_returned: bool) -> void:
	if not _pause_menu.is_open():
		_sim.clock.paused = false
	if not all_returned:
		_hud.add_log(tr("CRAFT_LEFT_ON_BOARD"))


## One unit of [param item_id] dropped on the ghost: used when its effect works, else it stays.
func _use_item(item_id: String) -> void:
	if _sim.is_over():
		return
	_refusal_key = ""
	if _item_use.use(item_id):
		_hud.add_log(tr("LOG_ITEM_USED") % tr(_loot.name_key(item_id)))
	else:
		_hud.add_log(tr(_refusal_key if not _refusal_key.is_empty() else "LOG_CANNOT_USE"))


## A nest dirtied the room (sprint 003, S3-F1): the burst and its floating text, where the ghost is.
func _on_nest_used(_room_id: String, at: Vector2) -> void:
	_stage.start_nest_burst(at)
	_stage.float_at(at, tr("FLOAT_NEST_WEBS"), Color(0.93, 0.9, 0.84))


func _refresh_slots() -> void:
	var entries: Array = []
	for id: String in _loot.slot_items():
		entries.append([_loot.icon(id), _loot.count(id), tr(_loot.name_key(id)), id])
	_hud.set_slots(_loot.slot_count(), entries)


func _journal_entries() -> Array[String]:
	var entries: Array[String] = []
	for item: String in _loot.lore_found:
		entries.append("%s\n%s" % [tr(_loot.name_key(item)), tr(_loot.text_key(item))])
	return entries


## Energy refills (stage 5d): faster hidden, in a dark or cold room; not while acting. The
## running action moves on by the same game minutes.
func _update_energy(minutes: float) -> void:
	_energy.room_id = _navigator.room_id   # room bonds (sprint 002) apply where the ghost is
	if minutes <= 0.0:
		return
	var room: RoomState = _sim.house.rooms[_navigator.room_id]
	_energy.regenerate(minutes, not _stealth.hidden_in.is_empty(), room.light == RoomState.Light.DARK,
		room.temperature == RoomState.Temperature.COLD, _casting.is_casting())
	_casting.update(minutes)


func _connect_events() -> void:
	var names: Dictionary[String, String] = {}
	for routine: NpcRoutine in _sim.routines:
		var who: String = routine.schedule.display_name
		names[routine.schedule.npc_id] = who
	# HUD decision 2026-11-15: no event log; a person's morale change floats above them for a
	# moment (their "!" / "?" markers already show noticing and searching).
	# Player settings (main menu): the floating morale texts and the controls help at the start.
	# Captures always use the defaults.
	var settings: GameSettings = GameSettings.load_saved() if _capture_dir().is_empty() else GameSettings.defaults()
	_apply_game_settings(settings)
	if not settings.show_help_at_start:
		_hud.skip_help_at_start()
	_pause_menu = PauseMenu.new()
	add_child(_pause_menu)
	_pause_menu.resumed.connect(func() -> void:
		_sim.clock.paused = false
		_hud.refresh())
	_pause_menu.settings_applied.connect(_apply_game_settings)
	_sim.morale.morale_changed.connect(func(npc: String, _value: int, delta: int, reason: String) -> void:
		if delta != 0 and reason != "set":
			_stage.float_text(npc, _morale_float(delta, reason), MORALE_DROP_COLOR if delta < 0 else MORALE_GAIN_COLOR))
	_stealth.contact.connect(func(npc: String, how: String) -> void: _key_event(tr("LOG_CONTACT_" + how) % names[npc]))
	_sim.morale.npc_broke.connect(func(npc: String) -> void: _key_event(tr("LOG_BROKEN") % names[npc]))
	_sim.morale.npc_recovered.connect(func(npc: String) -> void: _key_event(tr("LOG_RECOVERED") % names[npc]))
	# Stage 5d: energy
	_stealth.ghost_energy_penalty.connect(func(zone: String, amount: int) -> void:
		var lost: float = _energy.drain(float(amount), zone)   # amount after owned nodes (sprint 002)
		if lost > 0.0:
			_hud.add_log(tr("LOG_ENERGY_LOST") % roundi(lost)))
	_stealth.contact.connect(func(_npc: String, _how: String) -> void: _casting.cancel())
	_stealth.ghost_returned.connect(func() -> void:
		_casting.cancel()
		_hud.set_recoveries(_respawns.left(), _respawns.max_count())
		_hud.add_log(tr("LOG_RESPAWNED") % _respawns.left()))
	# the catch after the last recovery ends the game (sprint 003, S3-B2; decision D1)
	_stealth.respawns_exhausted.connect(func() -> void:
		_casting.cancel()
		_sim.morale.lose(MoraleSystem.LOSS_CAUGHT)
		_hud.set_recoveries(0, _respawns.max_count()))
	_energy.low_warning.connect(func() -> void: _hud.add_log(tr("LOG_LOW_ENERGY")))
	# Loot (2026-11-15)
	_loot.searched.connect(_show_loot_grid)
	_hud.slot_clicked.connect(_take_loot)
	# Items (sprint 001, phase C): the bar follows the inventory; drops on the ghost use one unit
	_loot.inventory_changed.connect(_refresh_slots)
	_hud.item_dropped_on_ghost.connect(_use_item)
	_hud.items_dropped_on_bin.connect(_discard_dropped)   # the front-yard bin (sprint 003, S3-E2)
	_hud.bin_point = _bin_point
	# Elixirs (sprint 001, phase E): values from the item's "use" data in loot.json
	_item_use.register("restore_energy", func(_item: String, params: Dictionary) -> bool:
		return _energy.restore(float(params.get("amount", 0.0))))
	_item_use.register("speed_boost", func(_item: String, params: Dictionary) -> bool:
		_effects.start("speed", float(params.get("minutes", 0.0)), {"multiplier": float(params.get("multiplier", 1.0))})
		return _effects.is_active("speed"))
	_effects.ended.connect(func(effect_id: String) -> void: _hud.add_log(tr("LOG_EFFECT_ENDED_" + effect_id)))
	# The monocle (sprint 001, phase G): dropped on the ghost it works for a while; sight zones on
	_item_use.register("monocle", func(_item: String, params: Dictionary) -> bool:
		var timed: Dictionary = params.duplicate()   # Grandpa's habit (sprint 002, node G7) lengthens it
		timed["minutes"] = _modifiers.value("monocle.minutes", float(params.get("minutes", 0.0)))
		var ok: bool = _monocle.activate(timed)
		if ok:
			_stage.show_cones = true
		return ok)
	_effects.ended.connect(func(effect_id: String) -> void:
		if effect_id == Monocle.EFFECT:
			_stage.show_cones = false)
	_monocle.hidden_again.connect(func(_spot: String) -> void: _hud.add_log(tr("LOG_MONOCLE_LOST")))
	# Spider nests (sprint 001, phase F): dropped on the ghost, the room it is in turns dirty again
	# The burst (sprint 003, S3-F1) plays only when the room really turned dirty (NestUse.nest_used);
	# a refused use says why (already dirty, outdoors).
	_item_use.register("dirty_room", func(_item: String, _params: Dictionary) -> bool:
		var refusal: String = NestUse.refusal_key(_sim.house, _navigator.room_id)
		var ok: bool = _nest_use.use(_sim.house, _navigator.room_id, _navigator.uv)
		if ok:
			_hud.add_log(tr("LOG_NEST_PLACED") % _sim.house.rooms[_navigator.room_id].display_name)
		else:
			_refusal_key = refusal
		return ok)
	_nest_use.nest_used.connect(_on_nest_used)
	_casting.completed.connect(func(object_id: String) -> void:
		var obj: ObjectState = _sim.house.objects[object_id]
		var what: String = tr("ACT_" + GhostEnergy.action_key(obj))
		_hud.add_log(tr("LOG_GHOST_ACTED") % [what, _sim.house.rooms[obj.room_id].display_name]))
	_casting.cancelled.connect(func(_object_id: String) -> void: _hud.add_log(tr("LOG_ACT_CANCELLED")))
	# Stage 6: the ghost's stats for the end summary, the day card, the summary's buttons
	_casting.completed.connect(func(object_id: String) -> void:
		_stats.record_action(GhostEnergy.action_key(_sim.house.objects[object_id])))
	_energy.lost.connect(_stats.record_energy)
	_stealth.noticed.connect(func(_npc: String) -> void: _stats.record_noticed())
	_stealth.contact.connect(func(_npc: String, _how: String) -> void: _stats.record_caught())
	# The painted ghost flinches when caught or glimpsed (visual only, 2026-11-21)
	_stealth.contact.connect(func(_npc: String, _how: String) -> void: _stage.ghost_startle(true))
	_stealth.noticed.connect(func(_npc: String) -> void: _stage.ghost_startle(false))
	_loot.taken.connect(func(item_id: String) -> void: _stats.record_find(_loot.kind_of(item_id)))
	_sim.clock.phase_changed.connect(func(is_day: bool) -> void:
		if is_day and not _sim.is_over():
			_hud.show_day_card(_sim.clock.day_number())
			_autosave())
	_pause_menu.save_requested.connect(func() -> void:
		_pause_menu.show_saved(not SaveStore.new().save(save_state(), save_meta()).is_empty()))
	_hud.restart_requested.connect(_restart)
	_hud.title_requested.connect(_go_to_title)
	_casting.failed.connect(func(_object_id: String, why: String) -> void:
		if why == GhostCasting.NOT_ENOUGH_ENERGY:
			_hud.flash_not_enough_energy()
			_hud.add_log(tr("LOG_ACT_FAILED_ENERGY")))


## "−3 cold" / "+5 good meal": the change and its reason, when the reason has a text.
func _morale_float(delta: int, reason: String) -> String:
	var number: String = ("−%d" if delta < 0 else "+%d") % absi(delta)
	var key: String = "REASON_" + reason
	var why: String = tr(key)
	return number if why == key else "%s %s" % [number, why]


## The player settings that act inside a game (the floating morale texts); display settings are
## applied by the settings screen itself.
func _apply_game_settings(settings: GameSettings) -> void:
	_craft_screen.reduced_motion = settings.reduced_motion   # the roots screen (sprint 002, P5)
	_hud.reduced_motion = settings.reduced_motion   # the minimap marker (sprint 003, S3-C1)
	_stage.reduced_motion = settings.reduced_motion   # the nest burst (sprint 003, S3-F1)
	settings.apply_audio()   # the volumes (2026-11-29)
	_hud.set_float_source(_stage.visible_floats if settings.show_morale_floats else Callable())


# --- Save games (2026-11-16) -------------------------------------------------------------

## The whole game's exact state: the simulation, the ghost (place, energy, finds, stats), the
## family's movement and the stealth incidents, and the game's own flags. A harm action under
## way and an open search grid are not kept (the ghost starts them again).
func save_state() -> Dictionary:
	return {"sim": _sim.save_state(), "ghost": _navigator.save_state(), "energy": _energy.save_state(),
		"loot": _loot.save_state(), "stats": _stats.save_state(), "stealth": _stealth.save_state(),
		"motion": _motion.save_state(), "game": {"monocle": _monocle.found, "monocle_state": _monocle.save_state(), "monocle_rng": _monocle_rng.state,
			"key_events": _key_events.duplicate()},
		"crafting": _crafting.save_state(), "progression": _progression.save_state(), "effects": _effects.save_state(),
		"spider": _spider_eco.save_state(), "respawns": _respawns.save_state()}


## How the save shows in the list: day, time, the ghost's room, the family's resolve.
func save_meta() -> Dictionary:
	return {"day": _sim.clock.day_number(), "time": GameClock.format_time(_sim.clock.minute_of_day()),
		"room": _sim.house.rooms[_navigator.room_id].display_name, "resolve": roundi(_sim.morale.family_average())}


## Puts [method save_state]'s data into this freshly started game and redraws the view.
func load_state(data: Dictionary) -> void:
	_casting.cancel()
	_stage.nest_burst.stop()   # never saved: a load does not replay it (sprint 003, S3-F1)
	_sim.load_state(data["sim"])
	_navigator.load_state(data["ghost"])
	# the tree and its roots first: owned nodes change the energy maximum and the inventory's slots
	if data.has("crafting"):   # saves from before sprint 001 have no crafting tree
		_crafting.load_state(data["crafting"])
	_progression.load_state(data.get("progression", {}))   # none before sprint 002
	_energy.load_state(data["energy"])
	_loot.load_state(data["loot"])
	_stats.load_state(data["stats"])
	_stealth.load_state(data["stealth"])
	_motion.load_state(data["motion"])
	var game: Dictionary = data["game"]
	if game.has("monocle_state"):
		_monocle.load_state(game["monocle_state"])
		_monocle_rng.state = int(game.get("monocle_rng", _monocle_rng.state))   # the same spot after a load
	elif bool(game.get("monocle", false)):
		# a save from before sprint 001 had the monocle for good: it comes back as an item
		_monocle.load_state({"found": true})
		if _loot.count(Monocle.ITEM) == 0:
			_loot.add(Monocle.ITEM, 1)
	_key_events.assign(game["key_events"])
	_effects.load_state(data.get("effects", {}))
	_spider_eco.load_state(data.get("spider", {}))   # none before sprint 002: a friendly, hungry spider
	_respawns.load_state(data.get("respawns", {}))   # none before sprint 003: every recovery left
	_hud.set_recoveries(_respawns.left(), _respawns.max_count())
	_hud.hide_loot_grid()
	_hud.hide_day_card()
	_hud.show_map(_loot.has_map())
	_refresh_slots()
	_stage.settle_mood()
	_hud.refresh()
	_update_view()


## The dawn autosave (one, replaced each day). Not in captures.
func _autosave() -> void:
	if _capture_dir().is_empty():
		SaveStore.new().save(save_state(), save_meta(), true)


func _key_event(text: String) -> void:
	_key_events.append("%s %s  %s" % [tr("DAY_N") % _sim.clock.day_number(), GameClock.format_time(_sim.clock.minute_of_day()), text])
	_hud.add_log(text)


# --- Scripted capture (verification only) ---------------------------------------

func _capture_dir() -> String:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--capture="):
			return arg.trim_prefix("--capture=")
	return ""


func _run_capture(dir: String) -> void:
	_loot.ecology.run_seed = CAPTURE_LOOT_SEED   # the same finds in every capture run (sprint 003, S3-E1)
	set_process(false)
	DirAccess.make_dir_recursive_absolute(dir)
	_hud.hide_day_card()
	if OS.get_cmdline_user_args().has("--capture-loss"):
		await _run_loss_capture(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--hud-test"):
		await _run_hud_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=ghost"):
		await _run_ghost_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=daughter"):
		await _run_daughter_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=son"):
		await _run_son_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=grandpa"):
		await _run_grandpa_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=mother"):
		await _run_mother_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test=father"):
		await _run_father_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--character-test"):
		await _run_character_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--crafting-test"):
		await _run_crafting_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--areas-test"):
		await _run_areas_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--endgame-test"):
		await SprintThreeCaptures.new(self).run_endgame_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--bin-test"):
		await SprintThreeCaptures.new(self).run_bin_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--nest-test"):
		await SprintThreeCaptures.new(self).run_nest_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--light-test"):
		await SprintThreeCaptures.new(self).run_light_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--stairs-test"):
		await SprintThreeCaptures.new(self).run_stairs_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--spider-test"):
		await _run_spider_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--roots-test"):
		await _run_roots_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--routines-test"):
		await _run_routines_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--props-test"):
		await _run_props_test(dir)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--art-test") or OS.get_cmdline_args().has("--art-test"):
		await _run_art_test(dir)
		get_tree().quit()
		return
	await _show(dir, "01-hall-start", "07:00", "hall", Vector2(0.5, 0.75))
	await _show(dir, "02-family-breakfast", "07:30", "dining_room", Vector2(0.5, 0.85))
	await _show(dir, "03-stove-targeted", "08:50", "kitchen", Vector2(0.80, 0.42))
	_act_now()
	await _show(dir, "04-father-repairs-stove", "09:40", "kitchen", Vector2(0.15, 0.9))
	await _show(dir, "05-living-room-evening", "21:30", "living_room", Vector2(0.14, 0.86))
	_act_now()
	await _show(dir, "06-lamp-snuffed-dark", "22:30", "living_room", Vector2(0.4, 0.9))
	await _show(dir, "07-children-window-targeted", "22:40", "children_bedroom", Vector2(0.5, 0.06))
	_act_now()
	await _show(dir, "08-window-open-cold", "23:30", "children_bedroom", Vector2(0.6, 0.9))
	await _show(dir, "09-wall-fade-left", "23:31", "children_bedroom", Vector2(-0.12, 0.5))
	# Stage 5b: the monocle, sight zones, being glimpsed, hiding and a search, contact
	await _show(dir, "10-monocle-on-dresser", "09:00", "grandparents_bedroom", Vector2(0.12, 0.22))
	_act_now()
	_hud.hide_discovery()
	_use_item(Monocle.ITEM)   # sprint 001: the monocle works while active (drag onto the ghost)
	await _show(dir, "11-kitchen-sight-zones", "09:20", "kitchen", Vector2(0.15, 0.92))
	var cook: Dictionary = _stage.layout.person(_sim.routines[2], 2, "kitchen", _sim.routines)
	_navigator.place("kitchen", Vector2(cook["uv"]) + Vector2(cook["facing"]).rotated(deg_to_rad(-50.0)) * 0.3)
	_stealth.observe()
	await _show(dir, "12-glimpsed-grandma-turns", "09:21", "kitchen", _navigator.uv)
	_navigator.place("kitchen", Vector2(0.62, 0.10))
	_stealth.hide(_nearest_hiding_spot())
	await _show(dir, "13-hidden-grandma-searches", "09:23", "kitchen", _navigator.uv)
	_stealth.unhide()
	await _show(dir, "14-deep-contact", "09:40", "kitchen", Vector2(cook["uv"]) + Vector2(cook["facing"]) * 0.12)
	_stealth.observe()
	await _show(dir, "15-ghost-back-in-hall", "09:41", _navigator.room_id, _navigator.uv)
	# Stage 5c: the family walking (next morning), half a game minute after each room change;
	# sight zones on, so they show sight following the walk.
	# Stage 6: the tour reaches day 3 here; the dawn day card.
	_keep_day_card = true
	await _show(dir, "26-day-card-dawn", "06:00", "hall", Vector2(0.5, 0.75))
	_keep_day_card = false
	await _show(dir, "16-family-down-the-stairs", "07:04", "hall", Vector2(0.95, 0.95), "06:58", 0.5)
	await _show(dir, "17-family-to-the-table", "07:05", "dining_room", Vector2(0.95, 0.95), "07:04", 0.5)
	await _show(dir, "18-mother-into-the-kitchen", "08:01", "kitchen", Vector2(0.05, 0.95), "07:58", 1.0)
	await _show(dir, "19-children-round-the-beds", "08:05", "children_bedroom", Vector2(0.05, 0.95), "08:03", 0.5)
	# Stage 5d: harm takes time (ring half full on the stove), energy lost to contact, and
	# too little energy for the stove.
	_stage.show_cones = false
	_energy.value = _energy.max_value()   # earlier contacts in the tour drained it
	_goto("08:40", "kitchen", Vector2(0.80, 0.42))
	_act()
	_casting.update(_casting.minutes_left() * 0.5)
	await _show(dir, "20-stove-harm-half-done", "08:40", "kitchen", Vector2(0.80, 0.42))
	_casting.cancel()
	_energy.value = 60.0
	_energy.penalize("deep")
	await _show(dir, "21-energy-lost-to-contact", "08:41", "kitchen", Vector2(0.5, 0.95))
	_energy.value = 12.0
	_goto("08:42", "kitchen", Vector2(0.80, 0.42))
	_act()
	await _show(dir, "22-not-enough-energy-for-stove", "08:42", "kitchen", Vector2(0.80, 0.42))
	# Search and loot (2026-11-15): hidden in the living-room sofa, searched; the photo taken.
	_energy.value = _energy.max_value()
	_goto("09:30", "living_room", Vector2(0.38, 0.36))
	_toggle_hide()
	_act()
	_loot.hold(true)
	_loot.update(9999.0, _sim.clock.total_minutes)
	await _show(dir, "23-sofa-searched-grid", "09:30", "living_room", Vector2(0.38, 0.36))
	_take_loot(_loot.grid().find("lore_photo"))
	await _show(dir, "24-photo-note", "09:30", "living_room", Vector2(0.38, 0.36))
	_hud._note.visible = false
	_hud.toggle_journal(_journal_entries())
	await _show(dir, "25-journal", "09:30", "living_room", Vector2(0.38, 0.36))
	_hud.toggle_journal(_journal_entries())
	_loot.close()
	_hud.hide_loot_grid()
	_stealth.unhide()
	# Stage 6 (still day 3): the family-resolve bar low, then the win summary.
	for routine: NpcRoutine in _sim.routines:
		_sim.morale.set_morale(routine.schedule.npc_id, 30)
	_hud.refresh()
	_hud.set_family_hover(true)
	await _show(dir, "27-family-resolve-low", "09:35", "hall", Vector2(0.5, 0.75))
	_hud.set_family_hover(false)
	for routine: NpcRoutine in _sim.routines:
		_sim.morale.set_morale(routine.schedule.npc_id, 18)
	_show_outcome_if_over()
	await _show(dir, "28-win-summary", "09:36", "hall", Vector2(0.5, 0.75))
	get_tree().quit()


## Stage 6 capture: three days with a ghost that does nothing; the scenario ends lost at
## midnight of day 3 and the summary is saved.
func _run_loss_capture(dir: String) -> void:
	await _show(dir, "29a-day-1-start", "06:00", "hall", Vector2(0.5, 0.75))
	while not _sim.is_over():
		_sim.advance(1.0)
	_show_outcome_if_over()
	await _show(dir, "29-loss-summary", "00:00", "hall", Vector2(0.5, 0.75))


## HUD capture (user decision 2026-11-15): the start (help showing, no map), the help hidden
## with only the H hint, the house map found in the library bookshelf (note, map appears, the
## family bar moves beside it), the slot bar with materials and a morale change floating above
## a person, then the slots full.
func _run_hud_test(dir: String) -> void:
	await _show(dir, "30-hud-start-help", "07:00", "hall", Vector2(0.5, 0.75))
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	await _show(dir, "31-hud-no-map-hint", "07:01", "hall", Vector2(0.5, 0.75))
	_goto("10:00", "library", Vector2(0.78, 0.12))
	_toggle_hide()
	_act()
	_loot.hold(true)
	_loot.update(9999.0, _sim.clock.total_minutes)
	await _show(dir, "32-library-bookshelf-map-in-grid", "10:00", "library", _navigator.uv)
	_take_loot(_loot.grid().find("house_map"))
	await _show(dir, "33-map-found-note", "10:00", "library", _navigator.uv)
	_hud._note.visible = false
	_take_loot(_loot.grid().find("dust"))
	_take_loot(_loot.grid().find("cobweb"))
	_loot.close()
	_hud.hide_loot_grid()
	_stealth.unhide()
	for id: String in ["candle_stub", "rusty_nail", "old_thread", "dust", "dust"]:
		_loot.inventory[id] = _loot.count(id) + 1
	_refresh_slots()
	_hud.add_log(tr("LOG_FOUND") % tr(_loot.name_key("old_thread")))
	_goto("21:30", "living_room", Vector2(0.5, 0.93))
	for routine: NpcRoutine in _sim.routines:
		_stage.float_text(routine.schedule.npc_id, _morale_float(-3, "cold"), MORALE_DROP_COLOR)
	_stage.float_text(_sim.routines[0].schedule.npc_id, _morale_float(5, "meal_good"), MORALE_GAIN_COLOR)
	await _show(dir, "34-slots-map-family-bar-floats", "21:30", "living_room", Vector2(0.5, 0.93))
	for id: String in ["a", "b", "c", "d", "e"]:
		_loot.inventory["extra_" + id] = 1
	_refresh_slots()
	_hud.flash_slots_full()
	_hud.add_log(tr("LOG_SLOTS_FULL"))
	await _show(dir, "35-slots-full", "21:31", "living_room", Vector2(0.5, 0.93))
	# Pause menu (2026-11-15): the menu, its Settings, the main-menu question.
	_sim.clock.paused = true
	_pause_menu.open()
	await _show(dir, "36-pause-menu", "21:31", "living_room", Vector2(0.5, 0.93))
	_pause_menu.show_saved(true)   # how a save is confirmed (the capture does not write one)
	await _show(dir, "36b-pause-menu-saved", "21:31", "living_room", Vector2(0.5, 0.93))
	(_pause_menu._main.body.get_child(2) as Button).pressed.emit()   # Settings
	await _show(dir, "37-pause-settings", "21:31", "living_room", Vector2(0.5, 0.93))
	_pause_menu._close_sub()
	(_pause_menu._main.body.get_child(3) as Button).pressed.emit()   # Main menu
	await _show(dir, "38-pause-main-menu-question", "21:31", "living_room", Vector2(0.5, 0.93))


## Art test capture (2026-11-15): the living room at night, cozy (lamp lit, window shut,
## fire burning), then haunted (lamp out, window open, fire out) — same moment, same people,
## same camera; only the room's state differs. Changed through the same rules the ghost's
## actions use, without advancing time.
func _run_art_test(dir: String) -> void:
	# Art shots show the room, not the controls help (it shows for the first seconds of play).
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	# Art Phase 2: the run-down start — dirty, cold rooms (dust, stains, cobwebs, motes in the
	# window light, frost at the open window, cold corners; breath on the cook).
	await _show(dir, "00-run-down-morning-living-room", "06:30", "living_room", Vector2(0.5, 0.93))
	await _show(dir, "00b-run-down-morning-kitchen-breath", "06:40", "kitchen", Vector2(0.5, 0.93))
	# 21:30 — the family's evening in the living room (still daytime in the game's clock).
	await _show(dir, "01-cozy-evening-family", "21:30", "living_room", Vector2(0.5, 0.93))
	_stage.track_fire()   # the fire is burning; seen going out below (embers)
	_haunt_living_room()
	_stage.track_fire()
	await _show(dir, "02-haunted-evening-family", "21:30", "living_room", Vector2(0.5, 0.93))
	# 22:10 — night, the room empty: cozy, then fully haunted.
	_cozy_living_room()
	await _show(dir, "03-cozy-night", "22:10", "living_room", Vector2(0.5, 0.93))
	_haunt_living_room()
	await _show(dir, "04-haunted-night", "22:10", "living_room", Vector2(0.5, 0.93))
	await _show(dir, "05-haunted-night-ghost-at-lamp", "22:10", "living_room", Vector2(0.17, 0.8))
	# Art Phase 1 review: the ghost is depth-sorted with the furniture (behind the sofa, then
	# in front of it) and its glint when hidden in the sofa; cozy light.
	_cozy_living_room()
	await _show(dir, "06-cozy-night-ghost-behind-sofa", "22:10", "living_room", Vector2(0.38, 0.25))
	await _show(dir, "07-cozy-night-ghost-before-sofa", "22:10", "living_room", Vector2(0.38, 0.42))
	_navigator.place("living_room", Vector2(0.38, 0.36))
	_toggle_hide()
	await _show(dir, "08-cozy-night-ghost-hidden-in-sofa", "22:10", "living_room", _navigator.uv)
	# Art Phase 3: the ghost on the hearth in front of the (painted) fireplace, burning and out —
	# it must stay in front of the wall piece and readable against the stone.
	_toggle_hide()
	await _show(dir, "09-cozy-night-ghost-at-hearth", "22:10", "living_room", Vector2(0.2, 0.06))
	_haunt_living_room()
	_stage.track_fire()
	await _show(dir, "10-haunted-night-ghost-at-hearth", "22:11", "living_room", Vector2(0.2, 0.06))


## The painted family pilot (character pipeline, 2026-11-20): grandma cooking at the stove (three
## frames of the stir), glimpsing the ghost (anxious), the fright of contact, resting in her
## armchair, and walking to breakfast (six frames along the walk).
func _run_character_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	await _show(dir, "c01-cooking", "06:40", "kitchen", Vector2(0.15, 0.95))
	for i: int in 2:
		await _frames(dir, "c0%d-cooking-frame" % (i + 2), 0.4, 0.0)
	# After breakfast is cooked she walks to the dining room: run on until she sets off, then follow her.
	var guard: int = 0
	while not _motion.is_walking(2) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	_navigator.place(_motion.room_of(2), Vector2(0.15, 0.95))
	await _frames(dir, "c04-walking-to-breakfast", 0.05, 0.03)
	for i: int in 5:
		_navigator.place(_motion.room_of(2), Vector2(0.15, 0.95))
		await _frames(dir, "c%02d-walking-frame" % (i + 5), 0.12, 0.03)
	# At the table: her place is at an end, so she sits turned toward the table (side seated pose).
	await _show(dir, "c09b-breakfast-at-table", "07:30", "dining_room", Vector2(0.5, 0.95))
	await _frames(dir, "c09c-breakfast-frame", 0.8, 0.0)
	_navigator.place("kitchen", Vector2(0.1, 0.95))
	await _show(dir, "c10-kitchen-before", "09:20", "kitchen", Vector2(0.1, 0.95))
	var cook: Dictionary = _stage.layout.person(_sim.routines[2], 2, "kitchen", _sim.routines)   # at the stove now
	# Beside her at the stove, at the edge of her side vision (she faces the wall while cooking).
	_navigator.place("kitchen", Vector2(cook["uv"]) + Vector2(cook["facing"]).rotated(deg_to_rad(-55.0)) * 0.22 + Vector2(0, 0.08))
	_stealth.observe()
	await _frames(dir, "c11-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "c12-anxious-frame", 0.8, 0.002)
	# Contact: the game sends the ghost back to its start; the capture looks back into the kitchen.
	var watch := Vector2(0.15, 0.95)
	_navigator.place("kitchen", Vector2(cook["uv"]) + Vector2(cook["facing"]) * 0.12)
	_stealth.observe()
	_navigator.place("kitchen", watch)
	await _frames(dir, "c13-fright", 0.12, 0.002)
	await _frames(dir, "c13b-fright-frame", 0.4, 0.002)
	await _show(dir, "c14-resting-in-armchair", "14:00", "living_room", Vector2(0.15, 0.95))
	await _frames(dir, "c15-resting-frame", 1.5, 0.0)
	# Glimpsed while resting, by the game's own rules, during her morning rest (08:00–09:00), when she
	# is alone in the living room: a resting person faces what they use (her armchair) and glances
	# aside now and then; the ghost waits 1.8 m to her side and the game runs on until a glance catches
	# it (no sight or detection change; at most 30 game minutes, and only while the ghost is there).
	await _show(dir, "c16a-alone-resting", "08:20", "living_room", Vector2(0.15, 0.95))
	_navigator.place("living_room", Vector2(3.65 / 7.0, 2.99 / 5.0))
	var waited: int = 0
	while _stealth.phase_of("grandma") == StealthSystem.Phase.NONE and waited < 120 and _navigator.room_id == "living_room":
		var step: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step)
		_stealth.observe()
		waited += 1
	print("glimpse after %.1f game minutes" % (waited * 0.25))
	await _frames(dir, "c16-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "c17-anxious-frame", 0.8, 0.002)


## The painted father (second family member, 2026-11-20): waking in the bedroom, walking to
## breakfast, eating at the table, at the workbench, repairing the stove the ghost breaks, a glance
## catching the ghost (anxious), the fright of contact, resting on the sofa.
func _run_father_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const F: int = 0   # father: first in the schedule order
	await _show(dir, "f01-waking-in-bedroom", "06:30", "parents_bedroom", Vector2(0.15, 0.95))
	await _frames(dir, "f02-idle-frame", 1.2, 0.0)
	var guard: int = 0
	while not _motion.is_walking(F) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	for i: int in 6:
		_navigator.place(_motion.room_of(F), Vector2(0.15, 0.95))
		await _frames(dir, "f%02d-walking-frame" % (i + 3), 0.12, 0.03)
	await _show(dir, "f09-eating-at-table", "07:30", "dining_room", Vector2(0.5, 0.95))
	await _show(dir, "f10-at-the-workbench", "08:20", "workshop", Vector2(0.15, 0.95))
	await _frames(dir, "f11-workbench-frame", 0.8, 0.0)
	# A glance at the workbench catches the ghost waiting 1.5 m to his side (game rules unchanged).
	var at_bench: Dictionary = _stage.layout.person(_sim.routines[F], F, "workshop", _sim.routines)
	_navigator.place("workshop", Vector2(at_bench["uv"]) + Vector2(1.4 / 5.0, 0.0))
	var waited: int = 0
	while _stealth.phase_of("father") == StealthSystem.Phase.NONE and waited < 200 and _navigator.room_id == "workshop":
		var step: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step)
		_stealth.observe()
		waited += 1
	print("father glimpse after %.1f game minutes" % (waited * 0.25))
	await _frames(dir, "f12-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "f13-anxious-frame", 0.8, 0.002)
	# The ghost breaks the stove; he comes to repair it (a critical repair task from the board).
	await _show(dir, "f14-kitchen-before-repair", "09:05", "kitchen", Vector2(0.15, 0.95))
	GhostActions.act(_sim.house, "stove")
	guard = 0
	while (_sim.routines[F].current_task == null or _motion.room_of(F) != "kitchen" or _motion.is_walking(F)) and guard < 6000:
		var step: float = _sim.clock.minutes_for(0.1)
		_sim.advance(0.1)
		_motion.update(step)
		guard += 1
	_navigator.place("kitchen", Vector2(0.15, 0.95))
	await _frames(dir, "f15-repairing-stove", 0.3, 0.0)
	await _frames(dir, "f16-repairing-frame", 0.7, 0.0)
	# Contact: in front of him while he works; the game sends the ghost back to its start.
	var fixing: Dictionary = _stage.layout.person(_sim.routines[F], F, "kitchen", _sim.routines)
	_navigator.place("kitchen", Vector2(fixing["uv"]) + Vector2(fixing["facing"]) * 0.12)
	_stealth.observe()
	_navigator.place("kitchen", Vector2(0.15, 0.95))
	await _frames(dir, "f17-fright", 0.12, 0.002)
	await _frames(dir, "f18-fright-frame", 0.4, 0.002)
	await _show(dir, "f19-resting-on-sofa", "13:30", "living_room", Vector2(0.15, 0.95))


## The painted mother (third family member, 2026-11-20): waking, walking to breakfast, eating,
## cleaning up after the ghost opens the dining-room window, a glance catching the ghost while she
## works (anxious), the fright of contact, resting on the sofa.
func _run_mother_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const M: int = 1   # mother: second in the schedule order
	await _show(dir, "m01-waking-in-bedroom", "06:30", "parents_bedroom", Vector2(0.85, 0.95))
	await _frames(dir, "m02-idle-frame", 1.2, 0.0)
	var guard: int = 0
	while not _motion.is_walking(M) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	for i: int in 6:
		_navigator.place(_motion.room_of(M), Vector2(0.85, 0.95))
		await _frames(dir, "m%02d-walking-frame" % (i + 3), 0.12, 0.03)
	await _show(dir, "m09-eating-at-table", "07:30", "dining_room", Vector2(0.5, 0.95))
	# The house starts run down, so cleaning tasks are on the board: follow her to whichever room she
	# cleans, once she has arrived and is working.
	guard = 0
	while (_sim.routines[M].current_task == null or _sim.routines[M].current_task.type != HouseTask.Type.CLEAN or _motion.is_walking(M)) and guard < 8000:
		var step: float = _sim.clock.minutes_for(0.1)
		_sim.advance(0.1)
		_motion.update(step)
		guard += 1
	var cleaning_room: String = _motion.room_of(M)
	print("mother task: %s, in %s" % [_sim.routines[M].current_task.key if _sim.routines[M].current_task != null else "none", cleaning_room])
	_navigator.place(cleaning_room, Vector2(0.15, 0.95))
	await _frames(dir, "m11-cleaning", 0.3, 0.0)
	await _frames(dir, "m12-cleaning-frame", 0.7, 0.0)
	# Straight ahead of her, 2 m off: inside her side-vision range (2.5 m), outside her direct one
	# (1.65 m) — she glimpses it while she works (game rules unchanged).
	var working: Dictionary = _motion.person(M, cleaning_room)
	var size: Vector2 = _stage.layout.size(cleaning_room)
	var look: Vector2 = (Vector2(working["facing"]) * size).normalized()
	_navigator.place(cleaning_room, Vector2(working["uv"]) + look * 2.0 / size)
	_stealth.observe()
	var waited: int = 0
	print("mother glimpse: %s" % [_stealth.phase_of("mother")])
	await _frames(dir, "m13-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "m14-anxious-frame", 0.8, 0.002)
	var here: Dictionary = _motion.person(M, _motion.room_of(M))
	var room_size: Vector2 = _stage.layout.size(_motion.room_of(M))
	_navigator.place(_motion.room_of(M), Vector2(here["uv"]) + (Vector2(here["facing"]) * room_size).normalized() * 0.8 / room_size)
	while _stealth.phase_of("mother") != StealthSystem.Phase.NONE and waited < 400:   # let the glimpse settle first
		var step2: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step2)
		waited += 1
	here = _motion.person(M, _motion.room_of(M))
	_navigator.place(_motion.room_of(M), Vector2(here["uv"]) + (Vector2(here["facing"]) * room_size).normalized() * 0.8 / room_size)
	_stealth.observe()
	_navigator.place(_motion.room_of(M), Vector2(0.15, 0.95))
	await _frames(dir, "m15-fright", 0.12, 0.002)
	await _frames(dir, "m16-fright-frame", 0.4, 0.002)
	await _show(dir, "m17-resting-on-sofa", "13:30", "living_room", Vector2(0.15, 0.95))


## The painted grandpa (fourth family member, 2026-11-20): waking, walking to breakfast, eating,
## reading in the library, a glimpse of the ghost while he reads (anxious), the fright of contact,
## resting in the living room.
func _run_grandpa_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const P: int = 3   # grandpa: fourth in the schedule order
	await _show(dir, "p01-waking-in-bedroom", "06:30", "grandparents_bedroom", Vector2(0.15, 0.95))
	await _frames(dir, "p02-idle-frame", 1.2, 0.0)
	var guard: int = 0
	while not _motion.is_walking(P) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	for i: int in 6:
		_navigator.place(_motion.room_of(P), Vector2(0.15, 0.95))
		await _frames(dir, "p%02d-walking-frame" % (i + 3), 0.12, 0.03)
	await _show(dir, "p09-eating-at-table", "07:30", "dining_room", Vector2(0.5, 0.95))
	await _show(dir, "p10-reading-in-library", "08:30", "library", Vector2(0.85, 0.95))
	await _frames(dir, "p11-reading-frame", 1.0, 0.0)
	# 2 m straight ahead of where he looks: inside side vision, outside direct (rules unchanged)
	var reading: Dictionary = _motion.person(P, "library")
	var size: Vector2 = _stage.layout.size("library")
	var look: Vector2 = (Vector2(reading["facing"]) * size).normalized()
	_navigator.place("library", Vector2(reading["uv"]) + look * 2.0 / size)
	_stealth.observe()
	print("grandpa glimpse: %s" % [_stealth.phase_of("grandpa")])
	await _frames(dir, "p12-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "p13-anxious-frame", 0.8, 0.002)
	var waited: int = 0
	while _stealth.phase_of("grandpa") != StealthSystem.Phase.NONE and waited < 400:
		var step2: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step2)
		waited += 1
	var here: Dictionary = _motion.person(P, _motion.room_of(P))
	var room_size: Vector2 = _stage.layout.size(_motion.room_of(P))
	_navigator.place(_motion.room_of(P), Vector2(here["uv"]) + (Vector2(here["facing"]) * room_size).normalized() * 0.8 / room_size)
	_stealth.observe()
	_navigator.place(_motion.room_of(P), Vector2(0.85, 0.95))
	await _frames(dir, "p14-fright", 0.12, 0.002)
	await _frames(dir, "p15-fright-frame", 0.4, 0.002)
	await _show(dir, "p16-resting-in-living-room", "13:30", "living_room", Vector2(0.15, 0.95))


## The painted son (fifth family member, 2026-11-20): breakfast (from behind, the near side of the
## table), playing at the computer, walking, reading comics in the library, a glimpse of the ghost
## (anxious), the fright, sweeping as the second cleaner.
func _run_son_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const B: int = 4   # son: fifth in the schedule order
	await _show(dir, "s01-breakfast", "07:30", "dining_room", Vector2(0.5, 0.95))
	await _show(dir, "s02-at-the-computer", "08:30", "children_bedroom", Vector2(0.15, 0.95))
	await _frames(dir, "s03-computer-frame", 0.6, 0.0)
	await _show(dir, "s04-idle-before-lunch", "11:55", "children_bedroom", Vector2(0.15, 0.95))
	var guard: int = 0
	while not _motion.is_walking(B) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	for i: int in 5:
		_navigator.place(_motion.room_of(B), Vector2(0.15, 0.95))
		await _frames(dir, "s%02d-walking-frame" % (i + 5), 0.12, 0.03)
	await _show(dir, "s10-reading-comics", "13:30", "library", Vector2(0.85, 0.95))
	await _frames(dir, "s11-reading-frame", 1.0, 0.0)
	var reading: Dictionary = _motion.person(B, "library")
	var size: Vector2 = _stage.layout.size("library")
	var look: Vector2 = (Vector2(reading["facing"]) * size).normalized()
	_navigator.place("library", Vector2(reading["uv"]) + look * 2.0 / size)
	_stealth.observe()
	print("son glimpse: %s" % [_stealth.phase_of("son")])
	await _frames(dir, "s12-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "s13-anxious-frame", 0.8, 0.002)
	var waited: int = 0
	while _stealth.phase_of("son") != StealthSystem.Phase.NONE and waited < 400:
		var step2: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step2)
		waited += 1
	var here: Dictionary = _motion.person(B, _motion.room_of(B))
	var room_size: Vector2 = _stage.layout.size(_motion.room_of(B))
	_navigator.place(_motion.room_of(B), Vector2(here["uv"]) + (Vector2(here["facing"]) * room_size).normalized() * 0.8 / room_size)
	_stealth.observe()
	_navigator.place(_motion.room_of(B), Vector2(0.85, 0.95))
	await _frames(dir, "s14-fright", 0.12, 0.002)
	await _frames(dir, "s15-fright-frame", 0.4, 0.002)
	# 14:00–17:00 he helps as the second cleaner: follow him to a cleaning task once he is working.
	await _show(dir, "s16-afternoon", "14:05", "hall", Vector2(0.15, 0.95))
	guard = 0
	while (_sim.routines[B].current_task == null or _sim.routines[B].current_task.type != HouseTask.Type.CLEAN or _motion.is_walking(B)) and guard < 8000:
		var step3: float = _sim.clock.minutes_for(0.1)
		_sim.advance(0.1)
		_motion.update(step3)
		guard += 1
	_navigator.place(_motion.room_of(B), Vector2(0.15, 0.95))
	await _frames(dir, "s17-sweeping", 0.3, 0.0)
	await _frames(dir, "s18-sweeping-frame", 0.6, 0.0)


## The painted daughter (sixth family member, 2026-11-20): breakfast (from behind), dolls in her
## room, drawing at the easel, walking, riding her tricycle in the hall, dolls in the living room, a
## glimpse of the ghost (anxious), the fright.
func _run_daughter_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const K: int = 5   # daughter: sixth in the schedule order
	await _show(dir, "d01-breakfast", "07:30", "dining_room", Vector2(0.5, 0.95))
	await _show(dir, "d02-dolls-in-her-room", "08:30", "children_bedroom", Vector2(0.15, 0.95))
	await _show(dir, "d03-drawing-at-easel", "10:00", "children_bedroom", Vector2(0.85, 0.95))
	await _frames(dir, "d04-drawing-frame", 0.6, 0.0)
	await _show(dir, "d05-before-lunch", "11:58", "children_bedroom", Vector2(0.85, 0.95))
	var guard: int = 0
	while not _motion.is_walking(K) and guard < 4000:
		var step: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(step)
		guard += 1
	for i: int in 4:
		_navigator.place(_motion.room_of(K), Vector2(0.15, 0.95))
		await _frames(dir, "d%02d-walking-frame" % (i + 6), 0.12, 0.03)
	await _show(dir, "d10-tricycle-in-hall", "14:30", "hall", Vector2(0.15, 0.95))
	await _frames(dir, "d11-tricycle-frame", 1.5, 0.0)
	await _show(dir, "d12-dolls-in-living-room", "17:30", "living_room", Vector2(0.15, 0.95))
	var playing: Dictionary = _motion.person(K, "living_room")
	var size: Vector2 = _stage.layout.size("living_room")
	var look: Vector2 = (Vector2(playing["facing"]) * size).normalized()
	_navigator.place("living_room", Vector2(playing["uv"]) + look * 2.0 / size)
	_stealth.observe()
	print("daughter glimpse: %s" % [_stealth.phase_of("daughter")])
	await _frames(dir, "d13-glimpsed-anxious", 0.5, 0.002)
	await _frames(dir, "d14-anxious-frame", 0.8, 0.002)
	var waited: int = 0
	while _stealth.phase_of("daughter") != StealthSystem.Phase.NONE and waited < 400:
		var step2: float = _sim.clock.minutes_for(0.25)
		_sim.advance(0.25)
		_motion.update(step2)
		waited += 1
	var here: Dictionary = _motion.person(K, _motion.room_of(K))
	var room_size: Vector2 = _stage.layout.size(_motion.room_of(K))
	_navigator.place(_motion.room_of(K), Vector2(here["uv"]) + (Vector2(here["facing"]) * room_size).normalized() * 0.8 / room_size)
	_stealth.observe()
	_navigator.place(_motion.room_of(K), Vector2(0.15, 0.95))
	await _frames(dir, "d15-fright", 0.12, 0.002)
	await _frames(dir, "d16-fright-frame", 0.4, 0.002)


## The painted ghost (Phase 3, 2026-11-21; docs/art/characters/GHOST.md §8): floating idle in
## each view, gliding, turning, stopping and settling, reaching for the lamp, hiding in the sofa and
## coming out, behind and in front of the sofa, a fright, and a dark room — all in the living room,
## moved through the navigator as the player would move him.
func _run_ghost_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	await _show(dir, "g00-living-room", "10:00", "living_room", Vector2(0.5, 0.82))
	await _frames(dir, "g01-idle-front", 2.6, 0.0)
	await _glide(Vector2(1.6, 0), 1.0)
	await _frames(dir, "g02-glide-side", 0.05, 0.0)
	await _frames(dir, "g03a-stop-settling", 0.12, 0.0)
	await _frames(dir, "g03b-stop-settling", 0.3, 0.0)
	await _frames(dir, "g03c-idle-side", 1.0, 0.0)
	await _glide(Vector2(0, -1.6), 0.9)
	await _frames(dir, "g04-glide-back", 0.05, 0.0)
	await _frames(dir, "g05-idle-back", 1.0, 0.0)
	await _glide(Vector2(-1.6, 0), 0.8)
	await _frames(dir, "g06a-glide-left", 0.05, 0.0)
	await _glide(Vector2(0, 1.6), 0.07)
	await _frames(dir, "g06b-turning", 0.01, 0.0)
	await _glide(Vector2(0, 1.6), 0.6)
	await _frames(dir, "g07-glide-front", 0.05, 0.0)
	await _frames(dir, "g08-stopped-front", 1.2, 0.0)
	# behind and in front of the sofa
	_navigator.place("living_room", Vector2(0.43, 0.30))
	await _frames(dir, "g10-behind-sofa", 0.8, 0.0)
	_navigator.place("living_room", Vector2(0.43, 0.62))
	await _frames(dir, "g11-in-front-of-sofa", 0.8, 0.0)
	# hiding in the sofa and coming out
	_navigator.place("living_room", Vector2(0.43, 0.52))
	_update_view()
	_stealth.hide("hide_living_room_sofa_2")
	await _frames(dir, "g12a-hiding", 0.12, 0.0)
	await _frames(dir, "g12b-hidden", 0.8, 0.0)
	_stealth.unhide()
	await _frames(dir, "g12c-emerging", 0.15, 0.0)
	await _frames(dir, "g12d-out", 0.8, 0.0)
	# a fright (as when caught)
	_stage.ghost_startle(true)
	await _frames(dir, "g13a-fright", 0.12, 0.0)
	await _frames(dir, "g13b-fright", 0.6, 0.0)
	# far back at gameplay scale
	_navigator.place("living_room", Vector2(0.3, 0.12))
	await _frames(dir, "g14-far-back", 2.6, 0.0)
	# an actual interaction in the evening, when the lamp is lit: reaching for it (the harm starts;
	# it never lands here — the capture does not run the clock)
	await _show(dir, "g09-evening", "21:30", "living_room", Vector2(0.64, 0.60))   # within reach of the lamp
	_update_view()
	print("ghost target: %s" % _target)
	_act()
	await _frames(dir, "g09a-reach-lamp", 0.5, 0.0)
	await _frames(dir, "g09b-reach-lamp", 0.4, 0.0)
	_casting.cancel()
	await _frames(dir, "g09c-after-reach", 0.6, 0.0)
	# a dark room: the lamp out after the family has gone to bed
	await _show(dir, "g15-night", "23:00", "living_room", Vector2(0.62, 0.75))
	_haunt_living_room()
	await _frames(dir, "g16-dark-room-idle", 2.6, 0.0)


## Capture only: moves the ghost at [param velocity] metres per second for [param seconds], frame by
## frame through the navigator (as the player's keys do), so his animation sees real motion.
func _glide(velocity: Vector2, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		_navigator.move(_stage.layout.to_uv(_navigator.room_id, velocity * dt))
		left -= dt


## Capture only: lets [param seconds] of real time pass for the animation (the family walks on by
## [param minutes_per_frame] game minutes each frame when walking), then saves a screenshot.
func _frames(dir: String, shot_name: String, seconds: float, minutes_per_frame: float) -> void:
	var left: float = seconds
	while left > 0.0:
		if minutes_per_frame > 0.0:
			_motion.update(minutes_per_frame)
		await get_tree().process_frame
		left -= get_process_delta_time()
	_update_view()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(shot_name + ".png"))
	print("captured ", shot_name)


## Painted props in every room (art Phase 4, 2026-11-20): each room by day with everything in
## its cozy state (lamps lit, windows shut, stove working, groceries in, computer on, the meal
## laid), then at night with every object in its haunted state.
func _run_props_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	const COZY: Dictionary = {"lamp": &"lit", "window": &"closed", "stove": &"working", "grocery_basket": &"available",
		"computer": &"working", "meal_food": &"ready"}
	const HAUNTED: Dictionary = {"lamp": &"out", "window": &"open", "stove": &"broken", "grocery_basket": &"hidden",
		"computer": &"broken", "meal_food": &"none"}
	var rooms: Array = _sim.house.rooms.keys()
	rooms.sort()
	for pass_states: Array in [[COZY, "10:00", "day"], [HAUNTED, "22:10", "night"]]:
		var target: int = GameClock.parse_time(pass_states[1])
		while _sim.clock.minute_of_day() != target and not _sim.is_over():
			_sim.advance(1.0)   # first, so the family cannot undo the states set below
		for i: int in rooms.size():
			for object: ObjectState in _sim.house.objects.values():
				var key: String = object.kind if (pass_states[0] as Dictionary).has(object.kind) else object.id
				if (pass_states[0] as Dictionary).has(key):
					_sim.house.set_object_state(object.id, pass_states[0][key])
			await _show(dir, "%s-%02d-%s" % [pass_states[2], i + 1, rooms[i]], pass_states[1], rooms[i], Vector2(0.5, 0.95))


## Sprint 001 phase D (2026-11-26): the crafting tree in the back yard and its hollow — the
## hold ring, the empty board, ingredients on the star, a ready recipe, the result, a locked one.
func _run_crafting_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	for item: Array in [["dust", 4], ["cobweb", 2], ["candle_stub", 1], ["feather", 2], ["old_thread", 3], ["rusty_nail", 1]]:
		_loot.add(item[0], item[1])
	var tree: Vector2 = _stage.layout.kind_uv("back_yard", _tree_kind())
	await _show(dir, "c01-tree-in-back-yard", "10:00", "back_yard", tree + Vector2(0.0, 0.06))
	_stage.craft_progress = 0.6
	_stage.craft_uv = tree
	await _frames(dir, "c02-holding-e", 0.2, 0.0)
	open_crafting()
	await _frames(dir, "c03-hollow-empty", 0.3, 0.0)
	for i: int in 3:
		_craft_screen.place(0, "dust")
	_craft_screen.place(1, "cobweb")
	await _frames(dir, "c04-ingredients-on-star", 0.3, 0.0)
	_craft_screen.place(1, "cobweb")
	_craft_screen.place(2, "candle_stub")
	_craft_screen.select("energy_elixir")
	await _frames(dir, "c05-recipe-ready", 0.3, 0.0)
	_craft_screen.craft()
	await _frames(dir, "c06-crafted-in-centre", 0.3, 0.0)
	_craft_screen.take_result()
	_craft_screen.select("distilled_ectoplasm")
	await _frames(dir, "c07-result-in-bar-locked-recipe", 0.3, 0.0)
	_craft_screen.close()
	await _frames(dir, "c08-closed-back-in-yard", 0.3, 0.0)
	# phase E: the energy elixir used on the ghost, the speed elixir running under the energy bar
	_energy.value = 30.0
	_use_item("elixir_energy")
	_loot.add("elixir_speed", 1)
	_use_item("elixir_speed")
	_update_effects(0.0)
	await _frames(dir, "c09-elixirs-used-speed-running", 0.3, 0.0)


## Sprint 001 (2026-11-25): the basement, attic and yards by day, evening (sprint 002 QA, 18:30) and night, and the ghost pushed
## against a wall with no room beyond it (the thin outside-wall margin, phase A).
func _run_areas_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	var areas: Array[String] = ["basement", "attic", "back_yard", "front_yard"]
	for pass_time: Array in [["10:00", "day"], ["18:30", "evening"], ["22:10", "night"]]:   # in clock order: _show only moves forward
		for i: int in areas.size():
			await _show(dir, "%s-%02d-%s" % [pass_time[1], i + 1, areas[i]], pass_time[0], areas[i], Vector2(0.5, 0.8))
	_loot.add("fly", 6)   # sprint 001 phase F: the spider and its trade prompt
	await _show(dir, "spider-01-attic-trade", "10:00", "attic", _stage.layout.kind_uv("attic", "spider") + Vector2(0, 0.06))
	# phase G: the monocle's first find, then working (sight zones), then the HUD timer
	var dresser: Vector2 = _stage.layout.kind_uv("grandparents_bedroom", "dresser")
	await _show(dir, "monocle-01-on-dresser", "10:00", "grandparents_bedroom", dresser + Vector2(0, 0.08))
	_act_now()
	await _frames(dir, "monocle-02-first-find-card", 0.3, 0.0)
	_hud.hide_discovery()
	_use_item(Monocle.ITEM)
	_update_effects(0.0)
	await _show(dir, "monocle-03-active-sight-zones", "10:20", "kitchen", Vector2(0.15, 0.92))
	await _show(dir, "margin-01-workshop-left-wall", "10:00", "workshop", Vector2(GhostNavigator.U_MIN, 0.5))
	await _show(dir, "margin-02-basement-back-wall", "10:00", "basement", Vector2(0.5, GhostNavigator.V_MIN))


## Capture only (sprint 002, P4, S2-05): the attic spider idle from afar, lowering itself as the
## ghost comes near, eating after a trade, grown, hostile with the web's wind-up mark, the web in
## flight and a hit. Calories are set through real trades. Captures run with [method _process] off,
## so [method _spider_frames] drives the spider frame by frame in real time.
func _run_spider_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	var spider: Vector2 = _stage.layout.kind_uv("attic", _spider_kind())
	await _show(dir, "s01-idle-from-afar", "10:00", "attic", Vector2(0.15, 0.85))
	await _spider_frames(dir, "s02-idle-later", 0.8)
	_navigator.place("attic", spider + Vector2(-0.05, 0.22))
	await _spider_frames(dir, "s03-lowering", 0.5)
	await _spider_frames(dir, "s04-lowered-near-ghost", 1.2)
	_loot.add("fly", 6)
	_trade_with_spider()
	await _spider_frames(dir, "s05-eating", 0.6)
	await _spider_frames(dir, "s06-eating-later", 0.8)
	_loot.add("fly", 6)
	_trade_with_spider()
	_navigator.place("attic", Vector2(0.15, 0.85))
	await _spider_frames(dir, "s07-grown-and-high-again", 4.0)
	# feed until hostile (a few more trades if the calories have decayed a little meanwhile)
	for i: int in 4:
		if _spider_eco.mood == SpiderEcology.Mood.HOSTILE:
			break
		_navigator.place("attic", spider + Vector2(-0.05, 0.22))
		_loot.add("fly", 6)
		_trade_with_spider()
	_navigator.place("attic", spider + Vector2(-0.1, 0.3))
	if not await _spider_until(SpiderWeb.Phase.TELEGRAPH, 15.0):
		push_warning("spider-test: no wind-up (mood %d)" % _spider_eco.mood)
		return
	await _spider_frames(dir, "s08-hostile-wind-up-mark", 0.4)
	if not await _spider_until(SpiderWeb.Phase.FLIGHT, 5.0):
		push_warning("spider-test: the web never flew")
		return
	await _spider_frames(dir, "s09-web-in-flight", 0.1)
	await _spider_frames(dir, "s10-hit-log", 1.2)


## Capture only: [param seconds] of real time with the spider updated each frame, then a screenshot.
func _spider_frames(dir: String, shot_name: String, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		_update_spider(dt)
		_update_view()
		left -= dt
	await _frames(dir, shot_name, 0.0, 0.0)


## Capture only: runs the spider frame by frame until the web reaches [param phase]; false after
## [param limit] real seconds without it.
func _spider_until(phase: SpiderWeb.Phase, limit: float) -> bool:
	var left: float = limit
	while _spider_web.phase != phase:
		if left <= 0.0:
			return false
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		_update_spider(dt)
		_update_view()
		left -= dt
	return true


## Capture only (sprint 002, P5, S2-06): the roots screen from the hollow — first visit, short of
## materials, the first unlock and its light, mid-progress, a selected room bond, everything owned,
## and back in the hollow. Material counts are set directly; each unlock goes through the screen.
func _run_roots_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	var tree: Vector2 = _stage.layout.kind_uv("back_yard", _tree_kind())
	await _show(dir, "r00-back-yard", "10:00", "back_yard", tree + Vector2(0.0, 0.06))
	open_crafting()
	await _frames(dir, "r01-hollow-with-roots-button", 0.3, 0.0)
	_craft_screen.open_roots()
	await _frames(dir, "r02-roots-sliding-in", 0.15, 0.0)
	await _frames(dir, "r03-first-visit-T1-selected", 0.5, 0.0)
	var roots: RootsScreen = _craft_screen.roots_screen()
	roots.select("G1")
	await _frames(dir, "r04-locked-node-selected", 0.3, 0.0)
	roots.select("T1")
	_loot.add("bone", 1)
	await _frames(dir, "r05-short-of-materials", 0.3, 0.0)
	_loot.add("bone", 2)
	_loot.add("feather", 2)
	roots.unlock_selected()
	await _frames(dir, "r06-T1-unlocking-light", 0.15, 0.0)
	await _frames(dir, "r07-T1-owned-branches-open", 0.6, 0.0)
	for item: String in ["dust", "cobweb", "candle_stub", "rusty_nail", "old_thread", "bone", "feather", "ink", "fly", "ectoplasm"]:
		_loot.add(item, 40)
	for id: String in ["R1", "R2", "R7", "G1", "G4", "K1"]:
		roots.select(id)
		roots.unlock_selected()
	roots.select("R8")
	await _frames(dir, "r08-mid-progress-room-bond-selected", 0.6, 0.0)
	for id: String in _progression.nodes().map(func(n: Dictionary) -> String: return String(n["id"])):
		roots.select(id)
		roots.unlock_selected()
	roots.select("R11")
	await _frames(dir, "r09-everything-owned-coffin", 0.6, 0.0)
	roots.close()
	await _frames(dir, "r10-back-in-the-hollow", 0.5, 0.0)


## Capture only (sprint 002, S2-02): each bathroom visit of day 1 a few minutes before its slot
## ends (the person has arrived), the father dressing after his wash and the children's bedtime in
## their room. The ghost waits in the room's far corner.
func _run_routines_test(dir: String) -> void:
	_hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	_hud.tick(0.0)
	var corner := Vector2(0.12, 0.18)
	var shots: Array[Array] = [
		["01-mother-wash-morning", "06:12", "upper_bathroom"],
		["02-father-wash-morning", "06:27", "upper_bathroom"],
		["03-father-dressing", "06:40", "parents_bedroom"],
		["04-grandpa-wash-morning", "06:52", "upper_bathroom"],
		["05-grandma-wash-morning", "08:25", "upper_bathroom"],
		["06-son-wash-morning", "08:42", "upper_bathroom"],
		["07-daughter-wash-morning", "08:57", "upper_bathroom"],
		["08-father-wash-evening", "20:25", "upper_bathroom"],
		["09-grandma-wash-evening", "20:55", "upper_bathroom"],
		["10-son-wash-evening", "21:12", "upper_bathroom"],
		["11-daughter-wash-evening", "21:27", "upper_bathroom"],
		["12-children-bedtime-room", "21:40", "children_bedroom"],
		["13-mother-wash-evening", "21:55", "upper_bathroom"],
	]
	for shot: Array in shots:
		await _show(dir, shot[0], shot[1], shot[2], corner)


## Art test only: lamp out and window open, through the ghost's own rules.
func _haunt_living_room() -> void:
	GhostActions.act(_sim.house, "lamp_living_room")
	GhostActions.act(_sim.house, "window_living_room")


## Art test only: lamp lit and window shut again (what the family's repairs would do).
func _cozy_living_room() -> void:
	_sim.house.set_object_state("lamp_living_room", &"lit")
	_sim.house.set_object_state("window_living_room", &"closed")


## Capture only: starts the action on the highlighted object and lets it land at once.
func _act_now() -> void:
	_act()
	_casting.update(_casting.minutes_left() + 1.0)


## Capture only: runs the simulation to [param time_text], places the ghost and picks its target.
func _goto(time_text: String, room_id: String, at: Vector2) -> void:
	var target: int = GameClock.parse_time(time_text)
	while _sim.clock.minute_of_day() != target and not _sim.is_over():
		_sim.advance(1.0)
	_navigator.place(room_id, at)
	_update_view()


## Runs the simulation to [param time_text] (the next time it comes round), places the
## ghost and saves a screenshot. Everyone is settled at their spot, unless
## [param walk_from] is a time: then the run settles there and the family walks on, frame
## by frame, until [param time_text] and [param extra_minutes] past it (stage 5c walking shots).
func _show(dir: String, shot_name: String, time_text: String, room_id: String, at: Vector2, walk_from: String = "", extra_minutes: float = 0.0) -> void:
	var target: int = GameClock.parse_time(time_text)
	var settle_at: int = target if walk_from.is_empty() else GameClock.parse_time(walk_from)
	while _sim.clock.minute_of_day() != settle_at and not _sim.is_over():
		_sim.advance(1.0)
	_motion.settle()
	var extra: float = -1.0 if not walk_from.is_empty() else extra_minutes
	while extra < extra_minutes and not _sim.is_over():
		var minutes: float = _sim.clock.minutes_for(0.05)
		_sim.advance(0.05)
		_motion.update(minutes)
		if extra >= 0.0 or _sim.clock.minute_of_day() == target:
			extra = maxf(extra, 0.0) + minutes
	_navigator.place(room_id, at)
	if not _keep_day_card:
		_hud.hide_day_card()
	_stage.settle_mood()
	_update_view()
	for i: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(shot_name + ".png"))
	print("captured ", shot_name)
