# Prop Layout Editor ("sandbox / god mode")

User request 2026-12-06: move, turn, scale, mirror and delete every prop in the house (never the
room's walls or floor), then save, and the game uses the new layout. Wall pieces (windows, pictures,
shelves, clocks, mirrors) also move up and down the wall.

## Launch

```bash
bash tools/play.sh editor                 # opens the living room
bash tools/play.sh editor attic           # any room id from assets/data/house/rooms.json
bash tools/play.sh editor-capture hall    # screenshots → production/qa/evidence/prop-editor/
bash tools/play.sh editor roots           # the roots screen (see "Roots mode" below)
bash tools/play.sh editor-capture roots
```

It is a separate scene (`src/tools/editor/prop_editor.tscn`), not reachable from the game's menus.
It shows the real room view with the game's art and data. The simulation is frozen, the ghost is
hidden and the family is hidden by default (press P to show them).

## Keys (H shows them in the editor)

| Key | Does |
|---|---|
| Click | select the top-most prop under the mouse (opaque part of a painting; walls, floor, doors, side-wall portraits are not props) |
| Tab / Shift+Tab | next / previous prop |
| Drag | move on the floor; a wall piece (v = 0) slides along the back wall, and a hung one also moves up and down it |
| Arrows | nudge 5 cm (Shift: 25 cm); Up = toward the back wall. On a hung wall piece Up / Down raise / lower it and Left / Right slide it |
| Delete / Backspace | delete the piece; refused, with the reason in the status line and panel, when the game uses it. Ctrl+Z brings it back |
| Mouse wheel, + / - | scale 5 % (Shift: 25 %), 0.25 to 4 |
| Q / E | turn the picture -5° / +5° (Shift: 15°) |
| M | mirror left to right |
| R | reset the piece to its last saved state |
| Ctrl+Z / Ctrl+Y (or Ctrl+Shift+Z) | undo / redo (a whole drag is one step) |
| Ctrl+S | save into the game's data (with a backup) |
| F | footprints and no-go zones on / off |
| P | show / hide the family (they take their places again after every edit) |
| [ ] or PgUp / PgDn, or the list top left | previous / next room; after the last room comes "roots" (asks twice when there are unsaved edits) |
| F5 | reload the data from disk (asks twice when there are unsaved edits) |
| Esc | deselect |

## Up and down the wall

A **hung** wall piece is one on the back wall (v = 0) whose picture starts at least 5 cm above
the floor. Examples are windows, paintings, shelves, the barometer, the clock and mirrors. A
fireplace or a tool stand on the floor is not hung, so it only slides. Its height is saved as
`"lift_m"`: metres above where it is painted (negative is lower), kept to the millimetre. The
editor clamps the height so the picture stays between the floor and the ceiling
(`RoomGeometry.WALL_HEIGHT_M`, grown by the piece's scale). The panel shows the height and its range.

The lift moves the **picture only** (`PropPose.lift_offset`, applied by `PropPose.transform`). The
floor point stays where u/v put it, and with it the interaction point, a hiding spot, the
window's open/close object, the daylight patch on the floor and the cold. A window's swing is
drawn inside the lifted picture, and the workshop window's flicker silhouette follows it.

## Delete

Delete removes the entry. It is one undo step, and Ctrl+S writes it with a backup. A piece the
game uses is **refused**, and the reason starts with "used by:". `PropEditorRefs` finds those
uses by scanning every JSON file under `assets/data/` except furniture.json. There is no
hand-kept list.

- A piece with an `object`, `hide_id` or `pickup` is never deleted. It is part of the
  simulation: an object in rooms.json, schedules, tasks and anomalies, a hiding spot in
  loot.json and anomalies.json, or loot. This covers every window the game opens, the computer,
  the beds that are hiding spots or objects, the lamps, the stove and the meal table.
- A staircase with a climb path in `movement.json stairs.<room>` is never deleted.
- A **kind** the data names as a value cannot lose its **last** piece. When the naming object
  has a `"room"`, this applies in that room; examples are anomaly anchors and an anomaly's
  props such as the hall tricycle or the children's toy box. Otherwise it applies in the whole
  house; examples are the loot bin `trash_bin`, the spider and the loot-ecology furniture tags.
  Deleting one of several is fine.
- Keys are configuration, not references: per-kind footprints, sizes and comments (`_…`) are
  skipped.

Decor and unreferenced pieces delete freely. The panel's `delete:` line says which case applies
before you press the key.

**Tests that pin the layout.** Some data tests pin exact places or sets of pieces:
`workshop_layout_test`, `attic_geometry_test`, `yard_geometry_test` (a snapshot), and
`visual_style_test`'s living-room art set. They fail after a matching move or deletion, the same
as they always did for moves. Update the pin when the change is intended. A room-scoped sprite
key (`room/kind` in `visual_style.json`) whose kind is no longer in the room is now only a
warning in `visual_style_test` (decision 2026-12-06). The painting stays configured and must
still load.

## The panel

The panel shows the room, then the selected prop's index, kind, variant, object, hiding spot and
pickup. Below that come u/v (also in metres), scale, turn, mirror, the footprint size and whether
it blocks walking, the sight blocker size and what moves with it. Last come the **warnings**, then
the save state. A save shows `SAVED hh:mm:ss` and where the backup went.

## What moves with a piece

| Gameplay | How |
|---|---|
| Walking footprint (`movement.json` footprints, per kind) | follows the entry's u/v; grown by the entry's `scale` (`RoomPaths`) |
| Sight blocker (`blocks_sight`) | follows u/v; grown by `scale` (`RoomLayout.occluders`) |
| Hiding spot, interaction point, bed places, anomaly anchors, lamp/fire light pools | read the entry's u/v at runtime, so they follow automatically |
| Use places (`furniture.json` object_seats, metres) | moved, spread by the scale and mirrored with the piece by the editor, saved with it |
| Stair climb path (`movement.json` stairs) | moved, scaled and mirrored with the staircase by the editor, saved with it |

**Not linked:** the per-room `seats` (where people rest when their activity names no object, e.g.
the son's computer seat), side-wall portraits and stairwells (`visual_style.json`). Edit those by hand.

**Rotation is the picture only.** A painting cannot show a piece turned on the floor, so the
footprint and sight blocker stay axis-aligned and unrotated. Mirroring does not change a footprint
either, since footprints are symmetric. Use M rather than a 180° turn for "the other way round".

## Overlays (F)

- Blue rectangles: footprints. Solid ones block walking; faint ones are decor (drawn only).
- Red: the floor in front of each door (door width × walk-in depth plus a person's half width).
- Orange: the stairs' footprint and the family's climb path.
- Purple circle: the attic spider's trade zone (`spider.json` reach_m).
- Green lines: the family's walks now, door to door and door to every object they use.
- Yellow: the selected piece's outline, floor point and footprint.

## Warnings (advisory, never blocking)

- overlaps another blocking footprint. Only overlaps the saved layout did not have are reported,
  because chairs pulled up to a table are meant to overlap
- in front of a door
- on the stairs or their climb path (not for wall pieces)
- inside the spider's zone
- on the family's walking path: crosses a walk the family takes in the saved layout
  ("they would walk through it" for decor)
- blocks the way A → B: with the piece there, a walk that works today cannot get through

While dragging, only the quick checks run. The walking checks run when you let go (about 30 ms).

## Save format

Ctrl+S writes the game's own files, which the normal game reads at start:

- `assets/data/house/furniture.json`: each changed entry's `u`, `v` and the optional fields
  - `"scale"`: size factor, 1 when absent
  - `"rot_deg"`: picture turn in degrees, clockwise, 0 when absent
  - `"flip"`: mirrored when true; this field already existed
  - `"lift_m"`: a hung wall piece raised (or lowered) this many metres, 0 when absent
  
  The editor removes a field when it returns to its default. The changed `object_seats` lists are
  written too. A deleted entry is cut out with its separating comma, so only its own lines go;
  a room left empty becomes `[]`. It is found on disk by its content, like an edit. If it changed
  there meanwhile, nothing is written.
- `assets/data/house/movement.json`: a moved staircase's `stairs.<room>.path` (one line, as the
  file has it).

An entry without the new fields draws, blocks and hides exactly as before (`PropPose`). Pieces are
still depth-sorted by their floor point. A floor piece turns and grows about its floor point, and a
wall-hung piece (sprite anchor below its image) about the picture's centre, so it keeps its height.
Rugs grow their floor size.

**Only changed values are rewritten.** At save time the file on disk is read again and each changed
entry is spliced in place, in the file's own format (tabs, Python-style numbers). Every other line
stays byte for byte, including entries someone else added since the editor opened. An entry is
found by what it was when the editor loaded it. If that entry changed on disk meanwhile, nothing is
written and the panel says which one changed (press F5 to reload). The write goes to a
`.saving` file first and replaces the original only when it is complete.

**Backups.** Before writing, each file is copied to
`production/backups/prop-editor/<YYYY-MM-DD_HH-MM-SS>/`. That folder has its own `.gitignore`, so
backups stay local.

## Roots mode (the roots screen)

User request 2026-12-06. `bash tools/play.sh editor roots`, or "roots" at the end of the room list
and of [ ] cycling. It draws the game's own roots screen (`RootsScreen`) with the real data and
art, reduced motion on. O switches the knot states: new game, half owned, all owned.

**Pieces:** every knot, the coffin and the trunk foot (a marked point where the trunk meets the
soil). The soil, the yard, the tree above ground and the node panel are not pieces. There are no
decor pieces on this screen: the buried stones are only drawn when the painted soil is missing.

Keys are the room editor's, in screen pixels: click / Tab, drag, arrows 5 px (Shift 25 px),
wheel or + / - to scale 5 % (Shift 25 %, 0.25 to 4), Q / E to turn 5° (Shift 15°), M to mirror,
R to reset, Ctrl+Z / Ctrl+Y, Ctrl+S, F5, Esc and H. F shows the soil line (y 150) and the panel
line (y 560). The roots that join a moved knot are drawn again live. The trunk foot is a point,
so it only moves.

**Delete is refused for every piece here**, and the panel gives the reason:

- a knot is part of the progression tree. The reasons list what it unlocks (`recipes.json`
  `node`), the anomaly it opens (`anomalies.json` `knot`), the knots it is a parent of, or that
  it is a tree level (trunk `tier`). A knot with none of these is still a node with a cost and
  effects, and saved games store owned knots by id. Remove a knot in `progression.json` by hand.
- the coffin and the trunk foot are part of the screen.

**Warnings (advisory):** off the screen, under the node panel, above the soil line (a knot is
drawn over the yard, the coffin is cut off), overlapping another knot (only overlaps the saved
layout did not have), and the trunk foot off the ground line (the painted trunk always ends at y 150).

**Save format** (`assets/data/crafting/progression.json`; backup and atomic write as for rooms):

- a knot: `nodes[].layout` gets `x`, `y` (whole pixels) and the optional `scale` (1 when absent),
  `rot_deg` (the picture's turn, clockwise, 0 when absent) and `flip` (mirrored when true).
- the coffin: the branch's `coffin` object gets the same optional `scale`, `rot_deg` and `flip`.
- the trunk foot: the trunk branch gets `"foot": {"x", "y"}` (default 640, 150, the old
  `RootsScreen.TRUNK_FOOT`). It is added after the branch's last field the first time it moves.

A field at its default is not written. Only the edited objects are rewritten, and every other
line stays byte for byte. If an object changed on disk since the editor loaded it, nothing is written.

**The game reads the new fields** (`RootsLayout`): a knot's scale grows its drawn knot, halo and
click circle (`node_at`). Its turn and mirror apply to the knot picture. The coffin is drawn
through `coffin_transform()`, and the long root ends at `coffin_root_end()`. The trunk root starts
at `trunk_foot()`. Arrow and Tab navigation use the knots' positions, so they follow moves. With no
new fields the screen draws exactly as before.

## Code

| File | Role |
|---|---|
| `src/game/room/prop_pose.gd` | runtime: reads `scale` / `rot_deg` / `flip`; the drawing transform, pivot, scaled footprint |
| `src/game/room/room_stage.gd` | draws each piece through its pose; `show_people` / `show_ghost` |
| `src/game/room/room_paths.gd`, `room_layout.gd` | footprint and sight blocker grow with `scale` |
| `src/tools/editor/prop_editor.gd` / `.tscn` | the scene: input, panel, overlays, help |
| `src/tools/editor/prop_editor_model.gd` | edits, linked gameplay, undo/redo, no-go zones, warnings |
| `src/tools/editor/prop_editor_refs.gd` | what the game refers to (scans `assets/data/`), for Delete |
| `src/tools/editor/prop_editor_pick.gd` | top-most prop under the mouse, outlines |
| `src/tools/editor/prop_editor_saver.gd`, `json_spans.gd` | splice-in-place save, backups (`commit`, shared) |
| `src/tools/editor/roots_editor.gd` / `.tscn` | roots mode: the scene, input, panel, overlay, help |
| `src/tools/editor/roots_editor_model.gd` | roots mode: poses, undo/redo, delete reasons, warnings |
| `src/tools/editor/roots_editor_saver.gd` | roots mode: splice into progression.json |
| `src/game/crafting/roots_layout.gd`, `roots_screen.gd` | runtime: read and draw the knot, coffin and trunk-foot poses |

Tests: `tests/unit/room/prop_pose_test.gd`, `tests/unit/tools/prop_editor_{model,pick,saver,refs}_test.gd`,
`tests/unit/tools/roots_editor_{model,saver}_test.gd`, `tests/unit/crafting/roots_layout_pose_test.gd`
and `tests/integration/tools/prop_editor_save_test.gd`. The integration test saves into copies,
never the real files.
