## Night lights (sprint 003, S3-A1, 2026-11-29): the front yard's house windows and the oak's lantern
## have light masks, which the room grade keeps lit at night; rooms without one have none, and a
## mask's place is handed to the grade in screen UV.
extends GdUnitTestSuite


func _style() -> Dictionary:
	return JsonData.read(PropVisuals.STYLE_PATH)


func test_the_front_yard_house_front_has_a_light_mask() -> void:
	var surfaces := RoomSurfaces.new(_style()["surfaces"])
	assert_object(surfaces.backdrop_lights("front_yard")).is_not_null()
	assert_object(surfaces.backdrop_lights("kitchen")).is_null()


func test_the_oak_lantern_has_a_light_mask() -> void:
	var visuals := PropVisuals.new(_style())
	assert_object(visuals.night_light("swing_oak")).is_not_null()
	assert_object(visuals.night_light("armchair")).is_null()


func test_a_screen_rect_becomes_screen_uv() -> void:
	var uv: Vector4 = RoomStage.screen_uv_rect(Rect2(320, 180, 640, 360), Vector2(1280, 720))
	assert_vector(uv).is_equal(Vector4(0.25, 0.25, 0.5, 0.5))


## Regression (2026-11-29 capture): the front yard's grass beds (decor rugs) were never drawn, since
## decor outside storybook rooms is drawn only when it has a painting and a rug's painting is its
## texture, not a sprite.
func test_a_decor_rug_with_a_texture_counts_as_painted() -> void:
	var style: Dictionary = _style()
	var visuals := PropVisuals.new(style)
	var surfaces := RoomSurfaces.new(style["surfaces"])
	assert_bool(RoomStage.decor_has_art({"kind": "rug", "variant": "grass_bed"}, visuals, surfaces, "front_yard")).is_true()
	assert_bool(RoomStage.decor_has_art({"kind": "fountain"}, visuals, surfaces, "front_yard")).is_true()
	assert_bool(RoomStage.decor_has_art({"kind": "no_such_thing"}, visuals, surfaces, "front_yard")).is_false()


## Regression (2026-11-29 capture): the front yard is darkened by the room tint, not the storybook
## grade, so its lights must come back through the tinted-room pass: shown at night when the room
## has lights and is not graded, hidden otherwise.
func test_the_tinted_room_pass_shows_only_for_lit_rooms_at_night() -> void:
	var overlay: ColorRect = auto_free(NightLights.make_overlay(Vector2(1280, 720)))
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var lights: Array = [[tex, Rect2(320, 0, 640, 300)]]
	NightLights.update_overlay(overlay, lights, false, 1.0, Color(0.3, 0.32, 0.46))
	assert_bool(overlay.visible).is_true()
	NightLights.update_overlay(overlay, lights, true, 1.0, Color.WHITE)
	assert_bool(overlay.visible).override_failure_message("graded rooms keep their lights in the grade").is_false()
	NightLights.update_overlay(overlay, lights, false, 0.0, Color.WHITE)
	assert_bool(overlay.visible).override_failure_message("by day").is_false()
	NightLights.update_overlay(overlay, [], false, 1.0, Color(0.3, 0.32, 0.46))
	assert_bool(overlay.visible).override_failure_message("no lights").is_false()
