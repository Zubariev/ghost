## Cuts a generated props SHEET (a grid of single painted objects on white, 2026-12-06;
## design/props-catalog.md "Next") into one concept PNG per object, on white, ready for
## tools/art/props.py (which cuts each one to its real size with tools/sprite_cutout.gd).
##
## Run: godot --headless --path . -s res://tools/art/sheet_cut.gd -- <sheet> [<sheet> ...] [--evidence <dir>] [--dry]
##   <sheet>  a sheet's file name without .png, e.g. sheet_12_basement_large; looked up in
##            [constant JOBS] ("out": "sheets/<sheet>.png") for its room and item keys.
##   --evidence  where the labelled contact sheets go (default [constant EVIDENCE]).
##   --dry       only find objects and write the contact sheet (check the count first).
##
## How: the white background is flooded in from the borders (same test as sprite_cutout.gd);
## what is left is grown by gap/2 px and split into connected objects, so pieces closer than
## "gap" (a lantern and its hook, a pair of boots, a tea set) stay one object while separate
## objects stay apart; specks under "min_area" px are dropped. Objects are ordered in reading
## order (rows by centre y within "row_tol" px, then x) and given the sheet's item keys in
## order. Each one is saved as art/concepts/props/<room>/<key>.png: its box plus a white
## margin, every pixel not its own whitened (a neighbour never leaks in). The contact sheet
## draws each box with its index and key (red = saved, grey = skipped) so a mismatch shows.
##
## Overrides, per sheet, in [constant OVERRIDES] (all optional):
##   "gap": px, "min_area": px, "row_tol": px
##   "boxes": {"key": [x, y, w, h]}  manual boxes (sheet px): the object is the foreground in
##            the box; auto objects centred inside a manual box are dropped (a split).
##   "merge": [[i, j, ...]]           auto indices (as on a --dry contact sheet) joined into one
##   "keys":  [key or null, ...]      key per auto object after merging (null = skip); replaces
##                                    the job's items (an extra piece, a different order)
##   "skip":  [i, ...]                objects left out, with their items (the count matches;
##                                    a rejected painting); for an extra object use "keys"
## Prints per sheet: objects found vs items expected, and each object's index, key and box.
extends SceneTree

const JOBS: String = "res://tools/art/jobs/props-sheets-2026-12-05/jobs.json"
const OVERRIDES: String = "res://tools/art/sheet_cut.json"
const SHEETS: String = "res://art/concepts/props/"
const EVIDENCE: String = "res://production/qa/evidence/props-sheets"
const BG_MIN: float = 0.86
const BG_SPREAD: float = 0.06
const MARGIN: int = 24

## 3x5 bitmap glyphs for the contact-sheet labels: five rows, bits 4 = left, 2 = middle, 1 = right.
const FONT: Dictionary = {
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 7, 1, 7], "4": [5, 5, 7, 1, 1],
	"5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7], "7": [7, 1, 1, 1, 1], "8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7],
	"a": [2, 5, 7, 5, 5], "b": [6, 5, 6, 5, 6], "c": [3, 4, 4, 4, 3], "d": [6, 5, 5, 5, 6], "e": [7, 4, 6, 4, 7],
	"f": [7, 4, 6, 4, 4], "g": [3, 4, 5, 5, 3], "h": [5, 5, 7, 5, 5], "i": [7, 2, 2, 2, 7], "j": [1, 1, 1, 5, 2],
	"k": [5, 5, 6, 5, 5], "l": [4, 4, 4, 4, 7], "m": [5, 7, 7, 5, 5], "n": [6, 5, 5, 5, 5], "o": [2, 5, 5, 5, 2],
	"p": [6, 5, 6, 4, 4], "q": [2, 5, 5, 6, 3], "r": [6, 5, 6, 5, 5], "s": [3, 4, 2, 1, 6], "t": [7, 2, 2, 2, 2],
	"u": [5, 5, 5, 5, 7], "v": [5, 5, 5, 5, 2], "w": [5, 5, 7, 7, 5], "x": [5, 5, 2, 5, 5], "y": [5, 5, 2, 2, 2],
	"z": [7, 1, 2, 4, 7], "_": [0, 0, 0, 0, 7], "-": [0, 0, 7, 0, 0], "?": [7, 1, 2, 0, 2], "#": [5, 7, 5, 7, 5],
	" ": [0, 0, 0, 0, 0],
}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sheets: Array[String] = []
	var evidence: String = EVIDENCE
	var dry: bool = false
	var i: int = 0
	while i < args.size():
		if args[i] == "--evidence" and i + 1 < args.size():
			evidence = args[i + 1]
			i += 1
		elif args[i] == "--dry":
			dry = true
		else:
			sheets.append(args[i])
		i += 1
	if sheets.is_empty():
		push_error("usage: -- <sheet> [<sheet> ...] [--evidence <dir>] [--dry]")
		quit(1)
		return
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(JOBS))
	var overrides: Dictionary = {}
	if FileAccess.file_exists(OVERRIDES):
		overrides = JSON.parse_string(FileAccess.get_file_as_string(OVERRIDES))
	var failed: bool = false
	for sheet: String in sheets:
		var job: Dictionary = {}
		for j: Dictionary in jobs:
			if String(j.get("out", "")) == "sheets/%s.png" % sheet:
				job = j
		if job.is_empty():
			push_error("sheet_cut: no job writes sheets/%s.png in %s" % [sheet, JOBS])
			failed = true
			continue
		if not cut_sheet(sheet, job, overrides.get(sheet, {}), evidence, dry):
			failed = true
	quit(1 if failed else 0)


## Cuts one sheet; false when its file is missing.
func cut_sheet(sheet: String, job: Dictionary, over: Dictionary, evidence: String, dry: bool) -> bool:
	var path: String = SHEETS + "sheets/%s.png" % sheet
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		push_error("sheet_cut: cannot read " + path)
		return false
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var data: PackedByteArray = img.get_data()
	var fg: PackedByteArray = _foreground(data, w, h)
	var gap: int = int(over.get("gap", 16))
	var labels: PackedInt32Array = _label(_dilate(fg, w, h, gap / 2), w, h)
	# objects: {box: Rect2i, area, labels: [ids]} from the original foreground under each label
	var by_label: Dictionary = {}
	for p: int in w * h:
		if fg[p] == 0:
			continue
		var l: int = labels[p]
		var pt := Vector2i(p % w, p / w)
		if not by_label.has(l):
			by_label[l] = {"box": Rect2i(pt, Vector2i.ONE), "area": 0, "labels": [l]}
		var o: Dictionary = by_label[l]
		o["box"] = Rect2i(o["box"]).expand(pt)
		o["area"] = int(o["area"]) + 1
	var manual: Dictionary = over.get("boxes", {})
	var objects: Array = []
	for o: Dictionary in by_label.values():
		o["box"] = Rect2i(o["box"].position, o["box"].size + Vector2i.ONE)
		if int(o["area"]) < int(over.get("min_area", 300)):
			continue
		var centre: Vector2i = Rect2i(o["box"]).get_center()
		var inside: bool = false
		for key: String in manual:
			if _rect(manual[key]).has_point(centre):
				inside = true
		if not inside:
			objects.append(o)
	objects = _reading_order(objects, float(over.get("row_tol", 0.2 * h)))
	for group: Array in over.get("merge", []):
		var into: Dictionary = objects[int(group[0])]
		for k: int in range(1, group.size()):
			var other: Dictionary = objects[int(group[k])]
			into["box"] = Rect2i(into["box"]).merge(other["box"])
			into["labels"] += other["labels"]
			other["merged"] = true
	objects = objects.filter(func(o: Dictionary) -> bool: return not o.has("merged"))
	var items: Array = job.get("items", [])
	var keys: Array = over.get("keys", [])
	if keys.is_empty():
		var skip: Array = over.get("skip", []).map(func(x: Variant) -> int: return int(x))
		for n: int in objects.size():
			keys.append(null if skip.has(n) else (items[n] if n < items.size() else "?"))
	var room: String = String(job.get("room", "misc"))
	var contact: Image = img.duplicate()
	var saved: int = 0
	print("%s (%s): %d objects found, %d items expected, %d manual boxes" % [sheet, room, objects.size(), items.size(), manual.size()])
	for n: int in objects.size():
		var o: Dictionary = objects[n]
		var key: Variant = keys[n] if n < keys.size() else "?"
		var keep: bool = key != null and String(key) != "?"
		print("  #%d %s box %s area %d" % [n, key if key != null else "(skip)", o["box"], o["area"]])
		_label_box(contact, o["box"], "%d %s" % [n, key if key != null else "skip"], Color(0.85, 0.1, 0.1) if keep else Color(0.55, 0.55, 0.55))
		if keep and not dry:
			_save(_isolate(data, labels, fg, w, h, o["box"], o["labels"]), room, String(key))
			saved += 1
	for key: String in manual:
		var box: Rect2i = _rect(manual[key]).intersection(Rect2i(0, 0, w, h))
		print("  [box] %s box %s" % [key, box])
		_label_box(contact, box, "box " + key, Color(0.1, 0.35, 0.85))
		if not dry:
			_save(_isolate(data, labels, fg, w, h, box, []), room, key)
			saved += 1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence))
	var contact_path: String = ProjectSettings.globalize_path(evidence.path_join(sheet + "_cut.png"))
	contact.save_png(contact_path)
	print("  saved %d props to art/concepts/props/%s/; contact sheet %s" % [saved, room, contact_path])
	return true


static func _rect(a: Array) -> Rect2i:
	return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))


## 1 where a pixel is not background reached from the border.
static func _foreground(data: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var lo: int = int(BG_MIN * 255.0)
	var spread: int = int(BG_SPREAD * 255.0)
	var bg := PackedByteArray()
	bg.resize(w * h)
	var stack := PackedInt32Array()
	for x: int in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y: int in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var p: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if bg[p] == 1:
			continue
		var r: int = data[p * 4]
		var g: int = data[p * 4 + 1]
		var b: int = data[p * 4 + 2]
		var mn: int = mini(r, mini(g, b))
		if mn < lo or maxi(r, maxi(g, b)) - mn > spread:
			continue
		bg[p] = 1
		var x: int = p % w
		if x > 0:
			stack.append(p - 1)
		if x < w - 1:
			stack.append(p + 1)
		if p >= w:
			stack.append(p - w)
		if p < (h - 1) * w:
			stack.append(p + w)
	var fg := PackedByteArray()
	fg.resize(w * h)
	for p: int in w * h:
		fg[p] = 1 - bg[p]
	return fg


## The mask grown by [param r] px in every direction (a square), as two running-window passes.
static func _dilate(mask: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	if r <= 0:
		return mask
	var row := PackedByteArray()
	row.resize(w * h)
	for y: int in h:
		var base: int = y * w
		var count: int = 0
		for x: int in mini(r, w):
			count += mask[base + x]
		for x: int in w:
			if x + r < w:
				count += mask[base + x + r]
			if x - r - 1 >= 0:
				count -= mask[base + x - r - 1]
			row[base + x] = 1 if count > 0 else 0
	var out := PackedByteArray()
	out.resize(w * h)
	for x: int in w:
		var count: int = 0
		for y: int in mini(r, h):
			count += row[y * w + x]
		for y: int in h:
			if y + r < h:
				count += row[(y + r) * w + x]
			if y - r - 1 >= 0:
				count -= row[(y - r - 1) * w + x]
			out[y * w + x] = 1 if count > 0 else 0
	return out


## Connected regions (4-neighbour) of [param mask]: label per pixel, 0 = none.
static func _label(mask: PackedByteArray, w: int, h: int) -> PackedInt32Array:
	var labels := PackedInt32Array()
	labels.resize(w * h)
	var next: int = 0
	var stack := PackedInt32Array()
	for start: int in w * h:
		if mask[start] == 0 or labels[start] != 0:
			continue
		next += 1
		labels[start] = next
		stack.append(start)
		while not stack.is_empty():
			var p: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x: int = p % w
			for q: int in [p - 1 if x > 0 else -1, p + 1 if x < w - 1 else -1, p - w, p + w]:
				if q >= 0 and q < w * h and mask[q] == 1 and labels[q] == 0:
					labels[q] = next
					stack.append(q)
	return labels


## Rows by centre y (a new row when an object's centre is more than [param tol] px below the
## row's first), then left to right.
static func _reading_order(objects: Array, tol: float) -> Array:
	objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Rect2i(a["box"]).get_center().y < Rect2i(b["box"]).get_center().y)
	var rows: Array = []
	for o: Dictionary in objects:
		var cy: float = Rect2i(o["box"]).get_center().y
		if rows.is_empty() or cy - float(rows[-1]["y"]) > tol:
			rows.append({"y": cy, "items": []})
		rows[-1]["items"].append(o)
	var out: Array = []
	for row: Dictionary in rows:
		var items: Array = row["items"]
		items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Rect2i(a["box"]).position.x < Rect2i(b["box"]).position.x)
		out.append_array(items)
	return out


## The object's box plus a margin on white: foreground pixels under [param ids] kept (all
## foreground in the box when [param ids] is empty, a manual box), everything else white.
static func _isolate(data: PackedByteArray, labels: PackedInt32Array, fg: PackedByteArray, w: int, h: int, box: Rect2i, ids: Array) -> Image:
	var out := Image.create(box.size.x + MARGIN * 2, box.size.y + MARGIN * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color.WHITE)
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var p: int = y * w + x
			if fg[p] == 0 or (not ids.is_empty() and not ids.has(labels[p])):
				continue
			out.set_pixel(x - box.position.x + MARGIN, y - box.position.y + MARGIN,
				Color8(data[p * 4], data[p * 4 + 1], data[p * 4 + 2]))
	return out


static func _save(img: Image, room: String, key: String) -> void:
	var dir: String = ProjectSettings.globalize_path(SHEETS + room)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(key + ".png"))


## A 3 px box outline and, above it (inside when at the top edge), the label on a white strip.
static func _label_box(img: Image, box: Rect2i, text: String, color: Color) -> void:
	var bounds := Rect2i(0, 0, img.get_width(), img.get_height())
	for t: int in 3:
		for r: Rect2i in [Rect2i(box.position.x, box.position.y + t, box.size.x, 1), Rect2i(box.position.x, box.end.y - 1 - t, box.size.x, 1),
				Rect2i(box.position.x + t, box.position.y, 1, box.size.y), Rect2i(box.end.x - 1 - t, box.position.y, 1, box.size.y)]:
			var c: Rect2i = r.intersection(bounds)
			if c.has_area():
				img.fill_rect(c, color)
	var s: int = 3
	var label := Vector2i(box.position.x, box.position.y - 6 * s - 4)
	if label.y < 0:
		label.y = box.position.y + 4
	img.fill_rect(Rect2i(label - Vector2i(2, 2), Vector2i(text.length() * 4 * s + 4, 5 * s + 4)).intersection(bounds), Color.WHITE)
	for i: int in text.length():
		var glyph: Array = FONT.get(text[i].to_lower(), FONT["?"])
		for gy: int in 5:
			for gx: int in 3:
				if int(glyph[gy]) & (4 >> gx):
					var px := Rect2i(label.x + (i * 4 + gx) * s, label.y + gy * s, s, s).intersection(bounds)
					if px.has_area():
						img.fill_rect(px, color)
