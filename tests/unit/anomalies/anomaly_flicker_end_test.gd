## After the figure in the flicker (capture feedback 2026-12-05: a shot after the sequence was dark
## again): once the last burst and the fright are over the workshop stays lit, the figure gone and
## nobody frightened, in both motion settings; it plays again only when fired again. Time injected.
extends GdUnitTestSuite

const FIRED: float = 10.0
const SAMPLE: float = 0.01


func _cfg() -> Dictionary:
	return {"start_delay": 0.4, "flashes": 3, "patterns": [[0.1, 0.05, 0.2], [0.08, 0.06, 0.1, 0.04, 0.25]],
		"gap_seconds": 0.6, "dark_level": 0.92, "fright_seconds": 3.0,
		"reduced": {"flashes": 2, "patterns": [[0.9]], "gap_seconds": 1.5, "dark_level": 0.5}}


func _dark_after(f: AnomalyFlicker, from_s: float, seconds: float, reduced: bool) -> int:
	var dark: int = 0
	var t: float = from_s
	while t < from_s + seconds:
		if f.darkness(t, reduced) > 0.0 or f.flash_index(t, reduced) >= 0:
			dark += 1
		t += SAMPLE
	return dark


func test_the_room_stays_lit_after_the_sequence() -> void:
	for reduced: bool in [false, true]:
		var f := AnomalyFlicker.new(_cfg())
		f.start(FIRED, ["father"] as Array[String])
		var end_s: float = FIRED + f.sequence_seconds(reduced)
		assert_int(_dark_after(f, end_s + SAMPLE, 120.0, reduced)).override_failure_message(str(reduced)).is_equal(0)
		assert_bool(f.is_frightened("father", f.fright_end_s(reduced) + SAMPLE, reduced)).is_false()


func test_the_sequence_had_dark_cuts_before_its_end() -> void:
	var f := AnomalyFlicker.new(_cfg())
	f.start(FIRED, ["father"] as Array[String])
	assert_int(_dark_after(f, FIRED, f.sequence_seconds(false), false)).is_greater(0)
