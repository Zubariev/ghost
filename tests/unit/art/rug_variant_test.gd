## Rug variants (sprint 003, task S3-A6): a rug names its own texture in surfaces.rugs; an unknown
## or empty variant, or a missing file, falls back to the house's default rug.
extends GdUnitTestSuite

const DEFAULT := "res://assets/art/surfaces/rug_persian.png"


func _surfaces(rugs: Dictionary) -> RoomSurfaces:
	return RoomSurfaces.new({"rug": DEFAULT, "rugs": rugs, "rooms": {}})


func test_a_named_variant_uses_its_own_texture() -> void:
	var other := "res://assets/art/surfaces/web_corner.png"   # any other shipped texture stands in
	var surfaces: RoomSurfaces = _surfaces({"runner": other})
	assert_object(surfaces.rug_texture("runner")).is_same(surfaces.texture(other))
	assert_object(surfaces.rug_texture("runner")).is_not_same(surfaces.texture(DEFAULT))


func test_unknown_empty_or_missing_falls_back_to_the_default() -> void:
	var surfaces: RoomSurfaces = _surfaces({"gone": "res://assets/art/surfaces/no_such_rug.png"})
	var fallback: Texture2D = surfaces.texture(DEFAULT)
	assert_object(surfaces.rug_texture("")).is_same(fallback)
	assert_object(surfaces.rug_texture("nope")).is_same(fallback)
	assert_object(surfaces.rug_texture("gone")).is_same(fallback)
