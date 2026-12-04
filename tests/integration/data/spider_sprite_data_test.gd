## The approved painted spider (2026-12-04) is wired through visual_style.json → spider: the sprite
## loads, its points lie inside it, every pose animation has a clip, and any listed frames load.
extends GdUnitTestSuite

const ANIMS: Array[String] = ["idle", "hostile", "feed", "telegraph"]


func before_test() -> void:
	SpiderArt.reset()


func after_test() -> void:
	SpiderArt.reset()


func test_the_painted_sprite_loads_for_every_animation() -> void:
	for anim: String in ANIMS:
		assert_object(SpiderArt.texture_for(anim, 0.3)).override_failure_message(anim).is_not_null()


func test_the_sprite_points_lie_inside_the_image() -> void:
	var size: Vector2 = SpiderArt.texture_for("idle", 0.0).get_size()
	var bounds := Rect2(Vector2.ZERO, size)
	for key: String in ["attach", "abdomen", "head"]:
		assert_bool(bounds.has_point(SpiderArt.point("idle", key))).override_failure_message(key).is_true()
	assert_int(SpiderArt.eyes("idle").size()).is_equal(2)
	# hanging abdomen up: the thread meets the top, the head is below the abdomen
	assert_float(SpiderArt.point("idle", "attach").y).is_less(SpiderArt.point("idle", "abdomen").y)
	assert_float(SpiderArt.point("idle", "head").y).is_greater(SpiderArt.point("idle", "abdomen").y)


func test_every_pose_animation_has_a_clip_and_its_frames_load() -> void:
	for anim: String in ANIMS:
		var clip: Dictionary = SpiderArt.clip(anim)
		assert_bool(clip.has("fps")).override_failure_message(anim).is_true()
		for path: Variant in clip.get("frames", []):
			assert_bool(ResourceLoader.exists(String(path))).override_failure_message(String(path)).is_true()
