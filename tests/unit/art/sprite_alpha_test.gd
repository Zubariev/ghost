## The sprite alpha measures (sprint 003, P0): a halo reads high, a clean cut-out low; a hole in a
## solid region is found, a solid region reads 0.
extends GdUnitTestSuite


func _sprite(edge_colour: Color) -> Image:
	# a 10×10 opaque dark square with a one-pixel half-transparent border of [edge_colour]
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in 12:
		for x: int in 12:
			var border: bool = x == 0 or y == 0 or x == 11 or y == 11
			img.set_pixel(x, y, Color(edge_colour, 0.5) if border else Color(0.2, 0.15, 0.1, 1.0))
	return img


func test_a_white_border_is_a_halo_and_a_dark_one_is_clean() -> void:
	assert_float(SpriteAlpha.bright_fringe_share(_sprite(Color.WHITE))).is_equal(1.0)
	assert_float(SpriteAlpha.bright_fringe_share(_sprite(Color(0.3, 0.2, 0.1)))).is_equal(0.0)


func test_an_image_without_edge_pixels_has_no_halo() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	assert_float(SpriteAlpha.bright_fringe_share(img)).is_equal(0.0)


func test_holes_are_found_inside_a_solid_region() -> void:
	var img := _sprite(Color.BLACK)
	var inner := Rect2i(1, 1, 10, 10)
	assert_float(SpriteAlpha.hole_share(img, inner)).is_equal(0.0)
	img.set_pixel(5, 5, Color(0.2, 0.15, 0.1, 0.4))   # one see-through pixel of 100
	assert_float(SpriteAlpha.hole_share(img, inner)).is_equal_approx(0.01, 0.0001)
	assert_float(SpriteAlpha.hole_share(img, Rect2i(0, 0, 12, 12))).is_greater(0.3)   # the border counts too


func test_a_white_rim_round_a_dark_figure_is_a_halo_but_the_edge_of_a_white_figure_is_not() -> void:
	var dark_figure := _sprite(Color.WHITE)   # dark inside, white half-transparent rim
	assert_float(SpriteAlpha.halo_share(dark_figure)).is_equal(1.0)
	var white_figure := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	white_figure.fill(Color(0, 0, 0, 0))
	for y: int in 12:
		for x: int in 12:
			var border: bool = x == 0 or y == 0 or x == 11 or y == 11
			white_figure.set_pixel(x, y, Color(1, 1, 1, 0.5) if border else Color(0.95, 0.95, 0.92, 1.0))
	assert_float(SpriteAlpha.bright_fringe_share(white_figure)).is_equal(1.0)   # the crude measure counts it
	assert_float(SpriteAlpha.halo_share(white_figure)).is_equal(0.0)           # the halo measure does not
