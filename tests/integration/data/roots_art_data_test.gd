## The shipped roots art (assets/data/crafting/roots_art.json, 2026-12-04): both sets are complete,
## so switching "set" to set2 works, and set1 is the default.
extends GdUnitTestSuite


func _config() -> Dictionary:
	return JsonData.read(RootsArt.CONFIG_PATH)


func test_set1_is_the_default_and_loads() -> void:
	assert_str(String(_config()["set"])).is_equal("set1")
	var art: RootsArt = RootsArt.load_default()
	assert_object(art).is_not_null()
	assert_bool(art.is_usable()).is_true()


func test_every_set_has_every_listed_piece_and_every_state_knot_on_disk() -> void:
	var config: Dictionary = _config()
	for set_name: String in config["sets"]:
		var dir: String = String(config["sets"][set_name]["dir"])
		var manifest: Dictionary = JsonData.read(dir.path_join("manifest.json"))
		var files: Array = manifest["branches"].map(func(b: Dictionary) -> String: return String(b["file"]))
		for file: Variant in config["sets"][set_name]["spans"]:
			assert_array(files).contains([String(file)])
			assert_bool(ResourceLoader.exists(dir.path_join(String(file)))).is_true()
		var copy: Dictionary = config.duplicate(true)
		copy["set"] = set_name
		var art := RootsArt.new(copy, manifest)
		assert_bool(art.is_usable()).is_true()
		for role: String in ["locked", "available", "affordable", "owned"]:
			for rank: String in ["trunk", "head", "leaf"]:
				assert_bool(ResourceLoader.exists(art.knot_path(role, rank))).override_failure_message(
					"%s: no knot for %s/%s" % [set_name, role, rank]).is_true()
