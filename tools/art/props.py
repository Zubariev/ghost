"""Painted props at their real size (dev tool; SPRITE_SPEC §2, user review 2026-11-20).

  python3 tools/art/props.py [cut] [key ...]     cut the listed props (all when none) and merge
  python3 tools/art/props.py merge               only merge the table into visual_style.json

Each prop: its source images (one per state, art/concepts/props/...), its real width × height in
metres and, for wall pieces, how high above the floor its bottom hangs. Cut with
tools/sprite_cutout.gd to fit that box at ART_PX_PER_M × 2 (art is 2×, drawn at scale 0.5); a
prop's states share one crop box so it never jumps. merge writes each prop's entry (sprite,
states, anchor, scale, window glass masks, lamp glow, moving-part points) into
assets/art/visual_style.json -> sprites, keeping entries not in this table (the fireplace)."""
import json, os, re, shutil, struct, subprocess, sys
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
GODOT = os.environ.get("GODOT", "/home/ther0/Games/godot")
SRC = ROOT + "/art/concepts/props"
PX_M = 150   # art px per metre (2 × RoomGeometry.ART_PX_PER_M)

def L(d):
    return {"lit": f"lamps/floor_lamp_{d}_lit.png", "out": f"lamps/floor_lamp_{d}_out.png"}
WIN = lambda r: {"closed": f"{r}/window_closed.png", "open": f"{r}/window_open.png"}
# key: (sources {state or "": path}, width m, height m, lift m, options {out, white})
T = {
 "floor_lamp": ({"lit": "lamps/floor_lamp_brass_lit.png", "out": "house/floor_lamp.png"}, 0.5, 1.6, 0, {"out": "lamps/floor_lamp_brass"}),
 "dining_room/floor_lamp": (L("standard"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_standard"}),
 "library/floor_lamp": (L("standard"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_standard"}),
 "parents_bedroom/floor_lamp": (L("standard"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_standard"}),
 "kitchen/floor_lamp": (L("tulip"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_tulip"}),
 "upper_bathroom/floor_lamp": (L("tulip"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_tulip"}),
 "grandparents_bedroom/floor_lamp": (L("rose"), 0.5, 1.6, 0, {"out": "lamps/floor_lamp_rose"}),
 "children_bedroom/floor_lamp": (L("stars"), 0.5, 1.5, 0, {"out": "lamps/floor_lamp_stars"}),
 "workshop/floor_lamp": ({"lit": "lamps/floor_lamp_work_lit.png", "out": "workshop/floor_lamp.png"}, 0.5, 1.6, 0, {"out": "lamps/floor_lamp_work"}),
 "living_room/window": (WIN("living_room"), 1.37, 1.8, 0.38, {}),   # sprint 003 (S3-A5): glass sill 0.8, head 2.18 (docs/art/environments/WINDOWS.md)
 "kitchen/window": (WIN("kitchen"), 1.3, 1.2, 0.85, {}),
 "dining_room/window": (WIN("dining_room"), 1.4, 2.1, 0.02, {}),
 "workshop/window": ({"closed": "workshop/window_closed.png", "open": "workshop/window_open_v2.png"}, 1.25, 0.9, 1.0, {}),   # S3-A3: open state regenerated (#16; was a shattered pane), box widened for the swung casements; after a re-cut run tools/art/defringe.gd on both states, then tools/art/glass_masks.gd
 "parents_bedroom/window": (WIN("parents_bedroom"), 1.14, 1.6, 0.61, {}),   # sprint 003 (S3-A5): glass sill 0.8, head 2.21
 "grandparents_bedroom/window": (WIN("grandparents_bedroom"), 1.1, 1.0, 0.95, {}),
 "children_bedroom/window": (WIN("children_bedroom"), 1.3, 1.4, 0.7, {}),
 "living_room/wall_clock": ({"": "living_room/wall_clock.png"}, 0.35, 0.85, 1.15, {}),
 "painting:portrait": ({"": "living_room/painting_portrait.png"}, 0.45, 0.55, 1.25, {"out": "living_room/painting_portrait"}),
 "painting:landscape": ({"": "living_room/painting_landscape.png"}, 0.6, 0.48, 1.3, {"out": "living_room/painting_landscape"}),
 "living_room/sofa": ({"": "living_room/sofa.png"}, 2.0, 0.95, 0, {}),
 "living_room/armchair": ({"": "living_room/armchair.png"}, 0.85, 1.1, 0, {}),
 "armchair:olive": ({"": "living_room/armchair_olive.png"}, 0.85, 1.1, 0, {"out": "living_room/armchair_olive"}),
 "side_table": ({"": "living_room/side_table.png"}, 0.5, 0.7, 0, {"out": "living_room/side_table"}),
 "living_room/tea_table": ({"": "living_room/tea_table.png"}, 0.5, 0.7, 0, {}),
 "living_room/bookshelf": ({"": "living_room/bookshelf.png"}, 0.9, 1.9, 0, {}),
 "living_room/gramophone": ({"": "living_room/gramophone_cabinet.png"}, 0.75, 1.5, 0, {}),
 "plant:fern": ({"": "living_room/plant_fern.png"}, 0.7, 1.25, 0, {"out": "living_room/plant_fern"}),
 "plant:palm": ({"": "living_room/plant_palm.png"}, 0.9, 1.6, 0, {"out": "living_room/plant_palm"}),
 "barrel": ({"": "house/barrel.png"}, 0.6, 0.85, 0, {"out": "barrel"}),
 "library/desk": ({"": "library/desk_globe.png"}, 1.2, 1.35, 0, {}),
 "parents_bedroom/nightstand": ({"": "parents_bedroom/nightstand.png"}, 0.5, 0.85, 0, {}),
 "children_bedroom/rocking_horse": ({"": "children_bedroom/rocking_horse.png"}, 0.9, 0.8, 0, {}),
 "upper_bathroom/laundry_basket": ({"": "upper_bathroom/laundry_basket.png"}, 0.5, 0.75, 0, {}),
 "kitchen/stove": ({"working": "kitchen/stove_working.png", "broken": "kitchen/stove_broken.png"}, 0.9, 1.7, 0, {}),
 "kitchen/basket": ({"available": "kitchen/basket_available.png", "hidden": "kitchen/basket_hidden.png"}, 0.45, 0.5, 0, {}),
 "kitchen/counter": ({"": "kitchen/counter.png"}, 1.8, 1.15, 0, {}),
 "kitchen/kitchen_table": ({"": "kitchen/kitchen_table_v2.png"}, 1.3, 0.9, 0, {}),
 "dining_room/dining_table": ({"none": "dining_room/dining_table_none.png", "ready": "dining_room/dining_table_ready.png"}, 2.0, 1.0, 0, {"white": True}),
 "chair": ({"": "dining_room/chair.png"}, 0.45, 1.05, 0, {"out": "dining_room/chair"}),
 "chair:side": ({"": "house/chair_side.png"}, 0.5, 1.05, 0, {"out": "chair_side"}),
 "chair:back": ({"": "house/chair_back.png"}, 0.45, 1.05, 0, {"out": "chair_back"}),
 "dining_room/sideboard": ({"": "dining_room/sideboard.png"}, 1.2, 2.0, 0, {}),
 "hall/stairs": ({"": "hall/stairs.png"}, 2.5, 2.9, 0, {}),
 "hall/coat_stand": ({"": "hall/coat_stand.png"}, 0.6, 1.85, 0, {}),
 "hall/chest": ({"": "hall/chest.png"}, 0.95, 0.65, 0, {}),
 "library/bookshelf": ({"": "library/bookshelf_scrolls.png"}, 1.4, 2.0, 0, {}),
 "library/bookshelf:books": ({"": "library/bookshelf_books.png"}, 1.4, 2.0, 0, {}),
 "library/bookshelf:curios": ({"": "library/bookshelf_curios.png"}, 1.4, 2.0, 0, {}),
 "library/reading_chair": ({"": "library/reading_chair.png"}, 0.85, 1.1, 0, {}),
 "workshop/tool_rack": ({"": "workshop/tool_rack.png"}, 1.2, 1.2, 0, {}),
 "workshop/workbench": ({"": "workshop/workbench.png"}, 1.7, 0.95, 0, {}),
 "workshop/crate": ({"": "workshop/crate.png"}, 0.65, 0.55, 0, {}),
 "basement/crate": ({"": "basement/crate.png"}, 0.66, 0.56, 0, {}),   # 2026-12-04: replaces the code-drawn box
 "basement/stairs": ({"": "basement/stairs.png"}, 2.1, 2.9, 0, {}),   # 2026-12-04: side-on cellar flight, bottom step right; replaces the code-drawn steps
 "upper_corridor/stairs": ({"": "upper_corridor/stairs_v2.png"}, 2.1, 1.1, 0,   # 2026-12-04 (INSPECTION A): low balustrade round the stairwell, dark opening left; the image is 3.45:1 so the box's width wins (2.1 x 0.61 m)
    {"next": ("upper_corridor/stairs_rail_right_return.png", 2.1, 1.0), "foot_on": (0.45, 0.2, 2.5)}),   # user 2026-12-04 (PROMPTS #9): two layers; the rail (#9 mirrored: return at the right) stands on the opening's front edge; the well is WELLS
 "upper_corridor/chest": ({"": "upper_corridor/chest.png"}, 0.95, 0.65, 0, {}),
 "parents_bedroom/double_bed": ({"": "parents_bedroom/double_bed.png"}, 1.7, 1.2, 0,
    {"next": ("parents_bedroom/double_bed_v2.png", 1.7, 2.4), "foot_on": (1.05, 0.2444, 4.5)}),
 "parents_bedroom/wardrobe": ({"": "parents_bedroom/wardrobe.png"}, 1.1, 2.1, 0, {}),
 "grandparents_bedroom/double_bed": ({"": "grandparents_bedroom/double_bed.png"}, 1.7, 1.25, 0,
    {"next": ("grandparents_bedroom/double_bed_v2.png", 1.7, 2.4), "foot_on": (1.05, 0.275, 4.0)}),   # after cutting: pillows and lace restored from a "white": True cut with tools/art/patch_rect.gd -- <cut> <white cut> <out> 0.22 0.268 0.78 0.87 (2026-12-04)
 "grandparents_bedroom/wardrobe": ({"": "grandparents_bedroom/wardrobe.png"}, 1.0, 2.1, 0, {}),
 "grandparents_bedroom/rocking_chair": ({"": "grandparents_bedroom/rocking_chair.png"}, 0.75, 1.1, 0, {}),
 "grandparents_bedroom/dresser": ({"": "grandparents_bedroom/dresser.png"}, 0.95, 1.65, 0, {}),
 "children_bedroom/bed": ({"": "children_bedroom/bed_v2.png"}, 1.0, 2.2, 0, {"foot_on": (0.95, 0.2111, 4.5)}),   # 2026-12-04: seen from the foot end
 "children_bedroom/bed:starry": ({"": "children_bedroom/bed_starry_v2_clean.png"}, 1.0, 2.2, 0, {"foot_on": (0.95, 0.2111, 4.5)}),   # floor shadow under the footboard whitened by tools/art/clear_wash.gd !261,1629,521,135
 "children_bedroom/computer_desk": ({"working": "children_bedroom/computer_desk_working.png", "broken": "children_bedroom/computer_desk_broken.png"}, 1.1, 1.25, 0, {}),
 "children_bedroom/toy_box": ({"": "children_bedroom/toy_box.png"}, 0.8, 0.5, 0, {}),
 "children_bedroom/easel": ({"": "children_bedroom/easel.png"}, 0.6, 1.4, 0, {}),
 "upper_bathroom/bathtub": ({"": "upper_bathroom/bathtub.png"}, 1.7, 1.05, 0, {"white": True}),
 "upper_bathroom/sink": ({"": "upper_bathroom/sink.png"}, 0.6, 1.75, 0, {"white": True}),
 # sprint 002 (P7, S2-08): the yards repainted from Reference A in the storybook style (art/prompts/sprint-002/yards.json)
 "back_yard/crafting_tree": ({"": "sprint002/yards/crafting_tree.png"}, 4.6, 4.6, 0, {"out": "back_yard/crafting_tree_v2"}),
 "back_yard/shed": ({"": "sprint002/yards/shed.png"}, 2.4, 2.6, 0, {"out": "back_yard/shed_v2"}),
 "back_yard/woodpile": ({"": "sprint002/yards/woodpile.png"}, 1.6, 1.0, 0, {"out": "back_yard/woodpile_v2"}),
 "back_yard/barrel": ({"": "sprint002/yards/rain_barrel.png"}, 0.7, 1.0, 0, {"out": "back_yard/rain_barrel"}),
 "front_yard/hedge": ({"": "sprint002/yards/hedge_long.png"}, 2.2, 1.2, 0, {"out": "front_yard/hedge_long"}),
 # decor only ("decor": true in furniture.json: drawn, never an obstacle, spot or object)
 "clothesline": ({"": "sprint002/yards/clothesline.png"}, 3.0, 2.0, 0, {"out": "back_yard/clothesline"}),
 "sandbox": ({"": "sprint002/yards/sandbox.png"}, 1.5, 0.75, 0, {"out": "back_yard/sandbox"}),
 "tricycle_toy": ({"": "sprint002/yards/tricycle.png"}, 0.8, 0.65, 0, {"out": "back_yard/tricycle"}),
 "garden_bed": ({"": "sprint002/yards/garden_bed.png"}, 1.8, 0.8, 0, {"out": "back_yard/garden_bed"}),
 "watering_can": ({"": "sprint002/yards/watering_can.png"}, 0.5, 0.4, 0, {"out": "back_yard/watering_can"}),
 "birdhouse": ({"": "sprint002/yards/birdhouse.png"}, 0.5, 2.0, 0, {"out": "back_yard/birdhouse"}),
 "swing_oak": ({"": "front_yard/swing_oak_lantern.png"}, 3.5, 4.2, 0, {"out": "front_yard/swing_oak"}),   # sprint 003 A1 (was sprint002/yards/swing_oak.png)
 "fountain": ({"": "front_yard/fountain.png"}, 1.6, 1.6, 0, {"out": "front_yard/fountain"}),   # sprint 003 A1, decor
 "bench": ({"": "front_yard/bench.png"}, 1.6, 1.0, 0, {"out": "front_yard/bench"}),   # sprint 003 A1, decor
 "fence_post": ({"": "front_yard/fence_post.png"}, 0.42, 1.55, 0, {"out": "front_yard/fence_post"}),   # sprint 003 A1: standing posts of the open iron fence (cut from wall_side_iron_fence.png 304,288 110x500)
 "hydrangea": ({"": "sprint002/yards/hydrangea.png"}, 1.2, 1.1, 0, {"out": "front_yard/hydrangea"}),
 "mailbox": ({"": "sprint002/yards/mailbox.png"}, 0.5, 1.2, 0, {"out": "front_yard/mailbox"}),
 "trash_bin": ({"": "front_yard/trash_bin.png"}, 0.6, 1.1, 0, {"out": "front_yard/trash_bin"}),   # sprint 003 A1: painted bin (prompt #32), replaces the code-drawn one
# sprint 003 A2 attic (prompts #9-15, 2026-11-29; round window and birdcage prepared by tools/art/attic_prep.gd)
 "attic/chest": ({"": "attic/trunk.png"}, 1.0, 0.68, 0, {"out": "attic/trunk_chest"}),
 "trunk": ({"": "attic/trunk.png"}, 1.1, 0.75, 0, {"out": "attic/trunk"}),
 "attic/crate": ({"": "attic/boxes_ball.png"}, 0.85, 0.6, 0, {"out": "attic/boxes_ball"}),
 "covered_table": ({"": "attic/covered_table.png"}, 1.3, 0.95, 0, {"out": "attic/covered_table", "white": True}),
 "birdcage": ({"": "attic/birdcage_clean.png"}, 0.42, 0.62, 0, {"out": "attic/birdcage"}),
 "birdcage:table": ({"": "attic/birdcage_clean.png"}, 0.42, 0.62, 0.6, {"out": "attic/birdcage"}),   # standing on the covered table
 "birdcage:chest": ({"": "attic/birdcage_clean.png"}, 0.42, 0.62, 0.48, {"out": "attic/birdcage"}),   # standing on the trunk (hide spot)
 "lantern_hanging": ({"": "attic/lantern_hanging.png"}, 0.36, 0.95, 1.35, {"out": "attic/lantern_hanging"}),
 "round_window": ({"": "attic/round_window_cut.png"}, 0.95, 0.95, 1.25, {"out": "attic/round_window"}),
 "attic/rocking_horse": ({"": "attic/rocking_horse.png"}, 0.95, 0.9, 0, {"out": "attic/rocking_horse"}),
 "attic/wardrobe": ({"": "parents_bedroom/wardrobe.png"}, 1.1, 2.1, 0, {"out": "attic/wardrobe"}),   # capture 2026-11-29: was the flat code-drawn box
# sprint 003 A3 workshop decor (prompts #17-24; pegboard, shelf and plank stack repainted straight-on as #33-35 after the user review, washes cleared by tools/art/clear_wash.gd, 2026-11-29; stool and lantern shadows cleared by tools/art/workshop_prep.gd)
 "wall_shelf": ({"": "workshop/shelves_jars_v2_clean.png"}, 0.75, 0.7, 1.05, {"out": "workshop/shelves_jars"}),
 "tool_board": ({"": "workshop/pegboard_tools_v2_clean.png"}, 0.8, 0.75, 0.95, {"out": "workshop/pegboard_tools"}),
 "stool": ({"": "workshop/stool_clean.png"}, 0.42, 0.45, 0, {"out": "workshop/stool"}),
 "sacks": ({"": "workshop/sacks.png"}, 0.95, 0.6, 0, {"out": "workshop/sacks"}),
 "vice_stand": ({"": "workshop/vice_stand.png"}, 0.6, 1.0, 0, {"out": "workshop/vice_stand"}),
 "lantern_tin": ({"": "workshop/lantern_clean.png"}, 0.24, 0.4, 0.95, {"out": "workshop/lantern"}),   # standing on the workbench
 "sawhorse": ({"": "workshop/sawhorse.png"}, 1.0, 0.65, 0, {"out": "workshop/sawhorse"}),
 "plank_stack": ({"": "workshop/plank_stack_v2_clean.png"}, 1.3, 0.45, 0, {"out": "workshop/plank_stack"}),   # prompt #21
# 2026-12-06 decor from the props sheets (design/props-catalog.md; cut by tools/art/sheet_cut.gd, overrides tools/art/sheet_cut.json).
# Sizes from the catalogue size class; the box's tighter side wins (the image keeps its aspect). Wall pieces: lift = mounting height.
# basement: sheets 12 (large) and 13 (small)
 "basement/jar_shelving": ({"": "basement/jar_shelving.png"}, 1.1, 1.6, 0, {}),
 "basement/coal_furnace": ({"": "basement/coal_furnace.png"}, 1.0, 1.9, 0, {}),   # stove with its flue
 "basement/coal_bin": ({"": "basement/coal_bin.png"}, 0.8, 1.0, 0, {}),   # bin with the shovel
 "basement/wine_rack": ({"": "basement/wine_rack.png"}, 1.0, 1.6, 0, {}),
 "basement/basement_workbench": ({"": "basement/basement_workbench.png"}, 1.4, 1.0, 0, {}),
 "basement/basement_tool_rack": ({"": "basement/basement_tool_rack.png"}, 1.2, 0.7, 1.1, {}),   # hangs above the workbench
 "basement/mangle_washtub": ({"": "basement/mangle_washtub.png"}, 1.2, 1.1, 0, {}),
 "basement/tall_rack": ({"": "basement/tall_rack.png"}, 1.0, 1.8, 0, {}),
 "basement/ceiling_pipes": ({"": "basement/ceiling_pipes.png"}, 1.5, 0.6, 2.25, {}),   # along the top of the back wall
 "basement/hook_lantern": ({"": "basement/hook_lantern.png"}, 0.4, 0.7, 1.0, {}),   # hook included
 "basement/root_bins": ({"": "basement/root_bins.png"}, 1.0, 0.6, 0, {}),   # two baskets, one prop
 "basement/burlap_sacks": ({"": "basement/burlap_sacks.png"}, 1.0, 0.7, 0, {}),
 "basement/sheeted_shape": ({"": "basement/sheeted_shape.png"}, 1.1, 0.8, 0, {}),
 "basement/medicine_bottles": ({"": "basement/medicine_bottles.png"}, 0.6, 0.5, 1.2, {}),   # a small wall shelf
 "basement/moving_boxes": ({"": "basement/moving_boxes.png"}, 0.9, 0.8, 0, {}),
 "basement/cobwebs": ({"": "basement/cobwebs.png"}, 0.8, 0.6, 2.0, {}),   # on the wall, high
# attic: sheets 14 and 15 (hat boxes came as two stacks: both kept)
 "attic/dress_dummy": ({"": "attic/dress_dummy.png"}, 0.6, 1.6, 0, {}),
 "attic/sheeted_rocking_chair": ({"": "attic/sheeted_rocking_chair.png"}, 1.0, 1.1, 0, {}),
 "attic/portrait_stack": ({"": "attic/portrait_stack.png"}, 0.8, 0.8, 0, {}),   # leaning frames
 "attic/cheval_mirror": ({"": "attic/cheval_mirror.png"}, 1.0, 1.7, 0, {}),
 "attic/gramophone_horn": ({"": "attic/gramophone_horn.png"}, 0.8, 0.9, 0, {}),   # horn included
 "attic/hat_boxes": ({"": "attic/hat_boxes.png"}, 0.6, 0.65, 0, {}),   # with the top hat
 "attic/hat_boxes_b": ({"": "attic/hat_boxes_b.png"}, 0.6, 0.5, 0, {}),
 "attic/pram_doll": ({"": "attic/pram_doll.png"}, 1.0, 0.95, 0, {}),
 "attic/tin_soldiers_top": ({"": "attic/tin_soldiers_top.png"}, 0.45, 0.45, 0, {}),
 "attic/rolled_rugs": ({"": "attic/rolled_rugs.png"}, 1.0, 1.0, 0, {}),
# "attic/attic_screen": ({"": "attic/attic_screen.png"}, 1.4, 1.3, 0, {}),   # cut, not placed: no free spot outside the spider column (attic_geometry_test); re-enable with a furniture.json entry
 "attic/treadle_sewing_machine": ({"": "attic/treadle_sewing_machine.png"}, 1.0, 1.1, 0, {}),
 "attic/cradle": ({"": "attic/cradle.png"}, 1.0, 0.9, 0, {}),
 "attic/letters_trunk": ({"": "attic/letters_trunk.png"}, 0.85, 0.9, 0, {}),
 "attic/tiny_boots": ({"": "attic/tiny_boots.png"}, 0.32, 0.3, 0, {}),
 "attic/christening_gown": ({"": "attic/christening_gown.png"}, 0.6, 0.65, 0.95, {}),   # hung on a nail
 "attic/dolls_tea_set": ({"": "attic/dolls_tea_set.png"}, 0.45, 0.3, 0.6, {}),   # on the covered table (its top, as birdcage:table)
# hall: sheet 01 (barometer and tricycle wait for sheet 01b)
 "hall/hall_mirror": ({"": "hall/hall_mirror.png"}, 0.8, 1.0, 1.0, {}),   # hat shelf included
 "hall/longcase_clock": ({"": "hall/longcase_clock.png"}, 1.0, 2.0, 0, {}),
 "hall/console_table": ({"": "hall/console_table.png"}, 1.0, 0.9, 0, {}),
 "hall/phone_answering_machine": ({"": "hall/phone_answering_machine.png"}, 0.4, 0.3, 0.72, {}),   # on the console table's top
 "hall/umbrella_stand": ({"": "hall/umbrella_stand.png"}, 0.5, 0.9, 0, {}),
 "hall/shoe_rack": ({"": "hall/shoe_rack.png"}, 0.8, 0.6, 0, {}),
 "hall/silhouettes": ({"": "hall/silhouettes.png"}, 0.6, 0.4, 1.9, {}),   # above the landscape painting
 "hall/mourning_portrait": ({"": "hall/mourning_portrait.png"}, 0.7, 0.7, 1.95, {}),   # above the library door
# batch 2: hall fix sheet 01b, front yard 16, back yard 17 + 17b, the library portrait 18
 "hall/tricycle": ({"": "hall/tricycle.png"}, 0.65, 0.65, 0, {}),   # always parked by the coat stand (catalogue decision); the tricycle anomaly's object later
 "hall/barometer": ({"": "hall/barometer.png"}, 0.32, 0.7, 1.15, {}),   # narrow gap between the back door and the landscape painting; top level with the painting's
 "library/ghost_portrait": ({"": "library/ghost_portrait.png"}, 0.8, 0.85, 2.02, {}),   # above the middle bookshelf (2.0 m) under the 2.9 m ceiling, so 0.75 x 0.85 instead of 0.8 x 1.0
 "front_yard/iron_gate": ({"": "front_yard/iron_gate.png"}, 1.3, 1.6, 0, {}),   # pillars included
 "front_yard/gas_lamp": ({"": "front_yard/gas_lamp_clean.png"}, 0.8, 2.4, 0, {}),   # painted lit; glow halo cleared: clear_wash.gd gas_lamp.png gas_lamp_clean.png 0,0,204,34 0,34,78,170 142,34,62,170 0,150,92,60 124,150,80,60 128,30,16,40 139,96,5,56 78,40,8,20 78,124,4,30 90,168,8,30 118,166,6,20
 "front_yard/stone_urn": ({"": "front_yard/stone_urn.png"}, 0.7, 0.8, 0, {}),
 "front_yard/crow_post": ({"": "front_yard/crow_post.png"}, 0.65, 1.0, 0, {}),   # stone post with a bit of iron fence
 "front_yard/leaf_wheelbarrow": ({"": "front_yard/leaf_wheelbarrow.png"}, 1.3, 1.0, 0, {}),   # no rake painted
 "front_yard/mailbox": ({"": "front_yard/mailbox.png"}, 0.85, 1.2, 0, {"out": "front_yard/mailbox_v2"}),   # room-scoped: replaces the sprint 002 mailbox's look in place (its row "mailbox" and file stay)
 "front_yard/hitching_post": ({"": "front_yard/hitching_post.png"}, 0.35, 1.2, 0, {}),
 "back_yard/water_pump": ({"": "back_yard/water_pump.png"}, 0.9, 1.2, 0, {}),   # stone basin, not a trough
 "back_yard/chicken_coop": ({"": "back_yard/chicken_coop.png"}, 1.6, 1.6, 0, {}),
 "back_yard/covered_well": ({"": "back_yard/covered_well.png"}, 1.4, 1.4, 0, {}),   # open well with a bucket on a crossbar (no cover)
 "back_yard/chopping_block": ({"": "back_yard/chopping_block.png"}, 0.8, 0.8, 0, {}),
 "back_yard/iron_hoop": ({"": "back_yard/iron_hoop.png"}, 0.6, 0.7, 0, {}),   # painted without its stick
 "back_yard/scarecrow": ({"": "back_yard/scarecrow.png"}, 1.2, 1.7, 0, {}),   # sheet 17b
 "back_yard/washtub_bench": ({"": "back_yard/washtub_bench.png"}, 1.2, 0.75, 0, {}),   # sheet 17b
}
# Props whose painting is not generated yet (sprint 004): joined to T once the source exists, so
# `props.py cut hanging_bulb` cuts it and merge adds its sprite; until then the game draws a code
# placeholder (src/game/art/anomaly_flicker.gd) and merge skips it. Width x height of the whole
# image (cord included), lift = how high its bottom (the bulb) hangs; furniture.json places it.
PENDING = {
 "hanging_bulb": ({"": "workshop/hanging_bulb.png"}, 0.2, 0.95, 1.85, {"out": "workshop/hanging_bulb"}),   # S4-05, the figure in the flicker
}
T.update({k: v for k, v in PENDING.items() if all(os.path.exists(SRC + "/" + p) for p in v[0].values())})
# A prop whose replacement image is still being painted names it in "next": (source, width m,
# height m). While that file is missing the current row is cut; once it is saved, re-running
# `props.py cut <key>` cuts the new image instead (2026-12-04: the double beds seen from the foot end).
def row(key):
    srcs, rw, rh, lift, opt = T[key]
    nxt = opt.get("next")
    if nxt and os.path.exists(SRC + "/" + nxt[0]):
        return {"": nxt[0]}, nxt[1], nxt[2], lift, dict(opt, ready=True)
    return srcs, rw, rh, lift, opt


# Stairwells going down (user 2026-12-04; src/game/room/stair_well.gd): room -> (staircase key in T, well
# source). The well is painted straight from above, edge to edge like a floor texture, and projected onto
# the opening (visual_style.json stair_wells: size_m) under people, so it is copied as it is, not cut
# out; merge adds its "sprite" once the copy exists (until then the game fills the opening with the flat
# "color"). Cut with the staircase's key: `props.py cut upper_corridor/stairs`.
WELLS = {"upper_corridor": ("upper_corridor/stairs", "upper_corridor/stairs_well_top.png")}


def well_out(room):
    return f"res://assets/art/props/{room}/stairs_well_top.png"


def cut_well(room):
    src = SRC + "/" + WELLS[room][1]
    if not os.path.exists(src):
        print(room, "well: no", WELLS[room][1], "yet (the opening stays a flat dark quad)", flush=True)
        return
    out = well_out(room).replace("res://", ROOT + "/")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copyfile(src, out)
    print(room, "well copied", flush=True)


# A bed painted from its foot end (2026-12-04, INSPECTION C) stands with its foot at the image's
# bottom, but its floor point is the footprint's centre, half its length further back. "foot_on":
# (footprint half depth m, floor point v, room depth m) moves the anchor up the image by how far
# that half length rises on screen (RoomGeometry's pinhole camera), so the bed covers its footprint
# instead of standing a metre into the back wall. Returns metres of image height at the floor point.
FOCAL, CAM_H, FRONT = 1057.0, 9.04, 10.57
def floor_rise(half, v, depth):
    z = FRONT + (1.0 - v) * depth
    return FOCAL * CAM_H * (1.0 / (z - half) - 1.0 / z) / (FOCAL / z)


# Where the code draws on a painted prop, as fractions of its image (x right, y down).
FRAC = {
 "floor_lamp": {"glow": [0.5, 0.15]}, "dining_room/floor_lamp": {"glow": [0.5, 0.1]}, "library/floor_lamp": {"glow": [0.5, 0.1]},
 "parents_bedroom/floor_lamp": {"glow": [0.5, 0.1]}, "kitchen/floor_lamp": {"glow": [0.5, 0.08]}, "upper_bathroom/floor_lamp": {"glow": [0.5, 0.08]},
 "grandparents_bedroom/floor_lamp": {"glow": [0.5, 0.1]}, "children_bedroom/floor_lamp": {"glow": [0.5, 0.12]}, "workshop/floor_lamp": {"glow": [0.5, 0.08]},
 "kitchen/stove": {"fire": [0.55, 0.78]}, "children_bedroom/computer_desk": {"screen": [0.38, 0.25]},
 # beds seen from the foot end (2026-12-04): where a sleeper's head rests ("pillow") and the middle of the
 # bump under the quilt ("quilt"); FamilyArt draws the sleeper there instead of its old fixed offsets
 "children_bedroom/bed": {"pillow": [0.5, 0.234], "quilt": [0.5, 0.447]},
 "children_bedroom/bed:starry": {"pillow": [0.51, 0.307], "quilt": [0.51, 0.463]},
 # double beds: one pair per side ("_l" left sleeper, "_r" right), wherever RoomLayout.bed_spot puts the sleeper
 "parents_bedroom/double_bed": {"pillow_l": [0.368, 0.297], "pillow_r": [0.637, 0.297], "quilt_l": [0.368, 0.498], "quilt_r": [0.637, 0.498]},
 # not painted yet: guesses from the parents' bed (same prompt layout); check them on the new image
 "grandparents_bedroom/double_bed": {"pillow_l": [0.37, 0.3], "pillow_r": [0.63, 0.3], "quilt_l": [0.37, 0.5], "quilt_r": [0.63, 0.5]},
}


def base_of(key):
    room = key.split("/")[0] if "/" in key else ""
    bare = key.split("/")[-1].replace(":", "_")
    return T[key][4].get("out", (room + "/" if room else "") + bare)


def out_paths(key):
    srcs = row(key)[0]
    return {s: f"res://assets/art/props/{base_of(key)}{'_' + s if s else ''}.png" for s in srcs}


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def cut_one(src, out, scale=1.0, box=None, white=False):
    args = [GODOT, "--headless", "--path", ROOT, "-s", "res://tools/sprite_cutout.gd", "--", src, out, "0", str(scale),
        "0.9" if white else "0.86", ",".join(map(str, box)) if box else "", "0" if white else "1"]
    r = subprocess.run(args, capture_output=True, text=True)
    m = re.search(r"source box \[P: \((\d+), (\d+)\), S: \((\d+), (\d+)\)\]", r.stdout)
    if not m:
        raise RuntimeError(r.stdout + r.stderr)
    return [int(x) for x in m.groups()]


def cut(key):
    srcs, rw, rh, lift, opt = row(key)
    white = opt.get("white", False)
    paths = {s: SRC + "/" + p for s, p in srcs.items()}
    probe = os.path.join(os.environ.get("TMPDIR", "/tmp"), "props_probe.png")
    boxes = [cut_one(p, probe, white=white) for p in paths.values()]
    x0 = min(b[0] for b in boxes); y0 = min(b[1] for b in boxes)
    x1 = max(b[0] + b[2] for b in boxes); y1 = max(b[1] + b[3] for b in boxes)
    box = [x0, y0, x1 - x0, y1 - y0]
    scale = min(rw * PX_M / box[2], rh * PX_M / box[3])
    for s, p in paths.items():
        out = out_paths(key)[s].replace("res://", ROOT + "/")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        cut_one(p, out, round(scale, 4), box, white)
    print(key, "scale", round(scale, 4), flush=True)


def entry(key):
    srcs, rw, rh, lift, opt = row(key)
    paths = out_paths(key)
    first = paths[next(iter(srcs))]
    w, h = png_size(first.replace("res://", ROOT + "/"))
    foot = opt.get("foot_on") if (opt.get("ready") or "next" not in opt) else None   # old diagonal art keeps the bottom anchor
    rise = floor_rise(*foot) if foot else 0.0
    e = {"sprite": paths.get("", first), "anchor": [0.5, round((h - 4 + lift * PX_M - rise * PX_M) / h, 4)], "scale": 0.5}
    if "" not in paths:
        e["states"] = paths
    if key.split("/")[-1].split(":")[0] == "window":
        e["glass"] = {s: p.replace(".png", "_glass.png") for s, p in paths.items()}
    ax, ay = e["anchor"]
    at = lambda f: [round((f[0] - ax) * w * 0.5, 1), round((f[1] - ay) * h * 0.5, 1)]
    frac = FRAC.get(key, {}) if (opt.get("ready") or "next" not in opt) else {}
    if "glow" in frac:   # the code glow is drawn at (0, -128) × scale: scale it so it lands on the shade
        g = at(frac["glow"])
        e["effects"] = {"offset": [g[0], 0], "scale": round(-g[1] / 128.0, 3)}
    points = {n: at(f) for n, f in frac.items() if n != "glow"}
    if points:
        e["effects"] = {"points": points}
    return e


def merge():
    p = ROOT + "/assets/art/visual_style.json"
    style = json.load(open(p))
    for key in T:
        style["sprites"][key] = entry(key)
    for room in WELLS:
        well = style.get("stair_wells", {}).get(room)
        if well is None:
            continue   # the opening's size and colour are hand-set in visual_style.json
        if os.path.exists(well_out(room).replace("res://", ROOT + "/")):
            well["sprite"] = well_out(room)
        else:
            well.pop("sprite", None)
    open(p, "w").write(json.dumps(style, indent="\t", ensure_ascii=False) + "\n")
    print(len(style["sprites"]), "sprite entries")


if __name__ == "__main__":
    args = sys.argv[1:]
    if args and args[0] == "merge":
        merge()
    else:
        keys = [k for k in args if k != "cut"] or list(T)
        for k in keys:
            cut(k)
            for room, w in WELLS.items():
                if w[0] == k:
                    cut_well(room)
        merge()
