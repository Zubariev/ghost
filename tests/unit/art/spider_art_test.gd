## The painted spider follows its pose (sprint 002, P4, task S2-05; sprite approved 2026-12-04): the
## image's abdomen sits on the pose's body point, it scales with size and depth so its head lands on
## the pose's head, the wind-up squashes it toward the thread, and clips map pose animations to
## frame lists from the data (visual_style.json → spider).
extends GdUnitTestSuite

const FOOT := Vector2(600, 500)
const TEX := Vector2(395, 395)


## A spider entry like visual_style.json's, with frames on the feed clip only.
static func _cfg() -> Dictionary:
	return {
		"sprite": "res://missing/spider.png",
		"attach": [198, 4], "abdomen": [197.5, 76], "head": [197.5, 178.5], "eyes": [[186, 202], [208.5, 202]],
		"clip_for": {"hostile": "idle"},
		"clips": {
			"idle": {"fps": 8, "loop": true, "frames": []},
			"feed": {"fps": 4, "loop": true, "frames": ["res://a.png", "res://b.png", "res://c.png"],
				"abdomen": [500, 300], "head": [500, 700]},
			"telegraph": {"fps": 10, "loop": false, "frames": []},
		},
	}


func before_test() -> void:
	SpiderArt.configure(_cfg())


func after_test() -> void:
	SpiderArt.reset()


func _pose(anim: String = "idle", size: float = 1.0) -> Dictionary:
	return SpiderPose.compute(anim, 0.0, size, 0.0, 110.0)


func _px(rect: Rect2, p: Vector2) -> Vector2:
	return rect.position + p * (rect.size / TEX)


func test_the_painted_abdomen_sits_on_the_pose_body_point() -> void:
	var pose: Dictionary = _pose()
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	assert_vector(_px(rect, SpiderArt.point("idle", "abdomen"))).is_equal_approx(FOOT + Vector2(pose["body"]), Vector2(0.01, 0.01))


func test_the_painted_head_lands_on_the_pose_head() -> void:
	var pose: Dictionary = _pose("idle", 1.3)
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.3, 1.0, FOOT, TEX)
	assert_vector(_px(rect, SpiderArt.point("idle", "head"))).is_equal_approx(FOOT + Vector2(pose["head"]), Vector2(0.5, 0.5))


func test_the_body_grows_with_size_and_depth() -> void:
	var pose: Dictionary = _pose()
	var small: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	assert_float(SpiderArt.body_rect(pose, 1.6, 1.0, FOOT, TEX).size.x).is_equal_approx(small.size.x * 1.6, 0.01)
	assert_float(SpiderArt.body_rect(pose, 1.0, 0.5, FOOT, TEX).size.x).is_equal_approx(small.size.x * 0.5, 0.01)


func test_the_wind_up_squashes_toward_the_thread_so_the_head_meets_the_pose() -> void:
	var pose: Dictionary = _pose("telegraph")
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	var moved: Rect2 = SpiderArt.moved_rect(rect, pose, 1.0, 1.0, FOOT, TEX)
	assert_float(moved.size.y).is_less(rect.size.y)
	assert_float(moved.size.x).is_greater(rect.size.x)
	assert_vector(_px(moved, SpiderArt.point("telegraph", "attach"))).is_equal_approx(_px(rect, SpiderArt.point("telegraph", "attach")), Vector2(0.01, 0.01))
	assert_float(_px(moved, SpiderArt.point("telegraph", "head")).y).is_equal_approx(FOOT.y + Vector2(pose["head"]).y, 0.5)


func test_idle_is_not_squashed() -> void:
	var pose: Dictionary = _pose()
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	assert_object(SpiderArt.moved_rect(rect, pose, 1.0, 1.0, FOOT, TEX)).is_equal(rect)


func test_pose_animations_map_to_clips() -> void:
	assert_str(SpiderArt.clip_name("hostile")).is_equal("idle")
	assert_str(SpiderArt.clip_name("feed")).is_equal("feed")
	assert_bool(SpiderArt.has_frames("feed")).is_true()
	assert_bool(SpiderArt.has_frames("idle")).is_false()
	assert_bool(SpiderArt.has_frames("hostile")).is_false()


func test_a_frame_clip_uses_its_own_canvas_points() -> void:
	assert_vector(SpiderArt.point("feed", "abdomen")).is_equal(Vector2(500, 300))
	assert_vector(SpiderArt.point("feed", "attach")).is_equal(Vector2(198, 4))   # not overridden: the sprite's
	assert_vector(SpiderArt.point("idle", "abdomen")).is_equal(Vector2(197.5, 76))


func test_missing_images_give_no_texture_so_the_code_spider_draws() -> void:
	assert_object(SpiderArt.texture_for("idle", 0.0)).is_null()
	assert_object(SpiderArt.texture_for("feed", 0.6)).is_null()
