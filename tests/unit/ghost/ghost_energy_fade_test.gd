## The ghost fades with his energy (user decision 2026-12-04; ghost.json "energy_opacity"): the
## multiplier is min_alpha at 0 energy, 1 at full, never decreasing in between, clamped outside.
extends GdUnitTestSuite

const MIN_ALPHA: float = 0.25


func _fade(exponent: float = 1.0) -> GhostEnergyFade:
	return GhostEnergyFade.new({"energy_opacity": {"min_alpha": MIN_ALPHA, "exponent": exponent}})


func test_empty_is_min_alpha_and_full_is_opaque() -> void:
	for exponent: float in [0.5, 1.0, 2.0]:
		var fade: GhostEnergyFade = _fade(exponent)
		assert_float(fade.alpha(0.0)).is_equal_approx(MIN_ALPHA, 0.0001)
		assert_float(fade.alpha(1.0)).is_equal_approx(1.0, 0.0001)


func test_less_energy_is_never_more_opaque() -> void:
	for exponent: float in [0.5, 1.0, 2.0]:
		var fade: GhostEnergyFade = _fade(exponent)
		var last: float = fade.alpha(0.0)
		for step: int in range(1, 21):
			var a: float = fade.alpha(step / 20.0)
			assert_float(a).is_greater_equal(last)
			last = a
		assert_float(fade.alpha(0.5)).is_between(MIN_ALPHA, 1.0)


func test_fractions_outside_zero_to_one_are_clamped() -> void:
	var fade: GhostEnergyFade = _fade()
	assert_float(fade.alpha(-0.5)).is_equal_approx(MIN_ALPHA, 0.0001)
	assert_float(fade.alpha(1.7)).is_equal_approx(1.0, 0.0001)


func test_without_config_the_ghost_does_not_fade() -> void:
	var fade := GhostEnergyFade.new({})
	assert_float(fade.alpha(0.0)).is_equal_approx(1.0, 0.0001)


func test_fraction_of_energy_and_of_none() -> void:
	var energy := GhostEnergy.new({"max": 80.0, "start": 20.0})
	assert_float(GhostEnergyFade.fraction_of(energy)).is_equal_approx(0.25, 0.0001)
	assert_float(GhostEnergyFade.fraction_of(null)).is_equal_approx(1.0, 0.0001)
