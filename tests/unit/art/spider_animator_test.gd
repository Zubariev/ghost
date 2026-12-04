## The spider's clip timing (cutout rig, user decision 2026-12-04): hostile plays the idle clip
## faster and stronger, the telegraph is stretched to the web's wind-up, a new animation restarts
## its clip and blends in, and the drop clip is blended by the drop amount. Fixture rig, no files.
extends GdUnitTestSuite


static func _rig() -> CharacterRig:
	return CharacterRig.new({
		"views": {"front": {"foot": [0, 0], "px_per_m": 100.0, "parts": {
			"a": {"texture": "", "origin": [0, 0], "pivot": [0, 0], "parent": "", "z": 0}}}},
		"clips": {
			"idle": {"length": 2.0, "loop": true, "tracks": {"a": [[0, 0], [1, 10], [2, 0]]}},
			"feed": {"length": 1.0, "loop": true, "tracks": {"a": [[0, 5], [1, 5]]}},
			"telegraph": {"length": 1.2, "loop": false, "tracks": {"a": [[0, 0], [1.2, 30]]}},
			"drop": {"length": 1.0, "loop": true, "tracks": {"a": [[0, -20], [1, -20]]}},
		},
	})


static func _cfg() -> Dictionary:
	return {"clip_for": {"hostile": "idle"}, "hostile": {"speed": 2.0, "amount": 1.5},
		"blend_seconds": 0.25, "clip_seconds": {"telegraph": 2.4}}


func _rot(p: Dictionary) -> float:
	return float(p["a"][0])


func test_idle_samples_its_clip() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "idle", 0.0, 0.0, _cfg())
	assert_float(_rot(anim.pose(_rig(), "idle", 1.0, 0.0, _cfg()))).is_equal_approx(10.0, 0.001)


func test_hostile_plays_idle_faster_and_stronger() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "hostile", 0.0, 0.0, _cfg())
	# half a second at double speed is the idle peak, times 1.5
	assert_float(_rot(anim.pose(_rig(), "hostile", 0.5, 0.0, _cfg()))).is_equal_approx(15.0, 0.001)


func test_the_telegraph_is_stretched_to_the_wind_up() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "telegraph", 10.0, 0.0, _cfg())
	assert_float(_rot(anim.pose(_rig(), "telegraph", 11.2, 0.0, _cfg()))).is_equal_approx(15.0, 0.001)
	assert_float(_rot(anim.pose(_rig(), "telegraph", 12.4, 0.0, _cfg()))).is_equal_approx(30.0, 0.001)


func test_a_new_animation_restarts_its_clip_and_blends_in() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "idle", 0.0, 0.0, _cfg())
	assert_float(_rot(anim.pose(_rig(), "idle", 1.0, 0.0, _cfg()))).is_equal_approx(10.0, 0.001)
	# the switch starts from the last idle pose ...
	assert_float(_rot(anim.pose(_rig(), "feed", 1.0, 0.0, _cfg()))).is_equal_approx(10.0, 0.001)
	# ... and is all feed once the blend is over
	assert_float(_rot(anim.pose(_rig(), "feed", 1.3, 0.0, _cfg()))).is_equal_approx(5.0, 0.001)


func test_the_drop_clip_blends_in_by_the_drop_amount() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "feed", 0.0, 0.0, _cfg())
	assert_float(_rot(anim.pose(_rig(), "feed", 0.5, 0.5, _cfg()))).is_equal_approx(-7.5, 0.001)
	assert_float(_rot(anim.pose(_rig(), "feed", 0.6, 1.0, _cfg()))).is_equal_approx(-20.0, 0.001)


func test_time_going_back_restarts_without_a_blend() -> void:
	var anim := SpiderAnimator.new()
	anim.pose(_rig(), "idle", 5.0, 0.0, _cfg())
	anim.pose(_rig(), "feed", 5.1, 0.0, _cfg())
	assert_float(_rot(anim.pose(_rig(), "idle", 0.0, 0.0, _cfg()))).is_equal_approx(0.0, 0.001)
