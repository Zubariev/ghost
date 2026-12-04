# Props 2026-12-04: what was inspected before the prompts

The prompts are in `PROMPTS.md` beside this file. Camera: `RoomGeometry` is a pinhole camera 9.04 m
above the floor with a level optical axis, so vertical sizes are not shortened, and floor depth at
the back of a bedroom (z ≈ 13 m) is drawn at about 0.7 of a metre of width. The view looks down at
about 35°. Props are anchored at the bottom centre on the piece's floor point, which is the
**centre** of its footprint (`movement.json` footprints are half sizes).

## A. Upper-corridor stairs (`upper_corridor/stairs`)

Data: `furniture.json` upper_corridor stairs at u 0.3433, v 0.20 in a 6.0 × 2.5 m room, so 0.5 m
from the back wall. Footprint `stairs` [1.05, 0.45] → **2.1 × 0.9 m** (`movement.json:34`). Sight
blocker 1.6 × 1.0 m. Family path `movement.json:6`: enters at the **right** end (u 0.47–0.56), walks
behind the balustrade (v 0.12) and **sinks to the left** (u 0.36 → 0.24, lift −0.12 m, fading out).
Sprite: `art/concepts/props/upper_corridor/stairs.png`, cut at **1.6 × 1.1 m** (`tools/art/props.py:75`).

What is wrong (evidence: `production/qa/evidence/sprint-003-art/day-14-upper_corridor.png`,
`sprint-003-props/day-14-upper_corridor.png`, `sprint-003-stairs/st02`–`st06-corridor-going-down.png`, `st04` most clearly):

1. **Wrong direction.** Through the balusters the image shows a flight **rising** from lower right to
   upper left, which is a staircase going up. On the upper floor it has to be the head of a flight
   going **down**, with an opening in the floor.
2. **A raised plinth.** The balustrade stands on a two-step box (a wide bottom step plus a riser).
   On the landing it reads as a free-standing block or a baby's cot, not a railing around a
   stairwell (see `st04`: people stand behind a cot-like box).
3. **No stairwell.** Nothing shows a hole in the floor. A family member "going down" just stands
   behind the rail and fades out (`st04`, `st05`).
4. **Too small and the wrong shape.** The image is square and is cut to 1.6 × 1.1 m, against a 2.1 m
   wide footprint. Next to the 1.86 m door it reads as small furniture.
5. **Handedness.** The new image must put the stair head (the gap you step into) at the **right**
   end and the flight going down to the **left**, matching the path. Style and materials are fine:
   they match the hall stair (`art/concepts/props/hall/stairs.png`: honey oak, turned balusters,
   square newel with ball finial). Keep them.

## B. Basement: what code draws instead of an image

Room: 6.0 × 5.0 m, walls and floor are textures (`visual_style.json` surfaces). Pieces
(`furniture.json` basement):

| Piece | Data | Drawn by | Footprint (m) | Current view |
|---|---|---|---|---|
| stairs | u 0.5, v 0.09, hiding spot `hide_basement_stairs` (large) | **code**: `src/game/art/furniture_art.gd:178–184` (six flat boxes and a post). There is no `basement/stairs` or house-wide `stairs` sprite key | 2.1 × 0.9 | a flight rising straight back to the back wall, treads facing the camera |
| crate | u 0.84, v 0.32, hiding spot `hide_basement_crate` | **code**: `furniture_art.gd:129–132` → `_box` (`:66`), a 70 × 56 px plain box. Only `workshop/crate` and `attic/crate` have sprites, both room-scoped | 0.66 × 0.56 | straight-on box with a slanted top |
| barrel (2) | u 0.14 v 0.22 (hiding spot), u 0.9 v 0.8 (decor) | image `assets/art/props/barrel.png` (house-wide `barrel` key) | 0.6 × 0.6 | painted, so **skipped** |

Evidence: `production/qa/evidence/sprint-003-props/day-03-basement.png` (grey stair blocks and a
grey box beside two painted barrels).

## C. Beds

The footprints run **along the depth**. Every bed's long axis is front-to-back with the head against
the back wall, so the camera sees each bed **from its foot end**:

| Bed | Data (`furniture.json`) | Footprint | Head end | Current image | Wrong |
|---|---|---|---|---|---|
| parents `double_bed` | u 0.52, v 0.2444 (4.5 m deep room → centre 1.1 m from the wall) | 1.7 × 2.1 m | back wall (0.05 m gap) | `art/concepts/props/parents_bedroom/double_bed.png`: three-quarter view, headboard back-**left**, foot front-right, diagonal; cut 1.7 × 1.2 m (`props.py:77`) | diagonal, not foot-on; too low for the sleepers |
| grandparents `double_bed` | u 0.5556, v 0.275 (4.0 m room) | 1.7 × 2.1 m | back wall | `grandparents_bedroom/double_bed.png`: three-quarter view, headboard back-left; **one pillow, reads as a single bed** (`props.py:79`, 1.7 × 1.25) | diagonal; single-looking for two sleepers |
| children `bed` | u 0.31, v 0.2111 (4.5 m room) | 1.0 × 1.9 m | back wall (touching) | `children_bedroom/bed.png`: pure **side elevation**, headboard left, long axis horizontal; squeezed into 1.0 × 0.9 m (`props.py:83`) | long axis horizontal on screen, should run front-to-back; rabbit on the pillow where the head goes |
| children `bed:starry` | u 0.69, v 0.2111 | 1.0 × 1.9 m | back wall | `children_bedroom/bed_starry.png`: three-quarter view, headboard back-**right**; **painted grey floor shadow** (does not cut out) | diagonal; baked shadow |

**Sleepers** (CHARACTER_PIPELINE §6: pose `sleep` is drawn by code). `room_layout.gd:197–213` puts
each sleeper on the bed's floor point (double: ±0.35 m sideways). `family_art.gd:150–157` draws a
body bump centred 78 px and a head at 116 px **above** that point (×depth scale, 75 px/m → ≈1.0 m
and ≈1.55 m), stacked vertically. That geometry is a bed seen from its foot end, the old code bed
(`furniture_art.gd:185–194`, 180 px high). Against today's low paintings the sleepers **float above
the beds, against the wall**: `production/qa/evidence/sprint-003-art/night-12-parents_bedroom.png`
(two ovals and heads over a small bed) and `night-04-children_bedroom.png` (both children
floating above their beds). `night-07-grandparents_bedroom.png` shows the single-looking brass bed.

A bed seen from its foot at this camera (mattress 0.5 m high, top foreshortened to ≈0.7) is
≈2.3–2.5 m tall on screen for a 2.0 m bed (≈2.2 m for the child's). The pillows land at about
1.5–1.9 m, where the code already puts the heads. The prompts ask for that shape.

## For whoever wires the new images (not done here: code and data)

- `tools/art/props.py` boxes must change with the new shapes: corridor stairs ≈ 2.1 × 1.1 m;
  double beds ≈ 1.7 × 2.4 m; child beds ≈ 1.0 × 2.2 m; new rows `basement/stairs` ≈ 2.1 × 2.9 m
  and `basement/crate` 0.66 × 0.55 m (or a `basement/crate` key reusing `workshop/crate.png`).
- **Anchor vs footprint.** The floor point is the footprint *centre*. A bottom-anchored bed drawn
  foot-on puts its foot at mid-footprint and its headboard about 1 m "into" the back wall. Either
  set the bed `anchor` to the mattress middle and move the sleeper offsets
  (`family_art.gd:151–156`) to the pillows, or keep the bottom anchor and accept the shift. This
  is an integration decision for the user or the programmer.
- Corridor stair path (`movement.json` `stairs.upper_corridor`, lift −0.12 m) was tuned to the old
  sprite's base. Re-check `st02`–`st06` style captures after the swap.
