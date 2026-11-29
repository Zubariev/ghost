# Sprint 003 — World Polish, Gameplay Systems and Immersion

Planned 2026-11-28 from the sprint brief given with `/sprint-plan`. **Approved by the user 2026-11-28.** Workflow `minimal`, review mode `solo` (no director
gates, no PR-SPRINT: *PR-SPRINT skipped — Solo mode*). **Planning only: implementation has NOT started.** No story files
exist (`production/epics/` is absent) and none are invented: this document is the plan, as in sprints 001 and 002. No
`production/sprint-status.yaml` is written (user instruction; the file does not exist). Branch `feat/godot-setup-room-spike`
(its tip `bd553a9` is pushed to `mine/main`). Nothing is committed by planning. Baseline to hold: **551 gdUnit4 test cases green**.
No milestone, no risk register. QA plan: `production/qa/qa-plan-sprint-003-2026-11-28.md` (2026-11-28).

## Sprint goal
The ghost explores a front yard dominated by a gothic mansion and an attic ready for the spider's descent; respawns in the
back yard at most three times before the game ends; sees the family's sight as light through the monocle; finds items where
they naturally belong and throws any of them into a front-yard bin; and watches the family climb the stairs, in a house whose
doors, windows, rugs, workshop, food and easel match the storybook style. 551 baseline tests plus the new ones are green.

## Goal prerequisites
| Needed to show the goal | Status |
|---|---|
| Main scene and playable house (`src/game/house_game.tscn`), gdUnit4 | exists (551 green) |
| Windowed capture for visual evidence | **not available to the session** (snap cannot open a Godot window): the user runs `bash tools/play.sh <mode>` |
| Image generation (`tools/art/kichat.py`, `KI_CHAT_TOKEN`) | service **responding** (probe 2026-11-28: HTTP 200 in 11 s) after the 2026-11-27 outage in which every request timed out. The token the user gave **expires 2026-12-03**, mid-sprint: a fresh one will be needed. Never written to a file. |
| Front yard and attic reference images | found and inspected, **untracked in the root of `art/references/`**: `Привид у сутінковому маєтку.png` (front yard) and `Моторошне горище під місячним світлом.png` (attic). Proposed home: `art/references/sprint-003/` (not moved). |
| Decisions D1–D4 | **decided** 2026-11-28 (below) |
| New capture modes (`stairs-test`, `monocle-test`, `nest-test`, `bin-test`, `endgame-test`, `minimap` shots) | built by the stories (P5) |

## Reference images (inspected 2026-11-28)
Both are guidance, never in-game images (CLAUDE.md: concept art is not a background).
- **Front yard reference**: a large three-storey stone-and-ivy gothic mansion with a balcony over a recessed entrance, arched
  double door, steps and iron handrails, two warm hanging lanterns at the door and one from the old tree's branch; the old
  oak on the left, wooden bench under it, autumn leaves on cobbles, a fountain with a statue right of centre, a cone-shaped
  metal bin at the far right, a gothic iron fence with stone ball-topped posts across the foreground, warm windows against a
  cold dusk. The ghost is about as tall as the door.
- **Attic reference**: dark rafters and a sloped roof, a round porthole window with cold moonlight and bare branches outside,
  a hanging lantern (warm pool), two birdcages, a tarp-covered table, a bookshelf, large banded trunks and small boxes,
  a wardrobe at the centre, a rocking horse, a ball, loose papers, a worn Persian rug, dense webs in every corner, and a large
  dark tarantula hanging in the upper right with open floor and wall below it. The ghost is about as tall as the trunks'
  height plus a hand.

## Audit: what exists, what changes
| Area | Current behaviour (read from the code) | Change | Main files |
|---|---|---|---|
| **Respawn (B1, B2)** | "Respawn" happens only on a **deep contact**: `StealthSystem._contact()` calls `_respawn()`, which puts the ghost at the start point (`ghost.json` `start_room: hall`, `start_uv [0.5, 0.75]`, the same values place the ghost at game start: `house_game.gd:117–119, 140`). Causes that reach it: full-view contact, being found in a hiding object, an NPC using the hiding object. Energy at 0 **never** respawns anything (energy only blocks actions; `_take` never exceeds what is left). No counter, no limit; the stealth save holds no counter. `stats.caught` counts contacts and is already in the summary. Signal `ghost_returned` only cancels casting. The only "lost" outcome is `MoraleSystem.OUTCOME_LOST` (the scenario days ran out). Spec §8.5 says: deep detection returns the ghost to the start point. | respawn keys separate from start keys; a back-yard point; a counter; a "ghost out of recoveries" loss | `stealth_system.gd`, `ghost.json`, `house_game.gd`, `morale_system.gd`, `house_sim.gd`, `game_hud.gd`, demo spec §8.5 |
| **Monocle (B3)** | Visual only. `RoomStage._draw_cones/_draw_fan` draw flat yellow (peripheral) and orange (deep) fans with outlines on the floor, using the **same** `stealth.json` numbers as detection (peripheral 120°/2.5 m, deep 40°/1.65 m). Toggled with Q while the monocle works (90 game minutes; it then turns up in a hiding spot). The stage already draws lamp and moonlight pools. No tests for the rendering. | replace the fans by light | `room_stage.gd`, `visual_style.json`, `stealth.json` (read only) |
| **Minimap (C1)** | `GameHud._draw_map()`: every room as a small rectangle, stacked by floor; a coloured square per NPC in each room (`NPC_COLORS`); the ghost is a small white square in the room's corner. Shown only after the house map is found. No tests. | remove NPC markers; restyle; clearer ghost marker; pure testable model | `game_hud.gd` |
| **Stairs (D1)** | Between floors the family uses **only hall ↔ upper corridor** (basement and attic are ghost-only; schedules touch 10 rooms, none of them). The stairs are a furniture piece in each room (hall 0.24/0.08, upper corridor 0.34/0.20, basement 0.5/0.09), all against the back wall; `RoomLayout.door_uv` returns the stairs position as the "door". A walker walks to it (walk clip), then `FamilyMotion` flips `room` (`door_crossed`) and they appear at the other stairs: no climb. Display-only: it costs no simulation time. Rigs: walk/idle front-side-back, sit, cook, repair... no stair clips. | a stair segment in the route and a climb pose | `family_motion.gd`, `character_animator.gd`, `room_layout.gd`, `movement.json` |
| **Item distribution (E1)** | `ghost_loot._open()` fills a spot's grid **deterministically** from its fixed `unique` and `renewable` lists in data order (grid 4 small, 9 large); an item comes back `respawn_minutes` after being taken (a spot may override, e.g. flies in the kitchen 45). No randomness anywhere in loot (only the monocle's placement). Today: fly in 7 of 32 spots (kitchen 2), **bone in 2 (both basement)**, nail in 10 (workshop 2, **none in the attic**), dust in 21 (every room: not a preference). Bone is also needed for the tree upgrade (3) and nine roots-node costs. | a weighted ecology layer | `loot.json`, `ghost_loot.gd`, new ecology data |
| **Trash bin (E2)** | The front yard has 6 pieces and **no bin** (hedges, swing oak, hydrangeas, mailbox). Each bar drag carries one unit (sprint 001 decision) and drops only on the ghost's ring (`item_dropped_on_ghost`). `GhostLoot.remove()` is all-or-nothing. Lore and the map are not in the bar. The crafting star holds claims on inventory counts (it shows the bar's items still listed). | a bin piece and drop target; Shift-drag for a stack | `furniture.json`, `movement.json`, `game_hud.gd`, `ghost_loot.gd`, `crafting_board.gd`, `monocle.gd` |
| **Spider nest (F1)** | `dirty_room` use: refused in an already dirty room and outdoors; on success the room's dirt eases in over 1 s (dull wash, dust patches, corner webs, motes) and the only feedback is the log line `LOG_ITEM_USED`. | burst animation tied to the real state change | `room_stage.gd`, `house_game.gd` (the `dirty_room` registration), `spider_trade.gd` |
| **Endgame (G1)** | **Already present**: the outcome banner has "Грати знову" (reload scene) and "На головну" (`title_requested` → `change_scene_to_file(main_menu.tscn)`), for both outcomes. They are plain default `Button`s, not the plaque style; there is no test. After the outcome the clock stops (`minutes = 0`). | restyle, new loss text, verify and test the transition | `game_hud.gd`, `house_game.gd` |
| **Doors (A4)** | **Root cause found.** A back-wall door's drawn width is `0.14 × room width` (`BACK_HALF_U`) and a side-wall door's is `0.22 × room depth` (`SIDE_V`); the height is fixed at `0.64 × 2.9 m = 1.86 m`. So the same door is 0.49 m wide in the bathroom and 1.21 m in the hall; the sprite's aspect is 0.66. **8 of 18 door ends are 0.49–0.70 m wide (ratio 0.26–0.38)**: upper bathroom→corridor 0.49, corridor→children and →parents 0.55, grandparents→corridor and hall→library 0.63, library→hall 0.70. Door centres (`BACK_DOOR_U`, `door_uv`) are what people walk to and are not at fault. | door width in metres; centres unchanged | `door_art.gd`, `room_layout.gd`, `door_art_test.gd` |
| **Windows (A5)** | 7 windows, one per room that has any (none in hall, library, corridor, bathroom, basement, attic, yards). Authored sizes (w×h, sill): living 1.6×2.1 (0.02), dining 1.4×2.1 (0.02), parents 1.5×2.1 (0.02), kitchen 1.3×1.2 (0.85), workshop 1.0×0.9 (1.0), grandparents 1.1×1.0 (0.95), children 1.3×1.4 (0.7). Three are **taller than the 1.86 m doors**; the parents' is upstairs. Wall height 2.9 m. | an audit table and one sill/head rule | `tools/art/props.py` table, `furniture.json`, window sprites |
| **Rugs (A6)** | 8 rugs, all the **same** `rug_persian.png` (`surfaces.rug`): living 2.5×1.8, hall 2.2×1.4, dining 2.8×2.0, library 2.4×1.7, parents 2.2×1.5, corridor 3.6×0.9, children 2.0×1.4, **bathroom 1.0×0.6**. Straddled footprints: sofa, side table, reading chair, armchair, stairs, easel; a floor lamp stands on the library rug. | per-room rug textures, bathroom mat, overlap fixes | `room_surfaces.gd`, `visual_style.json`, `furniture.json` |
| **Art defects** | Easel: a stipple of missing alpha at the top left of the canvas and a pale fringe. Kitchen table: bowl, spoon and rolling pin baked into `kitchen_table.png` in grey. Workshop: `window_open.png` shows a shattered pane across the opening and mismatched sashes; `tool_rack.png` has a white paper-like fringe on its right edge; the room has 6 pieces. | repaint and re-cut; an alpha-hygiene test | prop sprites, `visual_style.json` |
| **Ghost scale** | Rigs are authored at `height_m` ≈ 1.6 (the father 1.44) against a 1.86 m drawn door (ratio ≈ 0.8); the references show ≈ 1.0. A deliberate storybook-scale decision (commit `21e63c3`). | **not changed**: props and doors are painted so the ghost reads as an adult at this scale | — |

## Decisions (made by the user 2026-11-28)
| # | Decision | Result |
|---|---|---|
| D1 | What "maximum three respawns" means | **Three recoveries; the next catch ends the game.** A respawn is one deep contact that returns the ghost to the back yard. Catches 1, 2 and 3 each respawn it; the **4th catch is Game Over** (no 4th respawn). The HUD shows the recoveries left; the counter is saved. Simultaneous contacts in the same game minute count once. |
| D2 | A1 mansion versus the 2.9 m wall | **Painted into the wall band plus a short sky backdrop.** No geometry change. The facade (entrance, steps, door, windows, lanterns) fills the wall; the roofline and upper windows fill the ≈ 1 m sky strip above it. A **composition spike** is captured and shown before full painting (gate on A1). |
| D3 | B3 radius | **Soft glow beyond the true radius; detection unchanged.** The bright core ends exactly at the detection boundary; a soft falloff (≈ 10 %, a visual-only constant in `visual_style.json`) makes the light read slightly larger. No stealth rebalance; the separation is documented in the code and the spec. |
| D4 | E1 spawn model | **Weighted seeded restock with a bad-luck guarantee.** New ecology data (item, location tag, weight); a spot's stock for each restock cycle is decided by a seeded hash roll (no RNG state to save); a per-item guarantee after N misses means no needed material is unobtainable; a search stays deterministic between restocks. |

### Defaults resolved without asking (reasons; veto any)
- **R1** The game **start stays in the Hall**; only the respawn moves (new `respawn_room` / `respawn_uv`). The brief says "respawn".
- **R2** Only deep contacts count as respawns; energy never triggers one (the code has no energy death, spec §8.5 defines respawn as the contact return).
- **R3** The ghost's drawn scale is not changed (above).
- **R4** The attic's round window is **decor-only** (a new interactive window would add an open/closed gameplay object).
- **R5** Bones: yards high weight; basement a rare alternative (the brief says preferred, not exclusive; GDD names the basement).
- **R6** The bin: drag one unit (the sprint 001 rule) or **Shift-drag the whole stack**; any item type allowed; the one-of-a-kind **monocle asks for confirmation and, if confirmed, is gone for good** (the brief says no type restriction; a refusal would be one).
- **R7** G1 is a restyle and verification, not a new button (it exists).
- **R8** The minimap still appears only after the map is found.
- **R9** Stair motion reuses the existing rigs, code-driven; painted climb frames only if the capture review rejects it.
- **R10** The family's day logic is untouched: all new motion is display-only, guarded by a before/after day-log comparison.

## Capacity
No dates and no deadline are set (brief). Estimates are agent-assisted working days; image generation (retries, cut-outs, style
rejects) is the main variance. **Must Have 32.7 d; Should Have 3.0 d** (35.7 d together); buffer 20 % of Must = 6.5 d. That is about
1.6 × sprint 002 (22 d target, 18.5 d Must). It only fits in a reasonable calendar if the **art lane and the logic lane run in
parallel** (they touch different files); expect roughly 22–26 calendar days that way. See "Scope concerns" and the deferral candidates.

## Phases and order
| Phase | Content | Days |
|---|---|---|
| **P0 Prep** | move references (if approved), record D1–D4, baseline 551 green, build `tools/art/alpha_audit.gd` (halo and hole scan), freeze a day-log baseline for the family, extend the yard geometry snapshot plan | 0.5 |
| **P1 Logic first** (tests first) | B1/B2 respawn and loss, E1 ecology data and code, E2 disposal logic, C1 minimap model, D1 stair route logic, G1 loss reason | ≈ 8 |
| **P2 Geometry audits and fixes** | A4 doors, A5 windows, A6 rugs | 4.5 |
| **P3 Environment and asset art** | A1 (spike first), A2, A3, F2, F3 | 10.2 |
| **P4 Presentation** | B3 light, F1 burst, D1 animation, C1 minimap look, E2 bin UI, G1 restyle | ≈ 7 |
| **P5 Integration and QA** | capture modes, evidence docs, smoke, `/team-qa`, `/code-review`, docs and spec updates | 3 |

Order notes: B1 before B2; B2's loss text and the G1 banner share `show_outcome` (do G1's restyle first); E2 UI after its logic;
A1/A2 painting only after their composition spikes; D1 visuals after D1 logic and the `family_motion` baseline; B3 and F1 both edit
`room_stage.gd` (sequence them, B3 first); A4 before A1/A3 captures (doors appear in them).

## Stories
Story IDs follow the brief (`S3-A1` ... `S3-G1`). Each: description, outcome, acceptance criteria (AC), technical tasks, dependencies,
owner, files, testing, risks.

### S3-A1 — Front yard overhaul (3.5 d) — art-director (direction), technical-artist (assets), level-designer (geometry)
- **Description**: repaint the front yard to the reference's composition, lighting, palette and density without using it as a background.
- **Outcome**: the player sees a gothic mansion filling the back wall with warm windows and lanterns, an autumn oak on the left,
  leaves on stone paths, a fountain and bench, a gothic iron fence, and the cone-shaped metal bin on the right.
- **AC**: (1) a composition spike capture (mansion facade in the wall band + sky strip) is shown to the user and accepted before full art; (2) the mansion
  spans the back wall at day, dusk and night captures with warm windows against a cooler surround; (3) `yard_geometry_test` and its
  snapshot show **every existing gameplay piece unchanged** (hedge hiding spots `hide_front_yard_hedge_left/right`, mailbox, oak
  footprint) and new pieces carry only what is intended (decor: no hiding spot, object or blocker; the bin is the one new
  gameplay piece, see E2); (4) the ghost can reach the whole floor and the oak, posts and bin never hide hedges or the bin; (5)
  no sprite has a bright-fringe share above the `alpha_audit` threshold; (6) the porch left over from sprint 002 (S2-08) is part of
  the facade.
- **Tasks**: composition spike; facade prop and sky backdrop (a `backdrops` entry in `visual_style.json` drawn behind the walls in the
  sky strip: the one small renderer addition); iron-fence side-wall texture (side walls already take their own texture); stone path
  and leaf floor restyle; autumn oak repaint (swing oak, lantern on a branch); fountain, bench, door lanterns as decor; place decor
  with `level-designer` against the footprints.
- **Dependencies**: P0 audit tool; A4 (doors in captures); D2 decided. **Files**: `furniture.json`, `visual_style.json`,
  `room_surfaces.gd`, `room_stage.gd` (backdrop layer), `tests/unit/fixtures/yard_geometry_snapshot.json`, `docs/art/environments/FRONT_YARD.md`.
- **Testing**: geometry guard, alpha audit, day/evening/night captures (`areas-test`), side-by-side with the reference.
- **Risks**: the mansion cannot dominate within 2.9 m + ≈ 1 m (mitigated by the spike and D2); depth sorting of the oak over the facade.

### S3-A2 — Attic overhaul (3 d) — same owners
- **Description**: repaint the attic to the reference; keep the spider's descent area empty.
- **Outcome**: old rafters and a sloped roof, a moonlit round window, a warm lantern, trunks, covered furniture, birdcages, a rocking
  horse, dense webs, and a tarantula-like spider in the upper right with open space below.
- **AC**: (1) existing pieces keep position and footprint (chest 0.26/0.30, wardrobe 0.55/0.05, crate 0.12/0.75, spider 0.86/0.12);
  (2) a new **descent-zone guard** test proves no decor footprint or tall sprite box intersects the spider's descent zone (approx.
  u 0.62–1.0, v 0.04–0.50, tuned from `spider.json` `drop_px` and `reach_m`) and the ghost can still trade with the spider (reach 1.6 m);
  (3) the round window is decor (no new object, no cold/draught state) and throws a cold light pool at night through the existing
  light-pool code; (4) the lantern and webs read at 1280×720; (5) the spider's look is not changed here (sprint 002 art signed off); (6) captures at
  day and night; (7) the ghost reads as an adult against doors, trunks and the wardrobe at the current scale.
- **Tasks**: gable wall textures (rafters on the back wall, slanted beams on the sides; one non-repeating tile per wall); decor props:
  round window, lantern, two birdcages, covered table, two trunks, boxes with ball and papers, bookshelf and rocking horse (reuse the
  library and children's sprites where the style allows); web density (corner webs and rafter webs).
- **Dependencies**: P0; A6 for the attic rug (decor). **Files**: `furniture.json`, `visual_style.json`, `room_surfaces.gd`, attic art folder,
  `yard_geometry_test.gd` neighbour (a new `attic_geometry_test.gd`), `docs/art/environments/` (an `ATTIC.md` brief).
- **Testing**: geometry and descent guards; `areas-test` attic day/night; `spider-test` unchanged result. **Risks**: clutter near the
  spider; a wide gable texture (8 m × 2.9 m) cannot be generated in one image: generate in parts and compose.

### S3-A3 — Workshop (2 d) — art-director, technical-artist
- **Description**: replace the broken open-window image, remove the tool-rack fringe, and fill the room with storage and tools.
- **Outcome**: a workshop that looks lived in, with a correct open window.
- **AC**: (1) `workshop/window_open` (and its glass mask) matches `window_closed`'s frame and sash proportions and has no shattered pane across the opening; (2) the
  tool rack and every new sprite pass the alpha audit (bright-fringe share ≤ the threshold set in P0, measured on the current rack: 0.05);
  (3) 8–10 new props (shelves, tool wall, stool, barrels and sacks, plank stack, anvil or vice, lantern) raise the piece count from 6 to ≥ 14, with **no
  new blockers on the paths** between the door, the workbench, the crate and the stairs (RoomPaths reachability test); (4) hiding spots and interaction
  points keep their ids and positions; (5) captures at day and night.
- **Tasks**: re-generate and cut the open window; defringe the rack; new decor sprites; place with the level-designer.
- **Dependencies**: P0 audit tool. **Files**: `assets/art/props/workshop/*`, `furniture.json`, `movement.json`, `visual_style.json`, `props.py`.
- **Testing**: alpha audit test, reachability test, `props-test` workshop shots. **Risks**: the room already has two nail spots (crate and one more): E1 weights
  must not be undone by decor moves.

### S3-A4 — Doors audit and fix (1.5 d) — level-designer, technical-artist
- **Description**: draw every door at a consistent width in metres instead of a fraction of the wall.
- **Outcome**: no door looks narrow or stretched.
- **AC**: (1) an audit table of all 18 door ends (wall, width, height, ratio) is saved in `docs/art/environments/DOORS.md`; (2) after the change every door end is
  drawn at the data width (default ≈ 1.1 m, between 0.9 and 1.25 m where the wall allows; target ratio 0.55–0.70) and the **door centres, `door_uv`, walk
  targets and `walk_minutes` are byte-identical** (test compares `door_uv` for all pairs before/after); (3) no drawn door overlaps a furniture footprint
  or the stairs on its wall (a new test); (4) captures of all rooms (`props-test`) show proportionate doors.
- **Tasks**: add `door.width_m` (data); `DoorArt.back_rect` and `SIDE_V` derive their span from it and the room's size; fix any overlap by moving the *piece*, not the door.
- **Dependencies**: none (P2 start). **Files**: `door_art.gd`, `room_layout.gd` (read), `visual_style.json`, `furniture.json`, `door_art_test.gd`.
- **Testing**: unit (geometry, walk targets), `props-test`. **Risks**: side doors in the 2.5 m-deep corridor (a 1.1 m door spans 0.44 of its wall).

### S3-A5 — Windows audit (1 d) — level-designer, art-director
- **Description**: tabulate every window and apply one sill and head rule without forcing identical sizes.
- **Outcome**: windows look architecturally plausible and consistent.
- **AC**: (1) `docs/art/environments/WINDOWS.md` lists the 7 windows (size, sill, head, wall, room area, floor) and the rule (e.g. sill 0.85–1.0 m, head not above the
  door head of 1.86 m unless a deliberate floor-length window in a ground-floor living space); (2) every outlier is fixed in the props table and
  re-cut, or recorded as an accepted exception with a reason; (3) open/closed states, glass masks and the cold draught still work (existing tests green);
  (4) before/after captures of every windowed room.
- **Tasks**: audit; change the three 2.1 m windows (living, dining, parents) as the audit decides; re-cut sprites (`props.py`), repaint only where squashing
  would distort. **Files**: `tools/art/props.py`, window sprites, `visual_style.json`, `furniture.json`.
- **Testing**: existing window-state tests, captures. **Risks**: repainting three window sets is large (deferral candidate); parents' room is upstairs.

### S3-A6 — Rugs audit and variety (2 d) — art-director, level-designer
- **Description**: give rooms different rugs, replace the bathroom's with a mat, and fix straddled furniture.
- **Outcome**: the house no longer repeats one Persian rug; the bathroom has a bath mat.
- **AC**: (1) rugs use at least 5 different textures (room, hall runner, corridor runner, bath mat, children's, parents', library); the bathroom shows no Persian rug;
  (2) a new overlap test: no furniture footprint straddles a rug edge (each is fully on or fully off), except chairs at a table; (3) rug and furniture
  data are the only edits (no gameplay data); (4) captures of every rug room.
- **Tasks**: per-room `rugs` map in `surfaces` (draw_rug takes the room's key); 5–6 new textures; adjust rug `size_m`/position (rugs are walk-over pieces, not gameplay).
- **Dependencies**: none. **Files**: `room_surfaces.gd`, `visual_style.json`, `furniture.json`, `surfaces/*`. **Testing**: overlap unit test, captures.
  **Risks**: texture tiling under perspective strips.

### S3-B1 — Respawn in the back yard (0.5 d) — gameplay-programmer, level-designer
- **Description**: the ghost returns to the back yard after a deep contact; the game still starts in the Hall.
- **Outcome**: being caught drops the ghost into the back yard, next to the old tree.
- **AC**: (1) `ghost.json` gains `respawn_room` and `respawn_uv` (candidate `back_yard`, 0.5, 0.82); `StealthSystem` takes them separately from the start values;
  (2) a test proves the point is on the floor, free in `RoomPaths` (`is_free`), outside every footprint and hiding spot, and not under the clothesline;
  (3) all three causes (`contact`, found hiding, used hiding spot) reach the same respawn; the ghost is unhidden, its harm action is cancelled, and its room and
  floor are consistent; (4) a contact made while the ghost is already in the back yard works; (5) save/load during the fright keeps the state.
- **Dependencies**: none. **Files**: `ghost.json`, `stealth_system.gd`, `house_game.gd` (constructor args), `stealth_system_test.gd`.
- **Risks**: the yard is not linked by doors; the ghost moves through walls, so the way back to the house is short (library above).

### S3-B2 — Respawn limit and Game Over (1.5 d) — gameplay-programmer, systems-designer
- **Description**: three recoveries, then the next catch ends the game (D1).
- **Rules (exact)**: *one respawn* = one deep-contact return; the counter `respawns_used` increments **at the moment of return, once per contact event**; a second contact in the same game minute
  (two people seeing at once) is the same event. Catches 1, 2, 3 respawn the ghost and set `used` to 1, 2, 3; **catch 4 does not respawn** and ends the game at once with loss reason `caught`.
  Peripheral notice never counts. Nothing resets the counter in a run; a loaded save restores its own value (older saves start at 0).
- **Outcome**: the player knows how many recoveries remain and loses when they are gone.
- **AC**: (1) a new `GhostRespawns` (RefCounted: max from data, `used`, `register_contact()` returning RESPAWN or GAME_OVER, save/load) with a unit-test table: 4 contacts, 2 simultaneous contacts, 0 contacts,
  contacts across a save/load, an old save; (2) `StealthSystem` asks it before `_respawn()`; on GAME_OVER it emits `respawns_exhausted`, does not move the ghost and
  does not apply a second morale penalty; (3) `MoraleSystem` gains a `loss_reason` ("days" or "caught") in its save and a `lose(reason)`; `HouseSim.is_over()` becomes true and the banner shows
  a loss title for "caught" (new strings; the summary shows "Повернень використано: n з 3"); (4) the HUD shows the recoveries left next to the energy bar (three marks;
  one fills in grey per use; "last chance" tint at 0 left), respecting "Менше руху"; (5) demo spec §8.5 and the version log are amended (v0.18).
- **Dependencies**: B1; G1's banner restyle for the title. **Files**: new `src/game/ghost/ghost_respawns.gd`, `stealth_system.gd`, `morale_system.gd`, `house_sim.gd`, `house_game.gd`, `game_hud.gd`, `ghost.json`, `strings.csv`, demo spec.
- **Testing**: unit (counting), integration (sequence of catches in a scripted scene ends in the loss banner), save/load. **Risks**: double counting with simultaneous contacts; the sim layer gaining a second loss path.

### S3-B3 — Monocle as light (2.5 d) — technical-artist (rendering), godot-shader-specialist (consult), systems-designer
- **Description**: while the monocle works, each person who could notice the ghost lights the floor in front of them; the core is exactly the detection zones, with a soft glow slightly beyond (D3).
- **Outcome**: the player reads each person's sight as lantern-like light that works in dark and bright rooms and never covers characters or furniture.
- **AC**: (1) a pure `SightLight` geometry function gives the peripheral and deep fans from `stealth.json` and a soft ring at `glow_factor` (≈ 1.1, in `visual_style.json`), with a unit test proving the **bright core equals the detection range and angle exactly** and detection tests are untouched and green;
  (2) light is drawn on the floor under furniture and characters (clipped to the floor as today); the NPC gets a small warm halo; (3) readable in a bright room (kitchen by day) and a dark one (library at night):
  a measured contrast target in the capture (e.g. core luminance at least 20 % above the floor beside it) is agreed in the spike; (4) the ghost, characters and furniture are never covered (captures); (5) the toggle (Q), the
  monocle lifetime and the sprint 001 tests are unchanged; (6) a "Менше руху" run shows no pulsing.
- **Tasks**: spike with additive blend versus a darkening layer with cut-out cones; vertex-colour fans (bright at the person, falling off with distance); glow ring; remove the flat outlined fans.
- **Dependencies**: none. **Files**: `room_stage.gd`, new `sight_light.gd`, `visual_style.json`, `stealth.json` (read only). **Testing**: unit (geometry), `monocle-test` captures (new). **Risks**: additive light washes out on bright floors; shared `room_stage.gd`.

### S3-C1 — Minimap redesign (1.5 d) — ui-programmer (+ ux-designer light-touch)
- **Description**: the map shows rooms and the ghost only, in the gothic UI.
- **Outcome**: a clear parchment-style plan with a distinct ghost marker and no family markers.
- **AC**: (1) a pure `MinimapModel` returns room rectangles, floors, outdoor flags and the ghost's room; its test proves **no NPC data is present** and exactly one ghost marker, in the ghost's room, updated on room and floor change;
  (2) `NPC_COLORS` and the NPC dot loop are gone; (3) the panel uses the existing plaque/panel assets; the ghost marker is a small glowing ghost glyph, distinguishable at a glance on every room colour, pulsing unless "Менше руху"; (4) the map still appears only after the map is found, stays inside `MAP_SIZE`, and keeps the floor stacking including attic, basement and yards; (5) a capture at 1280×720.
- **Dependencies**: none. **Files**: `game_hud.gd`, new `minimap_model.gd`, `assets/art/ui/*`. **Testing**: unit, `hud-test` shot. **Risks**: one new frame asset if the plaque assets do not fit.

### S3-D1 — Stair traversal (3.5 d) — ai-programmer (route and state), technical-artist (visuals)
- **Description**: family members visibly climb and descend the stairs between hall and upper corridor.
- **Outcome**: people ascend and descend along the staircase and step off at the top or bottom, instead of vanishing into it.
- **AC**: (1) `FamilyMotion._plan` adds a stair segment (`up` or `down`) wherever a route changes floor; the walker's pose is `climb_up` or `climb_down` along a path from `movement.json` `stairs` data (foot, top, rise) that matches the painted staircase, and the room still changes only at the crossing, with `door_crossed` unchanged;
  (2) up uses the back-facing walk and down the front-facing walk with a shorter stride, a rise and a slight lean; arrival plays a short step-off; no pop between the last climb frame and the first arrival frame;
  (3) a hold, retarget or incident that arrives while someone is on the stairs is deferred until the segment ends (no freeze mid-stairs, no deadlock); two people on the stairs (stagger 0.15 min) draw in order and do not overlap;
  (4) **display-only guard**: a 3-day headless day log (activity start/end minutes, morale, bathroom visits) is identical before and after;
  (5) every floor change in all six schedules produces exactly one stair segment in the right direction (a test generated from the data); (6) `stairs-test` captures show up and down for two characters; (7) no new assets; if the capture is rejected, painted climb frames become a follow-up (deferral candidate).
- **Dependencies**: P0 day-log baseline. **Files**: `family_motion.gd`, `character_animator.gd`, `room_layout.gd`, `movement.json`, `house_game.gd` (capture), `family_motion_test.gd`. **Testing**: unit and integration (above), captures. **Risks**: the animator's clip blending at the turn; stealth sight uses `person()` while on the stairs.

### S3-E1 — Item ecology (2.5 d) — systems-designer (data and numbers), godot-gdscript-specialist (code)
- **Description**: preferred locations by weights, with a guarantee (D4).
- **Outcome**: flies are mostly found in the kitchen, bones outdoors, dust in furniture, the basement and the attic, nails in the workshop, basement and attic, and nothing needed is ever unobtainable.
- **AC**: (1) new `loot_ecology.json`: location tags (rooms, `outdoors`, `furniture`, `neglected`, `repairs`), per-item weights, and the restock rule; items not listed keep today's deterministic behaviour (probability 1);
  (2) a restock cycle's stock is decided by a seeded hash of (seed, spot, item, cycle): the same cycle gives the same stock on every search and after a load, and only a small per-item miss counter and the cycle counters are saved;
  (3) a guarantee: after N consecutive misses for an item across all its eligible spots, the next eligible restock succeeds (N per item in the data); (4) distribution targets, measured over 200 seeds: ≥ 70 % of flies are in the kitchen, ≥ 70 % of bones outdoors, ≥ 60 % of dust in furniture, basement or attic, ≥ 70 % of nails in the workshop, basement or attic; rare alternatives exist for each;
  (5) **reachability**: for every material in recipes and roots costs there is an eligible spot and the guarantee holds (test over 200 seeds: no item is missing from every spot for longer than its guarantee allows); the sprint 002 sum of material costs is still obtainable (bone 9 + 5, dust 19 + ...);
  (6) bone gains spots in the back and front yard (existing hiding spots: shed, woodpile, rain barrel, hedges), attic nails are added; (7) `loot_data_test` still passes with the new data; (8) existing saves load (no ecology data: defaults).
- **Dependencies**: none. **Files**: `loot.json`, new `loot_ecology.json`, `ghost_loot.gd`, `loot_data_test.gd`, `ghost_loot_test.gd`. **Testing**: unit and statistical (fixed seeds), data tests, save/load. **Risks**: the early game (bones) shifts outdoors; spots with zero eligible items; the 45-minute kitchen fly cycle.

### S3-E2 — Front-yard trash bin (3 d) — gameplay-programmer (logic), ui-programmer (drag and prompts), technical-artist (sprite)
- **Description**: the cone-shaped metal bin discards any bar item in any quantity.
- **Outcome**: the player drags an item (Shift-drag the whole stack) from the bar onto the bin near it and it is gone for good.
- **AC**: (1) a new `trash_bin` piece in the front yard (footprint in `movement.json`; added deliberately to the geometry snapshot; position near the reference's far right, clear of the hedge spot) with a painted sprite;
  (2) while a unit is dragged and the ghost is within reach of the bin (1.6 m, as the spider), a drop ring appears on the bin like the ghost's; dropping calls `GhostLoot.remove(item, count)`; Shift at drag start carries the whole stack (preview shows ×n);
  (3) removal changes **only the inventory counts**: a test proves nothing returns to the inventory, nothing becomes searchable again (`_taken_at`, `_placed`, `_collected` untouched), and an emptied kind frees its slot;
  (4) crafting claims: items placed on the hollow's star are claims on counts: discarding below a claim releases the claim (test); (5) crafted items and elixirs can be discarded;
  (6) the monocle asks for confirmation; if confirmed it is removed and `Monocle` records `gone` (its "exactly one" rule and tests are updated); (7) a short lid-shake and a floating "−n Пил" text confirm it; the discard is counted in the stats summary;
  (8) a keyboard- and click-friendly **discard mode** (E at the bin: slots highlight, click discards one, Shift-click the stack) — the first thing to cut if the sprint is tight; (9) drag units stay one per drag for the ghost drop (use).
- **Dependencies**: A1 for the position and sprite; E1 does not matter. **Files**: `furniture.json`, `movement.json`, `visual_style.json`, `game_hud.gd`, `house_game.gd`, `ghost_loot.gd`, `crafting_board.gd`, `monocle.gd`, `hud_drag_test.gd`, `monocle_test.gd`.
- **Testing**: unit (quantities, claims, monocle), `bin-test` capture. **Risks**: the monocle's invariant; mouse-only drag (discard mode answers it).

### S3-F1 — Spider nest activation feedback (1.5 d) — technical-artist, gameplay-programmer
- **Description**: a short burst when the nest dirties a room.
- **Outcome**: the player sees webs spread from the ghost into the corners and small spiders scatter, ending in the dirty look that the game state now has.
- **AC**: (1) the burst plays **only** when `SpiderTrade.dirty_room` returns true (a `nest_used(room_id, at)` signal fires once per use); a refused use (already dirty, outdoors) shows a clearer text and no burst;
  (2) the burst lasts ≤ 1.5 s, does not block input, and its last frame equals the existing dirty look (the persistent `RoomWear` dirt reaches 1);
  (3) 6–8 tiny spiders (the painted body scaled down, simple legs) scatter and fade; webs creep along the floor and wall edges; a floating "Кімната вкрилась павутинням";
  (4) with "Менше руху" it is a brief fade, not a motion; (5) saving during the burst does not replay it after a load; (6) the gameplay effect is unchanged.
- **Dependencies**: B3 (room_stage order). **Files**: `room_stage.gd`, `house_game.gd`, `spider_trade.gd` (read), `strings.csv`. **Testing**: unit (signal once, none when refused), `nest-test` capture. **Risks**: shared `room_stage.gd`.

### S3-F2 — Kitchen food art (1 d) — art-director
- **Description**: repaint the bowl, spoon and rolling pin on the table in full colour and fill the bowl with food.
- **Outcome**: the table looks like a kitchen table in the storybook style.
- **AC**: (1) `kitchen_table.png` is replaced at the same size, anchor and scale (footprint and seats unchanged); (2) the three item identities (bowl, spoon, rolling pin) are kept and clearly readable at 1280×720 and 1600×900;
  (3) organic contour, painterly texture, warm palette; (4) alpha audit passes (no halo); (5) a kitchen capture by day and night. **Files**: `assets/art/props/kitchen/kitchen_table.png`, `props.py`, `visual_style.json`.
- **Testing**: alpha audit, `props-test`. **Risks**: items too small at gameplay scale (the table is about 90 px wide on screen).

### S3-F3 — Easel painting (0.7 d) — art-director
- **Description**: a complete, clean child's drawing on the easel.
- **Outcome**: no missing patches or halo.
- **AC**: (1) `easel.png` replaced at the same size and anchor; (2) the canvas region is fully opaque (≥ 99.5 % of its pixels alpha = 1) and the bright-fringe share is at most the audit threshold; (3) the drawing stays a child's picture (house with sun and a tree, or the ghost);
  (4) a children's room capture at day and night. **Files**: `assets/art/props/children_bedroom/easel.png`. **Testing**: alpha audit test, `props-test`.

### S3-G1 — Endgame screen buttons (1 d) — ui-programmer
- **Description**: the post-game screen already has "Грати знову" and "На головну"; restyle and verify them for victory and defeat.
- **Outcome**: both buttons are clearly visible plaques, reachable by mouse and keyboard, and "На головну" returns to the main menu from either outcome.
- **AC**: (1) both buttons are `PlaqueButton`s in the parchment banner, with a default focus and Tab, Enter; (2) tests prove `title_requested` leads to the main menu scene from both a won and a lost outcome (scene change stubbed) and `restart_requested` reloads;
  (3) nothing runs behind the banner: the clock, sim, family motion, stealth and spider updates are idle while `is_over()` (test), and a headless run after the scene change exits without leaks;
  (4) the existing summary lines are unchanged; the B2 loss title and respawn line are added; (5) captures of the victory and both loss banners (`endgame-test`).
- **Dependencies**: none (B2 uses it). **Files**: `game_hud.gd`, `house_game.gd`, `strings.csv`. **Testing**: unit and integration, captures. **Risks**: shared `game_hud.gd` (single owner).

### S3-P5 — Integration, QA and docs (3 d) — qa-lead, qa-tester, gameplay-programmer (integration owner)
Capture modes and evidence documents; smoke check; `/team-qa`; `/code-review`; demo spec v0.18; art docs for the front yard, attic, doors and windows; a guard that `house_game.gd` grew by no more than about 120 net lines (each feature has its own class).

## Tasks (priority tables)
### Must Have (32.7 d including P0 and P5)
| ID | Task | Owner | Est. d | Dependencies |
|---|---|---|---|---|
| P0 | Prep, audit tool, day-log baseline | producer, technical-artist | 0.5 | — |
| S3-B1 | Respawn in the back yard | gameplay-programmer | 0.5 | P0 |
| S3-B2 | Respawn limit and Game Over | gameplay-programmer, systems-designer | 1.5 | B1 |
| S3-G1 | Endgame buttons | ui-programmer | 1 | — |
| S3-C1 | Minimap | ui-programmer | 1.5 | — |
| S3-E1 | Item ecology | systems-designer, godot-gdscript-specialist | 2.5 | — |
| S3-E2 | Trash bin | gameplay-programmer, ui-programmer | 3 | A1 (position, sprite) |
| S3-D1 | Stair traversal | ai-programmer, technical-artist | 3.5 | P0 |
| S3-B3 | Monocle light | technical-artist | 2.5 | — |
| S3-F1 | Nest feedback | technical-artist, gameplay-programmer | 1.5 | B3 |
| S3-A4 | Doors | level-designer, technical-artist | 1.5 | — |
| S3-A1 | Front yard | art-director, technical-artist, level-designer | 3.5 | A4, spike |
| S3-A2 | Attic | same | 3 | spike |
| S3-A3 | Workshop | art-director, technical-artist | 2 | P0 |
| S3-F2 | Kitchen food | art-director | 1 | P0 |
| S3-F3 | Easel | art-director | 0.7 | P0 |
| S3-P5 | Integration and QA | qa-lead, qa-tester | 3 | all |
### Should Have (3 d)
| ID | Task | Owner | Est. d |
|---|---|---|---|
| S3-A5 | Windows audit | level-designer, art-director | 1 |
| S3-A6 | Rugs audit and variety | art-director, level-designer | 2 |
### Nice to Have
None. Everything in the brief is in the plan; see the deferral candidates below.

### Proposed-deferred candidates (kept in scope; first to cut, with reasons)
1. A6 rug variety beyond the bathroom mat (new textures, 1.2 d).
2. E2's click-to-discard mode (0.8 d): drag plus Shift-drag already satisfy the brief.
3. D1 painted climb frames (not planned; only if the capture review rejects the code-driven motion).
4. F1's scattering spiders (0.5 d): web creep and the floating text alone still answer the brief.
5. A5 repainting the three 2.1 m windows (up to 1.5 d): record them as accepted exceptions instead.

## Carryover from sprint 002
| Task | Reason | New estimate |
|---|---|---|
| S2-11 `wash` clip ×6 | not built | 1.5 d (Should; **not in this sprint's totals**) |
| S2-13 yard doors, extra yard props | not built; partly overlaps A1 and A4 | 0.5 d |
| S2-08 front-yard porch | absorbed into A1 (facade) | in A1 |
| S2-12 coffin painting | image service outage | 0.5 d |
| QA conditions: S2-05 web timing and legs/body look; monocle icon repaint | the user's details are still needed | 1 d |
| Code-review suggestions (split `RootsScreen._build`; keep `house_game.gd` from growing) | suggestions | the second is enforced by P5 |

## Agents (assigned only where the domain is needed; about 10 of 49)
| Agent | Owns |
|---|---|
| art-director | direction, references, prompts, style review (A1–A3, A6, F2, F3), `docs/art/` |
| technical-artist | cut-outs, defringe, `props.py`, `visual_style.json`, room_stage rendering (B3, F1, D1 visuals), backdrop layer |
| level-designer | `furniture.json`, `movement.json` footprints, geometry guards, decor placement, door and window audits |
| gameplay-programmer | `house_game.gd` wiring (single owner), B1, B2, E2, F1 |
| godot-gdscript-specialist | E1 code, code-quality pass |
| systems-designer | E1 weights and guarantee numbers, B2 and B3 numbers |
| ai-programmer | D1 route and state |
| ui-programmer (with a light ux-designer pass) | `game_hud.gd` (single owner): C1, E2 drag, G1, B2 indicator |
| godot-shader-specialist | consult only, B3 light approach |
| qa-lead, qa-tester | QA plan, cases, evidence, sign-off |
Not used: all other agents (audio, narrative, live-ops, network, other engines).
**Shared files and single owners**: `house_game.gd` (gameplay-programmer), `game_hud.gd` (ui-programmer), `room_stage.gd` and `visual_style.json` (technical-artist), `furniture.json` and `movement.json` (level-designer), `loot.json` and `loot_ecology.json` (systems-designer), `strings.csv` (written once at integration, with Python's csv module), `tools/play.sh` (qa-tester). Other agents propose changes to an owner; nobody rewrites shared architecture.

## Dependencies
- **Blocking**: B1 → B2; G1 restyle → B2's loss title; A1 spike → A1 art; A2 spike → A2 art; E2 logic → E2 UI; D1 logic → D1 visuals; A4 → the A1 and A3 captures.
- **Parallel lanes**: *art lane* (A4, A3, F2, F3, A1, A2, A6, A5, then E2's sprite) versus *logic lane* (B1, B2, G1, C1, E1, D1 logic, E2 logic); then *presentation* (B3 → F1, D1 visuals, C1 look, E2 UI).
- **Sequential on `room_stage.gd`**: A1's backdrop layer, then B3, then F1, then D1's draw changes.

## Asset requirements (all generated with `tools/art/kichat.py`; short prompts; the service fails on long ones)
Conventions inspected: props are cut to a **real-size table** in `tools/art/props.py` at **150 art px per metre, drawn at scale 0.5**; surfaces are tiling textures with a tile size in metres in `visual_style.json`; wall and floor textures are painted at `assets/art/surfaces/`; props have transparent backgrounds cut with `tools/sprite_cutout.gd`. Exact pixel sizes are **not fixed before the spikes**: they follow the real-size table (e.g. a facade prop about 6–7 m wide).
| Group | Assets | Notes |
|---|---|---|
| A1 front yard | mansion facade prop, sky backdrop strip, iron-fence side texture, leaf-and-stone floor restyle, oak repaint, fountain, bench, 2–3 lanterns, bin | decor except the bin; transparent; no halos |
| A2 attic | gable back-wall and side-wall textures (compose from parts), round window, lantern, 2 birdcages, covered table, 2 trunks, boxes/ball/papers, extra web decals; reuse bookshelf and rocking horse | decor only; one non-repeating tile per wall |
| A3 workshop | open-window image and glass mask, defringed rack, 8–10 decor props | transparent, cut at real size |
| A6 rugs | 5–6 textures including a bath mat | tiling under perspective strips |
| F2, F3 | `kitchen_table.png`, `easel.png` at their existing sizes and anchors | the easel's canvas fully opaque |
| C1 | possibly one panel frame (otherwise reuse the plaque assets) | |
| D1, B3, F1 | none planned (rigs reused; light and webs code-drawn; the painted spider body reused) | painted climb frames only as a follow-up |
Whole generated images are not game backgrounds; none of these is a reference image.

## Files and systems affected
`stealth_system.gd`, `ghost.json`, `morale_system.gd`, `house_sim.gd`, `game_hud.gd`, `house_game.gd`, `room_stage.gd`, `room_surfaces.gd`, `door_art.gd`, `family_motion.gd`, `character_animator.gd`, `ghost_loot.gd`, `loot.json`, new `loot_ecology.json`, `crafting_board.gd`, `monocle.gd`, `furniture.json`, `movement.json`, `visual_style.json`, `strings.csv`, prop and surface art, `tools/art/` (alpha audit), demo spec, `docs/art/environments/`. New: `ghost_respawns.gd`, `sight_light.gd`, `minimap_model.gd`, `loot_ecology.json`.

## Testing
**Automated (gdUnit4, tests first where logic)**: respawn counting and the loss (B1/B2); spawn point validity; `SightLight` geometry equals detection; `MinimapModel` has no NPC data; stair segments for every floor change and the display-only day-log guard (D1); ecology distribution, reachability and guarantee over seeds, save/load (E1); disposal quantities, claims, monocle, nothing returns (E2); nest signal fires once or not at all (F1); outcome buttons and idle-behind-banner (G1); door sizes and walk targets unchanged, door/piece overlap, rug overlap, window audit data, alpha hygiene for the audited sprites (A-track, F2/F3); extended yard geometry guard, a new attic descent guard. Expected additions: about 60 tests (551 → about 610). Mutation checks to prove data tests can fail; regression tests watched failing first.
**Visual QA (windowed, user runs `bash tools/play.sh <mode>`; captures reviewed at 1280×720, not zoomed asset previews)**: `areas-test` (yards, attic, evening pass), `props-test` (doors, windows, rugs, workshop, kitchen, easel for every room), new `stairs-test`, `monocle-test`, `nest-test`, `bin-test`, `endgame-test` (victory, both losses), `hud-test` (minimap), and `spider-test` unchanged. Check: scale, white halos, transparency defects, AI artifacts, clipping, layering and depth, contrast, obstructed paths, animation positions.
**Evidence**: `production/qa/evidence/sprint-003-*` with evidence documents and sign-offs, as in sprint 002.

## Risks
| Risk | Probability | Impact | Mitigation |
|---|---|---|---|
| Scope about 1.6 × sprint 002 | high | high | two parallel lanes; the deferral candidates; Should stories last |
| Image service outage or token expiry (2026-12-03) | medium | high | probe at P0; fresh token before P3; short prompts; art stories ordered by value; code fallbacks stay |
| A1 mansion does not dominate within 2.9 m + ≈ 1 m | medium | high | composition spike gate; D2 |
| Bones moved outdoors hurt early progression; an item unobtainable | medium | high | reachability test; guarantee; bone kept as a rare basement alternative |
| Simultaneous contacts double-count a respawn | medium | medium | one-event-per-minute rule and a test |
| Stair motion freezes or overlaps; stealth sees someone mid-stairs | medium | medium | defer holds until the segment ends; display-only day-log guard; `person()` unchanged |
| New props block paths or the spider's descent | medium | high | geometry guards (paths, descent zone, hiding spots) |
| `room_stage.gd`, `game_hud.gd`, `house_game.gd` collisions between agents | high | medium | single owners and the sequence above; `house_game.gd` growth guard |
| Monocle bin invariant; items claimed on the crafting star | medium | medium | confirmation, `gone` state, claim-release test |
| Monocle light unreadable in bright rooms | medium | medium | spike with a measured contrast target; darkening-layer fallback |
| Door resize overlaps stairs or furniture on a wall | low | medium | overlap test; move the piece, not the door |
| Asset inconsistencies (halo, style drift) | high | medium | alpha audit in P0 and in tests; art-director review at normal scale |

## Scope concerns
The sprint has 17 stories against the `coarse` granularity of 2–4, by the brief. It is planned whole; nothing is removed. The concern is calendar, not clarity: if the art lane slips, S3-A5, S3-A6 and the deferral candidates above go first; the gameplay rules (B1, B2, E1, E2, G1) and the defect fixes (A3, F2, F3) should not.

## Dependencies on external factors
The image service and a current `KI_CHAT_TOKEN` (the user supplies it; never written to a file); the user running windowed captures and giving sign-offs; the user's details on the sprint 002 QA conditions (web timing, legs and body look).

## Definition of Done for this sprint
- [ ] All Must Have stories meet their acceptance criteria; Should Have stories either meet them or are recorded as deferred with a reason
- [ ] QA plan exists (`production/qa/qa-plan-sprint-003-[date].md`, from `/qa-plan sprint`, run before implementation starts)
- [ ] All Logic and Integration stories have passing tests (suite green: 551 baseline plus the new ones, no orphans, no leak at exit)
- [ ] Mutation checks show the new data and geometry tests can fail; regression tests were watched failing first
- [ ] Windowed captures of every visual story at normal gameplay scale are retained in `production/qa/evidence/sprint-003-*`, with evidence documents and the user's sign-offs (front yard, attic, workshop, doors, windows, rugs, kitchen food, easel, monocle light, minimap, nest burst, stairs, bin, victory and loss screens)
- [ ] Geometry guards green: gameplay pieces unchanged except the intended ones, no new blockers on paths, the spider's descent zone empty
- [ ] Day-log comparison shows the family's day unchanged by the stair work
- [ ] Alpha audit green for every new or repainted sprite; no white halos or transparent holes
- [ ] Smoke check passed (`/smoke-check sprint`)
- [ ] QA sign-off report APPROVED or APPROVED WITH CONDITIONS (`/team-qa sprint`)
- [ ] `/code-review` done; `house_game.gd` grew by about 120 net lines or fewer
- [ ] No S1 or S2 bugs in delivered features
- [ ] Demo spec v0.18 (§8.5 respawn rule), `docs/art/environments/` briefs for the front yard, attic, doors and windows, and the sprint log updated for any deviation

## Progress log
- 2026-11-28 P0 done.
  - References moved (user-approved): `art/references/sprint-003/reference_front_yard.png`, `reference_attic.png`.
  - Baseline: 551 green.
  - Day-log guard for display-only work (S3-D1): `DayLog` (`src/debug/day_log.gd`) records 3 undisturbed days
    (1048 lines); fixture `tests/unit/fixtures/day_log_baseline.txt` written by `tools/qa/day_log_baseline.gd`;
    `day_log_guard_test.gd` fails on a 5-minute shift in one schedule (mutation checked, restored).
  - Alpha audit: `SpriteAlpha` (`src/debug/sprite_alpha.gd`, 3 tests) and `tools/art/alpha_audit.gd`; report of all
    99 props in `production/qa/evidence/sprint-003-baseline/alpha-audit-before.txt`. **Finding beyond the brief**: the
    worst halos are the grandparents' double bed (0.265), the laundry basket (0.211), the kitchen's closed window (0.199),
    the side table (0.138) and the rose lamp (0.108), ahead of the briefed easel (0.140) and tool rack (0.054). Candidate
    for objective 7: a batch defringe pass (no regeneration). Not started; for the user to decide.
- 2026-11-28 S3-B1 done. `ghost.json` `respawn_room: back_yard`, `respawn_uv [0.5, 0.82]` (start stays Hall);
  `StealthSystem` takes a return point. Tests: `ghost_respawn_data_test.gd` (on the floor, free, clear of decor and
  hiding reach; mutation: a point inside the woodpile fails), `ghost_respawn_test.gd` (game starts in the Hall; a catch
  in the house or the yard returns the ghost there, unhidden, no harm action).
- 2026-11-28 S3-B2 done (decision D1). `GhostRespawns` (`src/game/ghost/ghost_respawns.gd`): 3 recoveries
  (`ghost.json` `max_respawns`), the 4th catch is GAME_OVER, one catch per game minute (a running minute count in
  `StealthSystem`, saved). `StealthSystem.respawns_exhausted` → `MoraleSystem.lose("caught")` (new `loss_reason`,
  saved; older lost saves read "days"). HUD: "Повернення" marks under the energy bar, "Остання спроба" at 0; caught-loss
  title and "Повернень використано: n з 3" in the summary; log line on each return. Demo spec v0.18 §8.5.
  Tests: `ghost_respawns_test` (6), `stealth_respawn_limit_test` (4), 4 new in `morale_system_test`,
  `ghost_respawn_limit_test` (3, game-level). Mutations caught: same-minute guard removed, one extra respawn, stealth
  gate bypassed. **Changed test**: `game_save_test` needed an incident at the save; with the yard respawn nobody meets
  the ghost again, so the test now puts the ghost back in the kitchen after each return and uses 99 recoveries.
  578 green; no exit leak.
- 2026-11-28 S3-E1 done (decision D4). `LootEcology` (`src/game/ghost/loot_ecology.gd`) + `loot_ecology.json`
  (tags outdoors / neglected / repairs / furniture; fly kitchen 0.9 else 0.12; bone yards 0.85, basement/attic 0.3;
  dust furniture and basement/attic 0.8 else 0.2; nail workshop/basement/attic 0.85 else 0.15; guarantees 3–4).
  `GhostLoot` rolls a listed item once per restock cycle (kept in `rolls`, saved with `misses` and the seed), rolls
  an absent one again after its respawn time, forces it after the guarantee (never where the chance is 0); unlisted
  items unchanged. `loot.json`: bone added to the 5 yard spots, nails to the attic chest and wardrobe. New game: a
  random seed; captures use seed 1 (their finds checked: unchanged except the sofa's fly). Distribution (200 seeds):
  flies 85% kitchen, bones 88% yards, nails 84% workshop/basement/attic
  (`production/qa/evidence/sprint-003-loot/distribution.md`, `tools/qa/loot_ecology_report.gd`). Tests:
  `loot_ecology_test` (6), `ghost_loot_ecology_test` (6), `loot_ecology_data_test` (6, shipped data, 200 seeds).
  Mutations caught: guarantee off, tags ignored. **Bug found by the tests**: Godot's string `hash()` barely mixes
  (neighbouring strings → neighbouring numbers), so retries rolled the same; the hash now seeds a
  `RandomNumberGenerator`. 596 green; no exit leak.
- 2026-11-28 S3-C1 logic and look done; awaiting capture. `MinimapModel` (`src/game/ui/minimap_model.gd`): rooms
  stacked by floor (top first), outdoor flags, one ghost marker in the ghost's room, no family data (5 tests;
  mutation: an added "people" key fails). `GameHud._draw_map` redrawn from it: dark panel with a double gold frame,
  parchment rooms (yards olive), other floors darker, the ghost's room in candlelight, a small ghost glyph with a halo
  that breathes unless "Менше руху" (`GameHud.reduced_motion`, set from the settings). The family's dots are gone
  (`NPC_COLORS` stays: the title screen uses it). To see: `bash tools/play.sh hud-test sprint-003-hud`.
- 2026-11-28 Halo pass (user-approved; replaced originals kept in `art/replaced/`, ignored by git). **Correction to the
  P0 finding**: the first measure counted the soft edge of white things (lace, a towel, white paint) as halo. A look
  on a dark background showed the double bed, laundry basket, kitchen window, side table and rose lamp are clean; they
  were **not** changed (a defringe would have darkened real white detail). New measures in `SpriteAlpha`: `halo_share`
  (bright edge next to a dark figure), `white_rim_share`, `grey_rim_share` (solid pale-grey background rim). The only
  real defect found is the tool rack's grey "paper shadow" (grey rim 0.465): cleared with `tools/art/strip_rim.gd`
  (flood from outside through pale grey only; 1,997 pixels), now 0.006; original in
  `art/replaced/2026-11-28-sprint-003/`. `tests/integration/assets/sprite_hygiene_test.gd` fails on the original and
  passes on the fix. `tools/art/defringe.gd` kept for true halos. (S3-A3 rack part done.)
- 2026-11-28 S3-E2 logic and drag done; awaiting capture. Front-yard `trash_bin` piece at (0.94, 0.72), footprint
  0.25×0.25 (yard geometry snapshot updated on purpose: the one new gameplay piece), code-drawn metal bin with a
  cone lid until A1 paints it; rules in `loot.json` `bin` (reach 1.6 m, confirm 8 s). `GhostLoot.discard` (any held
  slot item, up to what is held; only the inventory changes). HUD: a second drop target with a warm ring on the bin
  while the ghost is within reach; Shift at drag start carries the whole stack ("×n" on the preview); the ghost still
  takes one unit. Monocle: the first drop only warns ("зникне назавжди"), a second within 8 s throws it away;
  `Monocle.discard/is_gone` (saved). `GhostStats.discarded` (saved) → "Викинуто в бак: n" in the summary.
  **Checked, not needed**: the crafting star takes units out of the inventory, so there are no claims to release.
  Tests: `ghost_loot_discard_test` (6), 3 in `monocle_test`, 2 in `hud_drag_test`, `trash_bin_test` (5, game-level).
  Mutations caught: reach check removed, monocle confirmation removed. 619 green; no exit leak.
  Not done yet: the lid shake on a drop (P4), the click "discard mode" (deferral candidate 2).
- 2026-11-28 S3-D1 logic and drawing done; awaiting capture. `FamilyMotion`: staircase paths from `movement.json`
  `stairs` (hall: up the treads from the bottom step at the right to the ceiling, 2.3 m, fading at the top; upper
  corridor: behind the balustrade and down into the stairwell, fading). A floor change walks the left room's path out,
  then the other room's path in reverse, and steps off; the room still changes once (`door_crossed`), now at the two
  paths' far ends where the person is invisible. On the stairs a hold (fright) or a new goal waits until the stair part
  is over. `person()` gives `lift`, `alpha`, `climb`; `RoomStage` raises the figure by the lift (`project(uv, lift)`),
  fades it (animator tint), drops the floor shadow off the floor, and sorts by the floor point. Painted rigs reused
  (side walk clip), no new assets. Tests: `family_stairs_test` (6; fixture), `stairs_data_test` (real house, a real
  day at 20 frames a minute: every hall↔corridor trip climbs on both sides and is nearly invisible at the switch;
  nobody lifted off the stairs). Mutations caught: no "finish the stairs first", hall path without the fade.
  **Changed test**: `house_movement_test` expected floor changes at the stairs piece; between floors it now expects the
  staircase path ends (same-floor doors unchanged). Display-only confirmed by `house_movement_test` (drawn day = bare
  day) and the day-log guard. New capture `bash tools/play.sh stairs-test`. Also fixed: the three catch messages said
  "повертається на старт"; now "на задній двір" (S3-B1 follow-up). 627 green.
- 2026-11-28 S3-D1 capture review (user's windowed run). First capture showed nobody on the stairs: the capture
  settled everyone at their goal before each shot (fixed: settle once before the trip, then follow the walk and switch
  rooms without settling; 28 shots). Second capture: **hall good** (children on the treads coming down, father stepping
  off at the bottom). **Corridor wrong**: sinking lowered the feet on screen below the balustrade's base (y 422–457
  against 405), so people looked to walk in front of it. Path now stays behind the railing and sinks only to −0.12 m;
  new guard in `stairs_data_test` (feet behind the railing never below its base) fails on the old data, passes on the
  new. 628 green. Corridor to be re-captured.
- 2026-11-28 S3-D1 corridor re-capture: people now go behind the balustrade (the son's head and shoulders above the
  rail in st04; a child further left and fading in st05); no legs in front of it. Coming up: the daughter at the
  landing, the son arriving behind her. Observation (not new, also at doors): arrivals by one route stop on the same
  landing point and overlap briefly. S3-D1 ready for the user's sign-off.
- 2026-11-28 USER SIGN-OFF: S3-D1 (stair traversal).
- 2026-11-28 S3-G1 done; awaiting capture. The end summary was already there; now in the menus' look: walnut panel with
  an antique-gold border (`MenuPanel.BG/BORDER`), "Грати знову" and "На головну" as `PlaqueButton`s (260 px), "Грати
  знову" focused when the summary opens (Enter plays again; Tab or arrows reach "На головну"). Titles by ending: win,
  days, caught (S3-B2). The actions are now methods (`_restart`, `_go_to_title`; main menu scene checked to exist).
  `endgame_test` (4, game-level): titles and summary for all three endings; plaques and focus; buttons lead to the two
  actions; nothing runs behind the banner (clock, walking, energy, ghost unchanged over 30 frames of `_process`).
  Mutation: no focus → caught. New capture `bash tools/play.sh endgame-test`. 632 green; no exit leak.
  Seen in the stairs captures already: the "Повернення ●●●" marks under the energy bar (S3-B2).
- 2026-11-28 S3-G1 capture review: three titles fit the walnut/gold panel, plaques read, 'Грати знову' lit; the e03 marks show 3 left only because the capture sets the count directly (in play they update). Nit: floating texts show faintly through the 94%-opaque panel.
- 2026-11-28 S3-A4 done; awaiting capture. Root cause: door width was a share of the wall, height fixed. Now every
  door is drawn 1.1 m wide, 1.86 m high (ratio 0.59), centred where it was (`DoorArt.WIDTH_M`, `back_half_u()`,
  `side_v()`); the painted doors and both code-drawn fallbacks (room stage, storybook shell) use the same span. Walking
  points unchanged. Audit: `docs/art/environments/DOORS.md` (15 drawn door ends; the narrowest were 0.49–0.63 m; no
  overlaps at 1.1 m, the hall's library door clears the stairs and the chest). Tests: 2 new in `door_art_test` (same
  metres in every room size; ratio), `door_geometry_test` (3: 15 doors, no overlap with pieces against the wall, walk
  points unchanged). Mutation: a 2.5 m door overlaps stairs, a chest, a sink → caught. 636 green. Count corrected: the
  plan said 18 door ends; 3 are on front walls, which are not drawn.
- 2026-11-28 S3-A4 capture (props-test sprint-003-doors, 30 shots): bathroom back door now a normal door (was 0.49 m); corridor back door matches; corridor side doors look slim only from the shallow side walls' perspective. Ready for the user's sign-off.
- 2026-11-28 S3-B3 built; awaiting capture (`play.sh light-test` → `sprint-003-light/`). The monocle's flat cones
  became a warm sight light (`SightLight`, `RoomStage._draw_cones`, `visual_style.json` `sight_light`): the bright core
  of each zone is exactly the detection zone from `stealth.json`; a soft glow reaches 1.1× further and fades to nothing
  (D3); brightest at the person, dimming outward, the deep zone brighter; a warm pool at the feet; 1.35× stronger in a
  bright room. Drawn on the floor before furniture and people, so it covers no one. Presentation only: detection
  never reads it. Tests: `sight_light_test` (5). Mutation: a core 5% too far → caught. Headless draw smoke in 3 rooms
  with people who can notice: no errors. 641 green, no exit leak.
- 2026-11-28 S3-B3 first capture: no light in any shot. Probe: the rooms picked by time were empty or the hall's
  father did not count as being there; in the kitchen grandma could notice but faced the back wall behind the
  counter, so her light was on the wall and under the counter. Not a drawing fault. The capture now walks the clock in
  10-minute steps and shoots the first 6 rooms where someone who can notice faces into the room, then the last room
  without the monocle. Dry run: subjects found from 06:10 (parents' bedroom).
- 2026-11-28 S3-B3 second capture: light shows (grandparents' bedroom: deep and wide fans clear) but too weak: rugs
  (flat items) were drawn over it, so the corridor's light hid under the rug, and the night colour grade dimmed it
  with the room. Fixed: the light is a floor item after rugs and before anything standing; base opacity raised a
  little; `strength` per room light level (dark 1.5, dim 1.25, bright 1.35) replaces `lit_boost`; test extended.
  641 green. Old shots removed; recapture pending.
  Correction: after the first capture I reported the first run's shots deleted; they were not until this step.
- 2026-11-28 S3-B3 third capture (`sprint-003-light/`, 7 shots): the light reads in every room. Corridor: deep zone
  bright over the rug, wide fan and glow fading toward the front; parents', grandparents' bedrooms, hall, dining room
  (four lights overlapping round the table) clear; bathroom readable but the weakest (small dark room, the light runs
  under the laundry basket, which correctly covers it). No one is covered by light; the no-monocle shot shows none.
  Ready for the user's sign-off.
- 2026-11-28 S3-B3 signed off by the user.
- 2026-11-28 S3-F1 built; awaiting capture (`play.sh nest-test` → `sprint-003-nest/`). `NestUse` wraps
  `SpiderTrade.dirty_room` (effect unchanged) and fires `nest_used(room_id, at)` once per use; refusals say why
  (`LOG_NEST_REFUSED_DIRTY` / `_OUTDOORS` instead of the generic line). `NestBurst` (presentation, never saved): 1.4 s,
  7 tiny code-drawn spiders running out from the ghost and fading, web threads creeping to the floor's corners and
  wall midpoints, a floating "Кімната вкрилась павутинням"; reduced motion: a 0.6 s fade only. The room's dirt eases
  in over 1 s meanwhile (RoomWear), so the burst ends on the room's dirty look. It stops on leaving the room and on any
  load. Note: a new game starts with every room dirty, so the nest only works after the family has cleaned.
  Tests: `nest_use_test` (4), `nest_burst_test` (7), `nest_burst_save_test` (3). Mutation: no stop on load → the
  no-replay test fails. 655 green, no exit leak. Deviation: the plan said "the painted body scaled down"; the spiders
  are code-drawn (body, head, eight legs), because at 6 px the painting would not read.
- 2026-11-28 S3-F1 capture review (`sprint-003-nest/`): burst reads (≈7 spiders over the rug at 0.35 s, threads to the
  corners at 0.65–0.95 s, floating text); after it the living room is visibly dirty (corner webs, dust, dull wash);
  the refusal line shows. Fixed: the reduced-motion veil was brown-grey and vanished on the red kitchen tiles → pale
  web colour, 0.4 fading out; the kitchen "clean" shot was taken before cleaning and with the old refusal line → order
  fixed. Kitchen shots (n08–n11) removed for a recapture. 655 green.
- 2026-11-28 S3-F1 recapture (kitchen, reduced motion): n08 clean kitchen without the old line; n09 a pale veil
  over the whole floor at once, n10 fading, n11 the kitchen dirty (corner webs) with no spiders or threads at any
  point. Ready for the user's sign-off.
- 2026-11-28 S3-F1 signed off by the user.
- 2026-11-28 S3-E2 lid shake built; awaiting capture (`play.sh bin-test` → `sprint-003-bin/`, the first capture of the
  bin's whole flow). `BinShake` (presentation, never saved): the whole bin rocks round its base (≤ 6°, 3 wobbles)
  and hops ≤ 4 px for 0.5 s, from rest to rest; still with reduced motion; restarts on a new drop. A floating
  "−n <item>" over the bin. Only a discard that threw something away shakes it. Deviation: the plan said a lid
  shake; the whole bin rocks, because the painted bin of S3-A1 will have its lid in the painting. Tests:
  `bin_shake_test` (4), `trash_bin_test` +1. Mutation: shaking on every drop → caught. 660 green, no exit leak.
- 2026-11-29 S3-E2 bin capture review (`sprint-003-bin/`, 11 shots, cropped round the bin): the bin tilts one way at
  0.13 s, the other at 0.23 s, settles by 0.38 s; still with reduced motion; "−2 Пил", "−1 Кістка", "−1 Монокль" float
  over it; the monocle's first drop asks, the second throws it away (slot gone). Defect found: texts from the same
  floor point did not stack, so "−1 Кістка" covered the top of "−1 Монокль" (read as lowercase). Fixed: floor-point
  texts stack 16 px apart like a person's. Regression test `trash_bin_test`
  `test_two_texts_over_the_bin_at_once_do_not_overlap`, watched failing on the old code. 661 green.
  Ready for the user's sign-off (the overlap fix is covered by the test; a recapture is optional).
- 2026-11-29 S3-E2 signed off by the user.
- 2026-11-29 S3-A1 started. The user asked to finish the sprint unattended overnight (no windowed captures possible:
  this session cannot open a Godot window, the display libraries are absent from the sandbox). Image service: the
  2026-12-03 token is accepted, but generation times out (a full prompt twice with "Request Timeout", a one-line prompt
  waited > 8 min with no reply; the site itself answers in 0.2 s). Work without images goes first; generation is
  retried later. Correction: one process listing printed the token unmasked in this session's output (not written to
  any file).
- 2026-11-29 S3-A5 done (unattended; captures pending the user): `docs/art/environments/WINDOWS.md`. Rule measured
  from the shipped images: sill 0.8–1.2 m, head 1.8–2.25 m, French windows only in ground-floor living spaces (dining
  room). Living room (sill 0.55) and parents' bedroom (0.37, upstairs) were long curtains under a high window: re-cut
  uniformly smaller and raised (no repaint), new glass masks; originals in `art/replaced/2026-11-29-sprint-003/`.
  Test `window_rule_test` (3) fails on the old images (both outliers named). 664 green expected.
- 2026-11-29 (unattended) S3-A6 data and code: rugs moved/resized so no piece straddles a rug edge (living v 0.64→0.72
  off the sofa; corridor runner v 0.5→0.56 off the stairs; children's u 0.5→0.54 off the easel; library 2.4×1.7→2.7×1.8
  so both reading chairs and the lamp stand on it; dining chairs at the table are the exception). Per-rug textures
  (`surfaces.rugs`, a piece's `variant`, fallback to the Persian rug). Tests `rug_overlap_test` (4, failed on the old
  data: the corridor stairs), `rug_variant_test` (2). Textures still to generate. Original furniture.json in
  `art/replaced/2026-11-29-sprint-003/`.
- 2026-11-29 (unattended) guards before art: `attic_descent_test` (3; a chest under the spider → caught),
  `workshop_paths_test` (2). A1 backdrop layer: `RoomSurfaces.draw_backdrop` / `backdrop_rect` (a room's image across
  the back wall from the floor line into the sky strip, per room in `surfaces.rooms.<room>.backdrop`), `backdrop_test`
  (3; a 3.9 m front stays on screen). 678 green.
- 2026-11-29 (unattended) P5: house_game.gd had grown +301 net lines this sprint (plan: about 120). The sprint's
  capture runs (endgame, bin, nest, light, stairs; 163 lines) moved to `src/game/captures/sprint_three_captures.gd`
  (`SprintThreeCaptures`, typed access to the game so a wrong name fails at parse). Now +138 net (18 over "about
  120"; the rest is feature wiring). Guard `house_game_size_test` (limit 1960 lines). 679 green, no exit leak; the
  moved captures parse but could not be run here (no window): the user's next capture run checks them.
- 2026-11-29 (unattended) S3-F3 done without a repaint: the easel's drawing (house, sun) was intact; the cut had
  eaten a third of the paper (canvas 35 % see-through) and left a white smear under the legs (bright fringe 0.14).
  New tool `tools/art/fill_canvas.gd` (fill: lay the canvas over its own paper colour, pale cut edges become paper;
  clear: remove pale greys in a rectangle). Now canvas 0 % holes, bright fringe 0.004. `sprite_hygiene_test` +1
  (fails on the old easel). Viewed on a dark background: clean paper with grain, a few faint dots under the legs.
  Original in `art/replaced/2026-11-29-sprint-003/`. Capture pending (`props-test`).
- 2026-11-29 (unattended) evidence docs for D1, B3, F1, E2 (signed off), G1, A4 (awaiting sign-off) written by
  the qa-tester agent (`production/qa/evidence/sprint-003-*-evidence.md`); it marked unverified ACs honestly (D1 AC-2
  walk details; B3 AC-3 kitchen-by-day/library-at-night shots and AC-6 reduced motion; F1 "does not block input";
  E2 AC-8 discard mode not built, deferral candidate 2). E2 AC-5 closed now: `trash_bin_test` +1 (elixirs and a nest
  go in). The art docs record the door, window and front-yard decisions as PROVISIONAL.
- 2026-11-29 (unattended) /code-review of all sprint 003 code (godot-specialist as fresh-context reviewer; findings
  verified here). Fixed: (1) an overlapping drop went to the bin even when meant for the ghost (an elixir lost for
  good) → nearer target wins, tie to the ghost (`GameHud.drop_target`, `hud_drag_test` +1); (2) every sight-light
  triangle was floor-clipped each frame → fans and the feet pool wholly on the floor skip clipping; (3) the minimap
  marker's breathing redrew once a game minute → every frame unless reduced motion; (5) stair paths under 2 points
  ignored; (6) old saves get `lift`/`alpha` on load; (7) MoraleSystem doc comment back on `save_state`; (8)
  `LootEcology.seed` → `run_seed` (shadowed the built-in; save key unchanged). Noted only: unrigged people appear at
  half fade (fallback, documented); the "×" glyph; a repeated `respawns_exhausted` after game over (harmless).
  Verdict APPROVED WITH SUGGESTIONS (split the old long methods; `FamilyMotion._advance` 45 lines). The skill's
  follow-up question was not asked (user asleep; they asked for the sprint to be finished). 682 green, no leak.
- 2026-11-29 (unattended) /smoke-check sprint → `production/qa/smoke-2026-11-29.md`: NOT ASSESSED — 682/682
  automated tests pass, but no build could be launched here and the manual batches need the user. /team-qa is not
  run overnight: its manual phases need the user's answers.
- 2026-11-29 01:07 image service: three more facade attempts timed out (00:39, 00:53, 01:07). A watcher probes
  every 20 min until 07:30 and stops on the first success; 31 prepared jobs (rugs 6, workshop 9, attic 9, front yard
  6 incl. the facade, kitchen 1) run then.
- 2026-11-29 07:39 image service watcher ended: 13 probes from 01:22 to 07:10, every one timed out. Generation was down all night; A1, A2, A3 (props and open window), A6 textures and F2 remain blocked on it. Jobs saved in `tools/art/jobs/sprint-003/` (run: `KI_CHAT_TOKEN=... python3 tools/art/kichat.py <file>`).
- 2026-11-29 afternoon: image service diagnosed. The script's request is unchanged since 2026-11-20 (last success 2026-11-27 21:35);
  the server's default image model now times out (`gpt-image-2`: HTTP 400 "Request Timeout" after 544 s), while `gpt-image-1`
  / `1.5` answer in 12–22 s but paint photos. API keys are refused for images; the chat route's image tool does not reach
  scripted requests. The user runs prompts in the browser: sheet `tools/art/jobs/sprint-003/PROMPTS.md` (31 prompts).
  F2: the user's browser edit cut in (`kitchen/kitchen_table_v2.png` → `assets/art/props/kitchen/kitchen_table.png`; same
  box, anchor and size; original in `art/replaced/2026-11-29-sprint-003/`). Capture pending.
- 2026-11-29: A1 composition spike — the user ran prompt #1 through `tools/art/kichat_browser.py` (Playwright, their
  terminal; the chat route works). First version (gabled manor) → user: "regenerate closer to the reference"; prompt
  rewritten; second version → user: "accept with the crop". Cropped to the walls below the battlements
  (`assets/art/surfaces/backdrop_front_yard_mansion.png`, 1476×652, from `art/concepts/props/front_yard/facade_spike.png`
  95,100) and set as `surfaces.rooms.front_yard.backdrop` at 4.0 m (natural 4.4 m: 9 % shorter so it stays on screen;
  backups in `art/replaced/2026-11-29-sprint-003/`). `backdrop_test` +1 (loads, on screen, ≤ 10 % squash; a 5 m height
  fails). 683 tests green, no exit leak. Capture pending: `bash tools/play.sh areas-test sprint-003-front-yard`.
- 2026-11-29: A1 house front seen in the user's `areas-test` (`production/qa/evidence/sprint-003-front-yard/`): reads well,
  door centred between the hydrangeas, not visibly squashed. Fix: light grey seams along the bottom and right edges
  (background left in the painting) — re-cropped to 1464×645 (no light pixels left); backdrop tests green. Open: the
  windows go dark at night with the night grade (a window-glow mask would keep them lit; not yet decided).
- 2026-11-29: A1 prompts #2–#6 made by the user (browser script; `requests.log` shows image generation on in every
  request). Cut in: side walls `wall_front_yard_side_iron_fence.png` (post-centre to post-centre so the mirrored repeat
  makes whole posts, on a dusk sky; new tool `tools/art/sky_behind.gd`); floor `floor_front_cobbles_leaves.png`
  (768×512, tile 2.4×1.6 m); `swing_oak` re-cut from the oak with swing and lantern; new decor `fountain` (u 0.68,
  v 0.32) and `bench` (u 0.3, v 0.3), drawn only (no footprint, spot or object). Old textures, oak, `visual_style` and
  `furniture` backed up in `art/replaced/2026-11-29-sprint-003/`. 683 tests green (yard geometry unchanged), no exit
  leak. Capture pending: `bash tools/play.sh areas-test sprint-003-front-yard`.
- 2026-11-29: front yard capture review. Fixed: (1) the fence side walls read as a solid slab above the 1.25 m fence —
  the tile's sky is now transparent (`sky_behind.gd ... none none 4`) and the front yard sets `side_wall_open`, so
  `RoomSurfaces.draw_side_wall` leaves out the frame (new `side_wall_framed()`, `open_side_wall_test` 3, watched
  failing on the config); (2) the bench's pale ground patch cleared below the seat (light, low-saturation pixels;
  a re-cut with `props.py` brings it back — repeat the clean). 686 tests green, no exit leak. Open for the user: the
  leaf pattern on the floor, fountain place, night glow of the house windows.
- 2026-11-29: front yard, the user's marked-up review ("move here" ×3, "no grass?" → grass beds, "cove fance?" → the oak
  covered the fence, "looks too flat" → standing posts + shadow; leaves option b; fountain moved; night glow now):
  fountain (0.55, 0.4), bench (0.88, 0.16), oak (0.19, 0.12), **bin (0.74, 0.9)** — a gameplay piece, so
  `yard_geometry_snapshot.json` updated on the user's request; three `rug` grass beds (decor, variant `grass_bed`,
  `tools/art/soft_patch.gd` from the lawn texture; `yard_geometry_test` allows size_m/variant on flat decor); six
  standing `fence_post` decor sprites where the painted posts are; `RoomSurfaces.draw_fence_shadows` (open walls,
  `side_wall_shadow_m` 0.5); floor leaves moved off the tile edges (`tools/art/move_spots.gd`, 8 out, 3 back inside);
  house front re-cropped from x 100 (the light line at its top-left). Night lights: masks by `tools/art/light_mask.gd`
  (house windows + lanterns, oak lantern); the room grade spares screen pixels that still match a mask's colour
  (two slots, `lights_amount` = night), set each frame from `RoomStage.night_lights`. Tests +7 (open side wall 4,
  night lights 3), 690 green, no exit leak, `house_game.gd` 1951 lines (limit 1960). Capture pending.
- 2026-11-29: front yard, user: "better but not there yet" — no grass beds visible, old flat pillars beside the new
  ones. Causes and fixes: (1) decor outside storybook rooms is drawn only with a painting, and a rug's painting is its
  texture, not a sprite → `RoomStage.decor_has_art` (regression test watched failing with the rug rule removed);
  hedge beds enlarged to 2.76×1.6 m. (2) The fence tile is now one panel without posts (cut 414–1440); the standing
  posts (now 1.55 m, above the spikes) stand on the tile's joins (left v 0.01/0.483/0.967, right 0.033/0.517/0.99).
  (3) The night glow was invisible in the front yard: it is not a storybook room, so it is darkened by the room tint and
  the grade never runs → new tinted-room pass `post_art_night_lights.gdshader` (`NightLights`, un-tints and matches the
  masks), shown at night in lit, ungraded rooms; tests +2. 692 green, no exit leak, `house_game.gd` 1951.
- 2026-11-29: front yard round 3 (user: do 1–3, and "no border between grass beds and stone floor, looks
  unnatural"): grass bed texture remade with `soft_patch.gd` v2 — darker, greener tint (0.66, 0.8, 0.56), a bare-soil
  band with grass tufts breaking into it, a hand-drawn ink line at the rim, a short fade outside; two hydrangea beds
  (1.5×0.9 m at u 0.33 / 0.67, v 0.11); the painted bin added as prompt #32 (`jobs_bin.json`, browser script, sheet).
  692 green. Capture pending; bin art pending.
- 2026-11-29: round 3 capture checked: beds, soil border and night glow good; the oak bed and the left hydrangea bed
  overlapped, so the oak bed is now 2.4×1.4 m at u 0.17 and the hydrangea beds 1.4×0.9 m at u 0.345 / 0.655. Painted bin
  (prompt #32, `art/concepts/props/front_yard/trash_bin.png`) cut in: `props.py` `trash_bin` 0.6×1.1 m → sprite entry
  replaces the code-drawn bin (BinShake moves the whole sprite). 692 green. Capture pending for A1 sign-off.
- 2026-11-29: S3-A2 attic art in (prompts #7–15 run by the user in the browser). Usable: gable, side beams, lantern,
  birdcage, covered table, trunk, rocking horse; boxes-and-ball is one box in a flatter style (used for the crate, a
  candidate to redo); the "round window" came out as a little wooden house, so its round window is cut out of it
  (`tools/art/attic_prep.gd`, which also crops the wall tiles and clears the birdcage's cast shadow). Back wall: the
  gable as a backdrop (`backdrop_attic_gable.png`, 4.05 m, cropped to fit the screen) over a plank tile cut from it;
  side walls: slanted beams. Props (`props.py`): `attic/chest` → trunk (hide spot keeps place and footprint),
  `attic/crate` → boxes and ball, decor trunk, covered table, two birdcages (variants `table` / `chest` stand on them),
  hanging lantern (night-light mask, always-lit warm pool), round window (moonlight pool at night), rocking horse.
  Light pools: `RoomStage._draw_decor_light`. New `attic_geometry_test.gd` (3): pieces kept, nothing in the spider's
  descent zone, no sprite over it (mutation: trunk moved to v 0.62 → caught). 695 green, no exit leak. Capture pending.
- 2026-11-29: S3-A3 workshop art in (prompts #16–24 run by the user; #21 plank stack not produced). Open window
  regenerated as an edit of the closed one (#16): same lintel and sill, casements swung wide, no broken pane; both
  states share one crop box (1.25 m, the closed frame stays ≈ 1 m), defringed, glass masks remade. Seven new decor
  props: tool board and jar shelf on the back wall, sacks, vice on its post, stool, tin lantern on the workbench,
  sawhorse (`props.py`; `tools/art/workshop_prep.gd` clears the painted floor shadows under the stool and lantern and
  the wall wash behind the shelf and board). Pieces 6 → 13 (AC 3 asks ≥ 14: the plank stack makes 14). Decor carries
  no footprint, so paths, hiding spots and nail spots are unchanged (AC 3–4). Alpha audit test for the new sprites
  (bright fringe ≤ 0.05; the grey-rim measure is not applied: iron and glass edges are paint). 696 green, no exit
  leak. Capture pending (`props-test` workshop shots).
- 2026-11-29: S3-A6 rugs in (prompts #25–30 run by the user). Six new textures cut from white
  (`assets/art/surfaces/rug_*.png`; the striped runner turned to run along the corridor) and keyed as rug variants in
  `surfaces.rugs`: hall runner (oxblood, gold diamonds), upper corridor rag runner (3.0×0.9 m), bathroom sage bath mat
  (0.8×0.7 m, no Persian rug left there), children's starry round rug (1.5×1.4 m), parents' braided oval, library green
  rug; the living and dining rooms keep the Persian. 7 rug textures in the house. New `rug_overlap_test.gd` (2): no
  footprint straddles a rug edge except chairs at the table (mutation: children's rug 1.6 m deep → both beds caught),
  ≥ 5 textures and a bath mat. Rug and furniture data only (AC 3). Suite: 694 tests (= every test function), green,
  no exit leak. Capture pending (`props-test`).
- 2026-11-29: S3-A3 plank stack (#21) cut in (1.3×0.45 m, decor at u 0.34 v 0.84): workshop 14 pieces (AC 3 met).
  New `workshop_layout_test.gd` (3): ≥ 14 pieces, the five gameplay pieces keep place and id, the rest is decor; the
  plank stack joins the alpha audit. 697 tests (= every test function) green, no exit leak. Captures pending.
- 2026-11-29: captures checked (`sprint-003-attic`, `sprint-003-props`). Front yard: painted bin, beds, night windows —
  ready for sign-off. Workshop (day and night, open window at night), rugs (hall, corridor, bath mat, children's,
  parents', library), kitchen and easel: as intended; the hall runner's gold diamonds are lost at game scale (reads as a
  plain red rug; candidate to redo). Attic fixes: the wardrobe was still the flat code box → painted wardrobe
  (`attic/wardrobe`, the bedroom painting); the table's birdcage floated → lifts 0.6 / 0.48 m; the lantern and moon
  pools did not show under the dim tint → strength 0.5 / 0.55. 697 green, no exit leak. Attic recapture pending.
- 2026-11-29: attic recapture checked: painted wardrobe in, birdcages sit on the table and the trunk, moonlight pool shows
  at night. The lantern's warm pool fell behind the covered table → moved forward (offset 0.04, 0.3). A2 ready for sign-off.
- 2026-11-29: user sign-off round: **signed off** A1 front yard, A2 attic, A6 rugs, F2/F3 kitchen and easel, A5 windows,
  G1 endgame buttons, A4 doors. **Not signed off**: A3 workshop ("some object must be regenerated because they are drawn
  in a wrong angle and doesnt fit the camera angle to the room"); C1 minimap ("needs work", no detail yet).
- 2026-11-29: user direction on the two open stories. A3: pegboard, shelf and plank stack are drawn turned (the old object
  suffix asked for a three-quarter view) → prompts #33–35 (`jobs_workshop_fix.json`) ask for straight-on wall pieces and a
  plank stack parallel to the image edge; the pegboard's power drill becomes a hand drill. C1 (user: "drawn and lost by the
  daughter, so it must look like a children's drawing on crumpled paper; now it is schematic"): user decisions — generated
  paper (prompt #36 `ui/map_paper.png`), map 300×160 (was 236×120; MAP_POS x 972), no text on the map. New `CrayonMap`
  (wobbly crayon outlines, back-and-forth scribble fills, a roof over the top floor, a sun, a red ring round the ghost's
  room; seeded by room id, so no jitter); the panel's gold frame is gone; plain cream paper until #36 exists. Rooms and
  the ghost only, real plan kept (MinimapModel unchanged). `crayon_map_test.gd` (7; mutation: scribble outside its room →
  caught). 704 green, no exit leak. The map-found lore text (LORE_house_map: "a pencil plan… marks where everyone
  sleeps… sees the whole family") contradicts the new story and C1; question to the user open.
- 2026-11-29: LORE_house_map redrafted at the user's request to fit the daughter's crayon drawing (no family marks):
  "Зім'ятий малюнок восковими олівцями: «НАШ ДІМ», з сонечком і дахом. Хтось маленький намалював усі кімнати й загубив
  його за книжками. Тепер привид знає, де яка кімната. [ЧЕРНЕТКА]" — for the user to rewrite.
- 2026-11-29: prompts #33–36 in. Pegboard (now with a hand drill), jar shelf and plank stack repainted straight-on; the
  paper is a crumpled sheet with a torn corner and a dog-ear. Painted shadow washes cleared with the new general
  `tools/art/clear_wash.gd` (boxes; `!box` whitens stray specks), then cut (`props.py`; paper →
  `assets/art/ui/map_paper.png`, the minimap's `MAP_PAPER_PATH`). Alpha audit passes. 704 green, no exit leak.
  Captures pending: `hud-test` (map) and `props-test` (workshop).
- 2026-11-29: map and workshop captures checked. Map: paper, roof, sun, ring, marker and the new found-note text show;
  but the rooms read as empty purple boxes (one or two thin scribble rows in 8-px rooms) → a light crayon wash under a
  thicker, denser scribble, and each room outlined in a darker shade of its own crayon. Workshop: shelf and plank stack
  now fit the straight-on room; the wide pegboard came out small → 1.0 m at u 0.11. 705 green, no exit leak. Map recapture
  pending.
- 2026-11-29: user sign-off: **C1 minimap signed off** (crayon drawing on crumpled paper). A3 not yet: "instruments cover
  the window in the workshop when it is opened" — the open casements reach u 0.175–0.425 and the 1.0 m pegboard reached
  0.21 → pegboard 0.8 m at u 0.085. New `test_wall_decor_leaves_the_open_window_clear` (watched failing at u 0.13 and at
  0.09). Found while doing it: the screen-space tests laid rooms out at the default 10.6×7.5 m instead of the room's own
  size, so the first version passed wrongly; workshop and attic geometry tests now call `RoomGeometry.set_room` with the
  room's size and restore it after (the attic descent-zone check still passes at the attic's real 8×5 m). 706 green, no
  exit leak. Workshop recapture pending.
- 2026-11-29: workshop recapture checked (open window clear of the pegboard at night). **A3 signed off by the user.**
  Every sprint 003 story is now signed off or done; remaining: evidence documents for the newly signed stories, then
  `/smoke-check sprint` and `/team-qa sprint`.
- 2026-11-29: correction. While writing the A6 rug test today I overwrote the overnight `rug_overlap_test.gd` (4 tests:
  rugs to check, no straddle, rugs inside the floor, every variant has a texture) without checking that it existed; that
  is why the suite went 696 → 694 instead of up. Restored from the session transcript, plus the one new check (≥ 5 rug
  textures, the bathroom's bath mat; mutation: no bath-mat variant → caught). All other files created today were new.
  709 tests (= every test function), green.
- 2026-11-29: evidence documents written for A1, A2, A3, A5, A6, F2/F3 and C1 (`production/qa/evidence/sprint-003-*-evidence.md`,
  screenshots confirmed on disk); A4 and G1 sign-off rows filled. 13 evidence documents, all approved by the user. Honest
  partials recorded: A5 AC-4 (no side-by-side before/after set), F2 AC-2 (no 1600×900 capture). Remaining for the
  sprint: `/smoke-check sprint`, `/team-qa sprint`.
- 2026-11-29: `/smoke-check sprint` → **PASS** (`production/qa/smoke-2026-11-29.md`; the overnight NOT ASSESSED report kept
  as `smoke-2026-11-29-overnight.md`). 709/709 tests, gdUnit4 exit 0, 105/105 suites; boot check clean; coverage 7 covered,
  10 manual, 0 missing, 1 expected; user played the build: core, sprint changes, regression, save/load and performance
  all passed. Remaining: `/team-qa sprint`.
- 2026-11-29: `/team-qa sprint` → **APPROVED WITH CONDITIONS** (`production/qa/qa-signoff-sprint-003-2026-11-29.md`). Strategy
  `team-qa-strategy-sprint-003-2026-11-29.md`, plan `qa-plan-sprint-003-2026-11-29.md`, 31 cases all PASS (user walk).
  No bugs. Conditions: B2 HUD screenshot waived by the lead (no retained image); B3 AC-3 contrast unmeasured; A5/F2/E2
  partials accepted; house_game.gd 9 lines from its guard. Sprint 003 QA cycle complete.
- 2026-11-29: `/gate-check` Production → Polish → **FAIL** (`production/gate-checks/gate-polish-2026-11-29.md`): smoke PASS, no
  S1 known; blockers: the 3-day main path not played end to end on this build (only the 4th-catch loss), performance not
  measured. Stage unchanged. Next: a full 3-day run with restart and FPS numbers, then `/gate-check polish`.
