# Windows — audit and rule (sprint 003, S3-A5, 2026-11-29)

**Status: PROVISIONAL** — implemented 2026-11-29 while the user was away (they asked for the sprint to be finished
unattended); awaiting the user's look at the before/after captures (`bash tools/play.sh props-test sprint-003-windows`).

## Finding
Three windows were drawn 2.1 m tall from 0.02 m: living room, dining room, parents' bedroom. In two of them only the
**curtains** reach the floor; the glass ends far above it, so the window read as a low, floor-hugging opening
(living room glass sill 0.55 m, parents' 0.37 m). The dining room's glass really goes to the floor: a French window.

## Rule
Measured from the shipped images (`tests/integration/assets/window_rule_test.gd`: the glass mask's lowest pane pixel,
the sprite's anchor and size):
- **Ordinary windows**: glass sill **0.8–1.2 m** above the floor (bedroom height to kitchen-counter and workshop
  height), top of the frame or curtain rod **1.8–2.25 m** (about the door head of 1.86 m, under the 2.9 m ceiling).
- **French windows** (glass to the floor) only in a ground-floor living space; head as above.
- Windows are not forced to one size: each keeps its own painting and proportions.

The plan's example band (sill 0.85–1.0 m) was too tight for windows that are plausible as they are (kitchen 1.01 m,
workshop 1.15 m, grandparents 1.18 m); the band above was chosen so that it still catches both real outliers (the test
fails on the old images).

## Audit (7 windows, closed state)
| Room | Floor | Size w × h (m) | Glass sill (m) | Head (m) | Verdict |
|---|---|---|---|---|---|
| living_room | ground | 1.60 × 2.10 → **1.37 × 1.80** | 0.55 → **0.84** | 2.12 → **2.23** | outlier, fixed |
| dining_room | ground | 1.40 × 2.10 | 0.25 | 2.17 | French window: accepted exception |
| kitchen | ground | 1.30 × 1.20 | 1.01 | 2.10 | fits |
| workshop | ground | 1.00 × 0.90 | 1.15 | 1.95 | fits |
| parents_bedroom | upper | 1.50 × 2.10 → **1.14 × 1.60** | 0.37 → **0.88** | 2.12 → **2.06** | outlier, fixed |
| grandparents_bedroom | upper | 1.10 × 1.00 | 1.18 | 1.96 | fits |
| children_bedroom | upper | 1.30 × 1.40 | 0.89 | 1.81 | fits |

## The fix
Both outliers were re-cut **uniformly smaller and raised** (`tools/art/props.py`: same aspect, no squashing, no
repaint), with new glass masks (`tools/art/glass_masks.gd`). Only the drawing changed: the window pieces' positions,
the open/closed states and the cold draught are as before (their tests are green). Originals kept in
`art/replaced/2026-11-29-sprint-003/assets/art/props/{living_room,parents_bedroom}/`.
