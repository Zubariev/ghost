## Climbing and descending the stairs (sprint 003, task S3-D1): a floor change walks the staircase
## path of the room left (rising or sinking, fading out at its far end), then the matching path of
## the room entered in reverse (fading in), and steps off; the room still changes once, at the
## crossing, where the person is invisible on both sides; a hold or a new goal that comes while on
## the stairs waits until the stair part is over; the stair state survives a save. Display only.
## Fixture: "tester" sleeps upstairs in the bedroom until 09:00, then walks down to the kitchen.
extends GdUnitTestSuite

const Fx := preload("res://tests/unit/fixtures/sim_fixtures.gd")
const Mx := preload("res://tests/unit/fixtures/movement_fixtures.gd")
const FRAMES_PER_MINUTE: int = 20
## Bedroom (upstairs): from the floor at its landing down into the stairwell. Kitchen (downstairs):
## from the floor at the bottom step up to the ceiling. Each point: u, v, lift (m), alpha.
const STAIRS := {
	"bedroom": {"path": [[0.40, 0.20, 0.0, 1.0], [0.35, 0.10, 0.0, 1.0], [0.12, 0.10, -0.6, 0.0]]},
	"kitchen": {"path": [[0.40, 0.20, 0.0, 1.0], [0.35, 0.06, 0.2, 1.0], [0.08, 0.06, 2.3, 0.0]]},
}

var _house: HouseState
var _routine: NpcRoutine
var _layout: RoomLayout
var _motion: FamilyMotion
## Every frame: [room, lift, alpha, climb]
var _trace: Array = []
var _crossings: Array = []


func before_test() -> void:
	_house = Mx.house()
	_routine = Fx.routine(_house)
	_layout = RoomLayout.new(Mx.furniture(), _house)
	var config: Dictionary = Mx.config()
	config["stairs"] = STAIRS
	_routine.begin(Fx.COOK_START - 1)
	_motion = FamilyMotion.new([_routine], _house, _layout, RoomPaths.new(_layout, config), config)
	_trace = []
	_crossings = []
	_motion.door_crossed.connect(func(_i: int, from_room: String, to_room: String, _a: Vector2, _b: Vector2) -> void:
		_crossings.append([from_room, to_room, _trace.size()]))


func _run(from_minute: int, to_minute: int) -> void:
	for minute: int in range(from_minute, to_minute):
		_routine.step(minute)
		for frame: int in FRAMES_PER_MINUTE:
			_motion.update(Mx.FRAME_MINUTES)
			var placed: Dictionary = _motion.person(0, _motion.room_of(0))
			_trace.append([_motion.room_of(0), float(placed.get("lift", 0.0)), float(placed.get("alpha", 1.0)), bool(placed.get("climb", false))])


## Runs minute by minute from the start until [param until] says stop (at most 20 minutes).
func _run_until(until: Callable) -> void:
	for minute: int in range(Fx.COOK_START - 1, Fx.COOK_START + 20):
		_routine.step(minute)
		for frame: int in FRAMES_PER_MINUTE:
			_motion.update(Mx.FRAME_MINUTES)
			if until.call(_motion.person(0, _motion.room_of(0))):
				return


func _frames_in(room: String) -> Array:
	return _trace.filter(func(f: Array) -> bool: return f[0] == room)


func test_going_down_sinks_into_the_stairwell_then_comes_down_the_kitchen_stairs() -> void:
	_run(Fx.COOK_START - 1, Fx.COOK_START + 8)
	var upstairs: Array = _frames_in("bedroom").map(func(f: Array) -> float: return f[1])
	var downstairs: Array = _frames_in("kitchen").map(func(f: Array) -> float: return f[1])
	assert_float(upstairs.min()).override_failure_message("no sinking upstairs").is_less(-0.3)
	assert_float(downstairs.max()).override_failure_message("no coming down from above").is_greater(1.5)
	assert_float(float(downstairs[downstairs.size() - 1])).override_failure_message("not back on the floor").is_equal(0.0)


func test_the_room_changes_once_and_the_person_is_invisible_at_the_crossing() -> void:
	_run(Fx.COOK_START - 1, Fx.COOK_START + 8)
	assert_int(_crossings.size()).is_equal(1)
	var at: int = int(_crossings[0][2])   # the frame of the crossing
	# within one frame's change of invisible on both sides (the crossing itself is at alpha 0)
	assert_float(float(_trace[at - 1][2])).override_failure_message("visible when leaving").is_less(0.1)
	assert_float(float(_trace[at][2])).override_failure_message("visible when arriving").is_less(0.1)


func test_lift_and_alpha_change_smoothly_frame_to_frame() -> void:
	_run(Fx.COOK_START - 1, Fx.COOK_START + 8)
	for i: int in range(1, _trace.size()):
		if _trace[i][0] != _trace[i - 1][0]:
			continue   # the crossing itself: checked above
		assert_float(absf(float(_trace[i][1]) - float(_trace[i - 1][1]))).is_less(0.25)
		assert_float(absf(float(_trace[i][2]) - float(_trace[i - 1][2]))).is_less(0.25)


func test_the_person_is_marked_as_climbing_only_on_the_stairs() -> void:
	_run(Fx.COOK_START - 1, Fx.COOK_START + 8)
	assert_bool(_trace.any(func(f: Array) -> bool: return f[3])).is_true()
	assert_bool(_trace[_trace.size() - 1][3]).is_false()
	for f: Array in _trace:
		if not f[3]:
			assert_float(float(f[1])).override_failure_message("lifted off the stairs").is_equal(0.0)


func test_a_fright_on_the_stairs_waits_until_the_stair_part_is_over() -> void:
	# a hold (fright) that comes mid-stairs must not freeze the person in mid-air
	var routines: Array[NpcRoutine] = [_routine]
	var stealth := StealthSystem.new(Fx.stealth_config(), _house, routines, MoraleSystem.new(Fx.morale_rules(), _house, routines),
		_layout, GhostNavigator.new(_house), "cellar", Vector2(0.5, 0.5))
	_motion.stealth = stealth
	_run_until(func(p: Dictionary) -> bool: return bool(p.get("climb", false)))
	var guard: int = 0
	assert_bool(bool(_motion.person(0, _motion.room_of(0)).get("climb", false))).override_failure_message("never reached the stairs").is_true()
	stealth._incidents[_routine.schedule.npc_id]["phase"] = StealthSystem.Phase.FRIGHT
	guard = 0
	while bool(_motion.person(0, _motion.room_of(0)).get("climb", false)) and guard < 4000:
		_motion.update(Mx.FRAME_MINUTES)
		guard += 1
	var now: Dictionary = _motion.person(0, _motion.room_of(0))
	assert_bool(bool(now.get("climb", false))).override_failure_message("still on the stairs: frozen").is_false()
	assert_float(float(now.get("lift", 0.0))).override_failure_message("left in mid-air").is_equal(0.0)
	assert_float(float(now.get("alpha", 1.0))).is_equal(1.0)


func test_the_stair_state_survives_a_save() -> void:
	_run_until(func(p: Dictionary) -> bool: return absf(float(p.get("lift", 0.0))) >= 0.1)
	var lift: float = float(_motion.person(0, _motion.room_of(0)).get("lift", 0.0))
	assert_float(absf(lift)).override_failure_message("never got onto the stairs").is_greater_equal(0.1)
	var saved: Dictionary = _motion.save_state()
	var other := FamilyMotion.new([_routine], _house, _layout, RoomPaths.new(_layout, Mx.config()), Mx.config())
	other.load_state(bytes_to_var(var_to_bytes(saved)))
	assert_float(float(other.person(0, other.room_of(0)).get("lift", 0.0))).is_equal(
		float(_motion.person(0, _motion.room_of(0)).get("lift", 0.0)))
