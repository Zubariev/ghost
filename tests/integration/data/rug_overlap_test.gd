## Rugs (sprint 003, task S3-A6): no furniture footprint straddles a rug's edge (each piece is fully on
## a rug or fully off it), except chairs at the dining table and large furniture standing with a
## clear part of itself on the rug (user layout 2026-12-06: a rug under the foot of a bed or the
## front of a sofa is intended; a sliver over the edge still reads as a mistake and fails); every rug lies inside its room's floor;
## every rug variant named in furniture.json has a texture; the house uses at least five rug textures and
## the bathroom has its bath mat, not the Persian rug (AC 1; restored 2026-11-29 after being overwritten).
extends GdUnitTestSuite

## Kinds allowed to straddle, per room: chairs pulled up to a table.
const EXEMPT := {"dining_room": ["chair"]}
## Large furniture that may stand partly on a rug (a bed's foot, a sofa's front).
const ANCHORED_KINDS: Array[String] = ["bed", "double_bed", "sofa"]
## How much of an anchored piece must be on the rug, along each axis (metres): less is a sliver.
const MIN_ANCHOR_OVERLAP_M: float = 0.25
## How far inside the walls a rug must stay (metres).
const WALL_MARGIN_M: float = 0.1

var _house: HouseState
var _layout: RoomLayout
var _footprints: Dictionary


func before() -> void:
	_house = HouseState.from_dict(JsonData.read(HouseSim.HOUSE_PATH))
	_layout = RoomLayout.new(JsonData.read("res://assets/data/house/furniture.json")["rooms"], _house)
	_footprints = JsonData.read(RoomPaths.MOVEMENT_PATH)["footprints"]


func _rugs(room_id: String) -> Array:
	return _layout.pieces(room_id).filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "rug")


func _rect_of(room_id: String, rug: Dictionary) -> Rect2:
	var size: Vector2 = _house.rooms[room_id].size_m
	var dims: Array = rug.get("size_m", [2.5, 1.8])
	var span := Vector2(float(dims[0]), float(dims[1])) * PropPose.scale_of(rug)   # drawn grown by "scale" (room_stage)
	return Rect2(Vector2(float(rug["u"]), float(rug["v"])) * size - span / 2.0, span)


func test_there_are_rugs_to_check() -> void:
	var count: int = 0
	for room_id: String in _house.rooms:
		count += _rugs(room_id).size()
	assert_int(count).is_greater_equal(8)


func test_no_piece_straddles_a_rug_edge() -> void:
	for room_id: String in _house.rooms:
		var size: Vector2 = _house.rooms[room_id].size_m
		for rug: Dictionary in _rugs(room_id):
			var on: Rect2 = _rect_of(room_id, rug)
			for piece: Dictionary in _layout.pieces(room_id):
				var kind: String = String(piece["kind"])
				if kind == "rug" or not _footprints.has(kind) or (EXEMPT.get(room_id, []) as Array).has(kind):
					continue
				var half: Vector2 = PropPose.footprint_half(Vector2(float(_footprints[kind][0]), float(_footprints[kind][1])), piece)
				var at := Vector2(float(piece["u"]), float(piece["v"])) * size
				var box := Rect2(at - half, half * 2.0)
				var straddles: bool = on.intersects(box) and not on.encloses(box)
				if straddles and ANCHORED_KINDS.has(kind):
					var shared: Rect2 = on.intersection(box)
					straddles = shared.size.x < MIN_ANCHOR_OVERLAP_M or shared.size.y < MIN_ANCHOR_OVERLAP_M
				assert_bool(straddles).override_failure_message("%s: %s %s straddles the rug %s" % [room_id, kind, box, on]).is_false()


func test_rugs_lie_inside_their_floor() -> void:
	for room_id: String in _house.rooms:
		var size: Vector2 = _house.rooms[room_id].size_m
		var floor_rect := Rect2(Vector2.ONE * WALL_MARGIN_M, size - Vector2.ONE * 2.0 * WALL_MARGIN_M)
		for rug: Dictionary in _rugs(room_id):
			assert_bool(floor_rect.encloses(_rect_of(room_id, rug))).override_failure_message(room_id).is_true()


func test_every_rug_variant_has_a_texture() -> void:
	var style: Dictionary = JsonData.read(PropVisuals.STYLE_PATH)["surfaces"]
	var rugs: Dictionary = style.get("rugs", {})
	for room_id: String in _house.rooms:
		for rug: Dictionary in _rugs(room_id):
			var variant: String = String(rug.get("variant", ""))
			if variant.is_empty():
				continue
			assert_bool(rugs.has(variant)).override_failure_message("no texture for rug %s" % variant).is_true()
			assert_bool(ResourceLoader.exists(String(rugs.get(variant, "")))).override_failure_message(variant).is_true()


const MIN_RUG_TEXTURES: int = 5


func test_the_house_has_varied_rugs_and_a_bath_mat() -> void:
	var rugs_cfg: Dictionary = JsonData.read(PropVisuals.STYLE_PATH)["surfaces"].get("rugs", {})
	var textures: Dictionary = {}
	for room_id: String in _house.rooms:
		for rug: Dictionary in _rugs(room_id):
			if bool(rug.get("decor", false)):
				continue   # the front yard's grass beds are not rugs in the house
			var variant: String = String(rug.get("variant", ""))
			textures[String(rugs_cfg.get(variant, "persian"))] = true
			if room_id == "upper_bathroom":
				assert_str(variant).is_equal("bath_mat")
	assert_int(textures.size()).is_greater_equal(MIN_RUG_TEXTURES)

