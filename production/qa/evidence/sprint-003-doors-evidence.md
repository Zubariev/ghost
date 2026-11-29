# Test Evidence: S3-A4 — Doors audit and fix (door sizes)

> **Story**: `production/sprints/sprint-003.md` § "S3-A4 — Doors audit and fix" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-28
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Door ends drawn at a fixed size in metres instead of a share of the wall: 1.1 m wide, 1.86 m high (ratio 0.59), centred where they were (`DoorArt.WIDTH_M`, `back_half_u()`, `side_v()`), applied to painted doors and both code-drawn fallbacks (room stage, storybook shell). Capture: `props-test` into `sprint-003-doors/`, 30 shots (15 rooms, day and night). Source: progress log, 2026-11-28 S3-A4 entries.

**Acceptance criteria covered**: AC-1, AC-2, AC-3, AC-4.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Audit table of all door ends in `docs/art/environments/DOORS.md` | PASS | File exists. 15 drawn door ends; the plan's 18 corrected: 3 are on front walls, which are not drawn. Narrowest before: 0.49–0.63 m. |
| AC-2 | Every door drawn at the data width (≈ 1.1 m, 0.9–1.25 m; ratio 0.55–0.70); door centres, `door_uv`, walk targets, `walk_minutes` identical | PASS | 1.1 m, ratio 0.59. `tests/unit/art/door_art_test.gd` (+2: same metres in every room size; ratio); `tests/integration/data/door_geometry_test.gd` (walk points unchanged). Deviation: the width is the constant `DoorArt.WIDTH_M`, not a per-door `door.width_m` data field; `walk_minutes` is not named in the log. |
| AC-3 | No drawn door overlaps a furniture footprint or the stairs on its wall (new test) | PASS | `door_geometry_test.gd` (3); mutation "2.5 m door" overlaps stairs, a chest, a sink → caught. The hall's library door clears the stairs and the chest. |
| AC-4 | Captures of all rooms (`props-test`) show proportionate doors | PASS | Bathroom back door now a normal door (was 0.49 m); corridor back door matches. Corridor side doors look slim only from the shallow side walls' perspective. |

---

## Screenshots

All 30 files confirmed on disk in `production/qa/evidence/sprint-003-doors/`. Each room has a `day-NN-<room>.png` and a `night-NN-<room>.png`; all support AC-4.

| # | Room | Files |
|---|---|---|
| 1 | attic | `day-01-attic.png`, `night-01-attic.png` |
| 2 | back_yard | `day-02-back_yard.png`, `night-02-back_yard.png` |
| 3 | basement | `day-03-basement.png`, `night-03-basement.png` |
| 4 | children_bedroom | `day-04-children_bedroom.png`, `night-04-children_bedroom.png` |
| 5 | dining_room | `day-05-dining_room.png`, `night-05-dining_room.png` |
| 6 | front_yard | `day-06-front_yard.png`, `night-06-front_yard.png` |
| 7 | grandparents_bedroom | `day-07-grandparents_bedroom.png`, `night-07-grandparents_bedroom.png` |
| 8 | hall | `day-08-hall.png`, `night-08-hall.png` |
| 9 | kitchen | `day-09-kitchen.png`, `night-09-kitchen.png` |
| 10 | library | `day-10-library.png`, `night-10-library.png` |
| 11 | living_room | `day-11-living_room.png`, `night-11-living_room.png` |
| 12 | parents_bedroom | `day-12-parents_bedroom.png`, `night-12-parents_bedroom.png` |
| 13 | upper_bathroom | `day-13-upper_bathroom.png`, `night-13-upper_bathroom.png` |
| 14 | upper_corridor | `day-14-upper_corridor.png`, `night-14-upper_corridor.png` |
| 15 | workshop | `day-15-workshop.png`, `night-15-workshop.png` |

---

## Test Conditions

- **Game state at start**: `props-test` capture mode, every room by day and by night.
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh props-test`).
- **Framerate during test**: not recorded.
- **Special setup**: none. Suite 636 green.

---

## Observations

- Upper corridor side doors read slim because of the shallow side walls' perspective, not their width (risk noted in the plan: 1.1 m spans 0.44 of the 2.5 m-deep wall).

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
