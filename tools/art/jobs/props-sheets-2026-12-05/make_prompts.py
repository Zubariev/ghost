"""Writes PROMPTS.md and jobs.json for the props sheets (design/props-catalog.md, user decision 2026-12-05:
8-10 props per generated image, cut apart afterwards). Run: python3 tools/art/jobs/props-sheets-2026-12-05/make_prompts.py
Edit SHEETS below, then run it again. jobs.json is read by tools/art/kichat_browser.py --jobs (out/src relative to
art/concepts/props/)."""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))

STYLE = ("Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain "
         "and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like "
         "a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.")

SHEET = ("A sheet of {n} separate hand-painted props for a storybook game set in an old c.1900 house lived in by a "
         "1990s family. The objects are laid out in a loose grid with wide plain white space between them; each object "
         "is complete, isolated and fully inside the image, none touching or overlapping another. Every object is seen "
         "from the front and a little from above, painted at a consistent real-world scale relative to the others. "
         "No floor, no wall, no room, no shadows on the ground, no people, no hands, no text, no letters, no numbers, "
         "no labels, no frame around the sheet. Plain pure white background. The objects, in reading order (left to "
         "right, top to bottom): {items}. ")

# id, room, title, items (each: (key, description)); attach = optional reference (relative to the project root)
SHEETS = [
    ("01_hall", "hall", "Hall", [
        ("hall_mirror", "a hall mirror with a small hat shelf and coat hooks, dark oak frame (wall piece)"),
        ("barometer", "a round brass-and-walnut barometer, wall-hung"),
        ("longcase_clock", "a tall narrow longcase grandfather clock in dark oak, its dial with plain unreadable marks"),
        ("console_table", "a slim wall console table in dark wood"),
        ("phone_answering_machine", "a 1990s beige cordless phone on its base beside a small answering machine"),
        ("umbrella_stand", "a brass umbrella stand holding a grown-up black umbrella and a small child's yellow umbrella"),
        ("shoe_rack", "a low wooden shoe rack with a pair of 1990s sneakers and a pair of rubber galoshes"),
        ("silhouettes", "a set of three small oval framed black paper silhouette portraits, wall-hung"),
        ("tricycle", "a small red child's tricycle with a bell, standing still"),
        ("mourning_portrait", "a dark framed old family portrait of a stern gentleman, his wife and a small girl posed oddly still, faces soft and faded, black crape ribbon over one corner of the frame (wall piece)"),
    ]),
    ("02_living_room", "living_room", "Living room", [
        ("crt_tv", "a 1990s CRT television set on a low wooden stand with a VCR on the shelf"),
        ("wall_sconce", "a brass wall sconce with a small frosted glass shade, unlit"),
        ("candelabra", "a three-branch brass candelabra with white candles, unlit"),
        ("photo_frames", "a group of three small standing photo frames, silver and wood, the photos blurred"),
        ("vase_flowers", "a tall porcelain vase with a few wilting flowers"),
        ("magazine_rack", "a wooden magazine rack holding a few folded magazines"),
        ("knitting_basket", "a round wicker knitting basket with balls of wool and two needles"),
        ("stopped_mantel_clock", "a small mantel clock under a glass dome, its pendulum tied up with a black ribbon, dial marks unreadable"),
    ]),
    ("03_dining_room", "dining_room", "Dining room", [
        ("plate_rail", "a long wooden plate rail shelf with five blue-and-white plates standing on it (wall piece)"),
        ("still_life", "a framed still-life painting of fruit and a jug, in a gilded frame (wall piece)"),
        ("wall_clock", "a round wooden wall clock, dial marks unreadable"),
        ("candlesticks", "a pair of tall brass candlesticks with white candles, unlit"),
        ("tea_trolley", "a two-tier wooden tea trolley on small wheels with a 1990s plaid thermos and two cups"),
        ("fruit_bowl", "a shallow ceramic fruit bowl with apples, pears and grapes"),
        ("paint_set", "a child's open watercolour paint box beside a jam jar of cloudy brush water with two brushes"),
        ("child_place_setting", "a small child's place setting: a little plate, a small cup and child-size cutlery on a lace mat"),
    ]),
    ("04_kitchen", "kitchen", "Kitchen", [
        ("copper_pan_shelf", "a wall shelf with hanging copper pans and pots (wall piece)"),
        ("onion_herb_strings", "hanging strings of onions and garlic with bunches of dried herbs (wall piece)"),
        ("kitchen_wall_clock", "a simple round kitchen wall clock, dial marks unreadable"),
        ("wall_calendar", "a 1990s paper wall calendar with a picture of a cat, the dates unreadable"),
        ("utensil_rack", "a wall rack of hanging ladles, spoons and a whisk (wall piece)"),
        ("fridge", "a late-1980s cream refrigerator with fridge magnets and a child's chore chart stuck on it"),
        ("crockery_dresser", "a tall painted kitchen dresser with plates, cups and jars on its open shelves"),
        ("radio_cassette", "a 1990s silver radio cassette player with a handle"),
        ("recipe_tin", "a dented old tin box stuffed with handwritten recipe cards"),
        ("cleaning_caddy", "a plastic cleaning caddy with spray bottles, a scrubbing brush and yellow rubber gloves"),
    ]),
    ("05_library", "library", "Library", [
        ("library_ladder", "a wooden library ladder"),
        ("marble_bust", "a white marble bust of a bearded man on a dark wooden pedestal"),
        ("map_stand", "a tall wooden stand holding rolled-up maps and charts"),
        ("desk_lamp_magnifier", "a brass desk lamp with a green glass shade, unlit, beside a round magnifying glass"),
        ("book_pile", "a leaning pile of old leather-bound books on the floor"),
        ("hourglass", "a wooden-framed hourglass with pale sand"),
        ("ledger", "a thick black-bordered household ledger lying open, its handwriting faded and unreadable"),
        ("tall_bookshelf", "a tall narrow dark oak bookshelf packed with books"),
    ]),
    ("06_workshop", "workshop", "Workshop", [
        ("hardware_calendar", "a 1990s hardware-store wall calendar with a picture of tools, dates unreadable"),
        ("bicycle", "a 1990s adult bicycle with a basket, standing on its kickstand, seen from the side"),
        ("paint_tins", "a few dented paint tins and a jar of brushes"),
        ("clamp_rail", "a wall rail with hanging wood clamps (wall piece)"),
        ("toolbox", "a red metal toolbox with its lid half open"),
        ("sheeted_chair", "a broken chair under a dusty grey dust sheet"),
        ("tool_catalogue", "a dog-eared tool catalogue magazine with pages marked by paper strips"),
        ("tool_drawer_cabinet", "a low wooden cabinet of small tool drawers with brass handles"),
    ]),
    ("07_upper_corridor", "upper_corridor", "Upper corridor", [
        ("grandfather_clock", "a tall grandfather clock in dark walnut, dial marks unreadable"),
        ("half_moon_console", "a half-moon wall console table with a small vase of dried flowers"),
        ("framed_prints", "a set of three small framed botanical prints (wall piece)"),
        ("brass_sconce", "a brass wall sconce with a tulip glass shade, unlit"),
        ("newel_lamp", "a small brass newel-post lamp with a frosted glass globe, unlit"),
        ("family_snapshots", "a row of four small framed 1990s colour family snapshots, the photos blurred (wall piece)"),
        ("covered_mirror", "a tall wall mirror completely covered by a draped dusty white sheet"),
        ("linen_cupboard", "a tall painted linen cupboard with two doors"),
    ]),
    ("08_parents_bedroom", "parents_bedroom", "Parents' bedroom", [
        ("wedding_photo", "a framed 1990s wedding photograph, the faces blurred (wall piece)"),
        ("nightstand", "a small wooden nightstand with one drawer"),
        ("alarm_clock_book", "a twin-bell alarm clock and a paperback book"),
        ("vanity", "a dressing table with a tilting mirror and a small upholstered stool"),
        ("shirt_armchair", "a small upholstered armchair with a man's shirt laid over its arm"),
        ("cedar_chest", "a cedar blanket chest with brass corners"),
        ("hat_box", "a round striped hat box with a lid"),
        ("locket", "an old gold locket on a chain, lying open with a curl of fair hair inside"),
        ("folding_screen", "a tall three-panel folding dressing screen with a faded floral fabric"),
    ]),
    ("09_grandparents_bedroom", "grandparents_bedroom", "Grandparents' bedroom", [
        ("keepsake_shelf", "a small lace-trimmed wall shelf with porcelain keepsakes (wall piece)"),
        ("oval_portraits", "a pair of small oval framed old portraits, faces faded (wall piece)"),
        ("music_box", "a small wooden music box with its lid open and a tiny dancer"),
        ("grandparents_mantel_clock", "a small wooden mantel clock, dial marks unreadable"),
        ("washstand", "a marble-topped washstand with a white porcelain jug and basin"),
        ("walking_stick", "a wooden walking stick with a curved handle"),
        ("sewing_basket", "a lidded wicker sewing basket with thread spools and a pincushion"),
        ("sewing_table", "a small wooden sewing table with a drawer"),
        ("flower_sampler", "a framed embroidered sampler of flowers and a little house (wall piece, no letters)"),
        ("newspapers_pipe", "a stack of folded newspapers with a pipe on a small stand and reading glasses on top"),
    ]),
    ("10_children_bedroom", "children_bedroom", "Children's bedroom", [
        ("picture_bookshelf", "a low child's bookshelf with colourful picture books"),
        ("drawings_height_chart", "a child's crayon drawings pinned to a board beside a wooden height chart; one drawing shows a tall thin man in a waistcoat in an attic window (wall piece, no letters)"),
        ("dolls_house", "a small wooden doll's house with an open front"),
        ("floor_toys", "wooden alphabet blocks without letters and a small 1990s toy cassette player"),
        ("posters", "two 1990s children's posters: a friendly dinosaur and a colourful rocket, no words (wall piece)"),
        ("cartridge_box", "a shoebox full of 1990s video game cartridges, labels blank"),
        ("globe_nightlight", "a small glowing globe night-light, unlit"),
        ("alphabet_sampler", "a faded framed embroidered alphabet sampler, its stitched name and year worn away and unreadable (wall piece)"),
        ("bonnet_doll", "a modern girl's doll wearing an old-fashioned lace bonnet that is too old for it"),
        ("doll_shelf", "a small wall shelf of stuffed toys and dolls"),
    ]),
    ("11_bathroom", "upper_bathroom", "Upper bathroom (+ kitchen pantry)", [
        ("towel_rail", "a wall towel rail with two folded towels (wall piece)"),
        ("medicine_cabinet", "a small white wall medicine cabinet with a mirrored door"),
        ("sink_shelf", "a small wall shelf with a toothbrush glass, a soap dish and a yellow rubber duck"),
        ("pullchain_toilet", "an old white toilet with a high wall cistern and a pull chain"),
        ("pyjama_stool", "a small wooden stool with folded striped pyjamas on it"),
        ("bath_toys", "a few bath toys: a toy boat, a sponge and a little plastic fish"),
        ("laundry_hamper", "a tall wicker laundry hamper with a lid"),
        ("pantry_cupboard", "a tall plain wooden pantry cupboard with two doors (for the kitchen)"),
    ]),
    ("12_basement_large", "basement", "Basement, large pieces", [
        ("jar_shelving", "wooden shelving full of glass jars of preserves, pickles and jam"),
        ("coal_furnace", "an old black cast-iron coal furnace with pipes rising from it and a small door"),
        ("coal_bin", "a wooden coal bin with a heap of coal and a shovel"),
        ("wine_rack", "a tall wooden wine rack holding dusty bottles"),
        ("mangle_washtub", "an iron wringer mangle beside a zinc washtub"),
        ("basement_workbench", "a rough wooden workbench with old hanging tools: a saw, hammers, a hand drill"),
        ("tall_rack", "a tall freestanding iron storage rack with boxes and tins"),
    ]),
    ("13_basement_small", "basement", "Basement, small pieces", [
        ("ceiling_pipes", "a straight run of old iron pipes with joints and a valve wheel (to hang along a wall top)"),
        ("burlap_sacks", "two slumped burlap sacks of potatoes and flour"),
        ("hook_lantern", "an old tin lantern hanging from an iron hook, unlit"),
        ("root_bins", "two wooden root bins of apples and turnips"),
        ("sheeted_shape", "an odd tall shape hidden under a dusty grey sheet"),
        ("medicine_bottles", "a small shelf of old brown medicine bottles with corks, some unopened, labels unreadable"),
        ("moving_boxes", "three stacked cardboard moving boxes with scribbled marker labels that are illegible"),
        ("cobwebs", "two dense corner cobweb clusters, grey and dusty"),
    ]),
    ("14_attic_a", "attic", "Attic A", [
        ("dress_dummy", "a dressmaker's dummy on a wooden stand, an old lace collar pinned to it"),
        ("sheeted_rocking_chair", "a rocking chair under a draped dusty white sheet"),
        ("portrait_stack", "a stack of old framed portraits leaning against each other, faces faded"),
        ("cheval_mirror", "a broken standing cheval mirror on a wooden frame, the glass cracked"),
        ("gramophone", "an old gramophone with a large brass horn on a small wooden stand"),
        ("hat_boxes", "a stack of three old round hat boxes"),
        ("pram_doll", "an old wicker pram with a porcelain doll in a white bonnet sitting in it"),
        ("tin_soldiers_top", "a few spilled tin soldiers and a wooden spinning top"),
    ]),
    ("15_attic_b", "attic", "Attic B", [
        ("rolled_rugs", "a few rolled old rugs tied with string, leaning"),
        ("attic_screen", "a folded old three-panel screen leaning, its fabric torn"),
        ("treadle_sewing_machine", "an old treadle sewing machine on an iron stand"),
        ("cradle", "an old wooden rocking cradle with a faded blanket"),
        ("letters_trunk", "an open steamer trunk with bundles of old letters tied with ribbon"),
        ("tiny_boots", "a pair of tiny old buttoned child's boots, one unlaced"),
        ("christening_gown", "a long white christening gown folded in black-edged tissue paper"),
        ("dolls_tea_set", "a doll's tea set laid out: a small teapot and three cups, one cup smaller"),
    ]),
    ("16_front_yard", "front_yard", "Front yard", [
        ("iron_gate", "a tall wrought-iron garden gate with spear tops, closed"),
        ("gas_lamp", "a black cast-iron gas street lamp on a post, unlit"),
        ("stone_urn", "a stone garden urn planter with trailing ivy"),
        ("crow_post", "a black crow perched on a weathered stone fence post"),
        ("leaf_wheelbarrow", "a wooden wheelbarrow with a rake and a heap of autumn leaves"),
        ("mailbox", "an old black mailbox on a post"),
        ("hitching_post", "an iron hitching post with a ring"),
    ]),
    ("17_back_yard", "back_yard", "Back yard", [
        ("water_pump", "an old iron hand water pump over a stone trough"),
        ("chicken_coop", "a small wooden chicken coop with a ramp"),
        ("covered_well", "an old stone well with a wooden cover and a bucket on a rope"),
        ("scarecrow", "a tattered scarecrow on a pole with a sack head and a battered hat"),
        ("chopping_block", "a tree-stump chopping block with an axe stuck in it and a few split logs"),
        ("washtub_bench", "a tin washtub on a low wooden bench"),
        ("iron_hoop", "an old rusted iron hoop with its stick"),
    ]),
]

# Reruns of single wrong items (2026-12-06 review of sheet 01: the tricycle came out two-wheeled, the barometer read
# as a wall clock). Appended after the singles so the earlier numbers stay the same.
FIXES = [
    ("01b_hall_fix", "hall", "Hall fix: tricycle and barometer", [
        ("tricycle", "a small red child's TRICYCLE with exactly THREE wheels: one big front wheel with pedals on it and two small rear wheels on a rear axle, a bell on the handlebar, standing still, seen from the front three-quarter"),
        ("barometer", "a round banjo-shaped wall barometer in carved walnut with a brass dial showing a single needle and weather symbols (sun, cloud, rain) instead of numbers, NOT a clock, no clock hands"),
    ]),
    # 2026-12-06 review of sheet 17: the scarecrow was painted standing inside the washtub (merged, cannot be cut).
    ("17b_back_yard_fix", "back_yard", "Back yard fix: scarecrow and washtub, far apart", [
        ("scarecrow", "a tattered scarecrow on a single wooden pole stuck in the ground, sack head with stitched face, battered hat, straw sticking out, standing ALONE on the LEFT side of the image"),
        ("washtub_bench", "a tin washtub on a low wooden bench, standing ALONE on the far RIGHT side of the image, nothing inside the tub"),
    ]),
]

SINGLES = [
    ("18_ghost_portrait", "library", "Portrait of the gentleman ghost (single)",
     "art/concepts/characters/ghost/ghost_front_reference.png",
     "A framed oil-style portrait of this exact gentleman, alive, from the chest up, solemn, in a heavy dark gilded frame "
     "with a small brass plaque left blank. Single object, front view, on a plain pure white background, no wall, no "
     "shadow, no text. "),
]


def main():
    jobs = []
    md = ["# Props sheets 2026-12-05 — image prompts (8–10 props per image)",
          "",
          "From `design/props-catalog.md` (user decision 2026-12-05). Each sheet is cut into single props afterwards.",
          "Edit `make_prompts.py` and run it again to change a sheet.",
          "",
          "**Run** (one line): `~/.venvs/playwright/bin/python tools/art/kichat_browser.py --jobs tools/art/jobs/props-sheets-2026-12-05/jobs.json 1-18`",
          "(or a few numbers at a time, e.g. `1 12 13 14 15` for the hall, basement and attic first).",
          "",
          "**Check before telling Claude:** every object listed is present and separate (none touching), nothing extra",
          "(no room, floor, people, text), plain white around each object, consistent style and scale. If an object is",
          "missing or two are merged, run the sheet again. Save as given (the script does it).",
          "",
          "Not in any sheet on purpose: ceiling pieces (chandelier, model plane: no ceiling layer yet), floor art (shavings),",
          "second states (★). The dead girl's name and the stopped clock's hour stay unreadable (OPEN).",
          ""]
    n = 0
    for sid, room, title, items in SHEETS:
        n += 1
        listed = "; ".join("%d) %s" % (i + 1, d) for i, (_, d) in enumerate(items))
        prompt = SHEET.format(n=len(items), items=listed) + STYLE
        out = "sheets/sheet_%s.png" % sid
        jobs.append({"n": str(n), "out": out, "prompt": prompt, "sheet": sid, "room": room,
                     "items": [k for k, _ in items]})
        md += ["## %d. %s — `%s`" % (n, title, out), "",
               "Room: `%s`. Props (reading order): %s" % (room, ", ".join("`%s`" % k for k, _ in items)), "",
               "```text", prompt, "```", ""]
    for sid, room, title, attach, text in SINGLES:
        n += 1
        out = "sheets/%s.png" % sid
        prompt = "The attached picture is a reference for this man's face, clothes and colours. " + text + STYLE
        jobs.append({"n": str(n), "out": out, "src": "../../../" + attach, "prompt": prompt, "sheet": sid, "room": room,
                     "items": ["ghost_portrait"]})
        md += ["## %d. %s — `%s`" % (n, title, out), "", "- **Attach:** `%s`" % attach, "",
               "```text", prompt, "```", ""]
    for sid, room, title, items in FIXES:
        n += 1
        listed = "; ".join("%d) %s" % (i + 1, d) for i, (_, d) in enumerate(items))
        prompt = SHEET.format(n=len(items), items=listed) + STYLE
        out = "sheets/sheet_%s.png" % sid
        jobs.append({"n": str(n), "out": out, "prompt": prompt, "sheet": sid, "room": room,
                     "items": [k for k, _ in items]})
        md += ["## %d. %s — `%s`" % (n, title, out), "",
               "Room: `%s`. Props (reading order): %s" % (room, ", ".join("`%s`" % k for k, _ in items)), "",
               "```text", prompt, "```", ""]
    json.dump(jobs, open(os.path.join(HERE, "jobs.json"), "w"), ensure_ascii=False, indent=1)
    open(os.path.join(HERE, "PROMPTS.md"), "w").write("\n".join(md) + "\n")
    print(n, "prompts;", sum(len(j["items"]) for j in jobs), "props")


main()
