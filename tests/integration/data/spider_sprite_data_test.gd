## The attic spider's art data (user approval 2026-12-04; cutout rig, user decision 2026-12-04) is
## wired through visual_style.json → spider: the built rig loads with every part image, every pose
## animation's clip and the drop clip exist and sample, its named points sit on its parts in the
## painted order (thread on top, then abdomen, head, eyes), the telegraph clip is stretched to the
## web's wind-up, and the fallback sprite still loads.
extends GdUnitTestSuite

const ANIMS: Array[String] = ["idle", "hostile", "feed", "telegraph"]


func before_test() -> void:
	SpiderArt.reset()


func after_test() -> void:
	SpiderArt.reset()


func test_the_rig_loads_with_every_part_image() -> void:
	var r: CharacterRig = SpiderArt.rig()
	assert_object(r).is_not_null()
	var parts: Dictionary = r.views[SpiderArt.VIEW]["parts"]
	assert_int(parts.size()).is_greater_equal(20)
	for name: String in parts:
		var tex: String = String(parts[name]["texture"])
		if not tex.is_empty():
			assert_bool(ResourceLoader.exists(tex)).override_failure_message(tex).is_true()


func test_every_pose_animation_has_a_clip_that_samples() -> void:
	var r: CharacterRig = SpiderArt.rig()
	for anim: String in ANIMS + ["drop"]:
		var clip: String = SpiderArt.clip_name(anim)
		assert_bool(r.has_clip(clip)).override_failure_message(clip).is_true()
		for t: float in [0.0, 0.37, r.clip_length(clip) * 0.8]:
			var pose: Dictionary = r.sample(clip, t)
			assert_bool(pose.is_empty()).override_failure_message(clip).is_false()
			for part: String in pose:
				assert_bool(r.views[SpiderArt.VIEW]["parts"].has(part)).override_failure_message("%s: %s" % [clip, part]).is_true()


func test_the_points_sit_on_parts_in_painted_order() -> void:
	var r: CharacterRig = SpiderArt.rig()
	var parts: Dictionary = r.views[SpiderArt.VIEW]["parts"]
	for name: String in ["attach", "abdomen", "head", "eye_l", "eye_r"]:
		assert_bool(parts.has(SpiderArt.rig_point(name)["part"])).override_failure_message(name).is_true()
	var y := func(n: String) -> float: return (SpiderArt.rig_point(n)["at"] as Vector2).y
	assert_float(y.call("attach")).is_less(y.call("abdomen"))
	assert_float(y.call("abdomen")).is_less(y.call("head"))
	assert_float(y.call("head")).is_less(y.call("eye_l"))


func test_the_thread_and_eyes_follow_the_real_rig_in_the_wind_up() -> void:
	var r: CharacterRig = SpiderArt.rig()
	var pose: Dictionary = SpiderPose.compute("telegraph", 0.0, 1.0, 0.0, 110.0)
	var place: Dictionary = SpiderArt.rig_place(r, pose, 1.0, 1.0, Vector2(600, 500))
	var wound: Dictionary = r.sample("telegraph", 0.85)
	# the body rises in the wind-up: the thread's end and the eyes move up together
	var rise: float = SpiderArt.rig_screen(r, {}, "attach", place).y - SpiderArt.rig_screen(r, wound, "attach", place).y
	assert_float(rise).is_greater(3.0)
	var eye_rise: float = SpiderArt.rig_screen(r, {}, "eye_l", place).y - SpiderArt.rig_screen(r, wound, "eye_l", place).y
	assert_float(eye_rise).is_greater(3.0)


func test_the_telegraph_is_stretched_to_the_web_wind_up() -> void:
	var data: Dictionary = JsonData.read(SpiderArt.SPIDER_DATA_PATH)
	var want: float = float(data["web"]["telegraph_seconds"])
	assert_float(float(SpiderArt.config()["clip_seconds"]["telegraph"])).is_equal_approx(want, 0.0001)


func test_the_fallback_sprite_still_loads() -> void:
	var tex: Texture2D = SpiderArt.sprite()
	assert_object(tex).is_not_null()
	var bounds := Rect2(Vector2.ZERO, tex.get_size())
	for key: String in ["attach", "abdomen", "head"]:
		assert_bool(bounds.has_point(SpiderArt.point(key))).override_failure_message(key).is_true()
	assert_int(SpiderArt.eyes().size()).is_equal(2)
