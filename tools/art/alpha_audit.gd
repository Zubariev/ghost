## Alpha audit of painted sprites (dev tool, sprint 003 P0): prints, for each image, the halo share
## (bright edge next to a dark figure), the cruder bright-edge share and its size, worst halo first. Pass files or folders.
##   godot --headless --path . --script tools/art/alpha_audit.gd -- assets/art/props/workshop assets/art/props/kitchen
extends SceneTree


func _initialize() -> void:
	var files: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if DirAccess.dir_exists_absolute(arg):
			for f: String in DirAccess.get_files_at(arg):
				if f.ends_with(".png"):
					files.append(arg.path_join(f))
		elif arg.ends_with(".png"):
			files.append(arg)
	var rows: Array = []
	for path: String in files:
		var img := Image.load_from_file(path)
		if img != null:
			rows.append([path, img.get_size(), SpriteAlpha.halo_share(img), SpriteAlpha.bright_fringe_share(img), SpriteAlpha.white_rim_share(img)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] + a[4] > b[2] + b[4])
	print("halo   white-rim  bright-edge  size         file")
	for r: Array in rows:
		print("%.3f  %.3f      %.3f        %-12s %s" % [r[2], r[4], r[3], str(r[1]), r[0]])
	quit()
