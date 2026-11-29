## Cuts an irregular oval bed out of a ground texture (dev tool, sprint 003, S3-A1, 2026-11-29): a
## grass bed laid like a rug under the front yard's hedges, hydrangeas and oak (drawn by
## RoomSurfaces.draw_rug from `surfaces.rugs.<variant>`). The rim wobbles a little; inside it the grass
## (tinted), then a band of bare soil with grass tufts breaking into it, then a thin hand-drawn ink line
## at the rim (the storybook contour), and outside it transparent after a short fade.
## User review 2026-11-29: a soft fade into the cobbles "has no border, looks unnatural".
## -- <texture.png> <out.png> <width px> <height px> [feather=0.03] [wobble=0.08] [seed=3]
##    [tint r,g,b=1,1,1] [soil=0.1] [ink=0.014]
## feather, soil and ink are fractions of the radius. The texture is tiled (mirrored) to fill the patch.
extends SceneTree

const SOIL := Color(0.33, 0.25, 0.19)
const INK := Color(0.23, 0.17, 0.13)


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var src := Image.load_from_file(a[0])
	src.convert(Image.FORMAT_RGBA8)
	var w: int = int(a[2])
	var h: int = int(a[3])
	var feather: float = float(a[4]) if a.size() > 4 else 0.03
	var wobble: float = float(a[5]) if a.size() > 5 else 0.08
	var tint := Color.WHITE
	if a.size() > 7:
		var t: PackedStringArray = a[7].split(",")
		tint = Color(float(t[0]), float(t[1]), float(t[2]))
	var soil: float = float(a[8]) if a.size() > 8 else 0.1
	var ink: float = float(a[9]) if a.size() > 9 else 0.014
	var noise := FastNoiseLite.new()
	noise.seed = int(a[6]) if a.size() > 6 else 3
	noise.frequency = 3.0
	var tufts := FastNoiseLite.new()   # where grass breaks into the soil band
	tufts.seed = noise.seed + 1
	tufts.frequency = 0.08
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	for y: int in h:
		for x: int in w:
			var d := Vector2((x + 0.5) / w * 2.0 - 1.0, (y + 0.5) / h * 2.0 - 1.0)
			var angle: float = d.angle()
			# The rim radius wobbles with the angle (noise around the rim), 1 = the image's edge.
			var rim: float = 1.0 - wobble - wobble * noise.get_noise_2d(cos(angle), sin(angle))
			var t: float = d.length() / rim   # 0 centre, 1 rim
			var tx: int = x % (2 * sw)
			var ty: int = y % (2 * sh)
			var grass: Color = src.get_pixel(tx if tx < sw else 2 * sw - 1 - tx, ty if ty < sh else 2 * sh - 1 - ty) * tint
			var c: Color = grass
			# The soil band: bare earth, with tufts of grass reaching into it.
			var into_band: float = smoothstep(1.0 - ink - soil, 1.0 - ink - soil * 0.4, t)
			var tuft: float = smoothstep(0.05, 0.35, tufts.get_noise_2d(x, y))
			c = c.lerp(SOIL * (0.9 + 0.2 * grass.v), into_band * (1.0 - tuft * (1.0 - smoothstep(1.0 - ink - soil * 0.5, 1.0 - ink, t))))
			# The ink line at the rim, a little thicker and thinner along it (hand drawn).
			var line: float = ink * (0.7 + 0.6 * (0.5 + 0.5 * noise.get_noise_2d(sin(angle) * 4.0, cos(angle) * 4.0)))
			c = c.lerp(INK, smoothstep(1.0 - line * 1.6, 1.0 - line, t))
			var alpha: float = 1.0 - smoothstep(1.0, 1.0 + feather, t)
			out.set_pixel(x, y, Color(c.r, c.g, c.b, alpha))
	out.save_png(a[1])
	print("patch ", w, "x", h)
	quit()
