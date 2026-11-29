# Doors — audit and rule (sprint 003, S3-A4, 2026-11-28)

**Status: APPROVED** (sprint 003 plan, approved by the user 2026-11-28; implemented 2026-11-28).

## Finding
A door's drawn width was a share of its wall (back wall `0.14 ×` the room's width, side walls `0.22 ×` its depth)
while its height was fixed (`0.64 × 2.9 m = 1.86 m`). The same door image (aspect 0.66) was therefore 0.49 m wide in
the bathroom and 1.21 m in the hall: narrow, stretched doors in small rooms and corridors. Walking is unaffected: people
walk to the door's centre (`RoomLayout.door_uv`), which never depended on the drawn width.

## Rule
Every door is drawn **1.1 m wide and 1.86 m high** (ratio 0.59), centred where it was (back wall `u 0.62`, side walls
`v 0.5`). Only the drawing changes. Front-wall doors are not drawn (the front wall is open to the camera).

## Audit (15 drawn door ends)
| Door (room → next) | Wall | Width before (m) | Ratio before | Width now | Span now (m along wall) | Overlaps |
|---|---|---|---|---|---|---|
| parents_bedroom → upper_corridor | right | 0.99 | 0.53 | 1.10 | 1.70–2.80 of 4.5 | — |
| upper_corridor → parents_bedroom | left | **0.55** | **0.30** | 1.10 | 0.70–1.80 of 2.5 | — |
| upper_corridor → grandparents_bedroom | back | 0.84 | 0.45 | 1.10 | 3.17–4.27 of 6.0 | — |
| children_bedroom → upper_corridor | left | 0.99 | 0.53 | 1.10 | 1.70–2.80 of 4.5 | — |
| upper_corridor → children_bedroom | right | **0.55** | **0.30** | 1.10 | 0.70–1.80 of 2.5 | — |
| upper_bathroom → upper_corridor | back | **0.49** | **0.26** | 1.10 | 1.62–2.72 of 3.5 | — |
| hall → living_room | left | 1.21 | 0.65 | 1.10 | 2.20–3.30 of 5.5 | — |
| living_room → hall | right | 1.10 | 0.59 | 1.10 | 1.95–3.05 of 5.0 | — |
| living_room → workshop | left | 1.10 | 0.59 | 1.10 | 1.95–3.05 of 5.0 | — |
| workshop → living_room | right | 0.88 | 0.47 | 1.10 | 1.45–2.55 of 4.0 | — |
| hall → dining_room | right | 1.21 | 0.65 | 1.10 | 2.20–3.30 of 5.5 | — |
| dining_room → hall | left | 0.99 | 0.53 | 1.10 | 1.70–2.80 of 4.5 | — |
| dining_room → kitchen | right | 0.99 | 0.53 | 1.10 | 1.70–2.80 of 4.5 | — |
| kitchen → dining_room | left | 0.88 | 0.47 | 1.10 | 1.45–2.55 of 4.0 | — |
| hall → library | back | **0.63** | **0.34** | 1.10 | 2.24–3.34 of 4.5 | — (stairs end at 2.15) |

Overlaps were checked against every piece against the same wall (footprints from `movement.json`, windows from the
props table). Guard: `tests/integration/data/door_geometry_test.gd`.
