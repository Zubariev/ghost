## Prepares the sprint 003 attic pictures (S3-A2, 2026-11-29) before the usual cut-out: crops the gable's
## plank boards and the side beams into wall tiles, clears the stray shadow beside the birdcage, and
## cuts the round window out of the (off-prompt) little wooden house the model painted around it.
## Run: godot --headless --path . -s res://tools/art/attic_prep.gd
extends SceneTree

const SRC := "res://art/concepts/props/attic/"
const SURF := "res://assets/art/surfaces/"


func _initialize() -> void:
	var gable := Image.load_from_file(ProjectSettings.globalize_path(SRC + "wall_back_rafters.png"))
	gable.get_region(Rect2i(330, 640, 920, 320)).save_png(ProjectSettings.globalize_path(SURF + "wall_attic_gable_boards.png"))
	var side := Image.load_from_file(ProjectSettings.globalize_path(SRC + "wall_side_beams.png"))
	side.get_region(Rect2i(0, 90, 900, 900)).save_png(ProjectSettings.globalize_path(SURF + "wall_attic_side_beams.png"))
	var cage := Image.load_from_file(ProjectSettings.globalize_path(SRC + "birdcage.png"))
	cage.convert(Image.FORMAT_RGBA8)
	cage.fill_rect(Rect2i(778, 780, 200, 140), Color.WHITE)   # the cast shadow right of the base
	cage.save_png(ProjectSettings.globalize_path(SRC + "birdcage_clean.png"))
	var house := Image.load_from_file(ProjectSettings.globalize_path(SRC + "round_window.png"))
	house.convert(Image.FORMAT_RGBA8)
	var centre := Vector2(568, 566)
	var radius: float = 196.0
	var window := Image.create(420, 420, false, Image.FORMAT_RGBA8)
	window.fill(Color.WHITE)
	for y: int in 420:
		for x: int in 420:
			var p := centre + Vector2(x - 210, y - 210)
			if p.distance_to(centre) <= radius:
				window.set_pixel(x, y, house.get_pixel(int(p.x), int(p.y)))
	window.save_png(ProjectSettings.globalize_path(SRC + "round_window_cut.png"))
	print("attic prep done")
	quit()
