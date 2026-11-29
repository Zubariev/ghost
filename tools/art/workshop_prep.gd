## Prepares the sprint 003 workshop pictures (S3-A3, 2026-11-29) before the usual cut-out: the model
## painted a pale grey-blue floor shadow under the stool and beside the lantern (the prompt asked for
## none). Stool: below [from y], light low-saturation pixels (the shadow wash) and blue-leaning ones
## (its ink flecks) become white, so the cut-out clears them; the brown wood stays. Lantern: the
## shadow lies clear of the grey metal base, so a box beside the base is whitened instead.
## Run: godot --headless --path . -s res://tools/art/workshop_prep.gd
extends SceneTree

const SRC := "res://art/concepts/props/workshop/"
## image -> [from y, min luma, max saturation]
const JOBS: Dictionary = {"stool": [640, 0.55, 0.3]}
## image -> the box (source px) beside the object holding its cast shadow
const BOXES: Dictionary = {"lantern": Rect2i(662, 800, 160, 85)}
## image -> boxes (source px) holding the pale blue wall-shadow wash painted behind a wall piece;
## inside them light low-saturation and blue-leaning pixels become white (the wood is warm and stays).
const WASHES: Dictionary = {
	"shelves_jars": [Rect2i(130, 250, 100, 600), Rect2i(130, 745, 700, 120)],
	"pegboard_tools": [Rect2i(150, 200, 60, 700), Rect2i(150, 820, 700, 110)],
}


func _initialize() -> void:
	for name: String in JOBS:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + name + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		var from_y: int = JOBS[name][0]
		var cleared: int = 0
		for y: int in range(from_y, img.get_height()):
			for x: int in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if (c.get_luminance() >= JOBS[name][1] and c.s <= JOBS[name][2]) or c.b > c.r + 0.03:
					img.set_pixel(x, y, Color.WHITE)
					cleared += 1
		img.save_png(ProjectSettings.globalize_path(SRC + name + "_clean.png"))
		print(name, " cleared ", cleared)
	for name: String in BOXES:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + name + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		img.fill_rect(BOXES[name], Color.WHITE)
		img.save_png(ProjectSettings.globalize_path(SRC + name + "_clean.png"))
	for name: String in WASHES:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + name + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		for box: Rect2i in WASHES[name]:
			for y: int in range(box.position.y, box.end.y):
				for x: int in range(box.position.x, box.end.x):
					var c: Color = img.get_pixel(x, y)
					if (c.get_luminance() >= 0.45 and c.s <= 0.35) or c.b > c.r + 0.02:
						img.set_pixel(x, y, Color.WHITE)
		img.save_png(ProjectSettings.globalize_path(SRC + name + "_clean.png"))
	quit()
