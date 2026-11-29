## Shipped sprites fixed in sprint 003 stay clean (tasks S3-A3, S3-F2, S3-F3): no solid grey
## background rim round the outline, no white halo on the edge. Each sprite joins this list when it
## is repaired or replaced; the measures are in SpriteAlpha.
extends GdUnitTestSuite

## path -> the largest allowed grey-rim share of its outline.
const GREY_RIM_MAX: Dictionary = {
	"res://assets/art/props/workshop/tool_rack.png": 0.05,
}


func test_fixed_sprites_have_no_grey_background_rim() -> void:
	for path: String in GREY_RIM_MAX:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		var share: float = SpriteAlpha.grey_rim_share(img)
		assert_float(share).override_failure_message("%s: grey rim %.3f" % [path.get_file(), share]).is_less_equal(float(GREY_RIM_MAX[path]))


## The easel (S3-F3): its paper canvas is whole (the old cut left a third of it see-through) and
## its edge has no white halo. Canvas rectangle in image px, measured on the shipped sprite.
const EASEL: String = "res://assets/art/props/children_bedroom/easel.png"
const EASEL_CANVAS := Rect2i(8, 51, 76, 100)
const FRINGE_MAX: float = 0.05   # the audit threshold set in P0 (sprint 003)


func test_the_easel_canvas_is_whole_and_unhaloed() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(EASEL))
	assert_float(SpriteAlpha.hole_share(img, EASEL_CANVAS)).is_less_equal(0.005)
	assert_float(SpriteAlpha.bright_fringe_share(img)).is_less_equal(FRINGE_MAX)


## The workshop's new and replaced sprites (S3-A3 AC 2, 2026-11-29): no bright fringe past the audit
## threshold. (Their grey-rim share is not limited: grey iron and pale glass edges are paint, not a
## left-over background.)
const WORKSHOP_NEW: Array[String] = ["window_closed", "window_open", "shelves_jars", "pegboard_tools", "stool", "sacks",
	"vice_stand", "lantern", "sawhorse", "plank_stack"]


func test_the_workshops_new_sprites_pass_the_alpha_audit() -> void:
	for name: String in WORKSHOP_NEW:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/props/workshop/%s.png" % name))
		assert_float(SpriteAlpha.bright_fringe_share(img)).override_failure_message("%s: bright fringe" % name).is_less_equal(FRINGE_MAX)
