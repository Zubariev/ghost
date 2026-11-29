# Test Evidence: S3-A2 — Attic overhaul

> **Story**: `production/sprints/sprint-003.md` § "S3-A2" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Attic repainted (prompts #7–15): the gable with rafters and webs as a backdrop over a plank wall tile cut from it, slanted-beam side walls, a round window (cut out of an off-prompt picture) with a moonlight pool at night, a hanging lantern (night-light mask, warm pool), the chest drawn as a banded trunk, a second trunk, the crate as boxes with a ball, a covered table, two birdcages standing on the table and the trunk, a rocking horse, and the painted wardrobe. Fixes after the first capture: wardrobe painted, birdcages lowered, pools strengthened, lantern pool moved off the table.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Existing pieces keep position and footprint (chest, wardrobe, crate, spider) | PASS | `attic_geometry_test.gd` (pieces kept). |
| AC-2 | Nothing intersects the spider's descent zone; the ghost can still trade | PASS | `attic_geometry_test.gd` and `attic_descent_test.gd`, laid out at the attic's real 8×5 m; mutation (trunk at v 0.62) caught; `spider-01-attic-trade.png` shows the trade prompt. |
| AC-3 | Round window is decor and throws a cold pool at night | PASS | Decor only; moonlight pool in `night-02-attic.png`. |
| AC-4 | Lantern and webs read at 1280×720 | PASS | Lantern glows at night; gable webs visible. |
| AC-5 | Spider look unchanged | PASS | Same sprite. |
| AC-6 | Captures at day and night | PASS | See below. |
| AC-7 | The ghost reads as an adult against doors, trunks and wardrobe | PASS | Scale unchanged. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-attic/`.

| # | File | Supports |
|---|---|---|
| 1 | day-02-attic.png | AC-1, AC-4, AC-6 |
| 2 | evening-02-attic.png | AC-6 |
| 3 | night-02-attic.png | AC-3, AC-4, AC-6 |
| 4 | spider-01-attic-trade.png | AC-2 |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- The lantern pool was moved forward (offset 0.04, 0.3) after the last capture; the user signed off on that capture.
- The boxes-and-ball picture (#14) is one box in a flatter style; a candidate to redo.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
