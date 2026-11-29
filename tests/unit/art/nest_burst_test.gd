## The nest burst (sprint 003, task S3-F1): a short, non-blocking show when a nest dirties a room.
## It lasts at most 1.5 s and then is over; 6–8 tiny spiders run out from the ghost and fade to
## nothing; web threads creep from the ghost to the room's corners; the same use always plays the
## same way; with reduced motion there is no movement, only a brief fade.
extends GdUnitTestSuite

const CONFIG := {"seconds": 1.4, "reduced_seconds": 0.6, "spiders": 7, "scatter_m": 1.6}
const AT := Vector2(0.5, 0.6)
const SIZE := Vector2(5.0, 4.0)


func _burst(reduced: bool = false) -> NestBurst:
	var burst := NestBurst.new(CONFIG)
	burst.start("kitchen", AT, SIZE, reduced)
	return burst


func test_it_lasts_at_most_one_and_a_half_seconds_then_is_over() -> void:
	var burst: NestBurst = _burst()
	assert_bool(burst.is_active()).is_true()
	burst.tick(1.39)
	assert_bool(burst.is_active()).is_true()
	burst.tick(0.02)
	assert_bool(burst.is_active()).is_false()
	assert_float(burst.duration()).is_less_equal(1.5)


func test_six_to_eight_spiders_run_outward_and_fade_to_nothing() -> void:
	var burst: NestBurst = _burst()
	var start: Array = burst.spiders()
	assert_int(start.size()).is_between(6, 8)
	burst.tick(0.7)
	var middle: Array = burst.spiders()
	for i: int in middle.size():
		var near: float = ((Vector2(start[i]["uv"]) - AT) * SIZE).length()
		var far: float = ((Vector2(middle[i]["uv"]) - AT) * SIZE).length()
		assert_float(far).is_greater(near)
	burst.tick(0.69)
	for spider: Dictionary in burst.spiders():
		assert_float(float(spider["alpha"])).is_less(0.05)


func test_spiders_stay_on_the_floor() -> void:
	var burst: NestBurst = _burst()
	for step: int in 14:
		burst.tick(0.1)
		for spider: Dictionary in burst.spiders():
			var uv: Vector2 = spider["uv"]
			assert_bool(uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0).is_true()


func test_web_threads_creep_from_the_ghost_to_the_corners() -> void:
	var burst: NestBurst = _burst()
	var threads: Array = burst.threads()
	assert_int(threads.size()).is_greater_equal(4)
	assert_float(float(threads[0]["reach"])).is_equal_approx(0.0, 0.001)
	burst.tick(1.0)
	for thread: Dictionary in burst.threads():
		assert_vector(thread["from"]).is_equal(AT)
		assert_float(float(thread["reach"])).is_equal_approx(1.0, 0.001)


func test_the_same_use_plays_the_same_way() -> void:
	var a: NestBurst = _burst()
	var b: NestBurst = _burst()
	a.tick(0.5)
	b.tick(0.5)
	assert_str(var_to_str(a.spiders())).is_equal(var_to_str(b.spiders()))


func test_reduced_motion_is_a_brief_fade_with_nothing_moving() -> void:
	var burst: NestBurst = _burst(true)
	assert_array(burst.spiders()).is_empty()
	assert_array(burst.threads()).is_empty()
	assert_float(burst.duration()).is_less_equal(0.6)
	assert_float(burst.veil_alpha()).is_greater(0.0)
	burst.tick(0.61)
	assert_bool(burst.is_active()).is_false()
	assert_float(burst.veil_alpha()).is_equal(0.0)


func test_the_shipped_numbers_keep_it_short_and_six_to_eight_spiders() -> void:
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH).get("nest_burst", {})
	assert_float(float(style.get("seconds", 9.0))).is_less_equal(1.5)
	assert_float(float(style.get("reduced_seconds", 9.0))).is_less_equal(0.8)
	assert_int(int(style.get("spiders", 0))).is_between(6, 8)
