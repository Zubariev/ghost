## Sleepers on painted beds (2026-12-04): each family member lies as their own painted front head,
## cropped so the neck and collar are under the quilt; anyone without one keeps the code head.
extends GdUnitTestSuite

const FAMILY: Array[String] = ["father", "mother", "grandma", "grandpa", "son", "daughter"]


func test_every_family_member_has_a_painted_sleeping_head() -> void:
	for id: String in FAMILY:
		var head: Dictionary = FamilyArt.sleep_head(id)
		assert_bool(head.is_empty()).override_failure_message("no sleeping head for %s" % id).is_false()
		var tex: Texture2D = head["texture"]
		var region: Rect2 = head["region"]
		assert_object(tex).is_not_null()
		assert_float(region.size.x).is_equal(tex.get_size().x)
		assert_float(region.size.y).is_less(tex.get_size().y)    # the collar is cropped off
		assert_float(region.size.y).is_greater(tex.get_size().y * 0.5)
		assert_float(float(head["neck_x"])).is_between(0.0, tex.get_size().x)
		assert_float(float(head["px_per_m"])).is_greater(0.0)


func test_the_head_is_loaded_once_per_person() -> void:
	assert_object(FamilyArt.sleep_head("grandma")["texture"]).is_same(FamilyArt.sleep_head("grandma")["texture"])


func test_no_rig_or_no_head_texture_falls_back_to_the_code_head() -> void:
	assert_dict(FamilyArt.sleep_head("nobody")).is_empty()
	assert_dict(FamilyArt.sleep_head_of(null)).is_empty()
	var no_texture := CharacterRig.new({"id": "test", "views": {"front": {"foot": [0, 0], "parts": {
		"head": {"texture": "", "origin": [0, 0], "pivot": [10, 20], "parent": "", "z": 0}}}}})
	assert_dict(FamilyArt.sleep_head_of(no_texture)).is_empty()
	var no_front := CharacterRig.new({"id": "test", "views": {"side": {"foot": [0, 0], "parts": {}}}})
	assert_dict(FamilyArt.sleep_head_of(no_front)).is_empty()
