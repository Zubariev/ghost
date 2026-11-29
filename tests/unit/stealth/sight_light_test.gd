## The monocle's sight light (sprint 003, task S3-B3; decision D3): the bright core of each zone
## ends exactly where the person's detection does (same range and angle as stealth.json), a soft
## glow reaches a little beyond it and fades to nothing, the deep zone sits inside the wide one, and
## the light is brightest at the person and dims with distance but stays visible up to the edge.
extends GdUnitTestSuite

const ROOM := Vector2(5.0, 4.0)       # metres
const ORIGIN := Vector2(0.5, 0.5)     # uv
const FACING := Vector2(0, 1)         # looking toward the front
const RANGE_M: float = 2.5
const ANGLE_DEG: float = 120.0
const GLOW: float = 1.1


func _fan(reach_m: float) -> PackedVector2Array:
	return SightLight.fan(ORIGIN, FACING, ANGLE_DEG, reach_m, ROOM)


func test_the_core_ends_exactly_at_the_detection_range() -> void:
	var fan: PackedVector2Array = _fan(RANGE_M)
	assert_vector(fan[0]).is_equal(ORIGIN)
	for i: int in range(1, fan.size()):
		assert_float(((fan[i] - ORIGIN) * ROOM).length()).is_equal_approx(RANGE_M, 0.0001)


func test_the_core_spans_exactly_the_detection_angle_round_the_facing() -> void:
	var fan: PackedVector2Array = _fan(RANGE_M)
	var first: Vector2 = (fan[1] - ORIGIN) * ROOM
	var last: Vector2 = (fan[fan.size() - 1] - ORIGIN) * ROOM
	assert_float(rad_to_deg(first.angle_to(last))).is_equal_approx(ANGLE_DEG, 0.01)
	var middle: Vector2 = (fan[fan.size() / 2 + 1] - ORIGIN) * ROOM
	assert_float(rad_to_deg(absf(middle.angle_to(FACING * ROOM)))).is_less(ANGLE_DEG / float(SightLight.STEPS) + 0.01)


func test_the_glow_reaches_a_little_beyond_and_fades_to_nothing() -> void:
	var glow: PackedVector2Array = _fan(RANGE_M * GLOW)
	assert_float(((glow[1] - ORIGIN) * ROOM).length()).is_equal_approx(RANGE_M * GLOW, 0.0001)
	assert_float(SightLight.glow_alpha(1.0)).is_equal(0.0)        # at the glow's rim
	assert_float(SightLight.glow_alpha(0.0)).is_greater(0.0)


func test_the_light_dims_with_distance_but_the_edge_stays_visible() -> void:
	assert_float(SightLight.core_alpha(0.0, false)).is_greater(SightLight.core_alpha(1.0, false))
	assert_float(SightLight.core_alpha(1.0, false)).is_greater(0.05)   # the detection edge can be seen
	assert_float(SightLight.core_alpha(0.5, true)).is_greater(SightLight.core_alpha(0.5, false))   # deep is brighter


func test_the_shipped_numbers_keep_the_core_on_the_detection_zone() -> void:
	var sight: Dictionary = JsonData.read("res://assets/data/ghost/stealth.json")
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH).get("sight_light", {})
	assert_float(float(style.get("glow_factor", 0.0))).is_between(1.0, 1.2)
	for level: String in ["dark", "dim", "bright"]:   # one strength per RoomState.Light, the dark strongest
		assert_float(float(style["strength"][level])).is_between(1.0, 2.0)
	assert_float(float(style["strength"]["dark"])).is_greater_equal(float(style["strength"]["dim"]))
	for zone: String in ["peripheral", "deep"]:
		var reach: float = float(sight[zone + "_range"])
		var fan: PackedVector2Array = SightLight.fan(ORIGIN, FACING, float(sight[zone + "_angle_deg"]), reach, ROOM)
		assert_float(((fan[1] - ORIGIN) * ROOM).length()).is_equal_approx(reach, 0.0001)
