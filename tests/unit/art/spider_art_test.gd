## The attic spider's drawing follows its pose (sprint 002, P4, task S2-05; cutout rig, user decision
## 2026-12-04): the rig's abdomen sits on the pose's body point, scaled so its head lies
## SpiderPose.HEAD_OFFSET × size × depth below; the thread attach and the eyes follow the rig as its
## parts move; without the rig the still sprite is placed the same way, and without that the code
## spider draws. Fixture rig and settings, no files.
extends GdUnitTestSuite

const FOOT := Vector2(600, 500)
const TEX := Vector2(395, 395)


## A spider entry like visual_style.json's fallback sprite points (the image itself is missing).
static func _cfg() -> Dictionary:
	return {
		"sprite": "res://missing/spider.png",
		"attach": [198, 4], "abdomen": [197.5, 76], "head": [197.5, 178.5], "eyes": [[186, 202], [208.5, 202]],
		"clip_for": {"hostile": "idle"},
	}


## A rig with one image-less "hang" part (pivot at the attach point) carrying a "ceph" child; its
## idle clip swings the hang a quarter turn by t = 1.
static func _rig() -> CharacterRig:
	var part := func(pivot: Array, parent: String) -> Dictionary:
		return {"texture": "", "origin": [0, 0], "pivot": pivot, "parent": parent, "z": 0}
	return CharacterRig.new({
		"views": {"front": {"foot": [100, 200], "px_per_m": 100.0, "parts": {
			"hang": part.call([100, 0], ""), "abdomen": part.call([100, 40], "hang"), "ceph": part.call([100, 40], "hang")}}},
		"clips": {"idle": {"length": 2.0, "loop": true, "tracks": {"hang": [[0, 0], [1, 90], [2, 0]]}}},
	})


static func _points() -> Dictionary:
	return {"attach": {"part": "abdomen", "at": [100, 0]}, "abdomen": {"part": "abdomen", "at": [100, 20]},
		"head": {"part": "ceph", "at": [100, 70]}, "eye_l": {"part": "ceph", "at": [90, 80]}, "eye_r": {"part": "ceph", "at": [110, 80]}}


func before_test() -> void:
	SpiderArt.configure(_cfg())


func after_test() -> void:
	SpiderArt.reset()


func _pose(anim: String = "idle", size: float = 1.0) -> Dictionary:
	return SpiderPose.compute(anim, 0.0, size, 0.0, 110.0)


func _px(rect: Rect2, p: Vector2) -> Vector2:
	return rect.position + p * (rect.size / TEX)


func test_the_rig_abdomen_sits_on_the_pose_body_point_and_the_head_below() -> void:
	var r: CharacterRig = _rig()
	SpiderArt.use_rig(r, _points())
	var pose: Dictionary = _pose("idle", 1.3)
	var place: Dictionary = SpiderArt.rig_place(r, pose, 1.3, 0.8, FOOT)
	var body: Vector2 = FOOT + Vector2(pose["body"]) * 0.8
	assert_vector(SpiderArt.rig_screen(r, {}, "abdomen", place)).is_equal_approx(body, Vector2(0.01, 0.01))
	var head: Vector2 = SpiderArt.rig_screen(r, {}, "head", place)
	assert_float(head.distance_to(body)).is_equal_approx(SpiderPose.HEAD_OFFSET * 1.3 * 0.8, 0.01)
	assert_float(head.y).is_greater(body.y)


func test_the_rig_grows_with_size() -> void:
	var r: CharacterRig = _rig()
	SpiderArt.use_rig(r, _points())
	var small: float = float(SpiderArt.rig_place(r, _pose(), 1.0, 1.0, FOOT)["k"])
	assert_float(float(SpiderArt.rig_place(r, _pose(), 1.6, 1.0, FOOT)["k"])).is_equal_approx(small * 1.6, 0.0001)


func test_the_thread_attach_and_the_eyes_follow_the_rig() -> void:
	var r: CharacterRig = _rig()
	SpiderArt.use_rig(r, _points())
	var place: Dictionary = SpiderArt.rig_place(r, _pose(), 1.0, 1.0, FOOT)
	var swung: Dictionary = r.sample("idle", 1.0)   # the hang turned 90° about the attach point
	var attach: Vector2 = SpiderArt.rig_screen(r, {}, "attach", place)
	assert_vector(SpiderArt.rig_screen(r, swung, "attach", place)).is_equal_approx(attach, Vector2(0.01, 0.01))
	var eye: Vector2 = SpiderArt.rig_screen(r, {}, "eye_l", place)
	var eye_swung: Vector2 = SpiderArt.rig_screen(r, swung, "eye_l", place)
	assert_float(eye_swung.distance_to(eye)).is_greater(1.0)
	# turned about the attach point: the same distance from it, now to its left (+90° is clockwise)
	assert_float(eye_swung.distance_to(attach)).is_equal_approx(eye.distance_to(attach), 0.01)
	assert_float(eye_swung.x).is_less(attach.x)


func test_the_rig_pose_comes_from_the_animator() -> void:
	var r: CharacterRig = _rig()
	SpiderArt.use_rig(r, _points())
	var pose: Dictionary = _pose()
	SpiderArt.rig_pose(r, pose)
	pose["t"] = 1.0
	assert_float(float(SpiderArt.rig_pose(r, pose)["hang"][0])).is_equal_approx(90.0, 0.01)


func test_without_the_rig_the_painted_abdomen_sits_on_the_pose_body_point() -> void:
	SpiderArt.use_rig(null, {})
	var pose: Dictionary = _pose()
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	assert_vector(_px(rect, SpiderArt.point("abdomen"))).is_equal_approx(FOOT + Vector2(pose["body"]), Vector2(0.01, 0.01))


func test_without_the_rig_the_painted_head_lands_on_the_pose_head() -> void:
	var pose: Dictionary = _pose("idle", 1.3)
	var rect: Rect2 = SpiderArt.body_rect(pose, 1.3, 1.0, FOOT, TEX)
	assert_vector(_px(rect, SpiderArt.point("head"))).is_equal_approx(FOOT + Vector2(pose["head"]), Vector2(0.5, 0.5))


func test_the_sprite_grows_with_size_and_depth() -> void:
	var pose: Dictionary = _pose()
	var small: Rect2 = SpiderArt.body_rect(pose, 1.0, 1.0, FOOT, TEX)
	assert_float(SpiderArt.body_rect(pose, 1.6, 1.0, FOOT, TEX).size.x).is_equal_approx(small.size.x * 1.6, 0.01)
	assert_float(SpiderArt.body_rect(pose, 1.0, 0.5, FOOT, TEX).size.x).is_equal_approx(small.size.x * 0.5, 0.01)


func test_pose_animations_map_to_clips() -> void:
	assert_str(SpiderArt.clip_name("hostile")).is_equal("idle")
	assert_str(SpiderArt.clip_name("feed")).is_equal("feed")


func test_no_rig_setting_and_missing_images_leave_the_code_spider() -> void:
	assert_object(SpiderArt.rig()).is_null()
	assert_object(SpiderArt.sprite()).is_null()
