## The trash bin's shake (sprint 003, task S3-E2 (7)): when something goes into the bin it rocks on
## its base and hops a little, settling within half a second; it starts at rest and ends at rest;
## a second drop restarts it; with reduced motion it does not move.
extends GdUnitTestSuite

const CONFIG := {"seconds": 0.5, "degrees": 6.0, "hop_px": 4.0, "wobbles": 3.0}


func test_it_rocks_and_hops_then_settles_at_rest() -> void:
	var shake := BinShake.new(CONFIG)
	shake.start(false)
	assert_float(shake.angle_deg()).is_equal_approx(0.0, 0.001)   # from rest, no jump
	var biggest: float = 0.0
	var hopped: float = 0.0
	for step: int in 10:
		shake.tick(0.04)
		biggest = maxf(biggest, absf(shake.angle_deg()))
		hopped = maxf(hopped, shake.hop_px())
	assert_float(biggest).is_between(2.0, 6.0)
	assert_float(hopped).is_greater(1.0)
	shake.tick(0.2)
	assert_bool(shake.is_active()).is_false()
	assert_float(shake.angle_deg()).is_equal(0.0)
	assert_float(shake.hop_px()).is_equal(0.0)


func test_a_second_drop_restarts_it() -> void:
	var shake := BinShake.new(CONFIG)
	shake.start(false)
	shake.tick(0.45)
	shake.start(false)
	shake.tick(0.2)
	assert_bool(shake.is_active()).is_true()


func test_reduced_motion_does_not_move_it() -> void:
	var shake := BinShake.new(CONFIG)
	shake.start(true)
	for step: int in 10:
		shake.tick(0.04)
		assert_float(shake.angle_deg()).is_equal(0.0)
		assert_float(shake.hop_px()).is_equal(0.0)


func test_the_shipped_numbers_keep_it_short_and_small() -> void:
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH).get("bin_shake", {})
	assert_float(float(style.get("seconds", 9.0))).is_less_equal(0.6)
	assert_float(float(style.get("degrees", 99.0))).is_less_equal(8.0)
