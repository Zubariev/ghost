## Where items are likely to be (sprint 003, task S3-E1; decision D4): an item's chance at a spot
## is the best of the chances its room, its room groups and its furniture kind match, else the
## item's default; items the ecology does not list are always there (chance 1), as before.
extends GdUnitTestSuite


func _ecology() -> LootEcology:
	return LootEcology.new({
		"tags": {"outdoors": {"rooms": ["front_yard", "back_yard"]}, "furniture": {"kinds": ["sofa", "chest"]}},
		"items": {
			"fly": {"chance": {"kitchen": 0.9, "*": 0.1}, "guarantee_after": 4},
			"bone": {"chance": {"outdoors": 0.8, "attic": 0.3}, "guarantee_after": 3},
			"dust": {"chance": {"furniture": 0.7, "attic": 0.9, "*": 0.2}},
		},
	})


func test_a_room_listed_by_name_gives_its_chance_and_others_the_default() -> void:
	var eco := _ecology()
	assert_float(eco.chance("fly", "kitchen", "counter")).is_equal(0.9)
	assert_float(eco.chance("fly", "library", "bookshelf")).is_equal(0.1)


func test_a_room_group_and_a_furniture_kind_match_and_the_best_wins() -> void:
	var eco := _ecology()
	assert_float(eco.chance("bone", "back_yard", "shed")).is_equal(0.8)
	assert_float(eco.chance("dust", "living_room", "sofa")).is_equal(0.7)
	assert_float(eco.chance("dust", "attic", "chest")).is_equal(0.9)   # attic 0.9 beats furniture 0.7


func test_no_default_means_never_elsewhere() -> void:
	assert_float(_ecology().chance("bone", "kitchen", "counter")).is_equal(0.0)


func test_an_item_the_ecology_does_not_list_is_always_there() -> void:
	var eco := _ecology()
	assert_bool(eco.is_listed("feather")).is_false()
	assert_float(eco.chance("feather", "attic", "chest")).is_equal(1.0)


func test_the_guarantee_comes_from_the_data_and_zero_means_none() -> void:
	var eco := _ecology()
	assert_int(eco.guarantee_after("bone")).is_equal(3)
	assert_int(eco.guarantee_after("dust")).is_equal(0)


func test_check_names_unknown_rooms_kinds_and_bad_chances() -> void:
	var problems: PackedStringArray = LootEcology.check({
		"tags": {"outdoors": {"rooms": ["garden"]}},
		"items": {"fly": {"chance": {"kitchen": 1.5, "nowhere": 0.5}}},
	}, ["kitchen"], ["counter"])
	assert_bool(" ".join(problems).contains("garden")).is_true()
	assert_bool(" ".join(problems).contains("nowhere")).is_true()
	assert_bool(" ".join(problems).contains("1.5")).is_true()
